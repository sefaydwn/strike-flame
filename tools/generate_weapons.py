"""Blender 4.0 headless script to build sleek, beveled, multi-material tactical
weapon GLBs + tactical gloved hands + convert staged Poly Haven props into
lean self-contained mobile GLBs.

Run:
  blender --background --python tools/generate_weapons.py
"""
import math
import os
import sys
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler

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
    # Note: In Godot (-Z forward, +Y up, +X right). In Blender glTF exporter (+Y up export default):
    # Blender (x, y, z) -> Godot (x, z, -y). So +Y in Blender becomes -Z (forward) in Godot!
    # Therefore we author ALL guns pointing along +Y in Blender, +Z up, +X right!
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
            # Slight taper at front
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
        "steel": make_mat("GunSteel", (0.14, 0.16, 0.18, 1.0), metallic=0.88, roughness=0.30),
        "dark_steel": make_mat("DarkSteel", (0.07, 0.08, 0.095, 1.0), metallic=0.80, roughness=0.40),
        "chrome": make_mat("BrushedChrome", (0.68, 0.71, 0.74, 1.0), metallic=0.96, roughness=0.18),
        "polymer": make_mat("TacticalPolymer", (0.075, 0.082, 0.090, 1.0), metallic=0.05, roughness=0.68),
        "wood": make_mat("WalnutWood", (0.36, 0.17, 0.065, 1.0), metallic=0.0, roughness=0.52),
        "wood_dark": make_mat("WalnutDark", (0.24, 0.11, 0.04, 1.0), metallic=0.0, roughness=0.58),
        "olive": make_mat("AWPOlive", (0.21, 0.25, 0.14, 1.0), metallic=0.06, roughness=0.56),
        "tan": make_mat("DesertTan", (0.48, 0.39, 0.26, 1.0), metallic=0.06, roughness=0.60),
        "brass": make_mat("Brass", (0.78, 0.58, 0.20, 1.0), metallic=0.92, roughness=0.25),
        "red_dot": make_mat("RedDot", (1.0, 0.18, 0.12, 1.0), metallic=0.0, roughness=0.1, emission=(1.0, 0.12, 0.08, 1.0), emission_strength=4.0),
        "lens": make_mat("ScopeLens", (0.10, 0.38, 0.48, 1.0), metallic=0.95, roughness=0.06, emission=(0.06, 0.28, 0.35, 1.0), emission_strength=0.4),
        "blade": make_mat("KnifeBlade", (0.58, 0.62, 0.66, 1.0), metallic=0.98, roughness=0.14),
        "glove": make_mat("GloveLeather", (0.11, 0.12, 0.13, 1.0), metallic=0.0, roughness=0.78),
        "sleeve": make_mat("SleeveNavy", (0.12, 0.17, 0.22, 1.0), metallic=0.0, roughness=0.88),
        "skin_tone": make_mat("HandSkin", (0.64, 0.45, 0.34, 1.0), metallic=0.0, roughness=0.72),
    }


def add_gloved_hands(m, grip_loc=(0.0, -0.055, -0.075), foregrip_loc=(-0.015, 0.22, -0.02), right_arm_dir=(0.14, -0.34, -0.22), left_arm_dir=(-0.22, -0.30, -0.20)):
    """Adds stylized low-poly tactical gloved forearms/hands gripping the weapon cleanly."""
    # Right hand + forearm (trigger hand)
    gx, gy, gz = grip_loc
    add_box("RHandPalm", (gx, gy, gz), (0.064, 0.078, 0.072), m["glove"], bevel=0.012, segs=2)
    add_box("RFingers", (gx - 0.015, gy + 0.032, gz - 0.008), (0.048, 0.042, 0.055), m["glove"], bevel=0.009, segs=2)
    # Wrist cuff + forearm sleeve
    rx, ry, rz = right_arm_dir
    add_cyl("RWrist", (gx + rx * 0.25, gy + ry * 0.25, gz + rz * 0.25), 0.036, 0.09, m["skin_tone"],
            rot=(math.radians(52), math.radians(-18), math.radians(16)), verts=12)
    add_cyl("RForearm", (gx + rx * 0.72, gy + ry * 0.72, gz + rz * 0.72), 0.048, 0.28, m["sleeve"],
            rot=(math.radians(52), math.radians(-18), math.radians(16)), verts=12)
    # Left support hand + forearm
    fx, fy, fz = foregrip_loc
    add_box("LHandPalm", (fx, fy, fz), (0.066, 0.088, 0.056), m["glove"], bevel=0.012, segs=2)
    add_box("LThumb", (fx - 0.028, fy + 0.012, fz + 0.028), (0.028, 0.068, 0.026), m["glove"], rot=(0.25, 0.0, -0.3), bevel=0.006, segs=2)
    lx, ly, lz = left_arm_dir
    add_cyl("LWrist", (fx + lx * 0.24, fy + ly * 0.24, fz + lz * 0.24), 0.035, 0.09, m["skin_tone"],
            rot=(math.radians(50), math.radians(24), math.radians(-22)), verts=12)
    add_cyl("LForearm", (fx + lx * 0.72, fy + ly * 0.72, fz + lz * 0.72), 0.048, 0.30, m["sleeve"],
            rot=(math.radians(50), math.radians(24), math.radians(-22)), verts=12)


# ---------------- WEAPONS (pointing +Y in Blender -> -Z forward in Godot) ----------------

def build_ak47():
    clear_scene()
    m = std_mats()
    # Stamped steel receiver + angled dust cover
    add_box("Receiver", (0.0, 0.03, 0.00), (0.044, 0.25, 0.066), m["steel"], bevel=0.004)
    add_extruded_poly("DustCover", [(-0.095, 0.030), (-0.095, 0.048), (-0.075, 0.062), (0.145, 0.062), (0.155, 0.048), (0.155, 0.030)], 0.040, m["dark_steel"], bevel=0.003)
    # Charging handle / bolt carrier (separate node for recoil kick!)
    add_box("Slide", (0.026, 0.06, 0.034), (0.018, 0.085, 0.018), m["chrome"], bevel=0.002)
    add_box("HandleKnob", (0.039, 0.04, 0.034), (0.022, 0.015, 0.016), m["steel"], bevel=0.002)
    # Front trunnion & wooden handguard (classic two-piece AK laminated wood!)
    add_box("LowerHandguard", (0.0, 0.255, 0.002), (0.044, 0.175, 0.052), m["wood"], bevel=0.007, segs=2)
    add_box("UpperHandguard", (0.0, 0.250, 0.048), (0.036, 0.145, 0.032), m["wood_dark"], bevel=0.007, segs=2)
    add_box("HandguardBand", (0.0, 0.340, 0.024), (0.046, 0.018, 0.068), m["dark_steel"], bevel=0.002)
    # Gas tube + angled gas block
    add_cyl("GasTube", (0.0, 0.295, 0.046), 0.013, 0.16, m["dark_steel"], verts=14)
    add_extruded_poly("GasBlock", [(0.35, 0.008), (0.39, 0.008), (0.375, 0.058), (0.345, 0.058)], 0.024, m["dark_steel"], bevel=0.002)
    # Heavy barrel + cleaning rod
    add_cyl("Barrel", (0.0, 0.445, 0.014), 0.0115, 0.36, m["steel"], verts=16)
    add_cyl("CleaningRod", (0.0, 0.435, -0.007), 0.004, 0.26, m["dark_steel"], verts=8)
    # Front sight post & slanted AKM muzzle brake
    add_extruded_poly("FrontSightBase", [(0.555, 0.004), (0.585, 0.004), (0.578, 0.078), (0.562, 0.078)], 0.020, m["dark_steel"], bevel=0.001)
    add_box("FrontSightHoodL", (-0.012, 0.570, 0.065), (0.005, 0.022, 0.032), m["dark_steel"], bevel=0.001)
    add_box("FrontSightHoodR", (0.012, 0.570, 0.065), (0.005, 0.022, 0.032), m["dark_steel"], bevel=0.001)
    add_cyl("MuzzleBrake", (0.0, 0.635, 0.014), 0.0155, 0.052, m["dark_steel"], rot=(math.radians(82), 0.0, 0.0), verts=14)
    # Rear iron sight leaf
    add_box("RearSightBase", (0.0, 0.165, 0.064), (0.028, 0.056, 0.018), m["dark_steel"], bevel=0.002)
    # Iconic AK wooden buttstock (angled down!)
    add_extruded_poly("Stock", [(-0.095, 0.028), (-0.095, -0.025), (-0.345, -0.095), (-0.355, -0.002), (-0.155, 0.032)], 0.038, m["wood"], bevel=0.006)
    add_box("ButtPlate", (-0.0, -0.352, -0.048), (0.040, 0.014, 0.096), m["dark_steel"], bevel=0.003)
    # Angled wood pistol grip + trigger guard
    add_box("PistolGrip", (0.0, -0.055, -0.088), (0.032, 0.046, 0.118), m["wood_dark"], rot=(math.radians(22), 0, 0), bevel=0.005)
    add_box("TriggerGuard", (0.0, 0.012, -0.048), (0.018, 0.068, 0.008), m["dark_steel"], bevel=0.001)
    add_box("Trigger", (0.0, 0.002, -0.034), (0.008, 0.010, 0.028), m["chrome"], rot=(math.radians(-16), 0, 0), bevel=0.001)
    # Classic banana curved magazine! (Named "Magazine" for reload animation!)
    add_curved_mag("Magazine", (0.0, 0.105, -0.022), m["dark_steel"], width=0.029, depth=0.064, segments=6, curve_y=0.012, step_z=-0.034)
    # Brass selector lever
    add_box("Selector", (0.024, 0.015, 0.014), (0.006, 0.095, 0.016), m["steel"], rot=(math.radians(-8), 0, 0), bevel=0.001)
    add_gloved_hands(m, grip_loc=(0.0, -0.055, -0.082), foregrip_loc=(-0.01, 0.255, -0.012))
    add_empty("MuzzlePoint", (0.0, 0.675, 0.014))
    export_glb("ak47.glb")


def build_m4(suppressed=False):
    clear_scene()
    m = std_mats()
    # Sleek modern M4 upper/lower receiver
    add_box("UpperReceiver", (0.0, 0.04, 0.018), (0.044, 0.255, 0.056), m["steel"], bevel=0.004)
    add_box("LowerReceiver", (0.0, 0.03, -0.022), (0.042, 0.215, 0.036), m["polymer"], bevel=0.003)
    add_box("MagWell", (0.0, 0.095, -0.042), (0.044, 0.068, 0.042), m["polymer"], bevel=0.003)
    add_picatinny_rail("Top", -0.08, 0.34, 0.050, 0.024, m["dark_steel"], step=0.024)
    # Holographic red-dot optic
    add_box("OpticBase", (0.0, 0.025, 0.070), (0.038, 0.078, 0.022), m["dark_steel"], bevel=0.002)
    add_box("OpticHoodL", (-0.019, 0.025, 0.096), (0.006, 0.062, 0.038), m["dark_steel"], bevel=0.001)
    add_box("OpticHoodR", (0.019, 0.025, 0.096), (0.006, 0.062, 0.038), m["dark_steel"], bevel=0.001)
    add_box("OpticHoodTop", (0.0, 0.025, 0.114), (0.044, 0.062, 0.006), m["dark_steel"], bevel=0.001)
    add_box("OpticDot", (0.0, 0.035, 0.096), (0.005, 0.004, 0.005), m["red_dot"], bevel=0.0)
    # Charging handle / bolt
    add_box("Slide", (0.0, -0.095, 0.036), (0.042, 0.032, 0.014), m["steel"], bevel=0.002)
    # Handguard (slim M-LOK style for M4A1-S, quad rail for M4A4)
    hg_w = 0.040 if suppressed else 0.050
    hg_len = 0.25 if suppressed else 0.22
    add_box("Handguard", (0.0, 0.285, 0.016), (hg_w, hg_len, 0.052), m["polymer"] if suppressed else m["dark_steel"], bevel=0.006)
    for i in range(4):
        y_slot = 0.20 + i * 0.050
        add_box(f"Vent_{i}", (0.0, y_slot, 0.016), (hg_w + 0.004, 0.028, 0.018), m["dark_steel"], bevel=0.001, segs=1)
    # Buffer tube + adjustable SOPMOD stock
    add_cyl("BufferTube", (0.0, -0.19, 0.022), 0.018, 0.22, m["dark_steel"], verts=14)
    add_extruded_poly("Stock", [(-0.18, 0.038), (-0.33, 0.038), (-0.34, -0.072), (-0.28, -0.072), (-0.20, -0.012)], 0.044, m["polymer"], bevel=0.005)
    add_box("Grip", (0.0, -0.052, -0.088), (0.032, 0.044, 0.115), m["polymer"], rot=(math.radians(21), 0, 0), bevel=0.005)
    add_box("Trigger", (0.0, 0.002, -0.042), (0.008, 0.009, 0.024), m["chrome"], rot=(math.radians(-14), 0, 0), bevel=0.001)
    # Magazine (straight STANAG slightly angled)
    mag_len = 0.155 if suppressed else 0.185
    add_curved_mag("Magazine", (0.0, 0.095, -0.046), m["steel"], width=0.026, depth=0.060, segments=4, curve_y=0.005, step_z=-mag_len / 4.0)
    # Barrel + Suppressor / Flash hider
    add_cyl("Barrel", (0.0, 0.455, 0.018), 0.011, 0.24, m["steel"], verts=14)
    if suppressed:
        add_cyl("Suppressor", (0.0, 0.620, 0.018), 0.021, 0.23, m["dark_steel"], verts=18)
        add_cyl("SuppressorRing", (0.0, 0.515, 0.018), 0.0235, 0.024, m["steel"], verts=18)
        muzzle_y = 0.745
    else:
        add_cyl("FlashHider", (0.0, 0.560, 0.018), 0.0145, 0.062, m["dark_steel"], verts=14)
        muzzle_y = 0.605
    add_gloved_hands(m, grip_loc=(0.0, -0.052, -0.082), foregrip_loc=(-0.01, 0.275, -0.010))
    add_empty("MuzzlePoint", (0.0, muzzle_y, 0.018))
    export_glb("m4a1_s.glb" if suppressed else "m4a4.glb")


def build_awp():
    clear_scene()
    m = std_mats()
    # Iconic olive green thumbhole chassis
    add_extruded_poly("Chassis", [
        (-0.37, 0.020), (-0.37, -0.085), (-0.29, -0.085), (-0.24, -0.055),
        (-0.10, -0.055), (-0.06, -0.020), (0.02, -0.032), (0.44, -0.028),
        (0.47, 0.014), (0.44, 0.028), (-0.12, 0.032), (-0.22, 0.016), (-0.30, 0.022)
    ], 0.048, m["olive"], bevel=0.005)
    add_box("CheekRest", (0.0, -0.26, 0.028), (0.044, 0.115, 0.024), m["polymer"], bevel=0.005)
    add_box("ButtPad", (0.0, -0.378, -0.032), (0.048, 0.022, 0.105), m["polymer"], bevel=0.004)
    # Receiver + fluted heavy barrel
    add_box("Receiver", (0.0, 0.04, 0.042), (0.040, 0.23, 0.044), m["dark_steel"], bevel=0.004)
    add_cyl("Barrel", (0.0, 0.56, 0.042), 0.0155, 0.80, m["dark_steel"], verts=18)
    # Big slotted muzzle brake
    add_box("MuzzleBrake", (0.0, 0.975, 0.042), (0.044, 0.082, 0.034), m["steel"], bevel=0.003)
    # Bolt handle ("Slide" for bolt animation!)
    add_cyl("Slide", (0.030, -0.02, 0.044), 0.007, 0.055, m["chrome"], rot=(0, math.radians(78), 0), verts=10)
    add_cyl("BoltKnob", (0.058, -0.02, 0.032), 0.013, 0.026, m["dark_steel"], rot=(0, 0, 0), verts=12)
    # Huge telescopic scope + twin rings + cyan glass lenses!
    add_box("ScopeMount1", (0.0, -0.02, 0.072), (0.034, 0.026, 0.028), m["steel"], bevel=0.002)
    add_box("ScopeMount2", (0.0, 0.12, 0.072), (0.034, 0.026, 0.028), m["steel"], bevel=0.002)
    add_cyl("ScopeBody", (0.0, 0.06, 0.102), 0.022, 0.34, m["dark_steel"], verts=18)
    add_cyl("ScopeBellFront", (0.0, 0.23, 0.102), 0.034, 0.095, m["dark_steel"], rot=(math.radians(90), 0, 0), r2=0.024, verts=20)
    add_cyl("ScopeBellRear", (0.0, -0.10, 0.102), 0.027, 0.068, m["dark_steel"], verts=18)
    add_cyl("ScopeLensF", (0.0, 0.278, 0.102), 0.029, 0.005, m["lens"], verts=18)
    add_cyl("ScopeLensR", (0.0, -0.134, 0.102), 0.022, 0.005, m["lens"], verts=18)
    add_cyl("ScopeTurretTop", (0.0, 0.055, 0.130), 0.012, 0.024, m["steel"], rot=(0, 0, 0), verts=12)
    # Box magazine
    add_box("Magazine", (0.0, 0.105, -0.048), (0.032, 0.078, 0.072), m["dark_steel"], bevel=0.003)
    # Folding bipod under barrel
    add_cyl("BipodL", (-0.025, 0.39, -0.042), 0.007, 0.18, m["steel"], rot=(math.radians(78), 0, math.radians(-10)), verts=10)
    add_cyl("BipodR", (0.025, 0.39, -0.042), 0.007, 0.18, m["steel"], rot=(math.radians(78), 0, math.radians(10)), verts=10)
    add_gloved_hands(m, grip_loc=(0.0, -0.075, -0.058), foregrip_loc=(-0.012, 0.275, -0.038))
    add_empty("MuzzlePoint", (0.0, 1.03, 0.042))
    export_glb("awp.glb")


def build_deagle():
    clear_scene()
    m = std_mats()
    # Heavy iconic brushed chrome triangular Desert Eagle slide
    add_box("Frame", (0.0, 0.08, 0.00), (0.034, 0.22, 0.030), m["steel"], bevel=0.003)
    add_extruded_poly("Slide", [(-0.045, 0.014), (0.215, 0.014), (0.225, 0.042), (0.215, 0.058), (-0.045, 0.058)], 0.038, m["chrome"], bevel=0.004)
    add_box("Rail", (0.0, 0.105, 0.062), (0.026, 0.19, 0.010), m["dark_steel"], bevel=0.001)
    add_cyl("BarrelBore", (0.0, 0.228, 0.038), 0.009, 0.016, m["dark_steel"], verts=14)
    # Chunky rubber grip
    add_box("Grip", (0.0, -0.02, -0.072), (0.036, 0.056, 0.125), m["polymer"], rot=(math.radians(18), 0, 0), bevel=0.006)
    add_box("Magazine", (0.0, -0.036, -0.105), (0.028, 0.044, 0.075), m["dark_steel"], rot=(math.radians(18), 0, 0), bevel=0.002)
    add_box("TriggerGuard", (0.0, 0.045, -0.038), (0.018, 0.062, 0.008), m["steel"], bevel=0.001)
    add_box("Trigger", (0.0, 0.035, -0.022), (0.008, 0.010, 0.026), m["chrome"], rot=(math.radians(-18), 0, 0), bevel=0.001)
    add_box("RearSight", (0.0, -0.028, 0.068), (0.024, 0.016, 0.012), m["dark_steel"], bevel=0.001)
    add_box("FrontSight", (0.0, 0.205, 0.068), (0.008, 0.014, 0.012), m["dark_steel"], bevel=0.001)
    add_gloved_hands(m, grip_loc=(0.0, -0.022, -0.066), foregrip_loc=(-0.022, 0.015, -0.075),
                     right_arm_dir=(0.14, -0.32, -0.18), left_arm_dir=(-0.15, -0.31, -0.19))
    add_empty("MuzzlePoint", (0.0, 0.255, 0.038))
    export_glb("desert_eagle.glb")


def build_pistol(name, suppressed=False):
    clear_scene()
    m = std_mats()
    slide_mat = m["steel"] if suppressed else m["dark_steel"]
    frame_mat = m["polymer"]
    add_box("Frame", (0.0, 0.065, 0.00), (0.029, 0.19, 0.028), frame_mat, bevel=0.003)
    add_box("Slide", (0.0, 0.070, 0.032), (0.030, 0.195, 0.034), slide_mat, bevel=0.003)
    add_box("EjectionPort", (0.016, 0.065, 0.035), (0.004, 0.056, 0.018), m["chrome"], bevel=0.001)
    add_box("Grip", (0.0, -0.018, -0.066), (0.030, 0.048, 0.118), frame_mat, rot=(math.radians(17), 0, 0), bevel=0.005)
    add_box("Magazine", (0.0, -0.032, -0.100), (0.024, 0.038, 0.068), m["dark_steel"], rot=(math.radians(17), 0, 0), bevel=0.002)
    add_box("TriggerGuard", (0.0, 0.038, -0.034), (0.016, 0.055, 0.007), frame_mat, bevel=0.001)
    add_box("RearSightL", (-0.008, -0.018, 0.052), (0.006, 0.012, 0.009), m["dark_steel"], bevel=0.001)
    add_box("RearSightR", (0.008, -0.018, 0.052), (0.006, 0.012, 0.009), m["dark_steel"], bevel=0.001)
    add_box("FrontSight", (0.0, 0.155, 0.052), (0.006, 0.012, 0.009), m["red_dot"] if suppressed else m["chrome"], bevel=0.001)
    muzzle_y = 0.185
    if suppressed:
        add_cyl("Suppressor", (0.0, 0.250, 0.030), 0.018, 0.175, m["dark_steel"], verts=16)
        muzzle_y = 0.352
    add_gloved_hands(m, grip_loc=(0.0, -0.018, -0.062), foregrip_loc=(-0.022, 0.012, -0.068),
                     right_arm_dir=(0.14, -0.32, -0.18), left_arm_dir=(-0.15, -0.31, -0.19))
    add_empty("MuzzlePoint", (0.0, muzzle_y, 0.030))
    export_glb(name)


def build_mp9():
    clear_scene()
    m = std_mats()
    add_box("Receiver", (0.0, 0.05, 0.020), (0.044, 0.27, 0.068), m["polymer"], bevel=0.005)
    add_picatinny_rail("Top", -0.06, 0.17, 0.058, 0.024, m["dark_steel"], step=0.024)
    add_box("Slide", (0.018, 0.11, 0.034), (0.016, 0.075, 0.014), m["steel"], bevel=0.002)
    add_box("FrontGrip", (0.0, 0.155, -0.062), (0.028, 0.032, 0.095), m["polymer"], rot=(math.radians(-6), 0, 0), bevel=0.004)
    add_box("Grip", (0.0, -0.02, -0.068), (0.034, 0.048, 0.115), m["polymer"], rot=(math.radians(10), 0, 0), bevel=0.005)
    add_box("Magazine", (0.0, -0.028, -0.145), (0.026, 0.038, 0.155), m["dark_steel"], rot=(math.radians(8), 0, 0), bevel=0.002)
    add_cyl("Barrel", (0.0, 0.225, 0.024), 0.012, 0.10, m["steel"], verts=14)
    # Compact side-folded stock strut
    add_box("StockStrut", (0.028, -0.04, 0.010), (0.012, 0.19, 0.018), m["dark_steel"], bevel=0.002)
    add_box("HoloBase", (0.0, 0.04, 0.074), (0.030, 0.048, 0.024), m["dark_steel"], bevel=0.002)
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
    # Ribbed pump grip ("Slide" for pump rack animation!)
    add_box("Slide", (0.0, 0.295, -0.002), (0.052, 0.165, 0.052), m["polymer"], bevel=0.009)
    add_extruded_poly("Stock", [(-0.07, 0.024), (-0.07, -0.022), (-0.34, -0.095), (-0.35, -0.005), (-0.16, 0.028)], 0.042, m["polymer"], bevel=0.006)
    add_box("Grip", (0.0, -0.085, -0.062), (0.036, 0.052, 0.105), m["polymer"], rot=(math.radians(38), 0, 0), bevel=0.006)
    add_box("Magazine", (0.0, 0.09, -0.016), (0.028, 0.062, 0.016), m["brass"], bevel=0.002)
    add_box("FrontBead", (0.0, 0.675, 0.052), (0.008, 0.010, 0.012), m["red_dot"], bevel=0.001)
    add_gloved_hands(m, grip_loc=(0.0, -0.085, -0.060), foregrip_loc=(0.0, 0.295, -0.018))
    add_empty("MuzzlePoint", (0.0, 0.715, 0.034))
    export_glb("nova.glb")


def build_knife():
    clear_scene()
    m = std_mats()
    # Sleek tactical karambit / tanto fighter silhouette
    add_extruded_poly("Blade", [
        (0.03, 0.014), (0.20, 0.016), (0.265, 0.004), (0.23, -0.016), (0.04, -0.022)
    ], 0.007, m["blade"], bevel=0.002)
    add_box("Guard", (0.0, 0.032, -0.004), (0.024, 0.018, 0.062), m["dark_steel"], bevel=0.003)
    add_box("Handle", (0.0, -0.042, -0.008), (0.024, 0.135, 0.036), m["polymer"], rot=(math.radians(10), 0, 0), bevel=0.006)
    add_cyl("PommelRing", (0.0, -0.118, -0.020), 0.018, 0.018, m["dark_steel"], rot=(0, math.radians(90), 0), verts=16)
    # Right hand holding knife cleanly angled
    add_box("RHandPalm", (0.0, -0.038, -0.008), (0.056, 0.072, 0.062), m["glove"], bevel=0.012, segs=2)
    add_cyl("RWrist", (0.035, -0.11, -0.06), 0.034, 0.085, m["skin_tone"], rot=(math.radians(52), math.radians(-16), math.radians(14)), verts=12)
    add_cyl("RForearm", (0.095, -0.25, -0.14), 0.046, 0.28, m["sleeve"], rot=(math.radians(52), math.radians(-16), math.radians(14)), verts=12)
    add_empty("MuzzlePoint", (0.0, 0.265, 0.004))
    export_glb("knife.glb")


def build_c4_and_grenade():
    clear_scene()
    m = std_mats()
    add_box("C4Pack", (0.0, 0.06, 0.0), (0.16, 0.11, 0.075), m["tan"], bevel=0.008)
    add_box("C4StrapL", (-0.045, 0.06, 0.0), (0.018, 0.116, 0.082), m["polymer"], bevel=0.002)
    add_box("C4StrapR", (0.045, 0.06, 0.0), (0.018, 0.116, 0.082), m["polymer"], bevel=0.002)
    add_box("C4Keypad", (0.0, 0.06, 0.042), (0.072, 0.078, 0.012), m["dark_steel"], bevel=0.002)
    add_box("C4Screen", (0.0, 0.082, 0.049), (0.056, 0.022, 0.004), m["lens"], bevel=0.001)
    add_box("C4LED", (0.022, 0.045, 0.049), (0.010, 0.010, 0.006), m["red_dot"], bevel=0.0)
    add_empty("MuzzlePoint", (0.0, 0.12, 0.04))
    export_glb("c4.glb")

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


def convert_staged_props():
    """Converts staged Poly Haven 1K glTF props into compact self-contained GLBs."""
    props_dir = os.path.join(SCRATCH, "ph_props")
    if not os.path.isdir(props_dir):
        print("No staged Poly Haven props found.")
        return
    for pid in sorted(os.listdir(props_dir)):
        gltf_path = os.path.join(props_dir, pid, f"{pid}.gltf")
        if not os.path.isfile(gltf_path):
            continue
        clear_scene()
        bpy.ops.import_scene.gltf(filepath=gltf_path)
        # Shrink embedded textures to 512px max for lean Android APK!
        for img in bpy.data.images:
            if img.size[0] > 512 or img.size[1] > 512:
                img.scale(512, 512)
        out_path = os.path.join(P_OUT, f"{pid}.glb")
        bpy.ops.export_scene.gltf(
            filepath=out_path,
            export_format="GLB",
            export_yup=True,
            export_image_format="JPEG",
            export_materials="EXPORT",
        )
        print(f"Packed prop GLB: {pid}.glb ({os.path.getsize(out_path)//1024} KB)")


def main():
    build_ak47()
    build_m4(suppressed=True)
    build_m4(suppressed=False)
    build_awp()
    build_deagle()
    build_pistol("glock_18.glb", suppressed=False)
    build_pistol("usp_s.glb", suppressed=True)
    build_mp9()
    build_nova()
    build_knife()
    build_c4_and_grenade()
    convert_staged_props()
    print("ALL WEAPON & PROP GLBS BUILT!")


if __name__ == "__main__":
    main()
