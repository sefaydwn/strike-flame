"""Blender 4.0 headless script to extract clean CS2 PBR FPS arms & gloves from
alpha_swat.glb (CT SAS) and bravo_soldier.glb (T Phoenix).

Preserves 100% of original CS2 BaseColor/Normal/ORM PBR materials and textures
(resized to 512px JPEG to stay mobile-lean) and retains the full arm + 5-finger
skeleton chains for analytic 2-bone IK in WeaponRig.

Run:
  blender --background --python tools/extract_fps_arms.py
"""
import os
import bpy
import bmesh

REPO = "/home/antigravity/sefaydwn/strike-flame"
CHARS = os.path.join(REPO, "assets", "characters")


def get_arm_bone_names(arm_obj):
    bones = arm_obj.data.bones
    arm_set = set()
    # Include LeftArm / RightArm and all twist/forearm/hand/finger descendants.
    # Also include shoulder twist bones (child of LeftShoulder/RightShoulder != torso).
    for root_name in ("LeftArm", "RightArm"):
        b = bones.get(root_name)
        if b is None:
            continue
        arm_set.add(b.name)
        for ch in b.children_recursive:
            arm_set.add(ch.name)
    # Include shoulder-sleeve twist nodes under LeftShoulder/RightShoulder only if not Spine
    for sh_name in ("LeftShoulder", "RightShoulder"):
        sh = bones.get(sh_name)
        if sh is not None:
            for ch in sh.children:
                if not ch.name.startswith("Spine") and ch.name not in ("neck", "Head"):
                    arm_set.add(ch.name)
    return arm_set


def trim_torso_to_sleeves(obj, arm_bone_names, min_arm_weight=0.45):
    """Deletes torso/chest/back polygons, keeping only sleeve vertices weighted to arm bones."""
    vg_arm_indices = {vg.index for vg in obj.vertex_groups if vg.name in arm_bone_names}
    vg_torso_indices = {
        vg.index for vg in obj.vertex_groups
        if vg.name in ("Hips", "Spine", "Spine01", "Spine02", "Spine03", "neck", "Head", "LeftUpLeg", "RightUpLeg")
    }
    mesh = obj.data
    keep_vert = [False] * len(mesh.vertices)
    for v in mesh.vertices:
        w_arm = 0.0
        w_torso = 0.0
        for g in v.groups:
            if g.group in vg_arm_indices:
                w_arm += g.weight
            elif g.group in vg_torso_indices:
                w_torso += g.weight
        # Keep only true sleeve vertices; exclude chest/shoulder-blade transition verts
        if w_arm >= min_arm_weight and w_arm >= w_torso * 1.15:
            keep_vert[v.index] = True

    bm = bmesh.new()
    bm.from_mesh(mesh)
    bm.verts.ensure_lookup_table()
    verts_to_del = [v for v in bm.verts if not keep_vert[v.index]]
    kept_before = sum(1 for k in keep_vert if k)
    total_before = len(keep_vert)
    bmesh.ops.delete(bm, geom=verts_to_del, context="VERTS")
    # Remove any isolated tiny debris vertices with no faces
    loose_verts = [v for v in bm.verts if not v.link_faces]
    if loose_verts:
        bmesh.ops.delete(bm, geom=loose_verts, context="VERTS")
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    print(f"  trimmed {obj.name}: verts {total_before} -> {len(mesh.vertices)} (arm_mask={kept_before}), polys={len(mesh.polygons)}")


def resize_packed_textures(max_size=512):
    """Resize embedded textures in memory so extracted FPS arms remain compact on mobile."""
    for img in list(bpy.data.images):
        if img.users == 0:
            continue
        w, h = img.size[0], img.size[1]
        if w <= 0 or h <= 0:
            continue
        if max(w, h) > max_size:
            scale = max_size / float(max(w, h))
            nw = max(64, int(round(w * scale)))
            nh = max(64, int(round(h * scale)))
            img.scale(nw, nh)
            try:
                img.pack()
            except Exception:
                pass
            print(f"  resized texture {img.name}: {w}x{h} -> {nw}x{nh}")


def extract_arms(src_glb, dst_glb, delete_substrings, trim_substrings, keep_substrings):
    print(f"\n=== Extracting {os.path.basename(dst_glb)} from {os.path.basename(src_glb)} ===")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=src_glb)

    arm_obj = None
    for obj in bpy.context.scene.objects:
        if obj.type == "ARMATURE":
            arm_obj = obj
            break
    if arm_obj is None:
        raise RuntimeError(f"No armature found in {src_glb}")

    arm_bones = get_arm_bone_names(arm_obj)
    print(f"  arm bones ({len(arm_bones)}): {sorted(list(arm_bones))[:14]}...")

    to_delete = []
    for obj in list(bpy.context.scene.objects):
        if obj.type != "MESH":
            continue
        low = obj.name.lower()
        mat_names = " ".join((ms.material.name.lower() if ms.material else "") for ms in obj.material_slots)
        ident = low + " " + mat_names
        if any(k in ident for k in keep_substrings):
            print(f"  keep intact: {obj.name} (mats={mat_names.strip()}, verts={len(obj.data.vertices)})")
        elif any(k in ident for k in trim_substrings):
            trim_torso_to_sleeves(obj, arm_bones, min_arm_weight=0.45)
        elif any(k in ident for k in delete_substrings):
            to_delete.append(obj)
        else:
            print(f"  WARNING unmatched mesh deleted: {obj.name} (mats={mat_names.strip()})")
            to_delete.append(obj)

    for obj in to_delete:
        print(f"  delete mesh: {obj.name}")
        bpy.data.objects.remove(obj, do_unlink=True)

    # Remove unused materials/images before resizing
    for mat in list(bpy.data.materials):
        if mat.users == 0:
            bpy.data.materials.remove(mat)
    for img in list(bpy.data.images):
        if img.users == 0:
            bpy.data.images.remove(img)

    resize_packed_textures(max_size=512)

    bpy.ops.export_scene.gltf(
        filepath=dst_glb,
        export_format="GLB",
        export_apply=False,
        export_yup=True,
        export_skins=True,
        export_materials="EXPORT",
        export_texcoords=True,
        export_normals=True,
        export_image_format="JPEG",
        export_jpeg_quality=85,
    )
    sz_kb = os.path.getsize(dst_glb) / 1024.0
    print(f"  exported {dst_glb}: {sz_kb:.1f} KB")


def main():
    extract_arms(
        src_glb=os.path.join(CHARS, "alpha_swat.glb"),
        dst_glb=os.path.join(CHARS, "fps_arms_ct.glb"),
        delete_substrings=["bodylegs", "head_gasmask", "lenses", "defusekit", "defuser"],
        trim_substrings=["ctm_sas_body"],
        keep_substrings=["glove_hardknuckle"],
    )
    extract_arms(
        src_glb=os.path.join(CHARS, "bravo_soldier.glb"),
        dst_glb=os.path.join(CHARS, "fps_arms_t.glb"),
        delete_substrings=["balaclava", "legs_variantb"],
        trim_substrings=["tm_phoenix_v2_body"],
        keep_substrings=["glove_fullfinger", "bare_arm_133"],
    )


if __name__ == "__main__":
    main()
