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


def extract_sandstone(usdz_path: str, out_glb: str, out_radar: str, out_preview: str):
    from pxr import Usd, UsdGeom, UsdShade, Gf
    sub = os.path.join(STAGE_DIR, "sandstone")
    tex_dir = os.path.join(sub, "tex")
    os.makedirs(tex_dir, exist_ok=True)
    zf = zipfile.ZipFile(usdz_path, "r")
    stage = Usd.Stage.Open(usdz_path)
    xf_cache = UsdGeom.XformCache(Usd.TimeCode.Default())

    # 1. Process Sandstone textures (Sketchfab stored color texture on `tex_emissive`)
    mats_meta = {}
    for prim in stage.Traverse():
        if prim.GetTypeName() != "Material":
            continue
        mname = prim.GetName()
        if mname == "standardSurface1":
            continue
        tmap = get_shader_tex_map(stage, prim)
        rgb_img = read_zip_image(zf, tmap.get("tex_emissive", ""), "RGB")
        alpha_img = read_zip_image(zf, tmap.get("tex_opacity", ""), "L")
        if rgb_img is None:
            continue
        rgb_img = resize_max(rgb_img, 1024)
        if mname in ("Sandstone_Cutout_2sided", "Sandstone_Decal") and alpha_img is not None:
            alpha_img = alpha_img.resize(rgb_img.size, Image.Resampling.BILINEAR)
            rgba = Image.merge("RGBA", (*rgb_img.split(), alpha_img))
            tp = os.path.join(tex_dir, f"{mname}.png")
            rgba.save(tp, "PNG", optimize=True)
            mats_meta[mname] = {
                "name": mname,
                "tex": tp,
                "has_alpha": True,
                "alpha_thresh": 0.45 if "Cutout" in mname else 0.32,
                "two_sided": ("Cutout" in mname),
            }
        else:
            tp = os.path.join(tex_dir, f"{mname}.jpg")
            rgb_img.save(tp, "JPEG", quality=86)
            mats_meta[mname] = {
                "name": mname,
                "tex": tp,
                "has_alpha": False,
                "alpha_thresh": 0.0,
                "two_sided": False,
            }

    # 2. Extract 8 textured meshes (skip untextured LightMap_Mesh_1)
    meshes_meta = []
    wall_segs = []
    solid_idx = 0
    for prim in stage.Traverse():
        if prim.GetTypeName() != "Mesh":
            continue
        pstr = prim.GetPath().pathString
        if "LightMap_Mesh" in pstr:
            continue
        mprim = UsdShade.MaterialBindingAPI(prim).ComputeBoundMaterial()[0]
        mname = mprim.GetPrim().GetName() if mprim else ""
        if mname not in mats_meta:
            continue

        gm = UsdGeom.Mesh(prim)
        wxf = xf_cache.GetLocalToWorldTransform(prim)
        pts = gm.GetPointsAttr().Get(0.0) or gm.GetPointsAttr().Get() or []
        fvc = gm.GetFaceVertexCountsAttr().Get(0.0) or gm.GetFaceVertexCountsAttr().Get() or []
        fvi = gm.GetFaceVertexIndicesAttr().Get(0.0) or gm.GetFaceVertexIndicesAttr().Get() or []
        face_uvs = extract_uvs_for_faces(prim, fvc, fvi)
        tris, tri_uvs = triangulate_faces(fvc, fvi, face_uvs)

        wpts = []
        for p in pts:
            wp = wxf.Transform(Gf.Vec3d(float(p[0]), float(p[1]), float(p[2])))
            wpts.append([float(wp[0]), float(wp[1]), float(wp[2])])

        is_cutout = (mname == "Sandstone_Cutout_2sided")
        is_decal = (mname == "Sandstone_Decal")
        if is_cutout:
            obj_name = "Sandstone_Cutout"
        elif is_decal:
            obj_name = "Sandstone_Decals"
            # Compute vertex normals in USD space and nudge +0.004m to eliminate Z-fighting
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
                    wpts[vi][0] += (vn[vi][0] / l) * 0.004
                    wpts[vi][1] += (vn[vi][1] / l) * 0.004
                    wpts[vi][2] += (vn[vi][2] / l) * 0.004
        else:
            obj_name = f"Sandstone_Solid_{solid_idx}"
            solid_idx += 1
            # Collect vertical wall triangles overlapping Y in [0.6, 1.8] for minimap radar
            for i0, i1, i2 in tris:
                a, b, c = wpts[i0], wpts[i1], wpts[i2]
                min_y = min(a[1], b[1], c[1])
                max_y = max(a[1], b[1], c[1])
                if max_y < 0.6 or min_y > 1.8:
                    continue
                e1 = (b[0] - a[0], b[1] - a[1], b[2] - a[2])
                e2 = (c[0] - a[0], c[1] - a[1], c[2] - a[2])
                nx = e1[1] * e2[2] - e1[2] * e2[1]
                ny = e1[2] * e2[0] - e1[0] * e2[2]
                nz = e1[0] * e2[1] - e1[1] * e2[0]
                nl = math.sqrt(nx * nx + ny * ny + nz * nz)
                if nl > 0.15 and abs(ny / nl) < 0.35:
                    wall_segs.append((a, b, c))

        # World USD (x, y, z) -> Blender Z-up (x, -z, y) (det = +1)
        verts_bl = [[wp[0], -wp[2], wp[1]] for wp in wpts]
        meshes_meta.append({
            "name": obj_name,
            "mat": mname,
            "verts": verts_bl,
            "tris": tris,
            "tri_uvs": tri_uvs,
        })

    radar_rects = build_radar_rects(wall_segs, cell=1.5)
    os.makedirs(MAP_OUT, exist_ok=True)
    with open(out_radar, "w", encoding="utf-8") as f:
        json.dump({"walls": radar_rects}, f)
    print(f"[Phase A] Sandstone radar: {len(radar_rects)} merged wall rects -> {out_radar}")

    manifest = {
        "kind": "map",
        "out_glb": out_glb,
        "out_preview": out_preview,
        "materials": mats_meta,
        "meshes": meshes_meta,
    }
    mpath = os.path.join(sub, "manifest.json")
    with open(mpath, "w", encoding="utf-8") as f:
        json.dump(manifest, f)
    print(f"[Phase A] Sandstone map: {len(meshes_meta)} meshes, {sum(len(m['tris']) for m in meshes_meta)} tris -> {mpath}")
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

    # Build child map for sensible bone tail vectors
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
            # Pick farthest child to stabilize orientation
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

    # Build PBR materials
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

    # Build skinned meshes
    for minfo in data["meshes"]:
        mat = mats.get(minfo["mat"])
        obj = make_mesh_object(minfo["name"], minfo["verts"], minfo["tris"], minfo["tri_uvs"], mat)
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
        bsdf.inputs["Roughness"].default_value = 0.88
        bsdf.inputs["Metallic"].default_value = 0.0
        nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = bpy.data.images.load(minfo["tex"])
        tex.image.colorspace_settings.name = "sRGB"
        nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])

        if minfo.get("has_alpha"):
            nt.links.new(tex.outputs["Alpha"], bsdf.inputs["Alpha"])
            mat.blend_method = "CLIP"
            mat.alpha_threshold = float(minfo.get("alpha_thresh", 0.4))
            if minfo.get("two_sided"):
                mat.use_backface_culling = False
        mats[mname] = mat

    for minfo in data["meshes"]:
        obj = make_mesh_object(minfo["name"], minfo["verts"], minfo["tris"], minfo["tri_uvs"], mats.get(minfo["mat"]))
        if minfo["name"] in ("Sandstone_Cutout", "Sandstone_Decals"):
            # Flat shading isn't needed; smooth already matches crisp normals, keep sharp shading on solid walls
            pass
        else:
            obj.data.polygons.foreach_set("use_smooth", [False] * len(obj.data.polygons))
            obj.data.update()

    # Export with AUTO so solid JPEG atlases stay compact & PNG cutouts/decals preserve alpha
    bpy.ops.export_scene.gltf(
        filepath=data["out_glb"],
        export_format="GLB",
        export_image_format="AUTO",
        export_jpeg_quality=85,
        export_yup=True,
        export_normals=True,
        export_texcoords=True,
        export_materials="EXPORT",
    )
    print(f"[Phase B] Exported map GLB: {data['out_glb']} ({os.path.getsize(data['out_glb']) // 1024} KB)")

    # Render Sandstone preview thumbnail (640x360 JPEG)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 16
    scene.cycles.use_denoising = False
    scene.render.resolution_x = 640
    scene.render.resolution_y = 360
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "JPEG"
    scene.render.image_settings.quality = 88

    world = bpy.data.worlds.new("SandSky")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs["Color"].default_value = (0.36, 0.56, 0.80, 1.0)
        bg.inputs["Strength"].default_value = 0.9

    sun_data = bpy.data.lights.new("Sun", type="SUN")
    sun_data.energy = 3.6
    sun_data.color = (1.0, 0.92, 0.78)
    sun_obj = bpy.data.objects.new("Sun", sun_data)
    sun_obj.rotation_euler = (math.radians(42.0), math.radians(15.0), math.radians(-38.0))
    bpy.context.collection.objects.link(sun_obj)

    cam_data = bpy.data.cameras.new("PreviewCam")
    cam_data.lens = 24.0
    cam_obj = bpy.data.objects.new("PreviewCam", cam_data)
    # Overlooking Sandstone fountain / mid / apartments courtyard (Blender Z-up: Y = -Z_usd)
    cam_loc = Vector((12.0, -30.0, 7.5))
    cam_tgt = Vector((-4.0, -4.0, 2.5))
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
    os.makedirs(STAGE_DIR, exist_ok=True)
    os.makedirs(CHAR_OUT, exist_ok=True)
    os.makedirs(MAP_OUT, exist_ok=True)
    os.makedirs(UI_OUT, exist_ok=True)

    # Remove stale v0.9.0 Grab3D character texture sidecars
    for fn in os.listdir(CHAR_OUT):
        if "_rig_" in fn and (fn.endswith(".jpg") or fn.endswith(".jpg.import")):
            fp = os.path.join(CHAR_OUT, fn)
            os.remove(fp)
            print(f"[Cleanup] Removed stale sidecar: {fp}")

    m_sas = extract_character("ctm_sas", SAS_USDZ, SAS_RENAME, os.path.join(CHAR_OUT, "alpha_swat.glb"))
    m_phx = extract_character("phoenix", PHOENIX_USDZ, PHOENIX_RENAME, os.path.join(CHAR_OUT, "bravo_soldier.glb"))
    m_snd = extract_sandstone(
        SANDSTONE_USDZ,
        os.path.join(MAP_OUT, "sandstone.glb"),
        os.path.join(MAP_OUT, "sandstone_radar.json"),
        os.path.join(UI_OUT, "map_sandstone.jpg"),
    )

    bl_script_path = os.path.join(STAGE_DIR, "blender_build.py")
    with open(bl_script_path, "w", encoding="utf-8") as f:
        f.write(BLENDER_SCRIPT)

    bl_env = {k: v for k, v in os.environ.items() if not k.startswith(("PYTHON", "PYENV"))}
    bl_env["PATH"] = "/usr/local/bin:/usr/bin:/bin"
    cmd = ["/usr/bin/blender", "--background", "--python-exit-code", "1", "--python", bl_script_path, "--", m_sas, m_phx, m_snd]
    print("[Phase B] Running Blender:", " ".join(cmd))
    res = subprocess.run(cmd, env=bl_env, check=False)
    if res.returncode != 0:
        sys.exit(res.returncode)

    shutil.rmtree(STAGE_DIR, ignore_errors=True)
    print("[Done] All USDZ assets converted cleanly.")


if __name__ == "__main__":
    main()
