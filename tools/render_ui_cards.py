#!/usr/bin/env python3
"""Render transparent RGBA 3D studio cards using Blender 4.0.2 Cycles CPU:
- All 13 weapons from assets/weapons/*.glb (hiding hands/gloves/sleeves) -> assets/ui/cards/w_<id>.png (256x128)
- 2 original 3D containers -> assets/ui/cards/case_dark.png & crate_light.png (256x160)
"""
import math
import os
import sys
import bpy
from mathutils import Vector

REPO = "/home/antigravity/sefaydwn/strike-flame"
WPNS_DIR = os.path.join(REPO, "assets", "weapons")
OUT_DIR = os.path.join(REPO, "assets", "ui", "cards")
os.makedirs(OUT_DIR, exist_ok=True)

WEAPON_IDS = [
    "ak47", "m4a1_s", "m4a4", "famas", "awp", "ssg08",
    "mp9", "p90", "nova", "desert_eagle", "usp_s", "glock_18", "knife",
]

HAND_TOKENS = ("hand", "finger", "wrist", "forearm", "thumb", "glove", "sleeve", "knuckle", "cuff")


def is_hand_mesh(name: str) -> bool:
    nm = name.lower()
    if "handguard" in nm or "handle" in nm:
        return False
    return any(tok in nm for tok in HAND_TOKENS)


TEX_DIR = os.path.join(REPO, "assets", "textures", "weapons")
SKIP_MAT_TOKENS = ("reddot", "tritium", "lens", "bore", "amber", "glass", "emit")


def _load_image_cached(path: str, colorspace: str):
    img = bpy.data.images.load(path, check_existing=True)
    try:
        img.colorspace_settings.name = colorspace
    except Exception:
        pass
    return img


def _apply_pbr_weapon_textures(objs) -> None:
    mats_seen = set()
    for o in objs:
        if o.type != "MESH" or o.data is None:
            continue
        for slot in o.material_slots:
            mat = slot.material
            if mat is None or mat.name in mats_seen:
                continue
            mats_seen.add(mat.name)
            mn = mat.name.lower()
            if any(tok in mn for tok in SKIP_MAT_TOKENS):
                continue
            prefix = None
            scale = 3.0
            tint = None
            if "walnut" in mn:
                prefix, scale = "walnut_wood", 2.6
                if "dark" in mn:
                    tint = (0.68, 0.56, 0.48, 1.0)
            elif "olive" in mn:
                prefix, scale = "olive_chassis", 2.8
            elif "chrome" in mn or "blade" in mn:
                prefix, scale = "chrome_steel", 3.4
            elif "darksteel" in mn:
                prefix, scale = "dark_steel", 3.0
            elif "steel" in mn:
                prefix, scale = "gunmetal", 3.0
            elif "grip" in mn or "polymer" in mn:
                prefix, scale = "polymer", 4.0
                if "grip" in mn:
                    tint = (0.76, 0.78, 0.82, 1.0)
            if not prefix:
                continue
            alb_p = os.path.join(TEX_DIR, f"{prefix}_albedo.jpg")
            rgh_p = os.path.join(TEX_DIR, f"{prefix}_roughness.jpg")
            nrm_p = os.path.join(TEX_DIR, f"{prefix}_normal.jpg")
            if not (os.path.exists(alb_p) and os.path.exists(rgh_p) and os.path.exists(nrm_p)):
                continue
            mat.use_nodes = True
            nt = mat.node_tree
            bsdf = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
            if bsdf is None:
                continue
            tc = nt.nodes.new("ShaderNodeTexCoord")
            mp = nt.nodes.new("ShaderNodeMapping")
            mp.inputs["Scale"].default_value = (scale, scale, scale)
            nt.links.new(tc.outputs["UV"], mp.inputs["Vector"])

            tex_a = nt.nodes.new("ShaderNodeTexImage")
            tex_a.image = _load_image_cached(alb_p, "sRGB")
            nt.links.new(mp.outputs["Vector"], tex_a.inputs["Vector"])
            if tint is not None:
                mix = nt.nodes.new("ShaderNodeMix")
                mix.data_type = "RGBA"
                mix.blend_type = "MULTIPLY"
                mix.inputs["Factor"].default_value = 1.0
                mix.inputs["B"].default_value = tint
                nt.links.new(tex_a.outputs["Color"], mix.inputs["A"])
                nt.links.new(mix.outputs["Result"], bsdf.inputs["Base Color"])
            else:
                nt.links.new(tex_a.outputs["Color"], bsdf.inputs["Base Color"])

            tex_r = nt.nodes.new("ShaderNodeTexImage")
            tex_r.image = _load_image_cached(rgh_p, "Non-Color")
            nt.links.new(mp.outputs["Vector"], tex_r.inputs["Vector"])
            nt.links.new(tex_r.outputs["Color"], bsdf.inputs["Roughness"])

            tex_n = nt.nodes.new("ShaderNodeTexImage")
            tex_n.image = _load_image_cached(nrm_p, "Non-Color")
            nt.links.new(mp.outputs["Vector"], tex_n.inputs["Vector"])
            nm_node = nt.nodes.new("ShaderNodeNormalMap")
            nm_node.inputs["Strength"].default_value = 0.65
            nt.links.new(tex_n.outputs["Color"], nm_node.inputs["Color"])
            nt.links.new(nm_node.outputs["Normal"], bsdf.inputs["Normal"])


def reset_scene(res_x: int, res_y: int, samples: int = 20) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = samples
    sc.cycles.use_denoising = False
    sc.cycles.max_bounces = 3
    sc.cycles.diffuse_bounces = 2
    sc.cycles.glossy_bounces = 2
    sc.render.resolution_x = res_x
    sc.render.resolution_y = res_y
    sc.render.resolution_percentage = 100
    sc.render.film_transparent = True
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    sc.view_settings.view_transform = "Filmic"
    sc.view_settings.look = "Medium High Contrast"
    sc.view_settings.exposure = 0.25

    world = bpy.data.worlds.new("StudioWorld")
    sc.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs[0].default_value = (0.18, 0.21, 0.30, 1.0)
        bg.inputs[1].default_value = 0.85


def add_area_light(name: str, loc, rot_deg, energy: float, size: float, color=(1, 1, 1)) -> None:
    ld = bpy.data.lights.new(name, type="AREA")
    ld.energy = energy
    ld.size = size
    ld.color = color
    lo = bpy.data.objects.new(name, ld)
    bpy.context.collection.objects.link(lo)
    lo.location = loc
    lo.rotation_euler = tuple(math.radians(a) for a in rot_deg)


def aim_camera_at(cam_obj, target: Vector) -> None:
    direction = target - cam_obj.location
    cam_obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()


def world_bbox(objs):
    min_v = Vector((1e9, 1e9, 1e9))
    max_v = Vector((-1e9, -1e9, -1e9))
    found = False
    for o in objs:
        if o.type != "MESH" or not o.visible_get():
            continue
        for corner in o.bound_box:
            wc = o.matrix_world @ Vector(corner)
            min_v.x = min(min_v.x, wc.x)
            min_v.y = min(min_v.y, wc.y)
            min_v.z = min(min_v.z, wc.z)
            max_v.x = max(max_v.x, wc.x)
            max_v.y = max(max_v.y, wc.y)
            max_v.z = max(max_v.z, wc.z)
            found = True
    return (min_v, max_v) if found else (Vector((0, 0, 0)), Vector((1, 1, 1)))


def render_weapon(wid: str) -> None:
    glb = os.path.join(WPNS_DIR, f"{wid}.glb")
    if not os.path.exists(glb):
        print("MISSING:", glb)
        return
    reset_scene(256, 128, samples=28)
    bpy.ops.import_scene.gltf(filepath=glb)

    kept = []
    for o in list(bpy.context.scene.objects):
        if o.type == "MESH":
            if is_hand_mesh(o.name):
                o.hide_render = True
                o.hide_viewport = True
            else:
                kept.append(o)

    if not kept:
        print("NO MESH KEPT:", wid)
        return

    _apply_pbr_weapon_textures(kept)
    bpy.context.view_layer.update()
    mn, mx = world_bbox(kept)
    center = (mn + mx) * 0.5
    size = mx - mn
    span_len = max(size.x, size.y, size.z, 0.25)

    # Determine which horizontal axis is longest so weapon sits nicely left-to-right
    # Imported Blender weapons from Godot pipeline usually run along Y axis
    use_side_x = size.y >= size.x
    cam_data = bpy.data.cameras.new("Cam")
    cam_data.type = "ORTHO"
    cam_obj = bpy.data.objects.new("Cam", cam_data)
    bpy.context.collection.objects.link(cam_obj)
    bpy.context.scene.camera = cam_obj

    if use_side_x:
        # Weapon lies along Y; look from +X slightly elevated and angled for rich 3D depth
        dist = max(size.y, size.z, 0.3) * 2.2
        cam_obj.location = center + Vector((dist, -dist * 0.14, dist * 0.12))
        proj_w = max(size.y, 0.25)
        proj_h = max(size.z, 0.12)
    else:
        dist = max(size.x, size.z, 0.3) * 2.2
        cam_obj.location = center + Vector((dist * 0.14, -dist, dist * 0.12))
        proj_w = max(size.x, 0.25)
        proj_h = max(size.z, 0.12)

    aim_camera_at(cam_obj, center)
    # Ortho scale covers the horizontal axis with generous 1.24 padding; aspect is 2:1
    cam_data.ortho_scale = max(proj_w * 1.20, proj_h * 2.0 * 1.28)

    # Crisp 3-point metallic studio lights
    add_area_light("Key", center + Vector((1.6, -1.0, 1.4)), (52, 0, 58), 78.0 * (span_len + 0.5), 1.4, (1.0, 0.96, 0.92))
    add_area_light("Rim", center + Vector((-1.4, 1.2, 1.1)), (55, 0, -135), 75.0 * (span_len + 0.5), 1.2, (0.62, 0.80, 1.0))
    add_area_light("Fill", center + Vector((1.3, 1.4, -0.5)), (110, 0, 130), 42.0 * (span_len + 0.5), 1.6, (0.85, 0.88, 1.0))

    bpy.context.scene.render.filepath = os.path.join(OUT_DIR, f"w_{wid}.png")
    bpy.ops.render.render(write_still=True)
    print(f"RENDERED w_{wid}.png size=({size.x:.2f},{size.y:.2f},{size.z:.2f})")


def make_pbr_mat(name: str, color, metallic: float, roughness: float, emit=None, emit_strength: float = 0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    if emit and emit_strength > 0.0:
        bsdf.inputs["Emission Color"].default_value = (*emit, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emit_strength
    return m


def add_beveled_box(name: str, loc, scale, mat, bevel: float = 0.03):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc)
    o = bpy.context.active_object
    o.name = name
    o.scale = scale
    bpy.ops.object.transform_apply(scale=True)
    bm = o.modifiers.new("Bevel", "BEVEL")
    bm.width = bevel
    bm.segments = 2
    o.data.materials.append(mat)
    return o


def render_container(kind: str) -> None:
    reset_scene(256, 160, samples=22)
    is_dark = kind == "case_dark"

    if is_dark:
        # Original dark gunmetal tactical hard case w/ warm amber latch highlights
        body_mat = make_pbr_mat("Body", (0.10, 0.12, 0.17), 0.58, 0.42)
        trim_mat = make_pbr_mat("Trim", (0.045, 0.055, 0.09), 0.72, 0.36)
        acc_mat = make_pbr_mat("Acc", (0.95, 0.62, 0.18), 0.65, 0.28, emit=(1.0, 0.60, 0.15), emit_strength=0.45)
        add_beveled_box("Base", (0, 0, 0.0), (1.42, 0.92, 0.56), body_mat, 0.045)
        add_beveled_box("Lid", (0, 0, 0.30), (1.46, 0.95, 0.12), trim_mat, 0.03)
        for rx in (-0.48, -0.16, 0.16, 0.48):
            add_beveled_box(f"Rib_{rx}", (rx, 0, 0.365), (0.09, 0.88, 0.045), body_mat, 0.012)
        for lx in (-0.42, 0.42):
            add_beveled_box(f"Latch_{lx}", (lx, -0.47, 0.20), (0.14, 0.08, 0.20), acc_mat, 0.015)
        # Front emblem plate + corner bumpers
        add_beveled_box("Plate", (0, -0.47, -0.02), (0.48, 0.05, 0.18), trim_mat, 0.012)
        add_beveled_box("GlowBar", (0, -0.49, -0.02), (0.34, 0.02, 0.045), acc_mat, 0.005)
        for cx in (-0.70, 0.70):
            for cy in (-0.45, 0.45):
                add_beveled_box(f"Bump_{cx}_{cy}", (cx, cy, 0.0), (0.10, 0.10, 0.60), trim_mat, 0.02)
        add_beveled_box("Handle", (0, -0.49, 0.26), (0.36, 0.07, 0.05), trim_mat, 0.012)
        rim_col = (1.0, 0.76, 0.42)
    else:
        # Original light brushed sandstone/titanium tactical supply crate w/ steel-blue bands
        body_mat = make_pbr_mat("Body", (0.76, 0.79, 0.84), 0.26, 0.48)
        trim_mat = make_pbr_mat("Trim", (0.28, 0.38, 0.56), 0.55, 0.38)
        acc_mat = make_pbr_mat("Acc", (0.45, 0.74, 0.96), 0.45, 0.26, emit=(0.35, 0.68, 1.0), emit_strength=0.45)
        add_beveled_box("Base", (0, 0, 0.0), (1.08, 0.98, 0.76), body_mat, 0.04)
        add_beveled_box("Lid", (0, 0, 0.39), (1.12, 1.02, 0.12), trim_mat, 0.025)
        for bx in (-0.36, 0.36):
            add_beveled_box(f"Band_{bx}", (bx, 0, 0.0), (0.09, 1.01, 0.78), trim_mat, 0.015)
        add_beveled_box("Stripe", (0, -0.50, 0.06), (0.96, 0.03, 0.09), acc_mat, 0.008)
        add_beveled_box("Latch", (0, -0.51, 0.24), (0.22, 0.06, 0.16), trim_mat, 0.012)
        add_beveled_box("HandleL", (-0.55, 0, 0.08), (0.05, 0.32, 0.08), trim_mat, 0.012)
        add_beveled_box("HandleR", (0.55, 0, 0.08), (0.05, 0.32, 0.08), trim_mat, 0.012)
        rim_col = (0.62, 0.82, 1.0)

    cam_data = bpy.data.cameras.new("Cam")
    cam_data.lens = 48
    cam_obj = bpy.data.objects.new("Cam", cam_data)
    bpy.context.collection.objects.link(cam_obj)
    bpy.context.scene.camera = cam_obj
    cam_obj.location = Vector((2.15, -3.15, 1.55))
    aim_camera_at(cam_obj, Vector((0, 0, 0.0)))

    add_area_light("Key", (2.6, -2.5, 2.8), (48, 0, 42), 185.0, 2.8, (1.0, 0.96, 0.92))
    add_area_light("Rim", (-2.4, 2.1, 1.9), (52, 0, -135), 140.0, 2.6, rim_col)
    add_area_light("Fill", (-2.2, -2.0, 0.9), (72, 0, -45), 72.0, 3.2, (0.84, 0.90, 1.0))

    bpy.context.scene.render.filepath = os.path.join(OUT_DIR, f"{kind}.png")
    bpy.ops.render.render(write_still=True)
    print(f"RENDERED {kind}.png")


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    weapons_only = "--weapons-only" in argv
    for w in WEAPON_IDS:
        render_weapon(w)
    if not weapons_only:
        render_container("case_dark")
        render_container("crate_light")
    print("ALL CARDS DONE ->", OUT_DIR)
