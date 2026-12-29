"""Two-phase USDZ -> Godot GLB asset converter for STRIKE FLAME v0.10.0.

Phase A (OpenUSD `pxr` + Pillow):
  Extracts geometry, UVs, skin weights, skeleton bind poses, packed PBR maps,
  and Sandstone 2D radar wall rectangles from the user-provided USDZ archives
  into `/tmp/usdz_build/`.

Phase B (Blender 4.0.2 subprocess):
  Reconstructs armatures, vertex groups, meshes, UVs, and Principled BSDF
  materials, exports optimized GLB files into `assets/characters/` and
  `assets/maps/`, and renders `assets/ui/map_sandstone.jpg`.

Run:
  PYTHONPATH=/tmp/usd_ro python3 tools/import_usdz_assets.py
"""
import io
import json
import math
import os
import shutil
import subprocess
import sys
import zipfile
from PIL import Image

REPO = "/home/antigravity/sefaydwn/strike-flame"
STAGE_DIR = "/tmp/usdz_build"
CHAR_OUT = os.path.join(REPO, "assets", "characters")
MAP_OUT = os.path.join(REPO, "assets", "maps")
UI_OUT = os.path.join(REPO, "assets", "ui")

SAS_USDZ = "/home/antigravity/upload/dc354416-f0b4-4ba4-931b-b56f627bcff5/CTM_SAS__CS2_Agent_Model-8i46c2.usdz"
PHOENIX_USDZ = "/home/antigravity/upload/dc354416-f0b4-4ba4-931b-b56f627bcff5/PHOENIX__CS2_Agent_Model-wix5zi.usdz"
SANDSTONE_USDZ = "/home/antigravity/upload/0727d2d6-a557-4530-af1f-ed3128b6df46/Sendstone_new-00vexd.usdz"

SAS_RENAME = {
    "n10": "Hips", "n11": "Spine02", "n12": "Spine01", "n13": "Spine03", "n14": "Spine",
    "n15": "neck", "n16": "Head",
    "n27": "LeftShoulder", "n28": "LeftArm", "n29": "LeftForeArm", "n30": "LeftHand",
    "n69": "RightShoulder", "n70": "RightArm", "n71": "RightForeArm", "n72": "RightHand",
    "n148": "LeftUpLeg", "n149": "LeftLeg", "n150": "LeftFoot", "n151": "LeftToeBase",
    "n160": "RightUpLeg", "n161": "RightLeg", "n162": "RightFoot", "n163": "RightToeBase",
}

PHOENIX_RENAME = {
    "n6": "Hips", "n7": "Spine02", "n8": "Spine01", "n9": "Spine03", "n10": "Spine",
    "n11": "neck", "n12": "Head",
    "n21": "LeftShoulder", "n22": "LeftArm", "n23": "LeftForeArm", "n24": "LeftHand",
    "n63": "RightShoulder", "n64": "RightArm", "n65": "RightForeArm", "n66": "RightHand",
    "n132": "LeftUpLeg", "n133": "LeftLeg", "n134": "LeftFoot", "n135": "LeftToeBase",
    "n141": "RightUpLeg", "n142": "RightLeg", "n143": "RightFoot", "n144": "RightToeBase",
}

PRIMARY_CHILD_PREF = {
    "Hips": "Spine02",
    "Spine02": "Spine01",
    "Spine01": "Spine03",
    "Spine03": "Spine",
    "Spine": "neck",
    "neck": "Head",
    "LeftShoulder": "LeftArm",
    "LeftArm": "LeftForeArm",
    "LeftForeArm": "LeftHand",
    "RightShoulder": "RightArm",
    "RightArm": "RightForeArm",
    "RightForeArm": "RightHand",
    "LeftUpLeg": "LeftLeg",
    "LeftLeg": "LeftFoot",
    "LeftFoot": "LeftToeBase",
    "RightUpLeg": "RightLeg",
    "RightLeg": "RightFoot",
    "RightFoot": "RightToeBase",
}


def resize_max(img: Image.Image, max_dim: int) -> Image.Image:
    w, h = img.size
    if max(w, h) <= max_dim:
        return img
    scale = float(max_dim) / float(max(w, h))
    nw = max(16, int(round(w * scale)))
    nh = max(16, int(round(h * scale)))
    return img.resize((nw, nh), Image.Resampling.LANCZOS)


def find_zip_entry(zf: zipfile.ZipFile, raw_path: str):
    cleaned = raw_path.strip("@").replace("\\", "/").lstrip("./")
    names = zf.namelist()
    if cleaned in names:
        return cleaned
    base = os.path.basename(cleaned)
    for n in names:
        if n == cleaned or n.endswith("/" + cleaned) or os.path.basename(n) == base:
            return n
    return None


def read_zip_image(zf: zipfile.ZipFile, raw_path: str, mode: str = "RGB"):
    if not raw_path:
        return None
    entry = find_zip_entry(zf, raw_path)
    if not entry:
        return None
    data = zf.read(entry)
    return Image.open(io.BytesIO(data)).convert(mode)


def get_shader_tex_map(stage, mat_prim):
    from pxr import Usd, UsdShade
    out = {}
    for ch in Usd.PrimRange(mat_prim):
        if ch.GetTypeName() == "Shader":
            sh = UsdShade.Shader(ch)
            f_inp = sh.GetInput("file")
            if f_inp:
                val = f_inp.Get()
                if val is not None:
                    out[ch.GetName()] = str(val).strip("@")
    return out


def extract_uvs_for_faces(prim, fvc, fvi):
    from pxr import UsdGeom
    pv = UsdGeom.PrimvarsAPI(prim).GetPrimvar("st0")
    if not pv:
        return []
    raw_uvs = pv.Get(0.0) or pv.Get()
    if not raw_uvs:
        return []
    interp = pv.GetInterpolation()
    indexed = pv.IsIndexed()
    indices = (pv.GetIndices(0.0) or pv.GetIndices()) if indexed else None
    uvs = []
    if interp == "faceVarying":
        for loop_i in range(len(fvi)):
            ui = int(indices[loop_i]) if (indexed and indices is not None) else loop_i
            uv = raw_uvs[ui] if ui < len(raw_uvs) else (0.0, 0.0)
            uvs.append([float(uv[0]), float(uv[1])])
    else:
        # vertex interpolation
        for loop_i, vi in enumerate(fvi):
            if indexed and indices is not None and vi < len(indices):
                ui = int(indices[vi])
            else:
                ui = int(vi)
            uv = raw_uvs[ui] if ui < len(raw_uvs) else (0.0, 0.0)
            uvs.append([float(uv[0]), float(uv[1])])
    return uvs


def triangulate_faces(fvc, fvi, face_uvs):
    tris = []
    tri_uvs = []
    has_uv = len(face_uvs) == len(fvi)
    idx = 0
    for c in fvc:
        c = int(c)
        if c >= 3:
            v0 = int(fvi[idx])
            uv0 = face_uvs[idx] if has_uv else [0.0, 0.0]
            for k in range(1, c - 1):
                v1 = int(fvi[idx + k])
                v2 = int(fvi[idx + k + 1])
                tris.append([v0, v1, v2])
                if has_uv:
                    tri_uvs.append([uv0, face_uvs[idx + k], face_uvs[idx + k + 1]])
        idx += c
    return tris, tri_uvs


def extract_character(label: str, usdz_path: str, rename_map: dict, out_glb: str):
    from pxr import Usd, UsdGeom, UsdSkel, UsdShade
    sub = os.path.join(STAGE_DIR, label)
    tex_dir = os.path.join(sub, "tex")
    os.makedirs(tex_dir, exist_ok=True)
    zf = zipfile.ZipFile(usdz_path, "r")
    stage = Usd.Stage.Open(usdz_path)

    # 1. Extract skeleton
    joints_raw = []
    bind_pos_bl = []
    for prim in stage.Traverse():
        if prim.GetTypeName() == "Skeleton":
            sk = UsdSkel.Skeleton(prim)
            joints_raw = list(sk.GetJointsAttr().Get(0.0) or sk.GetJointsAttr().Get() or [])
            binds = list(sk.GetBindTransformsAttr().Get(0.0) or sk.GetBindTransformsAttr().Get() or [])
            for bt in binds:
                t = bt.ExtractTranslation()
                # USD bind (+X fwd, +Y up, -Z left) -> Blender Z-up (-Z, -X, Y)
                bind_pos_bl.append([float(-t[2]), float(-t[0]), float(t[1])])
            break

    if not joints_raw:
        raise RuntimeError(f"No Skeleton found in {usdz_path}")

    bone_names = []
    used_names = set()
    raw_to_bone = {}
    for jpath in joints_raw:
        leaf = jpath.split("/")[-1]
        bname = rename_map.get(leaf, leaf)
        if bname in used_names:
            bname = f"{bname}_{len(used_names)}"
        used_names.add(bname)
        bone_names.append(bname)
        raw_to_bone[jpath] = bname

    bones_meta = []
    for i, jpath in enumerate(joints_raw):
        parent_idx = -1
        if "/" in jpath:
            ppath = jpath.rsplit("/", 1)[0]
            if ppath in raw_to_bone:
                parent_idx = joints_raw.index(ppath)
        bones_meta.append({
            "name": bone_names[i],
            "parent": parent_idx,
            "head": bind_pos_bl[i],
        })

    # 2. Extract PBR materials (1024 base, 512 normal, 512 ORM)
    mats_meta = {}
    for prim in stage.Traverse():
        if prim.GetTypeName() != "Material":
            continue
        mname = prim.GetName()
        tmap = get_shader_tex_map(stage, prim)
        base_img = read_zip_image(zf, tmap.get("tex_base", ""), "RGB")
        norm_img = read_zip_image(zf, tmap.get("tex_normal", ""), "RGB")
        occ_img = read_zip_image(zf, tmap.get("tex_occlusion", ""), "L")
        rgh_img = read_zip_image(zf, tmap.get("tex_roughness", ""), "L")
        met_img = read_zip_image(zf, tmap.get("tex_metallic", ""), "L")

        entry = {"name": mname, "base": None, "normal": None, "orm": None}
        if base_img is not None:
            base_img = resize_max(base_img, 1024)
            bp = os.path.join(tex_dir, f"{mname}_base.jpg")
            base_img.save(bp, "JPEG", quality=88)
            entry["base"] = bp
        if norm_img is not None:
            norm_img = resize_max(norm_img, 512)
            np_path = os.path.join(tex_dir, f"{mname}_normal.jpg")
            norm_img.save(np_path, "JPEG", quality=86)
            entry["normal"] = np_path

        # Pack ORM (R=occlusion, G=roughness, B=metallic) at 512x512
        orm_sz = 512
        r_ch = occ_img.resize((orm_sz, orm_sz), Image.Resampling.BILINEAR) if occ_img else Image.new("L", (orm_sz, orm_sz), 255)
        g_ch = rgh_img.resize((orm_sz, orm_sz), Image.Resampling.BILINEAR) if rgh_img else Image.new("L", (orm_sz, orm_sz), 220)
        b_ch = met_img.resize((orm_sz, orm_sz), Image.Resampling.BILINEAR) if met_img else Image.new("L", (orm_sz, orm_sz), 0)
        if "lenses" in mname.lower():
            # Ensure SAS gasmask visor lenses look glossy and reflective
            g_ch = g_ch.point(lambda v: min(v, 48))
        elif rgh_img is None:
            g_ch = Image.new("L", (orm_sz, orm_sz), 215)
        orm = Image.merge("RGB", (r_ch, g_ch, b_ch))
        op = os.path.join(tex_dir, f"{mname}_orm.jpg")
        orm.save(op, "JPEG", quality=86)
        entry["orm"] = op
        mats_meta[mname] = entry

    # 3. Extract skinned submeshes
    meshes_meta = []
    for prim in stage.Traverse():
        if prim.GetTypeName() != "Mesh":
            continue
        gm = UsdGeom.Mesh(prim)
        pts = gm.GetPointsAttr().Get(0.0) or gm.GetPointsAttr().Get() or []
        fvc = gm.GetFaceVertexCountsAttr().Get(0.0) or gm.GetFaceVertexCountsAttr().Get() or []
        fvi = gm.GetFaceVertexIndicesAttr().Get(0.0) or gm.GetFaceVertexIndicesAttr().Get() or []
        face_uvs = extract_uvs_for_faces(prim, fvc, fvi)
        tris, tri_uvs = triangulate_faces(fvc, fvi, face_uvs)

        verts_bl = [[float(-p[2]), float(-p[0]), float(p[1])] for p in pts]
        mprim = UsdShade.MaterialBindingAPI(prim).ComputeBoundMaterial()[0]
        mname = mprim.GetPrim().GetName() if mprim else ""

        pv_api = UsdGeom.PrimvarsAPI(prim)
        ji_pv = pv_api.GetPrimvar("skel:jointIndices")
        jw_pv = pv_api.GetPrimvar("skel:jointWeights")
        weights_per_vert = []
        if ji_pv and jw_pv:
            ji = list(ji_pv.Get(0.0) or ji_pv.Get() or [])
            jw = list(jw_pv.Get(0.0) or jw_pv.Get() or [])
            es = max(1, int(ji_pv.GetElementSize()))
            n_verts = len(pts)
            for vi in range(n_verts):
                pairs = []
                base_i = vi * es
                for k in range(es):
                    if base_i + k >= len(ji) or base_i + k >= len(jw):
                        continue
                    w = float(jw[base_i + k])
                    jidx = int(ji[base_i + k])
                    if w > 1e-4 and 0 <= jidx < len(bone_names):
                        pairs.append([jidx, w])
                total_w = sum(p[1] for p in pairs)
                if total_w > 1e-5:
                    pairs = [[p[0], p[1] / total_w] for p in pairs]
                weights_per_vert.append(pairs)

        mesh_name = prim.GetName()
        if not mesh_name or mesh_name == "_":
            mesh_name = f"balaclava_{len(meshes_meta)}"
        meshes_meta.append({
            "name": mesh_name,
            "mat": mname,
            "verts": verts_bl,
            "tris": tris,
            "tri_uvs": tri_uvs,
            "weights": weights_per_vert,
        })

    manifest = {
        "kind": "character",
        "label": label,
        "out_glb": out_glb,
        "bones": bones_meta,
        "primary_child_pref": PRIMARY_CHILD_PREF,
        "materials": mats_meta,
        "meshes": meshes_meta,
    }
    mpath = os.path.join(sub, "manifest.json")
    with open(mpath, "w", encoding="utf-8") as f:
        json.dump(manifest, f)
    print(f"[Phase A] Character {label}: {len(bones_meta)} bones, {len(meshes_meta)} meshes, {sum(len(m['tris']) for m in meshes_meta)} tris -> {mpath}")
    return mpath


def build_radar_rects(wall_segs, cell=1.5, xmin=-44.0, xmax=44.0, zmin=-42.0, zmax=42.0):
    nx = int(math.ceil((xmax - xmin) / cell))
    nz = int(math.ceil((zmax - zmin) / cell))
    occ = [[False] * nx for _ in range(nz)]

    def mark_pt(wx, wz):
        if xmin <= wx < xmax and zmin <= wz < zmax:
            gx = int((wx - xmin) / cell)
            gz = int((wz - zmin) / cell)
            if 0 <= gx < nx and 0 <= gz < nz:
                occ[gz][gx] = True

    for p0, p1, p2 in wall_segs:
        for a, b in ((p0, p1), (p1, p2), (p2, p0)):
            dx = b[0] - a[0]
            dz = b[2] - a[2]
            dist = math.hypot(dx, dz)
            steps = max(1, int(math.ceil(dist / (cell * 0.45))))
            for s in range(steps + 1):
                t = float(s) / float(steps)
                mark_pt(a[0] + dx * t, a[2] + dz * t)

    # First pass: horizontal row runs (gz -> list of (gx0, gx1))
    active = {}  # (gx0, gx1) -> gz_start
    rects = []
    for gz in range(nz):
        runs = set()
        gx = 0
        while gx < nx:
            if occ[gz][gx]:
                gx0 = gx
                while gx < nx and occ[gz][gx]:
                    gx += 1
                runs.add((gx0, gx))
            else:
                gx += 1
        closed = []
        for k, z0 in active.items():
            if k not in runs:
                rects.append([round(xmin + k[0] * cell, 2), round(zmin + z0 * cell, 2), round((k[1] - k[0]) * cell, 2), round((gz - z0) * cell, 2)])
                closed.append(k)
        for k in closed:
            del active[k]
        for k in runs:
            if k not in active:
                active[k] = gz
    for k, z0 in active.items():
        rects.append([round(xmin + k[0] * cell, 2), round(zmin + z0 * cell, 2), round((k[1] - k[0]) * cell, 2), round((nz - z0) * cell, 2)])

    # If > 280 rects, increase cell size slightly to keep HUD radar ultra fast
    if len(rects) > 280 and cell < 2.2:
        return build_radar_rects(wall_segs, cell=cell + 0.35, xmin=xmin, xmax=xmax, zmin=zmin, zmax=zmax)
    return rects


MAPS_CONFIG = [
    {
        "id": "sandstone",
        "usdz": SANDSTONE_USDZ,
        "scale": 1.0,
        "y_offset": 0.0,
        "bounds": (-44.0, 44.0, -42.0, 42.0),
        "tex_max": 768,
        "wall_y": (0.6, 2.0),
        "cam_loc": (12.0, -30.0, 7.5),
        "cam_tgt": (-4.0, -4.0, 2.5),
        "sky": (0.36, 0.56, 0.80),
        "sun_color": (1.0, 0.92, 0.78),
        "sun_energy": 3.6,
        "alpha_spawns": [(-15.5, -28.5, 4.0), (-13.2, -28.0, 4.0), (-17.5, -27.2, 4.0), (-15.0, -26.0, 4.0), (-12.5, -25.8, 4.0)],
        "bravo_spawns": [(34.5, 18.5, 4.0), (37.2, 18.5, 4.0), (33.0, 21.5, 4.0), (38.0, 22.0, 4.0), (35.5, 24.5, 4.0)],
        "sites": {"A": (-25.0, 27.5, 4.0), "B": (20.5, -18.5, 4.0)},
    },
    {
        "id": "sakura",
        "usdz": "/home/antigravity/upload/d6ca9bb7-2f57-425a-9188-13cc25a580bc/(5v5)Sakura-n6znd0.usdz",
        "scale": 1.0 / 3.916791,
        "y_offset": 3.0,
        "bounds": (-46.0, 48.0, -52.0, 52.0),
        "tex_max": 512,
        "wall_y": (3.8, 5.5),
        "cam_loc": (22.0, -32.0, 12.0),
        "cam_tgt": (4.0, 2.0, 2.0),
        "sky": (0.58, 0.68, 0.88),
        "sun_color": (1.0, 0.88, 0.90),
        "sun_energy": 3.4,
        "alpha_spawns": [(-22.0, -44.5, 4.0), (-19.5, -44.5, 4.0), (-17.0, -44.0, 4.0), (-14.5, -43.5, 4.0), (-20.0, -42.0, 4.0)],
        "bravo_spawns": [(17.0, 42.5, 4.0), (20.0, 42.5, 4.0), (23.0, 42.5, 4.0), (26.0, 42.5, 4.0), (21.5, 44.5, 4.0)],
        "sites": {"A": (18.0, 2.0, 4.0), "B": (-18.5, -2.0, 4.0)},
    },
    {
        "id": "office",
        "usdz": "/home/antigravity/upload/d6ca9bb7-2f57-425a-9188-13cc25a580bc/(5v5)Cs_office_with_real_light-wwwot7.usdz",
        "scale": 0.01,
        "y_offset": 15.0,
        "bounds": (-44.0, 50.0, -44.0, 42.0),
        "tex_max": 512,
        "wall_y": (0.8, 6.2),
        "cam_loc": (24.0, -28.0, 8.5),
        "cam_tgt": (-6.0, 8.0, 2.5),
        "sky": (0.62, 0.72, 0.84),
        "sun_color": (0.94, 0.97, 1.0),
        "sun_energy": 3.2,
        "alpha_spawns": [(22.0, 18.0, 3.0), (24.5, 18.5, 3.0), (27.0, 19.0, 3.0), (25.0, 22.0, 3.0), (28.0, 22.5, 3.0)],
        "bravo_spawns": [(37.0, -13.0, 6.8), (40.0, -12.5, 6.8), (38.0, -9.5, 6.8), (41.0, -8.5, 6.8), (39.0, -6.5, 6.8)],
        "sites": {"A": (-22.0, -25.0, 6.8), "B": (15.0, -34.0, 6.8)},
    },
    {
        "id": "nuke",
        "usdz": "/home/antigravity/upload/d6ca9bb7-2f57-425a-9188-13cc25a580bc/(5v5)De_Nuke_WIP_Blockout_for_Pavlov_VR-1yivyk.usdz",
        "scale": 0.254,
        "y_offset": 0.0,
        "bounds": (-38.0, 38.0, -62.0, 60.0),
        "tex_max": 512,
        "is_nuke_blockout": True,
        "wall_y": (0.5, 2.2),
        "cam_loc": (30.0, 42.0, 14.0),
        "cam_tgt": (0.0, 6.0, 2.0),
        "sky": (0.34, 0.50, 0.68),
        "sun_color": (0.96, 0.96, 1.0),
        "sun_energy": 3.2,
        "alpha_spawns": [(20.0, -33.0, 4.0), (22.5, -32.0, 4.0), (24.5, -31.0, 4.0), (21.5, -29.5, 4.0), (25.5, -28.5, 4.0)],
        "bravo_spawns": [(-4.0, 40.0, 4.0), (-1.5, 41.0, 4.0), (1.0, 42.0, 4.0), (-2.5, 44.5, 4.0), (1.5, 45.5, 4.0)],
        "sites": {"A": (2.5, -8.0, 3.0), "B": (-6.0, -8.0, -1.5)},
    },
    {
        "id": "dust2_short",
        "usdz": "/home/antigravity/upload/d6ca9bb7-2f57-425a-9188-13cc25a580bc/(2v2)Dust2-short-ihp7ev.usdz",
        "scale": 1.0,
        "y_offset": -58.5,
        "bounds": (18.0, 58.0, -36.0, 26.0),
        "tex_max": 512,
        "wall_y": (0.6, 5.2),
        "cam_loc": (18.0, -2.0, 10.5),
        "cam_tgt": (44.0, 38.0, 3.2),
        "sky": (0.38, 0.58, 0.82),
        "sun_color": (1.0, 0.91, 0.76),
        "sun_energy": 3.6,
        "alpha_spawns": [(25.5, -23.5, 6.0), (28.0, -22.5, 6.0), (30.5, -21.5, 6.0), (26.5, -20.0, 6.0), (29.5, -19.5, 6.0)],
        "bravo_spawns": [(13.0, 18.0, 6.0), (15.5, 19.0, 6.0), (18.0, 20.0, 6.0), (14.5, 21.5, 6.0), (17.5, 22.0, 6.0)],
        "sites": {"A": (47.5, -41.5, 7.0)},
    },
    {
        "id": "stornig",
        "usdz": "/home/antigravity/upload/d6ca9bb7-2f57-425a-9188-13cc25a580bc/(2v2)Stornig_5x5-4242aa.usdz",
        "scale": 0.11,
        "y_offset": 0.0,
        "bounds": (-24.0, 24.0, -38.0, 36.0),
        "tex_max": 512,
        "wall_y": (0.5, 2.2),
        "cam_loc": (18.0, 28.0, 11.5),
        "cam_tgt": (-2.0, 0.0, 1.5),
        "sky": (0.34, 0.44, 0.58),
        "sun_color": (0.98, 0.92, 0.84),
        "sun_energy": 3.3,
        "alpha_spawns": [(-2.5, -32.5, 8.0), (0.0, -32.0, 8.0), (2.5, -31.5, 8.0), (-1.5, -29.5, 8.0), (1.5, -29.5, 8.0)],
        "bravo_spawns": [(-2.5, 27.0, 8.0), (0.0, 27.5, 8.0), (2.5, 28.0, 8.0), (-1.5, 29.5, 8.0), (1.5, 29.5, 8.0)],
        "sites": {"A": (-1.5, -2.0, 5.0)},
    },
    {
        "id": "polygon",
        "usdz": "/home/antigravity/upload/d6ca9bb7-2f57-425a-9188-13cc25a580bc/(ANTREMAN)Polygon-kkl4na.usdz",
        "scale": 1.0 / (8.3996525 * 3.0),
        "y_offset": -0.55,
        "bounds": (-25.0, 28.0, -15.5, 15.5),
        "tex_max": 512,
        "interior_light": True,
        "wall_y": (0.85, 2.8),
        "cam_loc": (17.0, 0.0, 2.3),
        "cam_tgt": (-10.0, 0.0, 1.4),
        "sky": (0.28, 0.34, 0.42),
        "sun_color": (1.0, 0.96, 0.90),
        "sun_energy": 1.2,
        "alpha_spawns": [(13.5, 0.0, 4.0), (13.5, -4.5, 4.0), (13.5, 4.5, 4.0), (15.5, -2.0, 4.0), (15.5, 2.0, 4.0)],
        "bravo_spawns": [(3.0, -6.0, 4.0), (-2.0, 2.5, 4.0), (-7.5, -3.5, 4.0), (-13.0, 5.5, 4.0), (-18.5, -1.0, 4.0), (-10.5, 8.0, 4.0)],
        "sites": {},
    },
]


def read_zip_alpha_channel(zf: zipfile.ZipFile, raw_path: str):
    if not raw_path:
        return None
    entry = find_zip_entry(zf, raw_path)
    if not entry:
        return None
    data = zf.read(entry)
    img = Image.open(io.BytesIO(data))
    if "A" in img.getbands():
        return img.convert("RGBA").split()[3]
    return img.convert("L")


def ray_hit_tri_down(ox: float, oy: float, oz: float, p0, p1, p2):
    # Vertical downward ray from (ox, oy, oz) along (0, -1, 0)
    x0, y0, z0 = p0
    x1, y1, z1 = p1
    x2, y2, z2 = p2
    d1x, d1z = x1 - x0, z1 - z0
    d2x, d2z = x2 - x0, z2 - z0
    det = d1x * d2z - d1z * d2x
    if abs(det) < 1e-8:
        return None
    inv = 1.0 / det
    tx, tz = ox - x0, oz - z0
    u = (tx * d2z - tz * d2x) * inv
    if u < -1e-4 or u > 1.0001:
        return None
    v = (d1x * tz - d1z * tx) * inv
    if v < -1e-4 or u + v > 1.0001:
        return None
    y = y0 + u * (y1 - y0) + v * (y2 - y0)
    if y <= oy + 0.05:
        return y
    return None


def verify_point_on_floor(pt_x: float, pt_z: float, y_ceil: float, floor_tris, wall_tris, is_site: bool = False):
    def sample_floor(x, z):
        best = None
        for p0, p1, p2 in floor_tris:
            y = ray_hit_tri_down(x, y_ceil, z, p0, p1, p2)
            if y is not None and (best is None or y > best):
                best = y
        return best

    def is_clear(x, y, z, rad=0.52):
        r2 = rad * rad
        for p0, p1, p2 in wall_tris:
            lo_y = min(p0[1], p1[1], p2[1])
            hi_y = max(p0[1], p1[1], p2[1])
            if hi_y < y + 0.35 or lo_y > y + 1.55:
                continue
            for a, b in ((p0, p1), (p1, p2), (p2, p0)):
                ax, az = a[0], a[2]
                bx, bz = b[0], b[2]
                dx, dz = bx - ax, bz - az
                ln2 = dx * dx + dz * dz
                if ln2 < 1e-6:
                    d2 = (x - ax) ** 2 + (z - az) ** 2
                else:
                    t = max(0.0, min(1.0, ((x - ax) * dx + (z - az) * dz) / ln2))
                    px, pz = ax + dx * t, az + dz * t
                    d2 = (x - px) ** 2 + (z - pz) ** 2
                if d2 < r2:
                    return False
        return True

    y0 = sample_floor(pt_x, pt_z)
    if y0 is not None and is_clear(pt_x, y0, pt_z):
        return (round(pt_x, 2), round(y0 + (0.03 if is_site else 0.14), 2), round(pt_z, 2)), True

    # Spiral search up to 4.5m to nudge onto valid clear floor
    for step in range(1, 10):
        rad = step * 0.5
        for k in range(12):
            ang = (k / 12.0) * math.tau
            cx = pt_x + math.cos(ang) * rad
            cz = pt_z + math.sin(ang) * rad
            cy = sample_floor(cx, cz)
            if cy is not None and is_clear(cx, cy, cz):
                return (round(cx, 2), round(cy + (0.03 if is_site else 0.14), 2), round(cz, 2)), False
    fy = y0 if y0 is not None else 0.0
    return (round(pt_x, 2), round(fy + (0.03 if is_site else 0.14), 2), round(pt_z, 2)), False


def extract_map(cfg: dict):
    from pxr import Usd, UsdGeom, UsdShade, Gf
    mid = cfg["id"]
    usdz_path = cfg["usdz"]
    sc = float(cfg["scale"])
    y_off = float(cfg["y_offset"])
    xmin, xmax, zmin, zmax = cfg["bounds"]
    tex_max = int(cfg["tex_max"])
    is_nuke = bool(cfg.get("is_nuke_blockout", False))

    sub = os.path.join(STAGE_DIR, mid)
    tex_dir = os.path.join(sub, "tex")
    os.makedirs(tex_dir, exist_ok=True)
    zf = zipfile.ZipFile(usdz_path, "r")
    stage = Usd.Stage.Open(usdz_path)
    xf_cache = UsdGeom.XformCache(Usd.TimeCode.Default())

    mats_meta = {}
    if is_nuke:
        tex_root = os.path.join(REPO, "assets", "textures")
        mats_meta = {
            "Nuke_Floor": {"name": "Nuke_Floor", "tex": os.path.join(tex_root, "concrete_floor_albedo.jpg"), "has_alpha": False, "is_glass": False, "two_sided": False},
            "Nuke_Silos": {"name": "Nuke_Silos", "tex": os.path.join(tex_root, "corrugated_metal_albedo.jpg"), "has_alpha": False, "is_glass": False, "two_sided": False},
            "Nuke_Metal": {"name": "Nuke_Metal", "tex": os.path.join(tex_root, "steel_panel_albedo.jpg"), "has_alpha": False, "is_glass": False, "two_sided": False},
            "Nuke_Walls": {"name": "Nuke_Walls", "tex": os.path.join(tex_root, "concrete_wall_albedo.jpg"), "has_alpha": False, "is_glass": False, "two_sided": False},
        }
    else:
        for prim in stage.Traverse():
            if prim.GetTypeName() != "Material":
                continue
            mname = prim.GetName()
            if mname == "standardSurface1":
                continue
            low = mname.lower()
            if "glass" in low:
                mats_meta[mname] = {"name": mname, "tex": None, "has_alpha": True, "is_glass": True, "alpha_thresh": 0.0, "two_sided": True}
                continue
            tmap = get_shader_tex_map(stage, prim)
            col_path = tmap.get("tex_base", "") or tmap.get("tex_emissive", "")
            alpha_path = tmap.get("tex_opacity", "")
            if col_path and "_unlit_a.png" in col_path:
                alpha_path = col_path
                col_path = col_path.replace("_unlit_a.png", "_rgb.jpg")
            if not alpha_path and col_path and "_rgb.jpg" in col_path:
                cand_a = col_path.replace("_rgb.jpg", "_unlit_a.png")
                if find_zip_entry(zf, cand_a):
                    alpha_path = cand_a
            rgb_img = read_zip_image(zf, col_path, "RGB")
            if rgb_img is None:
                continue
            is_cutout = ("cutout" in low or "fence" in low)
            is_decal = ("decal" in low)
            max_sz = 512 if (is_cutout or is_decal) else tex_max
            rgb_img = resize_max(rgb_img, max_sz)
            alpha_img = read_zip_alpha_channel(zf, alpha_path) if alpha_path else None
            if alpha_img is None and col_path.lower().endswith(".png"):
                raw_entry = find_zip_entry(zf, col_path)
                if raw_entry:
                    raw_im = Image.open(io.BytesIO(zf.read(raw_entry)))
                    if "A" in raw_im.getbands():
                        a_ch = raw_im.convert("RGBA").split()[3]
                        if a_ch.getextrema()[0] < 250:
                            alpha_img = a_ch
            if alpha_img is not None and (is_cutout or is_decal or alpha_img.getextrema()[0] < 245):
                alpha_img = alpha_img.resize(rgb_img.size, Image.Resampling.BILINEAR)
                rgba = Image.merge("RGBA", (*rgb_img.split(), alpha_img))
                tp = os.path.join(tex_dir, f"{mname}.png")
                rgba.save(tp, "PNG", optimize=True)
                mats_meta[mname] = {
                    "name": mname,
                    "tex": tp,
                    "has_alpha": True,
                    "is_glass": False,
                    "blend": "CLIP" if is_cutout else "BLEND",
                    "alpha_thresh": 0.42 if is_cutout else 0.15,
                    "two_sided": (is_cutout or "2sided" in low or is_decal),
                }
            else:
                tp = os.path.join(tex_dir, f"{mname}.jpg")
                rgb_img.save(tp, "JPEG", quality=82)
                mats_meta[mname] = {
                    "name": mname,
                    "tex": tp,
                    "has_alpha": False,
                    "is_glass": False,
                    "blend": "OPAQUE",
                    "alpha_thresh": 0.0,
                    "two_sided": False,
                }

    # Batch static triangles by material name
    batches = {}  # mat_name -> {"verts": [], "tris": [], "tri_uvs": [], "kind": str}
    wall_segs = []
    floor_tris = []
    wall_tris = []
    wy0, wy1 = cfg.get("wall_y", (0.5, 2.2))

    def get_batch(mname: str, kind: str):
        if mname not in batches:
            batches[mname] = {"verts": [], "tris": [], "tri_uvs": [], "kind": kind}
        return batches[mname]

    def box_uv(p, n):
        ax, ay, az = abs(n[0]), abs(n[1]), abs(n[2])
        if ay >= ax and ay >= az:
            return [p[0] * 0.22, p[2] * 0.22]
        if ax >= az:
            return [p[2] * 0.22, p[1] * 0.22]
        return [p[0] * 0.22, p[1] * 0.22]

    for prim in stage.Traverse():
        if prim.GetTypeName() != "Mesh":
            continue
        pstr = prim.GetPath().pathString
        if "LightMap_Mesh" in pstr:
            continue
        pname = prim.GetName()
        mprim = UsdShade.MaterialBindingAPI(prim).ComputeBoundMaterial()[0]
        mname = mprim.GetPrim().GetName() if mprim else ""
        if not is_nuke and mname not in mats_meta:
            continue

        gm = UsdGeom.Mesh(prim)
        wxf = xf_cache.GetLocalToWorldTransform(prim)
        pts = gm.GetPointsAttr().Get(0.0) or gm.GetPointsAttr().Get() or []
        fvc = gm.GetFaceVertexCountsAttr().Get(0.0) or gm.GetFaceVertexCountsAttr().Get() or []
        fvi = gm.GetFaceVertexIndicesAttr().Get(0.0) or gm.GetFaceVertexIndicesAttr().Get() or []
        if not pts or not fvc:
            continue
        face_uvs = [] if is_nuke else extract_uvs_for_faces(prim, fvc, fvi)
        tris, tri_uvs = triangulate_faces(fvc, fvi, face_uvs)

        wpts = []
        for p in pts:
            wp = wxf.Transform(Gf.Vec3d(float(p[0]), float(p[1]), float(p[2])))
            wpts.append([float(wp[0]) * sc, float(wp[1]) * sc + y_off, float(wp[2]) * sc])

        if is_nuke:
            # Clip outer unused void geometry and split into 4 textured categories
            for ti, (i0, i1, i2) in enumerate(tris):
                a, b, c = wpts[i0], wpts[i1], wpts[i2]
                cx, cy, cz = (a[0] + b[0] + c[0]) / 3.0, (a[1] + b[1] + c[1]) / 3.0, (a[2] + b[2] + c[2]) / 3.0
                if abs(cx) > 56.0 or abs(cz) > 74.0 or cy < -7.2 or cy > 20.0:
                    continue
                e1 = (b[0] - a[0], b[1] - a[1], b[2] - a[2])
                e2 = (c[0] - a[0], c[1] - a[1], c[2] - a[2])
                nx = e1[1] * e2[2] - e1[2] * e2[1]
                ny = e1[2] * e2[0] - e1[0] * e2[2]
                nz = e1[0] * e2[1] - e1[1] * e2[0]
                nl = math.sqrt(nx * nx + ny * ny + nz * nz)
                if nl < 1e-5:
                    continue
                if "cylinder" in pname.lower():
                    bmat = "Nuke_Silos"
                elif mname == "Fbx_Default_Material_3":
                    bmat = "Nuke_Metal"
                elif abs(ny / nl) > 0.72:
                    bmat = "Nuke_Floor"
                else:
                    bmat = "Nuke_Walls"
                bt = get_batch(bmat, "solid")
                vbase = len(bt["verts"])
                bt["verts"].extend([[a[0], -a[2], a[1]], [b[0], -b[2], b[1]], [c[0], -c[2], c[1]]])
                bt["tris"].append([vbase, vbase + 1, vbase + 2])
                n_vec = (nx / nl, ny / nl, nz / nl)
                bt["tri_uvs"].append([box_uv(a, n_vec), box_uv(b, n_vec), box_uv(c, n_vec)])
                if abs(ny / nl) > 0.65 and nl * 0.5 > 0.03:
                    floor_tris.append((a, b, c))
                elif abs(ny / nl) < 0.35:
                    wall_tris.append((a, b, c))
                    if max(a[1], b[1], c[1]) >= wy0 and min(a[1], b[1], c[1]) <= wy1:
                        wall_segs.append((a, b, c))
            continue

        low_m = mname.lower()
        is_cutout = ("cutout" in low_m or "fence" in low_m)
        is_decal = ("decal" in low_m)
        is_glass = ("glass" in low_m)
        is_water = ("water" in low_m)
        kind = "cutout" if is_cutout else ("decal" if is_decal else ("glass" if is_glass else ("water" if is_water else "solid")))

        if is_decal:
            vn = [[0.0, 0.0, 0.0] for _ in range(len(wpts))]
            for i0, i1, i2 in tris:
                a, b, c = wpts[i0], wpts[i1], wpts[i2]
                e1 = (b[0] - a[0], b[1] - a[1], b[2] - a[2])
                e2 = (c[0] - a[0], c[1] - a[1], c[2] - a[2])
                nx = e1[1] * e2[2] - e1[2] * e2[1]
                ny = e1[2] * e2[0] - e1[0] * e2[2]
                nz = e1[0] * e2[1] - e1[1] * e2[0]
                for vi in (i0, i1, i2):
                    vn[vi][0] += nx
                    vn[vi][1] += ny
                    vn[vi][2] += nz
            for vi in range(len(wpts)):
                l = math.sqrt(vn[vi][0] ** 2 + vn[vi][1] ** 2 + vn[vi][2] ** 2)
                if l > 1e-6:
                    wpts[vi][0] += (vn[vi][0] / l) * 0.005
                    wpts[vi][1] += (vn[vi][1] / l) * 0.005
                    wpts[vi][2] += (vn[vi][2] / l) * 0.005

        if kind == "solid":
            for i0, i1, i2 in tris:
                a, b, c = wpts[i0], wpts[i1], wpts[i2]
                e1 = (b[0] - a[0], b[1] - a[1], b[2] - a[2])
                e2 = (c[0] - a[0], c[1] - a[1], c[2] - a[2])
                nx = e1[1] * e2[2] - e1[2] * e2[1]
                ny = e1[2] * e2[0] - e1[0] * e2[2]
                nz = e1[0] * e2[1] - e1[1] * e2[0]
                nl = math.sqrt(nx * nx + ny * ny + nz * nz)
                if nl < 1e-4:
                    continue
                if abs(ny / nl) > 0.65 and nl * 0.5 > 0.03:
                    floor_tris.append((a, b, c))
                elif abs(ny / nl) < 0.35:
                    wall_tris.append((a, b, c))
                    if max(a[1], b[1], c[1]) >= wy0 and min(a[1], b[1], c[1]) <= wy1 and nl > 0.12:
                        wall_segs.append((a, b, c))

        bt = get_batch(mname, kind)
        vbase = len(bt["verts"])
        bt["verts"].extend([[wp[0], -wp[2], wp[1]] for wp in wpts])
        bt["tris"].extend([[i0 + vbase, i1 + vbase, i2 + vbase] for i0, i1, i2 in tris])
        bt["tri_uvs"].extend(tri_uvs if tri_uvs else [[[0.0, 0.0], [0.0, 0.0], [0.0, 0.0]] for _ in tris])

    # Verify spawn & bombsite positions against actual solid floor & wall geometry
    v_alpha = []
    for sx, sz, yc in cfg["alpha_spawns"]:
        pt, exact = verify_point_on_floor(sx, sz, yc, floor_tris, wall_tris, False)
        v_alpha.append({"pos": list(pt), "exact": exact})
    v_bravo = []
    for sx, sz, yc in cfg["bravo_spawns"]:
        pt, exact = verify_point_on_floor(sx, sz, yc, floor_tris, wall_tris, False)
        v_bravo.append({"pos": list(pt), "exact": exact})
    v_sites = {}
    for sk, (sx, sz, yc) in cfg["sites"].items():
        pt, exact = verify_point_on_floor(sx, sz, yc, floor_tris, wall_tris, True)
        v_sites[sk] = {"pos": list(pt), "exact": exact}
    print(f"[SpawnCheck] {mid}: CT={v_alpha}")
    print(f"[SpawnCheck] {mid}: T ={v_bravo}")
    print(f"[SpawnCheck] {mid}: SITES={v_sites}")

    meshes_meta = []
    solid_idx = 0
    for mname, bt in batches.items():
        if not bt["tris"]:
            continue
        kind = bt["kind"]
        if kind == "solid":
            obj_name = f"{mid}_Solid_{solid_idx}_{mname}"
            solid_idx += 1
        elif kind == "cutout":
            obj_name = f"{mid}_Cutout_{mname}"
        elif kind == "decal":
            obj_name = f"{mid}_Decal_{mname}"
        elif kind == "glass":
            obj_name = f"{mid}_Glass_{mname}"
        else:
            obj_name = f"{mid}_Water_{mname}"
        meshes_meta.append({
            "name": obj_name,
            "mat": mname,
            "kind": kind,
            "verts": bt["verts"],
            "tris": bt["tris"],
            "tri_uvs": bt["tri_uvs"],
        })

    radar_rects = build_radar_rects(wall_segs, cell=1.5, xmin=xmin, xmax=xmax, zmin=zmin, zmax=zmax)
    os.makedirs(MAP_OUT, exist_ok=True)
    out_radar = os.path.join(MAP_OUT, f"{mid}_radar.json")
    with open(out_radar, "w", encoding="utf-8") as f:
        json.dump({"walls": radar_rects}, f)

    manifest = {
        "kind": "map",
        "id": mid,
        "is_nuke": is_nuke,
        "interior_light": bool(cfg.get("interior_light", False)),
        "out_glb": os.path.join(MAP_OUT, f"{mid}.glb"),
        "out_preview": os.path.join(UI_OUT, f"map_{mid}.jpg"),
        "cam_loc": list(cfg["cam_loc"]),
        "cam_tgt": list(cfg["cam_tgt"]),
        "sky": list(cfg["sky"]),
        "sun_color": list(cfg["sun_color"]),
        "sun_energy": float(cfg["sun_energy"]),
        "materials": mats_meta,
        "meshes": meshes_meta,
        "verified_spawns": {"alpha": v_alpha, "bravo": v_bravo, "sites": v_sites},
    }
    mpath = os.path.join(sub, "manifest.json")
    with open(mpath, "w", encoding="utf-8") as f:
        json.dump(manifest, f)
    print(f"[Phase A] Map {mid}: {len(meshes_meta)} batched meshes, {sum(len(m['tris']) for m in meshes_meta)} tris, {len(radar_rects)} radar rects")
    return mpath


BLENDER_SCRIPT = r'''
import json
import math
import os
import sys
import bpy
from mathutils import Vector

manifests = sys.argv[sys.argv.index("--") + 1:]


def make_mesh_object(name, verts, tris, tri_uvs, mat):
    mesh = bpy.data.meshes.new(name + "_Mesh")
    mesh.from_pydata(verts, [], tris)
    mesh.update()
    if tri_uvs and len(tri_uvs) == len(tris):
        uv_layer = mesh.uv_layers.new(name="UVMap")
        uv_data = uv_layer.data
        for pi, poly in enumerate(mesh.polygons):
            tuv = tri_uvs[pi]
            for li_off, li in enumerate(poly.loop_indices):
                uv_data[li].uv = (tuv[li_off][0], tuv[li_off][1])
    mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    if mat is not None:
        obj.data.materials.append(mat)
    return obj


def build_character(data):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bones = data["bones"]
    pref = data["primary_child_pref"]
    children = {i: [] for i in range(len(bones))}
    for i, b in enumerate(bones):
        if b["parent"] >= 0:
            children[b["parent"]].append(i)
    arm_data = bpy.data.armatures.new("Armature")
    arm_obj = bpy.data.objects.new("Armature", arm_data)
    bpy.context.collection.objects.link(arm_obj)
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.mode_set(mode="EDIT")
    edit_bones = []
    for i, b in enumerate(bones):
        eb = arm_data.edit_bones.new(b["name"])
        head = Vector(b["head"])
        eb.head = head
        tail = None
        want_child = pref.get(b["name"])
        if want_child:
            for ci in children[i]:
                if bones[ci]["name"] == want_child:
                    tail = Vector(bones[ci]["head"])
                    break
        if tail is None and children[i]:
            best_c = max(children[i], key=lambda ci: (Vector(bones[ci]["head"]) - head).length)
            cand = Vector(bones[best_c]["head"])
            if (cand - head).length >= 0.025:
                tail = cand
        if tail is None or (tail - head).length < 0.025:
            tail = head + Vector((0.0, 0.0, 0.06))
        eb.tail = tail
        edit_bones.append(eb)
    for i, b in enumerate(bones):
        pi = b["parent"]
        if pi >= 0:
            edit_bones[i].parent = edit_bones[pi]
            edit_bones[i].use_connect = False
    bpy.ops.object.mode_set(mode="OBJECT")
    mats = {}
    for mname, minfo in data["materials"].items():
        mat = bpy.data.materials.new(name=mname)
        mat.use_nodes = True
        nt = mat.node_tree
        nt.nodes.clear()
        out = nt.nodes.new("ShaderNodeOutputMaterial")
        bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
        nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
        if minfo.get("base") and os.path.exists(minfo["base"]):
            tex = nt.nodes.new("ShaderNodeTexImage")
            tex.image = bpy.data.images.load(minfo["base"])
            tex.image.colorspace_settings.name = "sRGB"
            nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
        if minfo.get("orm") and os.path.exists(minfo["orm"]):
            tex_o = nt.nodes.new("ShaderNodeTexImage")
            tex_o.image = bpy.data.images.load(minfo["orm"])
            tex_o.image.colorspace_settings.name = "Non-Color"
            sep = nt.nodes.new("ShaderNodeSeparateColor")
            nt.links.new(tex_o.outputs["Color"], sep.inputs["Color"])
            nt.links.new(sep.outputs["Green"], bsdf.inputs["Roughness"])
            nt.links.new(sep.outputs["Blue"], bsdf.inputs["Metallic"])
        if minfo.get("normal") and os.path.exists(minfo["normal"]):
            tex_n = nt.nodes.new("ShaderNodeTexImage")
            tex_n.image = bpy.data.images.load(minfo["normal"])
            tex_n.image.colorspace_settings.name = "Non-Color"
            nmap = nt.nodes.new("ShaderNodeNormalMap")
            nmap.inputs["Strength"].default_value = 0.85
            nt.links.new(tex_n.outputs["Color"], nmap.inputs["Color"])
            nt.links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])
        mats[mname] = mat
    for minfo in data["meshes"]:
        obj = make_mesh_object(minfo["name"], minfo["verts"], minfo["tris"], minfo["tri_uvs"], mats.get(minfo["mat"]))
        obj.parent = arm_obj
        for b in bones:
            obj.vertex_groups.new(name=b["name"])
        for vi, pairs in enumerate(minfo["weights"]):
            for jidx, w in pairs:
                obj.vertex_groups[jidx].add([vi], w, "REPLACE")
        mod = obj.modifiers.new(name="Armature", type="ARMATURE")
        mod.object = arm_obj
    bpy.ops.export_scene.gltf(
        filepath=data["out_glb"],
        export_format="GLB",
        export_image_format="JPEG",
        export_jpeg_quality=86,
        export_yup=True,
        export_skins=True,
        export_normals=True,
        export_texcoords=True,
        export_materials="EXPORT",
    )
    print(f"[Phase B] Exported character GLB: {data['out_glb']} ({os.path.getsize(data['out_glb']) // 1024} KB)")


def build_map(data):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats = {}
    for mname, minfo in data["materials"].items():
        mat = bpy.data.materials.new(name=mname)
        mat.use_nodes = True
        nt = mat.node_tree
        nt.nodes.clear()
        out = nt.nodes.new("ShaderNodeOutputMaterial")
        bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
        nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

        if minfo.get("is_glass"):
            bsdf.inputs["Base Color"].default_value = (0.58, 0.78, 0.92, 1.0)
            bsdf.inputs["Roughness"].default_value = 0.08
            bsdf.inputs["Metallic"].default_value = 0.15
            bsdf.inputs["Alpha"].default_value = 0.28
            mat.blend_method = "BLEND"
            mat.use_backface_culling = False
        else:
            bsdf.inputs["Roughness"].default_value = 0.86 if not data.get("is_nuke") else 0.78
            bsdf.inputs["Metallic"].default_value = 0.35 if ("Metal" in mname or "Silos" in mname) else 0.0
            if minfo.get("tex") and os.path.exists(minfo["tex"]):
                tex = nt.nodes.new("ShaderNodeTexImage")
                tex.image = bpy.data.images.load(minfo["tex"])
                tex.image.colorspace_settings.name = "sRGB"
                nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
                if minfo.get("has_alpha"):
                    nt.links.new(tex.outputs["Alpha"], bsdf.inputs["Alpha"])
                    mat.blend_method = minfo.get("blend", "CLIP")
                    if mat.blend_method == "CLIP":
                        mat.alpha_threshold = float(minfo.get("alpha_thresh", 0.42))
                    if minfo.get("two_sided"):
                        mat.use_backface_culling = False
        mats[mname] = mat

    total_tris = 0
    for minfo in data["meshes"]:
        obj = make_mesh_object(minfo["name"], minfo["verts"], minfo["tris"], minfo["tri_uvs"], mats.get(minfo["mat"]))
        if minfo["kind"] == "solid":
            obj.data.polygons.foreach_set("use_smooth", [False] * len(obj.data.polygons))
            obj.data.update()
            if data.get("is_nuke"):
                bpy.context.view_layer.objects.active = obj
                bpy.ops.object.mode_set(mode="EDIT")
                bpy.ops.mesh.select_all(action="SELECT")
                bpy.ops.mesh.remove_doubles(threshold=0.004)
                bpy.ops.object.mode_set(mode="OBJECT")
                mod = obj.modifiers.new("PlanarDec", type="DECIMATE")
                mod.decimate_type = "DISSOLVE"
                mod.angle_limit = math.radians(4.5)
                mod.use_dissolve_boundaries = False
                bpy.ops.object.modifier_apply(modifier=mod.name)
                tri = obj.modifiers.new("Tri", type="TRIANGULATE")
                bpy.ops.object.modifier_apply(modifier=tri.name)
        total_tris += len(obj.data.polygons)

    bpy.ops.export_scene.gltf(
        filepath=data["out_glb"],
        export_format="GLB",
        export_image_format="AUTO",
        export_jpeg_quality=80,
        export_yup=True,
        export_normals=True,
        export_texcoords=True,
        export_materials="EXPORT",
    )
    print(f"[Phase B] Exported map {data['id']}: {total_tris} tris -> {data['out_glb']} ({os.path.getsize(data['out_glb']) // 1024} KB)")

    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 12
    scene.cycles.use_denoising = False
    scene.render.resolution_x = 640
    scene.render.resolution_y = 360
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "JPEG"
    scene.render.image_settings.quality = 86

    world = bpy.data.worlds.new("MapSky")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        sk = data["sky"]
        bg.inputs["Color"].default_value = (sk[0], sk[1], sk[2], 1.0)
        bg.inputs["Strength"].default_value = 0.95

    sun_data = bpy.data.lights.new("Sun", type="SUN")
    sun_data.energy = float(data["sun_energy"])
    sc = data["sun_color"]
    sun_data.color = (sc[0], sc[1], sc[2])
    sun_obj = bpy.data.objects.new("Sun", sun_data)
    sun_obj.rotation_euler = (math.radians(42.0), math.radians(15.0), math.radians(-38.0))
    bpy.context.collection.objects.link(sun_obj)

    if data.get("interior_light"):
        for lx, ly, lz, en in [(13.0, 0.0, 5.2, 420.0), (0.0, 0.0, 5.5, 650.0), (-14.0, 0.0, 5.5, 650.0)]:
            pd = bpy.data.lights.new("Pt", type="POINT")
            pd.energy = en
            pd.shadow_soft_size = 1.2
            po = bpy.data.objects.new("Pt", pd)
            po.location = (lx, ly, lz)
            bpy.context.collection.objects.link(po)

    cam_data = bpy.data.cameras.new("PreviewCam")
    cam_data.lens = 22.0 if data.get("interior_light") else 24.0
    cam_obj = bpy.data.objects.new("PreviewCam", cam_data)
    cam_loc = Vector(data["cam_loc"])
    cam_tgt = Vector(data["cam_tgt"])
    cam_obj.location = cam_loc
    cam_obj.rotation_euler = (cam_tgt - cam_loc).to_track_quat("-Z", "Y").to_euler()
    bpy.context.collection.objects.link(cam_obj)
    scene.camera = cam_obj
    scene.render.filepath = data["out_preview"]
    bpy.ops.render.render(write_still=True)
    print(f"[Phase B] Rendered preview: {data['out_preview']}")


for mpath in manifests:
    with open(mpath, "r", encoding="utf-8") as f:
        data = json.load(f)
    if data["kind"] == "character":
        build_character(data)
    else:
        build_map(data)
'''


def main():
    args = sys.argv[1:]
    maps_only = ("--maps-only" in args)
    filter_ids = [a for a in args if not a.startswith("--")]

    os.makedirs(STAGE_DIR, exist_ok=True)
    os.makedirs(CHAR_OUT, exist_ok=True)
    os.makedirs(MAP_OUT, exist_ok=True)
    os.makedirs(UI_OUT, exist_ok=True)

    manifests = []
    if not maps_only and not filter_ids:
        for fn in os.listdir(CHAR_OUT):
            if "_rig_" in fn and (fn.endswith(".jpg") or fn.endswith(".jpg.import")):
                os.remove(os.path.join(CHAR_OUT, fn))
        manifests.append(extract_character("ctm_sas", SAS_USDZ, SAS_RENAME, os.path.join(CHAR_OUT, "alpha_swat.glb")))
        manifests.append(extract_character("phoenix", PHOENIX_USDZ, PHOENIX_RENAME, os.path.join(CHAR_OUT, "bravo_soldier.glb")))

    for cfg in MAPS_CONFIG:
        if filter_ids and cfg["id"] not in filter_ids:
            continue
        manifests.append(extract_map(cfg))

    if not manifests:
        print("No matching targets.")
        return

    bl_script_path = os.path.join(STAGE_DIR, "blender_build.py")
    with open(bl_script_path, "w", encoding="utf-8") as f:
        f.write(BLENDER_SCRIPT)

    bl_env = {k: v for k, v in os.environ.items() if not k.startswith(("PYTHON", "PYENV"))}
    bl_env["PATH"] = "/usr/local/bin:/usr/bin:/bin"
    cmd = ["/usr/bin/blender", "--background", "--python-exit-code", "1", "--python", bl_script_path, "--"] + manifests
    print("[Phase B] Running Blender for", len(manifests), "manifest(s)...")
    res = subprocess.run(cmd, env=bl_env, check=False)
    if res.returncode != 0:
        sys.exit(res.returncode)

    shutil.rmtree(STAGE_DIR, ignore_errors=True)
    print("[Done] USDZ conversion completed cleanly.")


if __name__ == "__main__":
    main()

