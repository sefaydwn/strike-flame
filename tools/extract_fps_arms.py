"""Extract clean, closed, skinned first-person arms from the original CS2 character GLBs.

The terrorist viewmodel is built from the real Phoenix body, exposed forearms and gloves.
Torso polygons are removed by arm-bone weights, sleeve/forearm parts are joined, and all
open boundary loops are capped before export. Original PBR materials and the five-finger
skeleton are preserved for WeaponRig's analytic IK.

Run:
  blender --background --python tools/extract_fps_arms.py
  blender --background --python tools/extract_fps_arms.py -- --team t
"""
import argparse
import os
import sys

import bpy
import bmesh

REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), os.pardir))
CHARS = os.path.join(REPO, "assets", "characters")


def get_arm_bone_names(arm_obj):
    bones = arm_obj.data.bones
    arm_set = set()
    for root_name in ("LeftArm", "RightArm"):
        bone = bones.get(root_name)
        if bone is None:
            continue
        arm_set.add(bone.name)
        for child in bone.children_recursive:
            arm_set.add(child.name)

    # Include the shoulder roots as well as their non-torso descendants. Omitting
    # these two roots used to cut the upper sleeves at the shoulder transition.
    for shoulder_name in ("LeftShoulder", "RightShoulder"):
        shoulder = bones.get(shoulder_name)
        if shoulder is None:
            continue
        arm_set.add(shoulder.name)
        for child in shoulder.children_recursive:
            if not child.name.startswith("Spine") and child.name not in ("neck", "Head"):
                arm_set.add(child.name)
    return arm_set


def get_forearm_bone_names(arm_obj):
    """Return each forearm plus its wrist, hand and finger descendants."""
    bones = arm_obj.data.bones
    forearm_set = set()
    for root_name in ("LeftForeArm", "RightForeArm"):
        bone = bones.get(root_name)
        if bone is None:
            continue
        forearm_set.add(bone.name)
        for child in bone.children_recursive:
            forearm_set.add(child.name)
    return forearm_set


def trim_torso_to_sleeves(obj, arm_bone_names, forearm_bone_names, min_forearm_weight=0.38):
    """Keep forearm-dominant sleeve vertices; cut away biceps/shoulder bulk and torso."""
    arm_group_indices = {group.index for group in obj.vertex_groups if group.name in arm_bone_names}
    forearm_group_indices = {group.index for group in obj.vertex_groups if group.name in forearm_bone_names}
    if not forearm_group_indices:
        raise RuntimeError("No forearm vertex groups found on " + obj.name)
    proximal_group_indices = arm_group_indices - forearm_group_indices
    torso_group_indices = {
        group.index for group in obj.vertex_groups
        if group.name in ("Hips", "Spine", "Spine01", "Spine02", "Spine03", "neck", "Head", "LeftUpLeg", "RightUpLeg")
    }
    mesh = obj.data
    keep_vertex = [False] * len(mesh.vertices)
    for vertex in mesh.vertices:
        forearm_weight = 0.0
        proximal_weight = 0.0
        torso_weight = 0.0
        for assignment in vertex.groups:
            if assignment.group in forearm_group_indices:
                forearm_weight += assignment.weight
            elif assignment.group in proximal_group_indices:
                proximal_weight += assignment.weight
            elif assignment.group in torso_group_indices:
                torso_weight += assignment.weight
        # Preserve the elbow transition, but only where lower-arm influence is
        # at least as strong as upper-arm/shoulder influence. This keeps the
        # sleeve cuff continuous without carrying broad shoulder geometry into
        # the first-person camera.
        if (
            forearm_weight >= min_forearm_weight
            and forearm_weight >= torso_weight * 1.15
            and forearm_weight >= proximal_weight * 0.90
        ):
            keep_vertex[vertex.index] = True

    bm = bmesh.new()
    bm.from_mesh(mesh)
    bm.verts.ensure_lookup_table()
    vertices_to_delete = [vertex for vertex in bm.verts if not keep_vertex[vertex.index]]
    kept_count = sum(1 for keep in keep_vertex if keep)
    total_count = len(keep_vertex)
    bmesh.ops.delete(bm, geom=vertices_to_delete, context="VERTS")
    loose_geometry = [vertex for vertex in bm.verts if not vertex.link_faces]
    if loose_geometry:
        bmesh.ops.delete(bm, geom=loose_geometry, context="VERTS")
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    if len(mesh.polygons) == 0:
        raise RuntimeError("Forearm-only extraction removed every polygon from " + obj.name)
    print("  trimmed %s: verts %d -> %d (forearm_mask=%d), polys=%d" % (
        obj.name, total_count, len(mesh.vertices), kept_count, len(mesh.polygons)
    ))


def solidify_mesh_and_validate(obj, thickness=0.003):
    """Give skinned arm surfaces a thin inner shell and seal their open edges."""
    modifier = obj.modifiers.new(name="FPSArmShell", type="SOLIDIFY")
    modifier.thickness = thickness
    modifier.offset = -1.0
    modifier.use_rim = True
    modifier.use_rim_only = False
    modifier.use_even_offset = True
    modifier.material_offset = 0
    modifier.material_offset_rim = 0

    # Solidify must run in rest space and before the Armature modifier so the
    # generated inner vertices retain interpolated skin weights.
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.modifier_move_to_index(modifier=modifier.name, index=0)
    result = bpy.ops.object.modifier_apply(modifier=modifier.name)
    if "FINISHED" not in result:
        raise RuntimeError("Could not apply solidify shell to " + obj.name)

    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    open_edges = sum(1 for edge in bm.edges if edge.is_boundary)
    nonmanifold_edges = sum(1 for edge in bm.edges if not edge.is_manifold)
    if open_edges or nonmanifold_edges:
        bm.free()
        raise RuntimeError(
            "%s is not closed after solidify (open=%d, nonmanifold=%d)" %
            (obj.name, open_edges, nonmanifold_edges)
        )
    bm.to_mesh(obj.data)
    bm.free()
    obj.data.update()
    print("  sealed mesh: %s (%.1f mm shell, closed topology)" % (obj.name, thickness * 1000.0))

def join_mesh_objects(objects, object_name):
    mesh_objects = [obj for obj in objects if obj is not None and obj.type == "MESH"]
    if len(mesh_objects) < 2:
        raise RuntimeError("Expected at least two Phoenix arm mesh parts to join")
    bpy.ops.object.select_all(action="DESELECT")
    for obj in mesh_objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = mesh_objects[0]
    bpy.ops.object.join()
    joined = bpy.context.view_layer.objects.active
    joined.name = object_name
    joined.data.name = object_name + "Mesh"
    return joined


def resize_packed_textures(max_size=512):
    """Resize embedded BaseColor/Normal/ORM textures to keep the viewmodel mobile-lean."""
    for image in list(bpy.data.images):
        if image.users == 0:
            continue
        width, height = image.size[0], image.size[1]
        if width <= 0 or height <= 0:
            continue
        if max(width, height) > max_size:
            scale = max_size / float(max(width, height))
            new_width = max(64, int(round(width * scale)))
            new_height = max(64, int(round(height * scale)))
            image.scale(new_width, new_height)
            try:
                image.pack()
            except Exception:
                pass
            print("  resized texture %s: %dx%d -> %dx%d" % (
                image.name, width, height, new_width, new_height
            ))


def extract_arms(src_glb, dst_glb, delete_substrings, trim_substrings, keep_substrings,
                 merge_arm_parts=False, sleeve_name="", glove_name=""):
    print("\n=== Extracting %s from %s ===" % (os.path.basename(dst_glb), os.path.basename(src_glb)))
    if not os.path.isfile(src_glb):
        raise FileNotFoundError(src_glb)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=src_glb)

    arm_obj = next((obj for obj in bpy.context.scene.objects if obj.type == "ARMATURE"), None)
    if arm_obj is None:
        raise RuntimeError("No armature found in " + src_glb)

    arm_bones = get_arm_bone_names(arm_obj)
    forearm_bones = get_forearm_bone_names(arm_obj)
    print("  arm bones (%d): %s..." % (len(arm_bones), sorted(arm_bones)[:14]))
    print("  distal forearm/hand bones (%d): %s..." % (len(forearm_bones), sorted(forearm_bones)[:14]))

    to_delete = []
    trimmed_parts = []
    bare_arm_parts = []
    glove_parts = []
    for obj in list(bpy.context.scene.objects):
        if obj.type != "MESH":
            continue
        low_name = obj.name.lower()
        material_names = " ".join(
            slot.material.name.lower() for slot in obj.material_slots if slot.material
        )
        identity = low_name + " " + material_names
        if any(key in identity for key in keep_substrings):
            print("  keep arm mesh: %s (materials=%s, verts=%d)" % (
                obj.name, material_names.strip(), len(obj.data.vertices)
            ))
            if "bare_arm_133" in identity:
                bare_arm_parts.append(obj)
            elif "glove" in identity:
                glove_parts.append(obj)
        elif any(key in identity for key in trim_substrings):
            trim_torso_to_sleeves(obj, arm_bones, forearm_bones, min_forearm_weight=0.38)
            trimmed_parts.append(obj)
        elif any(key in identity for key in delete_substrings):
            to_delete.append(obj)
        else:
            print("  remove non-arm mesh: %s (materials=%s)" % (obj.name, material_names.strip()))
            to_delete.append(obj)

    for obj in to_delete:
        bpy.data.objects.remove(obj, do_unlink=True)

    if merge_arm_parts:
        # The Phoenix bare-arm component can carry upper-arm/shoulder vertices too.
        # Apply the same forearm-only mask before joining it to the sleeve mesh.
        for bare_arm in bare_arm_parts:
            trim_torso_to_sleeves(bare_arm, arm_bones, forearm_bones, min_forearm_weight=0.38)

        if not trimmed_parts or not bare_arm_parts or not glove_parts:
            raise RuntimeError(
                "Phoenix extraction requires trimmed sleeves, exposed forearms and gloves "
                "(found %d, %d, %d)" % (len(trimmed_parts), len(bare_arm_parts), len(glove_parts))
            )
        sleeves = join_mesh_objects(trimmed_parts + bare_arm_parts, sleeve_name)
        solidify_mesh_and_validate(sleeves)
        for glove in glove_parts:
            glove.name = glove_name
            glove.data.name = glove_name + "Mesh"
            solidify_mesh_and_validate(glove)
    else:
        for arm_mesh in trimmed_parts + glove_parts:
            solidify_mesh_and_validate(arm_mesh)

    # Remove unused source character materials/textures only after the arm meshes are isolated.
    for material in list(bpy.data.materials):
        if material.users == 0:
            bpy.data.materials.remove(material)
    for image in list(bpy.data.images):
        if image.users == 0:
            bpy.data.images.remove(image)

    resize_packed_textures(max_size=512)
    os.makedirs(os.path.dirname(dst_glb), exist_ok=True)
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
    size_kb = os.path.getsize(dst_glb) / 1024.0
    print("  exported %s: %.1f KB" % (dst_glb, size_kb))


def parse_script_args():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Extract team-specific first-person arms.")
    parser.add_argument("--team", choices=("all", "ct", "t"), default="all")
    return parser.parse_args(args)


def main():
    args = parse_script_args()
    if args.team in ("all", "ct"):
        extract_arms(
            src_glb=os.path.join(CHARS, "alpha_swat.glb"),
            dst_glb=os.path.join(CHARS, "fps_arms_ct.glb"),
            delete_substrings=["bodylegs", "head_gasmask", "lenses", "defusekit", "defuser"],
            trim_substrings=["ctm_sas_body"],
            keep_substrings=["glove_hardknuckle"],
        )
    if args.team in ("all", "t"):
        extract_arms(
            src_glb=os.path.join(CHARS, "bravo_soldier.glb"),
            dst_glb=os.path.join(CHARS, "fps_arms_t.glb"),
            delete_substrings=["balaclava", "legs_variantb"],
            trim_substrings=["tm_phoenix_v2_body"],
            keep_substrings=["glove_fullfinger", "bare_arm_133"],
            merge_arm_parts=True,
            sleeve_name="PhoenixTacticalSleeves",
            glove_name="PhoenixTacticalGloves",
        )


if __name__ == "__main__":
    main()
