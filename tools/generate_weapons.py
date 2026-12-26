"""Blender 4.0 headless script to build sleek, beveled, multi-material tactical
weapon GLBs + connected tactical gloved first-person arms.

Run:
  blender --background --python tools/generate_weapons.py
"""
import math
import os
import bpy
import bmesh
from mathutils import Vector

REPO = "/home/antigravity/sefaydwn/strike-flame"
SCRATCH = "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/73e73724-3044-47e3-8515-197eda248648/scratch"
W_OUT = os.path.join(REPO, "assets", "weapons")
P_OUT = os.path.join(REPO, "assets", "props")
os.makedirs(W_OUT, exist_ok=True)
os.makedirs(P_OUT, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name, rgba, metallic=0.0, roughness=0.5, emission=None, emission_strength=0.0):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = rgba
        bsdf.inputs["Metallic"].default_value = metallic
        bsdf.inputs["Roughness"].default_value = roughness
        if emission is not None and "Emission Color" in bsdf.inputs:
            bsdf.inputs["Emission Color"].default_value = emission
            bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def bevel_obj(obj, width=0.004, segments=2):
    mod = obj.modifiers.new(name="Bevel", type="BEVEL")
    mod.width = width
    mod.segments = segments
    mod.limit_method = "ANGLE"
    mod.angle_limit = math.radians(32.0)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=mod.name)


def add_box(name, loc, size, mat, rot=(0.0, 0.0, 0.0), bevel=0.003, segs=2, parent=None):
    # Author ALL guns pointing along +Y in Blender, +Z up, +X right -> becomes -Z forward, +Y up in Godot
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bevel > 0.0:
        bevel_obj(obj, width=bevel, segments=segs)
    obj.data.materials.append(mat)
    if parent:
        obj.parent = parent
    return obj


def add_cyl(name, loc, radius, length, mat, rot=(math.radians(90), 0.0, 0.0), verts=16, parent=None, r2=None):
    if r2 is None:
        bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=radius, depth=length, location=loc, rotation=rot)
    else:
        bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=radius, radius2=r2, depth=length, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    bpy.ops.object.shade_smooth()
    obj.data.materials.append(mat)
    if parent:
        obj.parent = parent
    return obj


def add_limb_segment(name, p_start, p_end, r_start, r_end, mat, verts=12):
    v0 = Vector(p_start)
    v1 = Vector(p_end)
    diff = v1 - v0
    length = diff.length
    if length < 1e-4:
        return None
    mid = (v0 + v1) * 0.5
    rot_q = diff.to_track_quat("Z", "Y")
    bpy.ops.mesh.primitive_cone_add(
        vertices=verts, radius1=r_start, radius2=r_end, depth=length, location=mid
    )
    obj = bpy.context.active_object
    obj.name = name
    obj.rotation_mode = "QUATERNION"
    obj.rotation_quaternion = rot_q
    bpy.ops.object.transform_apply(rotation=True)
    bpy.ops.object.shade_smooth()
    obj.data.materials.append(mat)
    return obj


def add_curved_mag(name, origin, mat, width=0.028, depth=0.064, segments=6, curve_y=0.012, step_z=-0.032, rot_x=0.0, parent=None):
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    rings = []
    hw = width * 0.5
    hd = depth * 0.5
    for i in range(segments + 1):
        t = i / segments
        dy = (t * t) * curve_y * segments
        dz = t * step_z * segments
        ang = t * 0.38 + rot_x
        ca, sa = math.cos(ang), math.sin(ang)
        pts = [(-hw, -hd), (hw, -hd), (hw, hd), (-hw, hd)]
        ring = []
        for px, py in pts:
            ry = py * ca
            rz = py * sa
            ring.append(bm.verts.new((px, origin[1] + dy + ry, origin[2] + dz + rz)))
        rings.append(ring)
    for i in range(segments):
        r0, r1 = rings[i], rings[i + 1]
        for j in range(4):
            jn = (j + 1) % 4
            bm.faces.new([r0[j], r0[jn], r1[jn], r1[j]])
    bm.faces.new(rings[0][::-1])
    bm.faces.new(rings[-1])
    bmesh.ops.bevel(bm, geom=list(bm.edges), offset=0.0025, segments=1, affect="EDGES")
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.location = (origin[0], 0.0, 0.0)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    if parent:
        obj.parent = parent
    return obj


def add_extruded_poly(name, profile_yz, thickness, mat, x_offset=0.0, bevel=0.002, parent=None):
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    hx = thickness * 0.5
    v_l = [bm.verts.new((x_offset - hx, y, z)) for (y, z) in profile_yz]
    v_r = [bm.verts.new((x_offset + hx, y, z)) for (y, z) in profile_yz]
    n = len(profile_yz)
    bm.faces.new(v_l[::-1])
    bm.faces.new(v_r)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new([v_l[i], v_l[j], v_r[j], v_r[i]])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if bevel > 0.0:
        sharp = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0.0) > math.radians(28)]
        if sharp:
            bmesh.ops.bevel(bm, geom=sharp, offset=bevel, segments=2, affect="EDGES", clamp_overlap=True)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    if parent:
        obj.parent = parent
    return obj


def add_picatinny_rail(prefix, y_start, y_end, z_top, width, mat, step=0.022, parent=None):
    add_box(f"{prefix}_RailBase", (0, (y_start + y_end) * 0.5, z_top), (width, y_end - y_start, 0.011), mat, bevel=0.001, segs=1, parent=parent)
    y = y_start + 0.01
    i = 0
    while y < y_end - 0.01:
        add_box(f"{prefix}_Tooth_{i}", (0, y, z_top + 0.007), (width * 0.96, 0.011, 0.006), mat, bevel=0.0008, segs=1, parent=parent)
        y += step
        i += 1


def add_empty(name, loc, parent=None):
    empty = bpy.data.objects.new(name, None)
    empty.location = loc
    bpy.context.collection.objects.link(empty)
    if parent:
        empty.parent = parent
    return empty


def export_glb(filename):
    path = os.path.join(W_OUT, filename)
    bpy.ops.export_scene.gltf(
        filepath=path,
        export_format="GLB",
        export_yup=True,
        export_apply=True,
        export_materials="EXPORT",
    )
    print(f"Exported {filename}: {os.path.getsize(path)//1024} KB")


def std_mats():
    return {
        "steel": make_mat("GunSteel", (0.16, 0.18, 0.21, 1.0), metallic=0.88, roughness=0.28),
        "dark_steel": make_mat("DarkSteel", (0.055, 0.062, 0.072, 1.0), metallic=0.82, roughness=0.34),
        "chrome": make_mat("BrushedChrome", (0.64, 0.68, 0.72, 1.0), metallic=0.96, roughness=0.18),
        "polymer": make_mat("TacticalPolymer", (0.062, 0.068, 0.078, 1.0), metallic=0.08, roughness=0.62),
        "grip_tex": make_mat("GripTexture", (0.042, 0.046, 0.054, 1.0), metallic=0.04, roughness=0.86),
        "wood": make_mat("WalnutWood", (0.36, 0.17, 0.065, 1.0), metallic=0.0, roughness=0.50),
        "wood_dark": make_mat("WalnutDark", (0.22, 0.10, 0.036, 1.0), metallic=0.0, roughness=0.56),
        "olive": make_mat("AWPOlive", (0.18, 0.23, 0.125, 1.0), metallic=0.08, roughness=0.54),
        "tan": make_mat("DesertTan", (0.48, 0.39, 0.26, 1.0), metallic=0.06, roughness=0.60),
        "brass": make_mat("Brass", (0.78, 0.58, 0.20, 1.0), metallic=0.92, roughness=0.25),
        "red_dot": make_mat("RedDot", (1.0, 0.16, 0.12, 1.0), metallic=0.0, roughness=0.1, emission=(1.0, 0.12, 0.08, 1.0), emission_strength=4.0),
        "tritium": make_mat("TritiumDot", (0.25, 1.0, 0.72, 1.0), metallic=0.0, roughness=0.1, emission=(0.25, 1.0, 0.72, 1.0), emission_strength=3.5),
        "lens": make_mat("ScopeLens", (0.10, 0.42, 0.52, 1.0), metallic=0.95, roughness=0.06, emission=(0.08, 0.36, 0.48, 1.0), emission_strength=0.65),
        "blade": make_mat("KnifeBlade", (0.58, 0.62, 0.66, 1.0), metallic=0.98, roughness=0.14),
        "glove": make_mat("GloveCarbon", (0.09, 0.10, 0.115, 1.0), metallic=0.06, roughness=0.72),
        "knuckle": make_mat("GloveKnuckle", (0.045, 0.050, 0.058, 1.0), metallic=0.35, roughness=0.45),
        "sleeve": make_mat("SleeveTactical", (0.11, 0.14, 0.18, 1.0), metallic=0.0, roughness=0.88),
        "cuff": make_mat("SleeveCuff", (0.06, 0.075, 0.095, 1.0), metallic=0.10, roughness=0.74),
    }


def add_gloved_hands(m, grip_loc=(0.0, -0.055, -0.075), foregrip_loc=(-0.015, 0.22, -0.02), right_elbow_off=(0.16, -0.38, -0.18), left_elbow_off=(-0.20, -0.34, -0.18)):
    """Builds seamlessly connected dark-tactical gloved hands, cuffs, and sleeves using exact segment tracking."""
    gx, gy, gz = grip_loc
    r_grip = Vector((gx + 0.008, gy - 0.005, gz))
    r_wrist = Vector((gx + right_elbow_off[0] * 0.28, gy + right_elbow_off[1] * 0.24, gz + right_elbow_off[2] * 0.26))
    r_elbow = Vector((gx + right_elbow_off[0], gy + right_elbow_off[1], gz + right_elbow_off[2]))

    # Right gloved hand + knuckle guard + cuff + sleeve
    add_box("RHandPalm", (gx + 0.012, gy, gz), (0.058, 0.072, 0.068), m["glove"], bevel=0.012, segs=2)
    add_box("RHandFingers", (gx - 0.012, gy + 0.028, gz + 0.004), (0.044, 0.042, 0.056), m["glove"], bevel=0.009, segs=2)
    add_box("RGloveKnuckle", (gx + 0.036, gy + 0.016, gz + 0.012), (0.014, 0.052, 0.032), m["knuckle"], bevel=0.004, segs=1)
    add_limb_segment("RWristCuff", r_grip, r_wrist, 0.035, 0.038, m["cuff"], verts=12)
    add_limb_segment("RForearmSleeve", r_wrist, r_elbow, 0.040, 0.052, m["sleeve"], verts=12)

    # Left support gloved hand + thumb + cuff + sleeve
    if foregrip_loc is not None:
        fx, fy, fz = foregrip_loc
        l_grip = Vector((fx - 0.010, fy - 0.008, fz - 0.004))
        l_wrist = Vector((fx + left_elbow_off[0] * 0.26, fy + left_elbow_off[1] * 0.24, fz + left_elbow_off[2] * 0.24))
        l_elbow = Vector((fx + left_elbow_off[0], fy + left_elbow_off[1], fz + left_elbow_off[2]))
        add_box("LHandPalm", (fx - 0.006, fy, fz), (0.062, 0.082, 0.052), m["glove"], bevel=0.012, segs=2)
        add_box("LHandThumb", (fx - 0.028, fy + 0.014, fz + 0.026), (0.026, 0.062, 0.024), m["glove"], rot=(0.24, 0.0, -0.28), bevel=0.006, segs=2)
        add_box("LGloveKnuckle", (fx - 0.028, fy - 0.005, fz - 0.012), (0.016, 0.056, 0.028), m["knuckle"], bevel=0.004, segs=1)
        add_limb_segment("LWristCuff", l_grip, l_wrist, 0.034, 0.037, m["cuff"], verts=12)
        add_limb_segment("LForearmSleeve", l_wrist, l_elbow, 0.039, 0.052, m["sleeve"], verts=12)


# ---------------- WEAPONS (pointing +Y in Blender -> -Z forward in Godot) ----------------

def build_ak47():
    clear_scene()
    m = std_mats()
    add_box("Receiver", (0.0, 0.03, 0.00), (0.044, 0.25, 0.066), m["steel"], bevel=0.004)
    add_extruded_poly("DustCover", [(-0.095, 0.030), (-0.095, 0.048), (-0.075, 0.062), (0.145, 0.062), (0.155, 0.048), (0.155, 0.030)], 0.040, m["dark_steel"], bevel=0.003)
    # Ribbed AKM stamped dust cover ridges
    for ry in [-0.045, -0.005, 0.035, 0.075, 0.115]:
        add_box(f"CoverRib_{ry:.2f}", (0.0, ry, 0.063), (0.032, 0.008, 0.005), m["steel"], bevel=0.001, segs=1)
    add_box("Slide", (0.026, 0.06, 0.034), (0.018, 0.085, 0.018), m["chrome"], bevel=0.002)
    add_box("HandleKnob", (0.039, 0.04, 0.034), (0.022, 0.015, 0.016), m["steel"], bevel=0.002)
    add_box("LowerHandguard", (0.0, 0.255, 0.002), (0.044, 0.175, 0.052), m["wood"], bevel=0.007, segs=2)
    add_box("UpperHandguard", (0.0, 0.250, 0.048), (0.036, 0.145, 0.032), m["wood_dark"], bevel=0.007, segs=2)
    for vy in [0.21, 0.245, 0.28]:
        add_box(f"HGVent_{vy:.2f}", (0.0, vy, 0.005), (0.047, 0.018, 0.016), m["wood_dark"], bevel=0.001, segs=1)
    add_box("HandguardBand", (0.0, 0.340, 0.024), (0.046, 0.018, 0.068), m["dark_steel"], bevel=0.002)
    add_cyl("GasTube", (0.0, 0.295, 0.046), 0.013, 0.16, m["dark_steel"], verts=14)
    add_extruded_poly("GasBlock", [(0.35, 0.008), (0.39, 0.008), (0.375, 0.058), (0.345, 0.058)], 0.024, m["dark_steel"], bevel=0.002)
    add_cyl("Barrel", (0.0, 0.445, 0.014), 0.0115, 0.36, m["steel"], verts=16)
    add_cyl("CleaningRod", (0.0, 0.435, -0.007), 0.004, 0.26, m["dark_steel"], verts=8)
    add_extruded_poly("FrontSightBase", [(0.555, 0.004), (0.585, 0.004), (0.578, 0.078), (0.562, 0.078)], 0.020, m["dark_steel"], bevel=0.001)
    add_box("FrontSightHoodL", (-0.012, 0.570, 0.065), (0.005, 0.022, 0.032), m["dark_steel"], bevel=0.001)
    add_box("FrontSightHoodR", (0.012, 0.570, 0.065), (0.005, 0.022, 0.032), m["dark_steel"], bevel=0.001)
    add_box("FrontSightDot", (0.0, 0.570, 0.072), (0.004, 0.005, 0.006), m["tritium"], bevel=0.0)
    add_cyl("MuzzleBrake", (0.0, 0.635, 0.014), 0.0155, 0.052, m["dark_steel"], rot=(math.radians(82), 0.0, 0.0), verts=14)
    add_box("RearSightBase", (0.0, 0.165, 0.064), (0.028, 0.056, 0.018), m["dark_steel"], bevel=0.002)
    add_extruded_poly("Stock", [(-0.095, 0.028), (-0.095, -0.025), (-0.345, -0.095), (-0.355, -0.002), (-0.155, 0.032)], 0.038, m["wood"], bevel=0.006)
    add_box("ButtPlate", (0.0, -0.352, -0.048), (0.040, 0.014, 0.096), m["dark_steel"], bevel=0.003)
    add_box("PistolGrip", (0.0, -0.055, -0.088), (0.032, 0.046, 0.118), m["wood_dark"], rot=(math.radians(22), 0, 0), bevel=0.005)
    add_box("TriggerGuard", (0.0, 0.012, -0.048), (0.018, 0.068, 0.008), m["dark_steel"], bevel=0.001)
    add_box("Trigger", (0.0, 0.002, -0.034), (0.008, 0.010, 0.028), m["chrome"], rot=(math.radians(-16), 0, 0), bevel=0.001)
    add_curved_mag("Magazine", (0.0, 0.105, -0.022), m["dark_steel"], width=0.029, depth=0.064, segments=6, curve_y=0.012, step_z=-0.034)
    # Magazine floorplate + ribs
    add_box("MagRib1", (0.0, 0.130, -0.105), (0.033, 0.060, 0.007), m["steel"], rot=(0.18, 0, 0), bevel=0.001, segs=1)
    add_box("MagRib2", (0.0, 0.150, -0.165), (0.033, 0.060, 0.007), m["steel"], rot=(0.28, 0, 0), bevel=0.001, segs=1)
    add_box("MagPlate", (0.0, 0.175, -0.228), (0.034, 0.068, 0.012), m["polymer"], rot=(0.38, 0, 0), bevel=0.002, segs=1)
    add_box("Selector", (0.024, 0.015, 0.014), (0.006, 0.095, 0.016), m["steel"], rot=(math.radians(-8), 0, 0), bevel=0.001)
    add_gloved_hands(m, grip_loc=(0.0, -0.055, -0.082), foregrip_loc=(-0.01, 0.255, -0.012))
    add_empty("MuzzlePoint", (0.0, 0.675, 0.014))
    export_glb("ak47.glb")


def build_m4(suppressed=False):
    clear_scene()
    m = std_mats()
    add_box("UpperReceiver", (0.0, 0.04, 0.018), (0.044, 0.255, 0.056), m["steel"], bevel=0.004)
    add_box("LowerReceiver", (0.0, 0.03, -0.022), (0.042, 0.215, 0.036), m["polymer"], bevel=0.003)
    add_box("MagWell", (0.0, 0.095, -0.042), (0.044, 0.068, 0.042), m["polymer"], bevel=0.003)
    add_picatinny_rail("Top", -0.08, 0.34, 0.050, 0.024, m["dark_steel"], step=0.024)
    # Holographic sight frame with tinted lens + crisp red dot
    add_box("OpticBase", (0.0, 0.025, 0.070), (0.038, 0.078, 0.022), m["dark_steel"], bevel=0.002)
    add_box("OpticHoodL", (-0.019, 0.025, 0.096), (0.006, 0.062, 0.038), m["dark_steel"], bevel=0.001)
    add_box("OpticHoodR", (0.019, 0.025, 0.096), (0.006, 0.062, 0.038), m["dark_steel"], bevel=0.001)
    add_box("OpticHoodTop", (0.0, 0.025, 0.114), (0.044, 0.062, 0.006), m["dark_steel"], bevel=0.001)
    add_box("OpticLens", (0.0, 0.042, 0.096), (0.032, 0.003, 0.030), m["lens"], bevel=0.0)
    add_box("OpticDot", (0.0, 0.035, 0.096), (0.005, 0.004, 0.005), m["red_dot"], bevel=0.0)
    add_box("Slide", (0.0, -0.095, 0.036), (0.042, 0.032, 0.014), m["steel"], bevel=0.002)
    hg_w = 0.040 if suppressed else 0.050
    hg_len = 0.25 if suppressed else 0.22
    add_box("Handguard", (0.0, 0.285, 0.016), (hg_w, hg_len, 0.052), m["polymer"] if suppressed else m["dark_steel"], bevel=0.006)
    for i in range(5):
        y_slot = 0.19 + i * 0.044
        add_box(f"MLOK_{i}", (0.0, y_slot, 0.016), (hg_w + 0.005, 0.026, 0.014), m["grip_tex"], bevel=0.001, segs=1)
    # Angled tactical foregrip
    add_box("AngledForegrip", (0.0, 0.275, -0.024), (0.028, 0.088, 0.028), m["grip_tex"], rot=(math.radians(-18), 0, 0), bevel=0.005)
    add_cyl("BufferTube", (0.0, -0.19, 0.022), 0.018, 0.22, m["dark_steel"], verts=14)
    add_extruded_poly("Stock", [(-0.18, 0.038), (-0.33, 0.038), (-0.34, -0.072), (-0.28, -0.072), (-0.20, -0.012)], 0.044, m["polymer"], bevel=0.005)
    add_box("Grip", (0.0, -0.052, -0.088), (0.032, 0.044, 0.115), m["grip_tex"], rot=(math.radians(21), 0, 0), bevel=0.005)
    add_box("Trigger", (0.0, 0.002, -0.042), (0.008, 0.009, 0.024), m["chrome"], rot=(math.radians(-14), 0, 0), bevel=0.001)
    mag_len = 0.155 if suppressed else 0.185
    add_curved_mag("Magazine", (0.0, 0.095, -0.046), m["steel"], width=0.026, depth=0.060, segments=4, curve_y=0.005, step_z=-mag_len / 4.0)
    add_cyl("Barrel", (0.0, 0.455, 0.018), 0.011, 0.24, m["steel"], verts=14)
    if suppressed:
        add_cyl("Suppressor", (0.0, 0.620, 0.018), 0.021, 0.23, m["dark_steel"], verts=18)
        for ry in [0.515, 0.560, 0.695]:
            add_cyl(f"SuppressorRing_{ry:.2f}", (0.0, ry, 0.018), 0.0235, 0.016, m["steel"], verts=18)
        muzzle_y = 0.745
    else:
        add_cyl("FlashHider", (0.0, 0.560, 0.018), 0.0145, 0.062, m["dark_steel"], verts=14)
        muzzle_y = 0.605
    add_gloved_hands(m, grip_loc=(0.0, -0.052, -0.082), foregrip_loc=(-0.01, 0.275, -0.022))
    add_empty("MuzzlePoint", (0.0, muzzle_y, 0.018))
    export_glb("m4a1_s.glb" if suppressed else "m4a4.glb")


def build_awp():
    clear_scene()
    m = std_mats()
    add_extruded_poly("Chassis", [
        (-0.37, 0.020), (-0.37, -0.085), (-0.29, -0.085), (-0.24, -0.055),
        (-0.10, -0.055), (-0.06, -0.020), (0.02, -0.032), (0.44, -0.028),
        (0.47, 0.014), (0.44, 0.028), (-0.12, 0.032), (-0.22, 0.016), (-0.30, 0.022)
    ], 0.048, m["olive"], bevel=0.005)
    add_box("CheekRest", (0.0, -0.26, 0.028), (0.044, 0.115, 0.024), m["polymer"], bevel=0.005)
    add_box("ButtPad", (0.0, -0.378, -0.032), (0.048, 0.022, 0.105), m["grip_tex"], bevel=0.004)
    add_box("Receiver", (0.0, 0.04, 0.042), (0.040, 0.23, 0.044), m["dark_steel"], bevel=0.004)
    # Fluted heavy barrel with cooling collars
    add_cyl("Barrel", (0.0, 0.56, 0.042), 0.0155, 0.80, m["dark_steel"], verts=18)
    for fy in [0.36, 0.52, 0.68, 0.84]:
        add_cyl(f"BarrelBand_{fy:.2f}", (0.0, fy, 0.042), 0.0175, 0.018, m["steel"], verts=14)
    add_box("MuzzleBrake", (0.0, 0.975, 0.042), (0.044, 0.082, 0.034), m["steel"], bevel=0.003)
    add_cyl("Slide", (0.030, -0.02, 0.044), 0.007, 0.055, m["chrome"], rot=(0, math.radians(78), 0), verts=10)
    add_cyl("BoltKnob", (0.058, -0.02, 0.032), 0.013, 0.026, m["dark_steel"], rot=(0, 0, 0), verts=12)
    add_box("ScopeMount1", (0.0, -0.02, 0.072), (0.034, 0.026, 0.028), m["steel"], bevel=0.002)
    add_box("ScopeMount2", (0.0, 0.12, 0.072), (0.034, 0.026, 0.028), m["steel"], bevel=0.002)
    add_cyl("ScopeBody", (0.0, 0.06, 0.102), 0.022, 0.34, m["dark_steel"], verts=18)
    add_cyl("ScopeBellFront", (0.0, 0.23, 0.102), 0.034, 0.095, m["dark_steel"], rot=(math.radians(90), 0, 0), r2=0.024, verts=20)
    add_cyl("ScopeBellRear", (0.0, -0.10, 0.102), 0.027, 0.068, m["dark_steel"], verts=18)
    add_cyl("ScopeLensF", (0.0, 0.278, 0.102), 0.029, 0.005, m["lens"], verts=18)
    add_cyl("ScopeLensR", (0.0, -0.134, 0.102), 0.022, 0.005, m["lens"], verts=18)
    add_cyl("ScopeLensRim", (0.0, 0.276, 0.102), 0.032, 0.008, m["chrome"], verts=18)
    add_cyl("ScopeTurretTop", (0.0, 0.055, 0.130), 0.012, 0.024, m["steel"], rot=(0, 0, 0), verts=12)
    add_box("Magazine", (0.0, 0.105, -0.048), (0.032, 0.078, 0.072), m["dark_steel"], bevel=0.003)
    add_cyl("BipodL", (-0.025, 0.39, -0.042), 0.007, 0.18, m["steel"], rot=(math.radians(78), 0, math.radians(-10)), verts=10)
    add_cyl("BipodR", (0.025, 0.39, -0.042), 0.007, 0.18, m["steel"], rot=(math.radians(78), 0, math.radians(10)), verts=10)
    add_gloved_hands(m, grip_loc=(0.0, -0.075, -0.058), foregrip_loc=(-0.012, 0.275, -0.038))
    add_empty("MuzzlePoint", (0.0, 1.03, 0.042))
    export_glb("awp.glb")


def build_deagle():
    clear_scene()
    m = std_mats()
    add_box("Frame", (0.0, 0.08, 0.00), (0.034, 0.22, 0.030), m["steel"], bevel=0.003)
    # Brushed chrome heavy triangular Desert Eagle slide + side vents
    add_extruded_poly("Slide", [(-0.045, 0.014), (0.215, 0.014), (0.225, 0.042), (0.215, 0.058), (-0.045, 0.058)], 0.038, m["chrome"], bevel=0.004)
    add_box("TopCut", (0.0, 0.085, 0.056), (0.022, 0.22, 0.008), m["dark_steel"], bevel=0.002)
    for vy in [0.10, 0.13, 0.16]:
        add_box(f"VentL_{vy:.2f}", (-0.020, vy, 0.036), (0.004, 0.014, 0.020), m["dark_steel"], bevel=0.0005, segs=1)
        add_box(f"VentR_{vy:.2f}", (0.020, vy, 0.036), (0.004, 0.014, 0.020), m["dark_steel"], bevel=0.0005, segs=1)
    add_box("Rail", (0.0, 0.105, 0.062), (0.026, 0.19, 0.010), m["dark_steel"], bevel=0.001)
    add_cyl("BarrelBore", (0.0, 0.228, 0.038), 0.009, 0.016, m["dark_steel"], verts=14)
    add_box("Grip", (0.0, -0.02, -0.072), (0.036, 0.056, 0.125), m["polymer"], rot=(math.radians(18), 0, 0), bevel=0.006)
    add_box("GripPanel", (0.0, -0.02, -0.072), (0.039, 0.036, 0.095), m["grip_tex"], rot=(math.radians(18), 0, 0), bevel=0.003)
    add_box("Magazine", (0.0, -0.036, -0.105), (0.028, 0.044, 0.075), m["dark_steel"], rot=(math.radians(18), 0, 0), bevel=0.002)
    add_box("MagPlate", (0.0, -0.048, -0.140), (0.033, 0.050, 0.012), m["polymer"], rot=(math.radians(18), 0, 0), bevel=0.002)
    add_box("TriggerGuard", (0.0, 0.045, -0.038), (0.018, 0.062, 0.008), m["steel"], bevel=0.001)
    add_box("Trigger", (0.0, 0.035, -0.022), (0.008, 0.010, 0.026), m["chrome"], rot=(math.radians(-18), 0, 0), bevel=0.001)
    add_box("RearSight", (0.0, -0.028, 0.068), (0.024, 0.016, 0.012), m["dark_steel"], bevel=0.001)
    add_box("FrontSight", (0.0, 0.205, 0.068), (0.008, 0.014, 0.012), m["dark_steel"], bevel=0.001)
    add_box("FrontDot", (0.0, 0.200, 0.071), (0.004, 0.004, 0.004), m["tritium"], bevel=0.0)
    add_gloved_hands(m, grip_loc=(0.0, -0.022, -0.066), foregrip_loc=(-0.022, 0.015, -0.075),
                     right_elbow_off=(0.14, -0.34, -0.16), left_elbow_off=(-0.15, -0.33, -0.17))
    add_empty("MuzzlePoint", (0.0, 0.255, 0.038))
    export_glb("desert_eagle.glb")


def build_pistol(name, suppressed=False):
    clear_scene()
    m = std_mats()
    slide_mat = m["steel"] if suppressed else m["dark_steel"]
    frame_mat = m["polymer"]
    add_box("Frame", (0.0, 0.065, 0.00), (0.029, 0.19, 0.028), frame_mat, bevel=0.003)
    # Underbarrel Picatinny accessory rail
    add_box("UnderRail", (0.0, 0.125, -0.016), (0.024, 0.068, 0.008), m["dark_steel"], bevel=0.001)
    # Chamfered slide + rear serration ribs + ejection port
    add_box("Slide", (0.0, 0.070, 0.032), (0.030, 0.195, 0.034), slide_mat, bevel=0.004, segs=2)
    add_box("SlideTopCut", (0.0, 0.072, 0.048), (0.020, 0.188, 0.005), m["dark_steel"], bevel=0.001, segs=1)
    for i in range(5):
        sy = -0.014 + i * 0.009
        add_box(f"SlideRib_{i}", (0.0, sy, 0.033), (0.033, 0.0035, 0.022), m["dark_steel"], bevel=0.0005, segs=1)
    add_box("EjectionPort", (0.016, 0.065, 0.035), (0.004, 0.056, 0.018), m["chrome"], bevel=0.001)
    add_box("Beavertail", (0.0, -0.034, 0.014), (0.024, 0.022, 0.012), frame_mat, rot=(math.radians(18), 0, 0), bevel=0.003)
    add_box("Hammer", (0.0, -0.032, 0.032), (0.010, 0.016, 0.022), m["chrome"], rot=(math.radians(-22), 0, 0), bevel=0.002)
    # Grip + textured side panels + mag baseplate
    add_box("Grip", (0.0, -0.018, -0.066), (0.030, 0.048, 0.118), frame_mat, rot=(math.radians(17), 0, 0), bevel=0.005)
    add_box("GripPanel", (0.0, -0.018, -0.066), (0.033, 0.034, 0.088), m["grip_tex"], rot=(math.radians(17), 0, 0), bevel=0.003)
    add_box("Magazine", (0.0, -0.032, -0.100), (0.024, 0.038, 0.068), m["dark_steel"], rot=(math.radians(17), 0, 0), bevel=0.002)
    add_box("MagPlate", (0.0, -0.042, -0.132), (0.029, 0.044, 0.010), m["polymer"], rot=(math.radians(17), 0, 0), bevel=0.002)
    add_box("TriggerGuard", (0.0, 0.038, -0.034), (0.016, 0.055, 0.007), frame_mat, bevel=0.001)
    add_box("Trigger", (0.0, 0.032, -0.019), (0.007, 0.008, 0.022), m["chrome"], rot=(math.radians(-16), 0, 0), bevel=0.001)
    # Glowing 3-dot tritium sights!
    add_box("RearSightL", (-0.009, -0.018, 0.053), (0.006, 0.012, 0.009), m["dark_steel"], bevel=0.001)
    add_box("RearSightR", (0.009, -0.018, 0.053), (0.006, 0.012, 0.009), m["dark_steel"], bevel=0.001)
    add_box("RearDotL", (-0.009, -0.023, 0.055), (0.003, 0.002, 0.003), m["tritium"], bevel=0.0)
    add_box("RearDotR", (0.009, -0.023, 0.055), (0.003, 0.002, 0.003), m["tritium"], bevel=0.0)
    add_box("FrontSight", (0.0, 0.155, 0.053), (0.006, 0.012, 0.009), m["dark_steel"], bevel=0.001)
    add_box("FrontDot", (0.0, 0.150, 0.055), (0.0035, 0.003, 0.0035), m["tritium"], bevel=0.0)
    muzzle_y = 0.185
    if suppressed:
        add_cyl("Suppressor", (0.0, 0.250, 0.030), 0.018, 0.175, m["dark_steel"], verts=16)
        for ry in [0.175, 0.205, 0.315]:
            add_cyl(f"SupCollar_{ry:.2f}", (0.0, ry, 0.030), 0.020, 0.014, m["steel"], verts=16)
        muzzle_y = 0.352
    add_gloved_hands(m, grip_loc=(0.0, -0.018, -0.062), foregrip_loc=(-0.022, 0.012, -0.068),
                     right_elbow_off=(0.14, -0.34, -0.16), left_elbow_off=(-0.15, -0.33, -0.17))
    add_empty("MuzzlePoint", (0.0, muzzle_y, 0.030))
    export_glb(name)


def build_mp9():
    clear_scene()
    m = std_mats()
    add_box("Receiver", (0.0, 0.05, 0.020), (0.044, 0.27, 0.068), m["polymer"], bevel=0.005)
    add_picatinny_rail("Top", -0.06, 0.17, 0.058, 0.024, m["dark_steel"], step=0.024)
    add_box("Slide", (0.018, 0.11, 0.034), (0.016, 0.075, 0.014), m["steel"], bevel=0.002)
    add_box("FrontGrip", (0.0, 0.155, -0.062), (0.028, 0.032, 0.095), m["grip_tex"], rot=(math.radians(-6), 0, 0), bevel=0.004)
    add_box("Grip", (0.0, -0.02, -0.068), (0.034, 0.048, 0.115), m["grip_tex"], rot=(math.radians(10), 0, 0), bevel=0.005)
    add_box("Magazine", (0.0, -0.028, -0.145), (0.026, 0.038, 0.155), m["dark_steel"], rot=(math.radians(8), 0, 0), bevel=0.002)
    add_cyl("Barrel", (0.0, 0.225, 0.024), 0.012, 0.10, m["steel"], verts=14)
    add_box("StockStrut", (0.028, -0.04, 0.010), (0.012, 0.19, 0.018), m["dark_steel"], bevel=0.002)
    add_box("HoloBase", (0.0, 0.04, 0.074), (0.030, 0.048, 0.024), m["dark_steel"], bevel=0.002)
    add_box("HoloLens", (0.0, 0.050, 0.088), (0.022, 0.003, 0.020), m["lens"], bevel=0.0)
    add_box("HoloDot", (0.0, 0.045, 0.088), (0.005, 0.004, 0.005), m["red_dot"], bevel=0.0)
    add_gloved_hands(m, grip_loc=(0.0, -0.02, -0.065), foregrip_loc=(0.0, 0.155, -0.068))
    add_empty("MuzzlePoint", (0.0, 0.295, 0.024))
    export_glb("mp9.glb")


def build_nova():
    clear_scene()
    m = std_mats()
    add_box("Receiver", (0.0, 0.04, 0.018), (0.046, 0.22, 0.068), m["dark_steel"], bevel=0.005)
    add_cyl("Barrel", (0.0, 0.41, 0.034), 0.0155, 0.56, m["steel"], verts=16)
    add_cyl("MagTube", (0.0, 0.36, 0.000), 0.0145, 0.46, m["dark_steel"], verts=14)
    add_box("Slide", (0.0, 0.295, -0.002), (0.052, 0.165, 0.052), m["grip_tex"], bevel=0.009)
    add_extruded_poly("Stock", [(-0.07, 0.024), (-0.07, -0.022), (-0.34, -0.095), (-0.35, -0.005), (-0.16, 0.028)], 0.042, m["polymer"], bevel=0.006)
    add_box("Grip", (0.0, -0.085, -0.062), (0.036, 0.052, 0.105), m["grip_tex"], rot=(math.radians(38), 0, 0), bevel=0.006)
    add_box("Magazine", (0.0, 0.09, -0.016), (0.028, 0.062, 0.016), m["brass"], bevel=0.002)
    add_box("FrontBead", (0.0, 0.675, 0.052), (0.008, 0.010, 0.012), m["tritium"], bevel=0.001)
    add_gloved_hands(m, grip_loc=(0.0, -0.085, -0.060), foregrip_loc=(0.0, 0.295, -0.018))
    add_empty("MuzzlePoint", (0.0, 0.715, 0.034))
    export_glb("nova.glb")


def build_knife():
    clear_scene()
    m = std_mats()
    add_extruded_poly("Blade", [
        (0.03, 0.014), (0.20, 0.016), (0.265, 0.004), (0.23, -0.016), (0.04, -0.022)
    ], 0.007, m["blade"], bevel=0.002)
    add_box("Guard", (0.0, 0.032, -0.004), (0.024, 0.018, 0.062), m["dark_steel"], bevel=0.003)
    add_box("Handle", (0.0, -0.042, -0.008), (0.024, 0.135, 0.036), m["grip_tex"], rot=(math.radians(10), 0, 0), bevel=0.006)
    add_cyl("PommelRing", (0.0, -0.118, -0.020), 0.018, 0.018, m["dark_steel"], rot=(0, math.radians(90), 0), verts=16)
    add_gloved_hands(m, grip_loc=(0.0, -0.038, -0.008), foregrip_loc=None,
                     right_elbow_off=(0.14, -0.34, -0.16))
    add_empty("MuzzlePoint", (0.0, 0.265, 0.004))
    export_glb("knife.glb")


def build_c4():
    clear_scene()
    m = std_mats()
    m_olive_c4 = make_mat("C4Olive", (0.38, 0.36, 0.24, 1.0), metallic=0.0, roughness=0.72)
    m_tape = make_mat("C4Strap", (0.10, 0.10, 0.11, 1.0), metallic=0.0, roughness=0.82)
    m_pcb = make_mat("C4PCB", (0.06, 0.26, 0.13, 1.0), metallic=0.12, roughness=0.45)
    m_copper = make_mat("C4Copper", (0.76, 0.48, 0.22, 1.0), metallic=0.92, roughness=0.28)
    m_ic = make_mat("C4IC", (0.05, 0.05, 0.06, 1.0), metallic=0.05, roughness=0.42)
    m_wire_r = make_mat("C4WireR", (0.78, 0.10, 0.08, 1.0), metallic=0.0, roughness=0.42)
    m_wire_b = make_mat("C4WireB", (0.10, 0.28, 0.78, 1.0), metallic=0.0, roughness=0.42)
    m_wire_y = make_mat("C4WireY", (0.85, 0.68, 0.12, 1.0), metallic=0.0, roughness=0.42)
    m_key = make_mat("C4Key", (0.20, 0.21, 0.24, 1.0), metallic=0.08, roughness=0.46)
    m_key_red = make_mat("C4KeyRed", (0.58, 0.14, 0.12, 1.0), metallic=0.08, roughness=0.44)
    m_led_off = make_mat("C4LEDHousing", (0.36, 0.04, 0.03, 1.0), metallic=0.2, roughness=0.25, emission=(0.8, 0.1, 0.06, 1.0), emission_strength=0.4)

    # LCD texture ("7355608") generated beforehand at /tmp/c4_lcd.png
    m_lcd = bpy.data.materials.new(name="C4LCD")
    m_lcd.use_nodes = True
    nt = m_lcd.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    lcd_path = "/tmp/c4_lcd.png"
    if bsdf and os.path.exists(lcd_path):
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = bpy.data.images.load(lcd_path)
        tex.image.colorspace_settings.name = "sRGB"
        nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
        if "Emission Color" in bsdf.inputs:
            nt.links.new(tex.outputs["Color"], bsdf.inputs["Emission Color"])
            bsdf.inputs["Emission Strength"].default_value = 1.8
        bsdf.inputs["Roughness"].default_value = 0.18
    elif bsdf:
        bsdf.inputs["Base Color"].default_value = (0.04, 0.06, 0.05, 1.0)
        bsdf.inputs["Roughness"].default_value = 0.18

    def add_wire(name, pts, rad, mat):
        cu = bpy.data.curves.new(name + "_Curve", type="CURVE")
        cu.dimensions = "3D"
        cu.bevel_depth = rad
        cu.bevel_resolution = 2
        sp = cu.splines.new("POLY")
        sp.points.add(len(pts) - 1)
        for idx, (x, y, z) in enumerate(pts):
            sp.points[idx].co = (x, y, z, 1.0)
        obj = bpy.data.objects.new(name, cu)
        bpy.context.collection.objects.link(obj)
        bpy.ops.object.select_all(action="DESELECT")
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.convert(target="MESH")
        obj = bpy.context.active_object
        obj.data.materials.append(mat)
        return obj

    # Dual M112 explosive bricks resting flat at Z = 0
    add_box("C4BrickL", (-0.068, 0.0, 0.034), (0.128, 0.172, 0.068), m_olive_c4, bevel=0.008)
    add_box("C4BrickR", (0.068, 0.0, 0.034), (0.128, 0.172, 0.068), m_olive_c4, bevel=0.008)
    add_box("C4Seam", (0.0, 0.0, 0.033), (0.012, 0.174, 0.062), m_tape, bevel=0.001)

    # Molded side caps on brick outer faces
    for sx in (-1.0, 1.0):
        add_box(f"C4EndCap_{int(sx)}", (sx * 0.133, 0.0, 0.034), (0.008, 0.156, 0.056), m["dark_steel"], bevel=0.002)

    # Two dark nylon / duct-tape straps + brushed steel buckles wrapping around Y
    for sy in (-0.050, 0.050):
        add_box(f"C4Strap_{int(sy*100)}", (0.0, sy, 0.035), (0.276, 0.022, 0.072), m_tape, bevel=0.002)
        add_box(f"C4Buckle_{int(sy*100)}", (-0.095, sy, 0.073), (0.020, 0.026, 0.007), m["steel"], bevel=0.001)

    # Green fiberglass PCB circuit board & electronics
    add_box("C4PCB", (-0.058, 0.0, 0.074), (0.098, 0.126, 0.007), m_pcb, bevel=0.001)
    add_box("C4IC1", (-0.076, 0.024, 0.081), (0.030, 0.030, 0.008), m_ic, bevel=0.001)
    add_box("C4IC2", (-0.078, -0.026, 0.080), (0.024, 0.016, 0.006), m_ic, bevel=0.001)
    add_cyl("C4Cap1", (-0.034, 0.032, 0.085), 0.007, 0.016, m["steel"], rot=(0.0, 0.0, 0.0), verts=10)
    add_cyl("C4Cap2", (-0.034, -0.028, 0.084), 0.006, 0.014, m_copper, rot=(0.0, 0.0, 0.0), verts=10)
    for py in (-0.044, -0.030, -0.016, 0.016, 0.030, 0.044):
        add_box(f"C4Pad_{int(py*1000)}", (-0.016, py, 0.078), (0.009, 0.006, 0.002), m_copper, bevel=0.0)

    # Raised keypad housing + 3x4 physical numeric buttons
    add_box("C4Console", (0.062, 0.0, 0.079), (0.106, 0.138, 0.020), m["dark_steel"], bevel=0.003)
    add_box("C4LCDBezel", (0.062, 0.042, 0.090), (0.084, 0.036, 0.005), m["polymer"], bevel=0.001)

    # Exact UV-mapped LCD quad facing +Z (up)
    lcd_mesh = bpy.data.meshes.new("C4LCD_Mesh")
    lcd_verts = [
        (0.025, 0.028, 0.0932),
        (0.099, 0.028, 0.0932),
        (0.099, 0.056, 0.0932),
        (0.025, 0.056, 0.0932),
    ]
    lcd_mesh.from_pydata(lcd_verts, [], [(0, 1, 2, 3)])
    uv_layer = lcd_mesh.uv_layers.new(name="UVMap")
    uvs = [(0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0)]
    for li, uv in enumerate(uvs):
        uv_layer.data[li].uv = uv
    lcd_mesh.update()
    lcd_obj = bpy.data.objects.new("C4LCD", lcd_mesh)
    bpy.context.collection.objects.link(lcd_obj)
    lcd_obj.data.materials.append(m_lcd)

    # 3x4 physical keypad buttons
    for row in range(4):
        for col in range(3):
            kx = 0.040 + col * 0.022
            ky = 0.008 - row * 0.019
            kmat = m_key_red if (row == 3 and col == 0) else m_key
            add_box(f"C4Key_{row}_{col}", (kx, ky, 0.092), (0.015, 0.013, 0.007), kmat, bevel=0.0015, segs=1)

    # Tiny 8mm LED housing + metal whip antenna
    add_cyl("C4LEDHousing", (0.096, 0.020, 0.091), 0.0055, 0.006, m_led_off, rot=(0.0, 0.0, 0.0), verts=10)
    add_cyl("C4AntennaBase", (-0.118, 0.072, 0.076), 0.006, 0.016, m["dark_steel"], rot=(0.0, 0.0, 0.0), verts=10)
    add_cyl("C4Antenna", (-0.118, 0.072, 0.132), 0.0022, 0.105, m["steel"], rot=(0.0, 0.0, 0.0), verts=8)

    # Blasting caps + curved Red/Blue/Yellow detonator wires
    add_cyl("C4CapDetL", (-0.138, 0.012, 0.046), 0.006, 0.028, m_copper, rot=(math.radians(90), 0.0, 0.0), verts=10)
    add_cyl("C4CapDetR", (0.138, -0.012, 0.046), 0.006, 0.028, m_copper, rot=(math.radians(90), 0.0, 0.0), verts=10)
    add_wire("C4WireRed", [(-0.016, 0.044, 0.079), (0.002, 0.056, 0.096), (0.016, 0.042, 0.088)], 0.0032, m_wire_r)
    add_wire("C4WireBlue", [(-0.016, 0.016, 0.079), (0.000, 0.004, 0.094), (0.014, -0.008, 0.086)], 0.0032, m_wire_b)
    add_wire("C4WireYellow", [(-0.016, -0.030, 0.079), (-0.002, -0.058, 0.098), (0.012, -0.042, 0.086)], 0.0032, m_wire_y)
    add_wire("C4WireSideL", [(-0.096, 0.038, 0.079), (-0.140, 0.056, 0.082), (-0.146, 0.024, 0.052)], 0.0028, m_wire_r)
    add_wire("C4WireSideR", [(0.112, -0.040, 0.079), (0.144, -0.048, 0.080), (0.146, -0.022, 0.052)], 0.0028, m_wire_y)

    add_empty("LEDPoint", (0.096, 0.020, 0.098))
    add_empty("MuzzlePoint", (0.0, 0.0, 0.12))
    export_glb("c4.glb")


def build_c4_and_grenade():
    build_c4()

    clear_scene()
    m = std_mats()
    bpy.ops.mesh.primitive_uv_sphere_add(segments=14, ring_count=10, radius=0.042, location=(0, 0, 0))
    body = bpy.context.active_object
    body.name = "GrenadeBody"
    body.scale = (0.95, 0.95, 1.18)
    bpy.ops.object.transform_apply(scale=True)
    bpy.ops.object.shade_smooth()
    body.data.materials.append(m["olive"])
    add_cyl("Fuse", (0, 0, 0.056), 0.014, 0.026, m["steel"], rot=(0, 0, 0), verts=12)
    add_box("Spoon", (0.028, 0.0, 0.022), (0.010, 0.018, 0.068), m["dark_steel"], rot=(0, math.radians(-18), 0), bevel=0.002)
    export_glb("grenade.glb")


def build_famas():
    clear_scene()
    m = std_mats()
    # Bullpup receiver + iconic tall carry handle + rear mag + handguard
    add_box("Receiver", (0.0, -0.02, 0.015), (0.046, 0.44, 0.072), m["dark_steel"], bevel=0.005)
    add_box("CarryHandle", (0.0, 0.01, 0.088), (0.032, 0.30, 0.018), m["polymer"], bevel=0.003)
    add_box("HandlePostF", (0.0, 0.13, 0.064), (0.026, 0.028, 0.038), m["polymer"], bevel=0.002)
    add_box("HandlePostR", (0.0, -0.11, 0.064), (0.026, 0.028, 0.038), m["polymer"], bevel=0.002)
    add_box("FrontSight", (0.0, 0.21, 0.068), (0.014, 0.016, 0.034), m["dark_steel"], bevel=0.001)
    add_box("FrontTritium", (0.0, 0.21, 0.086), (0.005, 0.005, 0.006), m["tritium"], bevel=0.0)
    add_cyl("Barrel", (0.0, 0.31, 0.022), 0.0095, 0.26, m["steel"], verts=14)
    add_cyl("FlashHider", (0.0, 0.45, 0.022), 0.013, 0.055, m["dark_steel"], verts=12)
    add_box("Slide", (0.0, 0.04, 0.048), (0.018, 0.065, 0.022), m["steel"], bevel=0.002)
    add_box("Handguard", (0.0, 0.15, -0.004), (0.048, 0.15, 0.046), m["polymer"], bevel=0.005)
    add_box("Stock", (0.0, -0.25, 0.002), (0.044, 0.12, 0.115), m["polymer"], bevel=0.006)
    add_box("Grip", (0.0, -0.02, -0.068), (0.034, 0.042, 0.105), m["grip_tex"], rot=(math.radians(16), 0, 0), bevel=0.005)
    # Bullpup magazine seated behind grip
    add_box("Magazine", (0.0, -0.15, -0.072), (0.028, 0.062, 0.145), m["dark_steel"], bevel=0.003)
    add_gloved_hands(m, grip_loc=(0.0, -0.02, -0.062), foregrip_loc=(0.0, 0.155, -0.032))
    add_empty("MuzzlePoint", (0.0, 0.485, 0.022))
    export_glb("famas.glb")


def build_p90():
    clear_scene()
    m = std_mats()
    # Sleek futuristic bullpup thumbhole body + signature top-mounted horizontal magazine
    add_extruded_poly("Receiver", [
        (-0.22, -0.075), (0.06, -0.075), (0.14, -0.055), (0.20, -0.018),
        (0.20, 0.038), (-0.08, 0.040), (-0.22, 0.024)
    ], 0.046, m["polymer"], bevel=0.007)
    add_box("UpperRail", (0.08, 0.12, 0.056), (0.032, 0.14, 0.022), m["dark_steel"], bevel=0.002)
    add_box("HoloFrame", (0.0, 0.12, 0.086), (0.034, 0.055, 0.036), m["dark_steel"], bevel=0.003)
    add_box("HoloDot", (0.0, 0.12, 0.086), (0.005, 0.004, 0.005), m["red_dot"], bevel=0.0)
    # Signature top horizontal magazine
    add_box("Magazine", (0.0, -0.04, 0.052), (0.036, 0.24, 0.026), m["tan"], bevel=0.004)
    add_box("Slide", (0.0, 0.10, 0.020), (0.050, 0.055, 0.016), m["steel"], bevel=0.002)
    add_cyl("Barrel", (0.0, 0.23, 0.016), 0.010, 0.09, m["steel"], verts=14)
    add_cyl("Compensator", (0.0, 0.275, 0.016), 0.013, 0.04, m["dark_steel"], verts=12)
    add_gloved_hands(m, grip_loc=(0.0, -0.02, -0.050), foregrip_loc=(0.0, 0.125, -0.042))
    add_empty("MuzzlePoint", (0.0, 0.305, 0.016))
    export_glb("p90.glb")


def build_ssg08():
    clear_scene()
    m = std_mats()
    # Lightweight Scout bolt-action tactical rifle chassis
    add_box("Receiver", (0.0, 0.02, 0.022), (0.042, 0.24, 0.056), m["dark_steel"], bevel=0.004)
    add_box("Chassis", (0.0, 0.06, -0.012), (0.046, 0.44, 0.042), m["polymer"], bevel=0.005)
    add_extruded_poly("Stock", [(-0.14, 0.020), (-0.14, -0.030), (-0.36, -0.072), (-0.36, 0.016)], 0.038, m["polymer"], bevel=0.005)
    add_box("CheekRest", (0.0, -0.25, 0.026), (0.032, 0.12, 0.018), m["grip_tex"], bevel=0.003)
    add_cyl("Barrel", (0.0, 0.44, 0.028), 0.010, 0.62, m["steel"], verts=14)
    add_cyl("MuzzleBrake", (0.0, 0.76, 0.028), 0.015, 0.06, m["dark_steel"], verts=12)
    add_box("Slide", (0.028, -0.03, 0.028), (0.038, 0.018, 0.018), m["steel"], bevel=0.002)
    add_box("Magazine", (0.0, 0.04, -0.058), (0.024, 0.052, 0.076), m["dark_steel"], bevel=0.002)
    add_box("Grip", (0.0, -0.10, -0.055), (0.032, 0.040, 0.098), m["grip_tex"], rot=(math.radians(22), 0, 0), bevel=0.004)
    # Compact high-mount tactical scope
    add_box("ScopeMount", (0.0, 0.01, 0.062), (0.024, 0.14, 0.024), m["dark_steel"], bevel=0.002)
    add_cyl("ScopeTube", (0.0, 0.03, 0.090), 0.018, 0.24, m["dark_steel"], verts=16)
    add_cyl("ScopeBellF", (0.0, 0.16, 0.090), 0.024, 0.075, m["dark_steel"], verts=16)
    add_cyl("ScopeLensF", (0.0, 0.198, 0.090), 0.020, 0.006, m["lens"], verts=14)
    add_gloved_hands(m, grip_loc=(0.0, -0.10, -0.052), foregrip_loc=(0.0, 0.18, -0.028))
    add_empty("MuzzlePoint", (0.0, 0.80, 0.028))
    export_glb("ssg08.glb")


def main():
    import sys
    if "--only-c4" in sys.argv:
        build_c4()
        print("C4 GLB REBUILT!")
        return
    build_ak47()
    build_m4(suppressed=True)
    build_m4(suppressed=False)
    build_famas()
    build_awp()
    build_ssg08()
    build_deagle()
    build_pistol("glock_18.glb", suppressed=False)
    build_pistol("usp_s.glb", suppressed=True)
    build_mp9()
    build_p90()
    build_nova()
    build_knife()
    build_c4_and_grenade()
    print("ALL WEAPON GLBS BUILT!")


if __name__ == "__main__":
    main()
