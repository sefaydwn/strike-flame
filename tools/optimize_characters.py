"""Optimize CC0 1.0 Grab3D rigged realistic soldier GLBs for mobile Godot 4.5.
Decimates ~280-300k tris cleanly to ~12.5k tris ABOVE the Armature modifier
so vertex weights, UVs, and walk/run animations stay intact, resizes PBR maps
(Base Color 1024px, Normal/ORM 512px) as JPEG, exports GLBs, and prints exact
bone positions + facing axis in glTF Y-up coordinates for GDScript rigging.

Run:
  blender --background --python tools/optimize_characters.py
"""
import os
import bpy
from mathutils import Vector

REPO = "/home/antigravity/sefaydwn/strike-flame"
SCRATCH = "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/73e73724-3044-47e3-8515-197eda248648/scratch/raw_chars"
OUT_DIR = os.path.join(REPO, "assets", "characters")
os.makedirs(OUT_DIR, exist_ok=True)

TARGETS = [
    ("soldier_rigged.glb", "alpha_swat.glb", 12500),
    ("female_soldier_rigged.glb", "bravo_soldier.glb", 12500),
]


def classify_images(mat):
    """Map image datablocks linked to Principled BSDF sockets -> target resolution."""
    sizes = {}
    if not mat or not mat.use_nodes:
        return sizes
    nt = mat.node_tree
    bsdf = None
    for n in nt.nodes:
        if n.type == "BSDF_PRINCIPLED":
            bsdf = n
            break
    if not bsdf:
        return sizes

    def trace_images(node, visited):
        if node in visited:
            return []
        visited.add(node)
        out = []
        if node.type == "TEX_IMAGE" and node.image is not None:
            out.append(node.image)
        for inp in node.inputs:
            for link in inp.links:
                out.extend(trace_images(link.from_node, visited))
        return out

    base_inp = bsdf.inputs.get("Base Color")
    if base_inp:
        for link in base_inp.links:
            for img in trace_images(link.from_node, set()):
                sizes[img.name] = 1024

    for sock_name in ("Normal", "Roughness", "Metallic"):
        inp = bsdf.inputs.get(sock_name)
        if inp:
            for link in inp.links:
                for img in trace_images(link.from_node, set()):
                    sizes.setdefault(img.name, 512)
    return sizes


def blender_to_gltf(v):
    # Blender Z-up (x, y, z) -> glTF/Godot Y-up (x, z, -y)
    return Vector((v.x, v.z, -v.y))


def process_char(raw_name, out_name, target_tris):
    raw_path = os.path.join(SCRATCH, raw_name)
    out_path = os.path.join(OUT_DIR, out_name)
    if not os.path.exists(raw_path):
        raise FileNotFoundError(f"Missing {raw_path}")

    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=raw_path)

    arm = None
    meshes = []
    for obj in bpy.data.objects:
        if obj.type == "ARMATURE":
            arm = obj
        elif obj.type == "MESH":
            meshes.append(obj)

    if arm is None or not meshes:
        raise RuntimeError(f"Missing armature or mesh in {raw_name}: arm={arm}, meshes={meshes}")

    # Pick primary character mesh (largest polygon count)
    mesh_obj = max(meshes, key=lambda o: len(o.data.polygons))
    orig_tris = sum(max(0, len(p.vertices) - 2) for p in mesh_obj.data.polygons)
    print(f"\n=== Processing {raw_name} -> {out_name} ===")
    print(f"Mesh: {mesh_obj.name}, orig_tris={orig_tris}, vgroups={len(mesh_obj.vertex_groups)}, uvs={len(mesh_obj.data.uv_layers)}")
    print(f"Armature: {arm.name}, bones={len(arm.data.bones)}, actions={[a.name for a in bpy.data.actions]}")

    # Put armature into REST pose before applying decimation
    arm.data.pose_position = "REST"
    bpy.context.view_layer.update()

    # Print rest bone positions & facing vector (in glTF/Godot Y-up space)
    def bone_head_gltf(bname):
        b = arm.data.bones.get(bname)
        if b is None:
            return None
        return blender_to_gltf(arm.matrix_world @ b.head_local)

    def bone_axes_gltf(bname):
        b = arm.data.bones.get(bname)
        if b is None:
            return None
        # Bone local Y is along bone direction in Blender
        m = (arm.matrix_world.to_3x3() @ b.matrix_local.to_3x3())
        return {
            "X": tuple(round(c, 3) for c in blender_to_gltf(m.col[0].normalized())),
            "Y": tuple(round(c, 3) for c in blender_to_gltf(m.col[1].normalized())),
            "Z": tuple(round(c, 3) for c in blender_to_gltf(m.col[2].normalized())),
        }

    head_p = bone_head_gltf("Head")
    hfront_p = bone_head_gltf("headfront")
    if head_p and hfront_p:
        fv = (hfront_p - head_p).normalized()
        print(f"FACING head->headfront (glTF Y-up): ({fv.x:.3f}, {fv.y:.3f}, {fv.z:.3f})")

    for bn in ("Hips", "Spine02", "Head", "LeftArm", "LeftForeArm", "LeftHand", "RightArm", "RightForeArm", "RightHand", "LeftUpLeg", "LeftLeg", "RightUpLeg", "RightLeg"):
        bp = bone_head_gltf(bn)
        ax = bone_axes_gltf(bn)
        if bp is not None:
            print(f"  BONE {bn:12s} pos=({bp.x:+.3f},{bp.y:+.3f},{bp.z:+.3f}) axes={ax}")

    # Apply COLLAPSE Decimate ABOVE Armature modifier so vertex weights remain bound
    bpy.ops.object.select_all(action="DESELECT")
    mesh_obj.select_set(True)
    bpy.context.view_layer.objects.active = mesh_obj

    ratio = min(1.0, float(target_tris) / max(float(orig_tris), 1.0))
    mod = mesh_obj.modifiers.new(name="MobileDecimate", type="DECIMATE")
    mod.decimate_type = "COLLAPSE"
    mod.ratio = ratio
    mod.use_collapse_triangulate = True

    # Ensure Decimate executes BEFORE Armature modifier (index 0)
    if len(mesh_obj.modifiers) > 1:
        bpy.ops.object.modifier_move_to_index(modifier=mod.name, index=0)

    bpy.ops.object.modifier_apply(modifier=mod.name)

    final_tris = sum(max(0, len(p.vertices) - 2) for p in mesh_obj.data.polygons)
    print(f"Decimated: {orig_tris} -> {final_tris} tris, vgroups={len(mesh_obj.vertex_groups)}, uvs={len(mesh_obj.data.uv_layers)}")
    if len(mesh_obj.vertex_groups) < 20:
        raise RuntimeError(f"Vertex groups lost after decimation! count={len(mesh_obj.vertex_groups)}")
    if len(mesh_obj.data.uv_layers) == 0:
        raise RuntimeError("UV layers lost after decimation!")

    # Smooth shading across character mesh
    mesh_obj.data.polygons.foreach_set("use_smooth", [True] * len(mesh_obj.data.polygons))
    mesh_obj.data.update()

    # Resize embedded PBR textures (Base Color 1024px, Normal/ORM 512px) and pack as JPEG
    img_targets = {}
    for mat in mesh_obj.data.materials:
        img_targets.update(classify_images(mat))

    for img in bpy.data.images:
        if img.size[0] == 0 or img.size[1] == 0:
            continue
        tgt = img_targets.get(img.name, 512)
        w, h = img.size[0], img.size[1]
        if max(w, h) > tgt:
            sc = float(tgt) / float(max(w, h))
            nw = max(64, int(round(w * sc)))
            nh = max(64, int(round(h * sc)))
            img.scale(nw, nh)
            print(f"  Resized image '{img.name}': {w}x{h} -> {nw}x{nh}")
        else:
            print(f"  Kept image '{img.name}': {w}x{h}")
        img.file_format = "JPEG"
        try:
            img.pack()
        except Exception as e:
            print(f"  Pack note for {img.name}: {e}")

    # Restore POSE position for glTF export with animations
    arm.data.pose_position = "POSE"
    bpy.context.view_layer.update()

    bpy.ops.export_scene.gltf(
        filepath=out_path,
        export_format="GLB",
        export_image_format="JPEG",
        export_jpeg_quality=84,
        export_animations=True,
        export_skins=True,
        export_normals=True,
        export_texcoords=True,
        export_materials="EXPORT",
    )
    sz_kb = os.path.getsize(out_path) // 1024
    print(f"EXPORTED {out_name}: {final_tris} tris, {sz_kb} KB ({sz_kb / 1024.0:.2f} MB)")


if __name__ == "__main__":
    for raw_n, out_n, t_tris in TARGETS:
        process_char(raw_n, out_n, t_tris)
