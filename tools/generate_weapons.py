"""Blender 4.0 headless script to build high-detail, box-UV-unwrapped,
multi-material tactical weapon GLBs with zero baked cube hands and exact
attachment empties (MuzzlePoint, EjectionPoint, RightGripPoint, LeftGripPoint,
BoltGrabPoint).

Note: All weapons point along +Y in Blender, +Z up, +X right -> becomes
-Z forward, +Y up, +X right in Godot after glTF Y-up export.

Run:
  blender --background --python tools/generate_weapons.py
  (Pass --include-props to also rebuild c4.glb and grenade.glb.)
"""
import math
import os
import sys
import bpy
import bmesh
from mathutils import Vector

REPO = "/home/antigravity/sefaydwn/strike-flame"
W_OUT = os.path.join(REPO, "assets", "weapons")
os.makedirs(W_OUT, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name, rgba, metallic=0.0, roughness=0.5, emission=None, emission_strength=0.0, alpha=1.0):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = rgba
        bsdf.inputs["Metallic"].default_value = metallic
        bsdf.inputs["Roughness"].default_value = roughness
        if "Alpha" in bsdf.inputs and alpha < 1.0:
            bsdf.inputs["Alpha"].default_value = alpha
            mat.blend_method = "BLEND"
        if emission is not None and "Emission Color" in bsdf.inputs:
            bsdf.inputs["Emission Color"].default_value = emission
            bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def bevel_obj(obj, width=0.003, segments=2):
    mod = obj.modifiers.new(name="Bevel", type="BEVEL")
    mod.width = width
    mod.segments = segments
    mod.limit_method = "ANGLE"
    mod.angle_limit = math.radians(30.0)
    mod.use_clamp_overlap = True
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=mod.name)


def box_uv_obj(obj, scale=4.0):
    """Apply uniform cubic UV projection so 512px PBR textures wrap crisply."""
    if obj.type != "MESH" or obj.data is None or len(obj.data.polygons) == 0:
        return
    mesh = obj.data
    if not mesh.uv_layers:
        mesh.uv_layers.new(name="UVMap")
    uv_layer = mesh.uv_layers.active.data
    mw = obj.matrix_world
    for poly in mesh.polygons:
        n = poly.normal
        ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        for li in poly.loop_indices:
            v = mw @ mesh.vertices[mesh.loops[li].vertex_index].co
            if az >= ax and az >= ay:
                uv_layer[li].uv = (v.x * scale, v.y * scale)
            elif ax >= ay:
                uv_layer[li].uv = (v.y * scale, v.z * scale)
            else:
                uv_layer[li].uv = (v.x * scale, v.z * scale)


def _attach_parent(obj, parent):
    if parent is None:
        return
    bpy.context.view_layer.update()
    obj.parent = parent
    obj.matrix_parent_inverse = parent.matrix_world.inverted()


def add_box(name, loc, size, mat, rot=(0.0, 0.0, 0.0), bevel=0.0028, segs=2, parent=None, uv_scale=4.0):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bevel > 0.0:
        bevel_obj(obj, width=bevel, segments=segs)
    obj.data.materials.append(mat)
    box_uv_obj(obj, uv_scale)
    _attach_parent(obj, parent)
    return obj


def add_cyl(name, loc, radius, length, mat, rot=(math.radians(90), 0.0, 0.0), verts=18, parent=None, r2=None, uv_scale=4.0):
    if r2 is None:
        bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=radius, depth=length, location=loc, rotation=rot)
    else:
        bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=radius, radius2=r2, depth=length, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    bpy.ops.object.shade_smooth()
    obj.data.materials.append(mat)
    box_uv_obj(obj, uv_scale)
    _attach_parent(obj, parent)
    return obj


def add_hollow_barrel_tip(prefix, loc, outer_r, inner_r, length, mat_outer, mat_bore, rot=(math.radians(90), 0.0, 0.0), verts=18, parent=None):
    """Creates outer barrel/muzzle ring plus recessed dark bore face at tip."""
    add_cyl(f"{prefix}_Outer", loc, outer_r, length, mat_outer, rot=rot, verts=verts, parent=parent)
    # Recessed bore disc oriented along +Y
    bx, by, bz = loc
    add_cyl(f"{prefix}_Bore", (bx, by + length * 0.5 - 0.001, bz), inner_r, 0.003, mat_bore, rot=rot, verts=max(12, verts - 2), parent=parent)


def add_trigger_guard(prefix, y_center, z_top, length_y, depth_z, width_x, mat, parent=None):
    """Hollow 3-segment tactical trigger guard loop (front strut, bottom bar, rear strut)."""
    hy = length_y * 0.5
    thick = 0.0045
    add_box(f"{prefix}_Bottom", (0.0, y_center, z_top - depth_z), (width_x, length_y, thick), mat, bevel=0.0012, segs=1, parent=parent)
    add_box(f"{prefix}_Front", (0.0, y_center + hy - 0.004, z_top - depth_z * 0.5), (width_x, thick * 1.1, depth_z), mat, rot=(math.radians(16), 0, 0), bevel=0.0012, segs=1, parent=parent)
    add_box(f"{prefix}_Rear", (0.0, y_center - hy + 0.002, z_top - depth_z * 0.5), (width_x, thick * 1.1, depth_z), mat, rot=(math.radians(-10), 0, 0), bevel=0.0012, segs=1, parent=parent)


def add_finger_grip(name, loc, width_x, depth_y, height_z, tilt_deg, mat_body, mat_panel, grooves=3, parent=None):
    """Sculpted pistol grip with contoured side panels and front finger grooves."""
    rad = math.radians(tilt_deg)
    rot = (-rad, 0.0, 0.0)
    add_box(name, loc, (width_x, depth_y, height_z), mat_body, rot=rot, bevel=0.005, segs=2, parent=parent)
    add_box(f"{name}_Panel", loc, (width_x + 0.0028, depth_y * 0.68, height_z * 0.78), mat_panel, rot=rot, bevel=0.0025, segs=1, parent=parent)
    for i in range(grooves):
        t = (i - (grooves - 1) * 0.5) / max(grooves, 1)
        dz_l = t * height_z * 0.62
        dy_l = depth_y * 0.48
        dy = dy_l * math.cos(rad) + dz_l * math.sin(rad)
        dz = -dy_l * math.sin(rad) + dz_l * math.cos(rad)
        add_box(f"{name}_Groove_{i}", (loc[0], loc[1] + dy, loc[2] + dz), (width_x * 0.78, 0.006, 0.009), mat_panel, rot=rot, bevel=0.0018, segs=1, parent=parent)


def add_curved_mag(name, origin, mat, width=0.028, depth=0.064, segments=7, curve_y=0.011, step_z=-0.030, rot_x=0.0, parent=None):
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    rings = []
    hw = width * 0.5
    hd = depth * 0.5
    for i in range(segments + 1):
        t = i / segments
        dy = (t * t) * curve_y * segments
        dz = t * step_z * segments
        ang = t * 0.36 + rot_x
        ca, sa = math.cos(ang), math.sin(ang)
        pts = [(-hw, -hd), (hw, -hd), (hw, hd), (-hw, hd)]
        ring = []
        for px, py in pts:
            ring.append(bm.verts.new((px, origin[1] + dy + py * ca, origin[2] + dz + py * sa)))
        rings.append(ring)
    for i in range(segments):
        r0, r1 = rings[i], rings[i + 1]
        for j in range(4):
            jn = (j + 1) % 4
            bm.faces.new([r0[j], r0[jn], r1[jn], r1[j]])
    bm.faces.new(rings[0][::-1])
    bm.faces.new(rings[-1])
    bmesh.ops.bevel(bm, geom=list(bm.edges), offset=0.0022, segments=2, affect="EDGES", clamp_overlap=True)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.location = (origin[0], 0.0, 0.0)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    box_uv_obj(obj, 4.5)
    _attach_parent(obj, parent)
    return obj


def add_extruded_poly(name, profile_yz, thickness, mat, x_offset=0.0, bevel=0.0022, segs=2, parent=None, uv_scale=4.0):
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
        sharp = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0.0) > math.radians(26)]
        if sharp:
            bmesh.ops.bevel(bm, geom=sharp, offset=bevel, segments=segs, affect="EDGES", clamp_overlap=True)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    box_uv_obj(obj, uv_scale)
    _attach_parent(obj, parent)
    return obj


def add_picatinny_rail(prefix, y_start, y_end, z_top, width, mat, step=0.020, parent=None):
    add_box(f"{prefix}_RailBase", (0, (y_start + y_end) * 0.5, z_top), (width, y_end - y_start, 0.009), mat, bevel=0.001, segs=1, parent=parent)
    y = y_start + 0.010
    i = 0
    while y < y_end - 0.010:
        add_box(f"{prefix}_Tooth_{i}", (0, y, z_top + 0.006), (width * 0.96, 0.010, 0.0055), mat, bevel=0.0008, segs=1, parent=parent)
        y += step
        i += 1


def add_holo_optic(prefix, y_center, z_base, m, parent=None, scale=1.0):
    s = scale
    add_box(f"{prefix}_Base", (0.0, y_center, z_base + 0.010 * s), (0.038 * s, 0.082 * s, 0.020 * s), m["dark_steel"], bevel=0.002, segs=2, parent=parent)
    add_box(f"{prefix}_HoodL", (-0.019 * s, y_center + 0.004 * s, z_base + 0.036 * s), (0.0055 * s, 0.062 * s, 0.038 * s), m["steel"], bevel=0.0012, segs=1, parent=parent)
    add_box(f"{prefix}_HoodR", (0.019 * s, y_center + 0.004 * s, z_base + 0.036 * s), (0.0055 * s, 0.062 * s, 0.038 * s), m["steel"], bevel=0.0012, segs=1, parent=parent)
    add_box(f"{prefix}_HoodTop", (0.0, y_center + 0.004 * s, z_base + 0.054 * s), (0.044 * s, 0.064 * s, 0.006 * s), m["dark_steel"], bevel=0.0015, segs=1, parent=parent)
    add_box(f"{prefix}_Lens", (0.0, y_center + 0.018 * s, z_base + 0.036 * s), (0.032 * s, 0.0025 * s, 0.030 * s), m["lens"], bevel=0.0, parent=parent)
    add_box(f"{prefix}_ReticleDot", (0.0, y_center + 0.012 * s, z_base + 0.036 * s), (0.004 * s, 0.003 * s, 0.004 * s), m["red_dot"], bevel=0.0, parent=parent)
    # Side battery knob
    add_cyl(f"{prefix}_Dial", (0.022 * s, y_center - 0.018 * s, z_base + 0.018 * s), 0.006 * s, 0.008 * s, m["dark_steel"], rot=(0, math.radians(90), 0), verts=10, parent=parent)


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
        export_apply=True,
        export_yup=True,
        export_materials="EXPORT",
        export_texcoords=True,
        export_normals=True,
    )
    sz_kb = os.path.getsize(path) / 1024.0
    tris = sum(sum(max(0, len(p.vertices) - 2) for p in o.data.polygons) for o in bpy.context.scene.objects if o.type == "MESH")
    print(f"  EXPORTED {filename:18s} {sz_kb:6.1f} KB  tris={tris}")


def std_mats():
    return {
        "steel": make_mat("GunSteel", (0.20, 0.22, 0.26, 1.0), metallic=0.88, roughness=0.28),
        "dark_steel": make_mat("DarkSteel", (0.068, 0.076, 0.088, 1.0), metallic=0.82, roughness=0.35),
        "bore": make_mat("BarrelBoreDark", (0.008, 0.008, 0.010, 1.0), metallic=0.10, roughness=0.92),
        "chrome": make_mat("BrushedChrome", (0.68, 0.72, 0.76, 1.0), metallic=0.96, roughness=0.17),
        "polymer": make_mat("TacticalPolymer", (0.075, 0.082, 0.094, 1.0), metallic=0.06, roughness=0.62),
        "grip_tex": make_mat("GripTexture", (0.048, 0.052, 0.060, 1.0), metallic=0.04, roughness=0.86),
        "wood": make_mat("WalnutWood", (0.40, 0.18, 0.07, 1.0), metallic=0.0, roughness=0.46),
        "wood_dark": make_mat("WalnutDark", (0.23, 0.10, 0.04, 1.0), metallic=0.0, roughness=0.52),
        "olive": make_mat("AWPOlive", (0.21, 0.26, 0.145, 1.0), metallic=0.06, roughness=0.54),
        "tan": make_mat("DesertTan", (0.50, 0.41, 0.28, 1.0), metallic=0.05, roughness=0.58),
        "amber_mag": make_mat("TranslucentAmber", (0.48, 0.36, 0.18, 0.78), metallic=0.04, roughness=0.28, alpha=0.78),
        "brass": make_mat("Brass", (0.82, 0.62, 0.22, 1.0), metallic=0.94, roughness=0.22),
        "red_dot": make_mat("RedDot", (1.0, 0.16, 0.12, 1.0), metallic=0.0, roughness=0.1, emission=(1.0, 0.12, 0.08, 1.0), emission_strength=4.5),
        "tritium": make_mat("TritiumDot", (0.26, 1.0, 0.74, 1.0), metallic=0.0, roughness=0.1, emission=(0.26, 1.0, 0.74, 1.0), emission_strength=3.8),
        "lens": make_mat("ScopeLens", (0.10, 0.44, 0.56, 1.0), metallic=0.95, roughness=0.06, emission=(0.08, 0.36, 0.50, 1.0), emission_strength=0.70),
        "blade": make_mat("KnifeBlade", (0.64, 0.68, 0.72, 1.0), metallic=0.98, roughness=0.13),
    }


def add_weapon_points(muzzle, eject, r_grip, l_grip=None, bolt_grab=None):
    add_empty("MuzzlePoint", muzzle)
    if eject is not None:
        add_empty("EjectionPoint", eject)
    add_empty("RightGripPoint", r_grip)
    if l_grip is not None:
        add_empty("LeftGripPoint", l_grip)
    if bolt_grab is not None:
        add_empty("BoltGrabPoint", bolt_grab)


# ---------------- WEAPONS (pointing +Y in Blender -> -Z forward in Godot) ----------------

def build_ak47():
    clear_scene()
    m = std_mats()
    # Stamped AKM receiver with subtle lower taper & side rivets/dimples
    add_extruded_poly("Receiver", [
        (-0.105, -0.028), (0.155, -0.028), (0.155, 0.032), (-0.105, 0.032)
    ], 0.044, m["steel"], bevel=0.0035)
    for ry in [-0.075, -0.020, 0.085, 0.132]:
        for sx in (-1.0, 1.0):
            add_cyl(f"Rivet_{sx:.0f}_{ry:.2f}", (sx * 0.023, ry, -0.008), 0.0032, 0.004, m["dark_steel"], rot=(0, math.radians(90), 0), verts=8)
    for sx in (-1.0, 1.0):
        add_box(f"MagDimple_{sx:.0f}", (sx * 0.0225, 0.055, -0.014), (0.003, 0.024, 0.012), m["dark_steel"], bevel=0.0006, segs=1)
    # Recessed ejection port cavity & visible chrome bolt carrier
    add_box("EjectionRecess", (0.022, 0.055, 0.024), (0.006, 0.088, 0.024), m["bore"], bevel=0.001, segs=1)
    add_extruded_poly("DustCover", [
        (-0.100, 0.028), (-0.100, 0.050), (-0.078, 0.064), (0.148, 0.064), (0.158, 0.048), (0.158, 0.028)
    ], 0.040, m["dark_steel"], bevel=0.0035)
    for ry in [-0.055, -0.012, 0.030, 0.072, 0.114]:
        add_box(f"CoverRib_{ry:.2f}", (0.0, ry, 0.065), (0.033, 0.009, 0.005), m["steel"], bevel=0.0012, segs=1)
    # Animated bolt carrier ("Slide") + curved charging handle
    slide = add_box("Slide", (0.025, 0.058, 0.030), (0.016, 0.086, 0.019), m["chrome"], bevel=0.0022)
    add_box("HandleStem", (0.038, 0.036, 0.031), (0.024, 0.013, 0.014), m["chrome"], rot=(0, 0, math.radians(-12)), bevel=0.0018, parent=slide)
    add_box("HandleKnob", (0.052, 0.032, 0.034), (0.016, 0.016, 0.018), m["steel"], bevel=0.003, parent=slide)
    # AK palm-swell wood lower & upper handguards
    add_extruded_poly("LowerHandguard", [
        (0.160, -0.024), (0.335, -0.020), (0.342, 0.016), (0.320, 0.026), (0.160, 0.026)
    ], 0.046, m["wood"], bevel=0.007, segs=2)
    for sx in (-1.0, 1.0):
        add_box(f"PalmSwell_{sx:.0f}", (sx * 0.023, 0.242, -0.002), (0.008, 0.125, 0.026), m["wood_dark"], bevel=0.004, segs=2)
    add_box("UpperHandguard", (0.0, 0.252, 0.046), (0.038, 0.145, 0.032), m["wood_dark"], bevel=0.007, segs=2)
    for vy in [0.206, 0.242, 0.278]:
        add_box(f"HGVent_{vy:.2f}", (0.0, vy, 0.006), (0.051, 0.020, 0.013), m["bore"], bevel=0.001, segs=1)
    add_box("HandguardBand", (0.0, 0.344, 0.020), (0.048, 0.020, 0.068), m["dark_steel"], bevel=0.002)
    # Gas tube, angled AKM gas block, barrel, cleaning rod, front sight + slant brake
    add_cyl("GasTube", (0.0, 0.305, 0.045), 0.0135, 0.17, m["dark_steel"], verts=16)
    add_extruded_poly("GasBlock", [(0.352, 0.004), (0.398, 0.004), (0.382, 0.058), (0.348, 0.058)], 0.025, m["dark_steel"], bevel=0.002)
    add_cyl("Barrel", (0.0, 0.450, 0.014), 0.0115, 0.37, m["steel"], verts=16)
    add_cyl("CleaningRod", (0.0, 0.440, -0.007), 0.0038, 0.27, m["dark_steel"], verts=10)
    add_extruded_poly("FrontSightBase", [(0.558, 0.002), (0.592, 0.002), (0.584, 0.080), (0.566, 0.080)], 0.021, m["dark_steel"], bevel=0.0015)
    add_box("FrontSightHoodL", (-0.013, 0.575, 0.066), (0.0045, 0.022, 0.032), m["dark_steel"], bevel=0.001)
    add_box("FrontSightHoodR", (0.013, 0.575, 0.066), (0.0045, 0.022, 0.032), m["dark_steel"], bevel=0.001)
    add_box("FrontSightPost", (0.0, 0.575, 0.068), (0.004, 0.005, 0.018), m["dark_steel"], bevel=0.0005)
    add_box("FrontSightDot", (0.0, 0.575, 0.075), (0.004, 0.005, 0.005), m["tritium"], bevel=0.0)
    add_hollow_barrel_tip("MuzzleBrake", (0.0, 0.648, 0.014), 0.016, 0.0085, 0.056, m["dark_steel"], m["bore"], rot=(math.radians(82), 0.0, 0.0), verts=16)
    # Rear tangent sight leaf
    add_box("RearSightBase", (0.0, 0.168, 0.063), (0.030, 0.062, 0.018), m["dark_steel"], bevel=0.002)
    add_box("RearSightLeaf", (0.0, 0.145, 0.074), (0.020, 0.044, 0.006), m["steel"], rot=(math.radians(-6), 0, 0), bevel=0.001)
    # Slanted walnut stock + buttplate + sling swivel
    add_extruded_poly("Stock", [(-0.098, 0.028), (-0.098, -0.024), (-0.355, -0.098), (-0.365, -0.002), (-0.158, 0.032)], 0.040, m["wood"], bevel=0.0065)
    add_box("ButtPlate", (0.0, -0.362, -0.050), (0.042, 0.015, 0.100), m["dark_steel"], bevel=0.003)
    add_box("SlingSwivel", (-0.022, -0.305, -0.056), (0.008, 0.024, 0.018), m["dark_steel"], bevel=0.001)
    # Sculpted grip, hollow trigger guard, curved ribbed mag
    add_finger_grip("PistolGrip", (0.0, -0.058, -0.088), 0.032, 0.046, 0.118, 22.0, m["wood_dark"], m["grip_tex"], grooves=3)
    add_trigger_guard("TrigGuard", 0.012, -0.026, 0.074, 0.034, 0.016, m["dark_steel"])
    add_box("Trigger", (0.0, 0.002, -0.038), (0.007, 0.010, 0.026), m["chrome"], rot=(math.radians(-18), 0, 0), bevel=0.001)
    mag = add_curved_mag("Magazine", (0.0, 0.106, -0.022), m["dark_steel"], width=0.030, depth=0.066, segments=7, curve_y=0.012, step_z=-0.031)
    for zi, (ry, rz, rx) in enumerate([(0.128, -0.095, 0.16), (0.148, -0.155, 0.25), (0.172, -0.214, 0.34)]):
        add_box(f"MagRib_{zi}", (0.0, ry, rz), (0.034, 0.062, 0.007), m["steel"], rot=(rx, 0, 0), bevel=0.001, segs=1, parent=mag)
    add_box("MagPlate", (0.0, 0.180, -0.232), (0.036, 0.070, 0.013), m["polymer"], rot=(0.36, 0, 0), bevel=0.002, segs=1, parent=mag)
    add_box("MagRelease", (0.0, 0.056, -0.042), (0.016, 0.014, 0.028), m["steel"], rot=(math.radians(15), 0, 0), bevel=0.001)
    add_box("Selector", (0.025, 0.012, 0.012), (0.0055, 0.098, 0.016), m["steel"], rot=(math.radians(-7), 0, 0), bevel=0.001)
    add_weapon_points(
        muzzle=(0.0, 0.682, 0.014),
        eject=(0.032, 0.062, 0.026),
        r_grip=(0.010, -0.052, -0.062),
        l_grip=(-0.018, 0.258, -0.016),
        bolt_grab=(0.055, 0.032, 0.034),
    )
    export_glb("ak47.glb")


def build_m4(suppressed=False):
    clear_scene()
    m = std_mats()
    add_box("UpperReceiver", (0.0, 0.04, 0.018), (0.044, 0.26, 0.056), m["steel"], bevel=0.004)
    add_box("LowerReceiver", (0.0, 0.03, -0.022), (0.042, 0.22, 0.036), m["polymer"], bevel=0.003)
    add_box("MagWell", (0.0, 0.098, -0.044), (0.045, 0.070, 0.046), m["polymer"], bevel=0.003)
    # Brass deflector + forward assist + recessed ejection port
    add_box("BrassDeflector", (0.026, 0.008, 0.018), (0.016, 0.026, 0.024), m["dark_steel"], rot=(0, 0, math.radians(-18)), bevel=0.002)
    add_cyl("ForwardAssist", (0.028, -0.046, 0.020), 0.009, 0.026, m["dark_steel"], rot=(math.radians(78), 0, math.radians(22)), verts=12)
    add_box("EjectionRecess", (0.022, 0.064, 0.022), (0.005, 0.078, 0.022), m["bore"], bevel=0.001, segs=1)
    add_box("BoltWindow", (0.0235, 0.064, 0.022), (0.003, 0.060, 0.014), m["chrome"], bevel=0.0005, segs=1)
    add_picatinny_rail("Top", -0.085, 0.355, 0.050, 0.024, m["dark_steel"], step=0.022)
    add_holo_optic("Optic", 0.028, 0.058, m, scale=1.02)
    # T-handle rear charging handle ("Slide")
    slide = add_box("Slide", (0.0, -0.096, 0.038), (0.054, 0.030, 0.012), m["steel"], bevel=0.002)
    add_box("ChargeLatchL", (-0.026, -0.104, 0.038), (0.014, 0.014, 0.014), m["dark_steel"], bevel=0.0015, parent=slide)
    add_box("ChargeLatchR", (0.026, -0.104, 0.038), (0.014, 0.014, 0.014), m["dark_steel"], bevel=0.0015, parent=slide)
    # Ventilated handguard with M-LOK slots & side rail strips
    hg_w = 0.042 if suppressed else 0.050
    hg_len = 0.255 if suppressed else 0.225
    add_box("Handguard", (0.0, 0.285, 0.016), (hg_w, hg_len, 0.050), m["polymer"] if suppressed else m["dark_steel"], bevel=0.006)
    for i in range(5):
        y_slot = 0.195 + i * 0.044
        add_box(f"MLOK_{i}", (0.0, y_slot, 0.016), (hg_w + 0.005, 0.026, 0.013), m["bore"], bevel=0.001, segs=1)
    add_box("FrontFlipSight", (0.0, 0.372, 0.068), (0.018, 0.020, 0.026), m["dark_steel"], bevel=0.0015)
    add_box("FrontSightDot", (0.0, 0.372, 0.078), (0.004, 0.004, 0.005), m["tritium"], bevel=0.0)
    # Angled tactical foregrip
    add_box("AngledForegrip", (0.0, 0.278, -0.022), (0.028, 0.094, 0.028), m["grip_tex"], rot=(math.radians(-18), 0, 0), bevel=0.005)
    # Buffer tube + SOPMOD crane stock + rubber buttpad
    add_cyl("BufferTube", (0.0, -0.195, 0.022), 0.0185, 0.23, m["dark_steel"], verts=16)
    add_extruded_poly("Stock", [(-0.185, 0.040), (-0.340, 0.040), (-0.348, -0.078), (-0.285, -0.078), (-0.205, -0.014)], 0.046, m["polymer"], bevel=0.0055)
    add_box("StockButtPad", (0.0, -0.350, -0.020), (0.046, 0.014, 0.114), m["grip_tex"], bevel=0.003)
    for sx in (-1.0, 1.0):
        add_cyl(f"CranePod_{sx:.0f}", (sx * 0.023, -0.255, 0.010), 0.012, 0.135, m["polymer"], verts=12)
    add_finger_grip("Grip", (0.0, -0.054, -0.088), 0.032, 0.045, 0.116, 21.0, m["polymer"], m["grip_tex"], grooves=3)
    add_trigger_guard("TrigGuard", 0.012, -0.036, 0.068, 0.032, 0.015, m["polymer"])
    add_box("Trigger", (0.0, 0.002, -0.044), (0.007, 0.009, 0.024), m["chrome"], rot=(math.radians(-14), 0, 0), bevel=0.001)
    mag_len = 0.160 if suppressed else 0.190
    mag = add_curved_mag("Magazine", (0.0, 0.098, -0.046), m["steel"], width=0.027, depth=0.062, segments=5, curve_y=0.004, step_z=-mag_len / 5.0)
    add_box("MagFloor", (0.0, 0.110, -0.046 - mag_len), (0.032, 0.068, 0.011), m["polymer"], bevel=0.002, parent=mag)
    add_cyl("Barrel", (0.0, 0.458, 0.018), 0.011, 0.25, m["steel"], verts=16)
    if suppressed:
        add_hollow_barrel_tip("Suppressor", (0.0, 0.625, 0.018), 0.0215, 0.009, 0.235, m["dark_steel"], m["bore"], verts=20)
        for ry in [0.516, 0.562, 0.702]:
            add_cyl(f"SupRing_{ry:.2f}", (0.0, ry, 0.018), 0.0235, 0.015, m["steel"], verts=20)
        muzzle_y = 0.748
    else:
        add_hollow_barrel_tip("FlashHider", (0.0, 0.565, 0.018), 0.015, 0.008, 0.064, m["dark_steel"], m["bore"], verts=16)
        muzzle_y = 0.606
    add_weapon_points(
        muzzle=(0.0, muzzle_y, 0.018),
        eject=(0.032, 0.064, 0.022),
        r_grip=(0.010, -0.048, -0.064),
        l_grip=(-0.014, 0.276, -0.024),
        bolt_grab=(0.0, -0.106, 0.040),
    )
    export_glb("m4a1_s.glb" if suppressed else "m4a4.glb")


def build_famas():
    clear_scene()
    m = std_mats()
    add_extruded_poly("Receiver", [
        (-0.26, -0.026), (0.20, -0.026), (0.20, 0.048), (-0.26, 0.048)
    ], 0.046, m["dark_steel"], bevel=0.0045)
    # Sculpted FAMAS bullpup carry handle & posts
    add_box("CarryHandle", (0.0, 0.015, 0.092), (0.032, 0.31, 0.018), m["polymer"], bevel=0.003)
    add_box("HandlePostF", (0.0, 0.135, 0.066), (0.026, 0.032, 0.042), m["polymer"], rot=(math.radians(-14), 0, 0), bevel=0.0025)
    add_box("HandlePostR", (0.0, -0.115, 0.066), (0.026, 0.032, 0.042), m["polymer"], rot=(math.radians(14), 0, 0), bevel=0.0025)
    add_box("FrontSight", (0.0, 0.21, 0.068), (0.014, 0.016, 0.034), m["dark_steel"], bevel=0.001)
    add_box("FrontTritium", (0.0, 0.21, 0.086), (0.005, 0.005, 0.006), m["tritium"], bevel=0.0)
    add_box("RearAperture", (0.0, -0.145, 0.106), (0.016, 0.014, 0.016), m["dark_steel"], bevel=0.001)
    add_box("EjectionRecess", (0.024, -0.135, 0.016), (0.005, 0.068, 0.022), m["bore"], bevel=0.001, segs=1)
    # Top recessed charging lever ("Slide")
    add_box("Slide", (0.0, 0.035, 0.060), (0.020, 0.068, 0.026), m["steel"], bevel=0.0025)
    # Folded bipod legs flanking handguard
    for sx in (-1.0, 1.0):
        add_cyl(f"BipodLeg_{sx:.0f}", (sx * 0.029, 0.125, 0.004), 0.006, 0.22, m["steel"], verts=10)
    add_cyl("Barrel", (0.0, 0.315, 0.022), 0.0098, 0.26, m["steel"], verts=16)
    add_hollow_barrel_tip("FlashHider", (0.0, 0.455, 0.022), 0.0135, 0.0075, 0.056, m["dark_steel"], m["bore"], verts=14)
    add_box("Handguard", (0.0, 0.155, -0.006), (0.048, 0.155, 0.048), m["polymer"], bevel=0.0055)
    add_box("CheekRest", (0.0, -0.165, 0.050), (0.046, 0.135, 0.018), m["grip_tex"], bevel=0.004)
    add_box("Stock", (0.0, -0.258, -0.004), (0.044, 0.125, 0.124), m["polymer"], bevel=0.006)
    add_box("ButtPad", (0.0, -0.324, -0.004), (0.045, 0.014, 0.124), m["grip_tex"], bevel=0.003)
    add_finger_grip("Grip", (0.0, -0.018, -0.072), 0.034, 0.044, 0.106, 16.0, m["polymer"], m["grip_tex"], grooves=3)
    add_trigger_guard("TrigGuard", 0.032, -0.024, 0.088, 0.044, 0.018, m["polymer"])
    add_box("Trigger", (0.0, 0.025, -0.038), (0.007, 0.009, 0.024), m["chrome"], rot=(math.radians(-14), 0, 0), bevel=0.001)
    mag = add_box("Magazine", (0.0, -0.152, -0.078), (0.028, 0.062, 0.152), m["dark_steel"], bevel=0.003)
    add_box("MagPlate", (0.0, -0.152, -0.156), (0.033, 0.068, 0.011), m["polymer"], bevel=0.002, parent=mag)
    add_weapon_points(
        muzzle=(0.0, 0.490, 0.022),
        eject=(0.032, -0.135, 0.016),
        r_grip=(0.010, -0.012, -0.056),
        l_grip=(-0.016, 0.155, -0.032),
        bolt_grab=(0.0, 0.035, 0.068),
    )
    export_glb("famas.glb")


def build_awp():
    clear_scene()
    m = std_mats()
    add_extruded_poly("Chassis", [
        (-0.375, 0.022), (-0.375, -0.088), (-0.292, -0.088), (-0.242, -0.056),
        (-0.105, -0.056), (-0.062, -0.020), (0.022, -0.034), (0.450, -0.028),
        (0.476, 0.014), (0.445, 0.028), (-0.120, 0.032), (-0.225, 0.016), (-0.305, 0.024)
    ], 0.048, m["olive"], bevel=0.006, segs=2)
    add_box("CheekRest", (0.0, -0.262, 0.032), (0.044, 0.120, 0.024), m["polymer"], bevel=0.005)
    add_box("ButtPad", (0.0, -0.384, -0.033), (0.048, 0.022, 0.108), m["grip_tex"], bevel=0.004)
    add_finger_grip("Grip", (0.0, -0.080, -0.062), 0.036, 0.048, 0.095, 18.0, m["olive"], m["grip_tex"], grooves=2)
    add_trigger_guard("TrigGuard", 0.005, -0.026, 0.072, 0.032, 0.018, m["dark_steel"])
    add_box("Trigger", (0.0, -0.004, -0.038), (0.007, 0.009, 0.024), m["chrome"], rot=(math.radians(-14), 0, 0), bevel=0.001)
    add_box("Receiver", (0.0, 0.045, 0.042), (0.042, 0.24, 0.046), m["dark_steel"], bevel=0.004)
    add_box("EjectionRecess", (0.022, 0.062, 0.044), (0.006, 0.088, 0.022), m["bore"], bevel=0.001, segs=1)
    # Free-float fluted heavy barrel + ported brake
    add_cyl("Barrel", (0.0, 0.57, 0.042), 0.016, 0.82, m["dark_steel"], verts=20)
    for fy in [0.36, 0.52, 0.68, 0.84]:
        add_cyl(f"BarrelFluteBand_{fy:.2f}", (0.0, fy, 0.042), 0.018, 0.018, m["steel"], verts=16)
    add_hollow_barrel_tip("MuzzleBrake", (0.0, 0.99, 0.042), 0.022, 0.010, 0.086, m["steel"], m["bore"], verts=16)
    # Angled bolt handle ("Slide") + knob
    slide = add_cyl("Slide", (0.034, -0.022, 0.044), 0.0075, 0.058, m["chrome"], rot=(0, math.radians(76), 0), verts=12)
    add_cyl("BoltKnob", (0.066, -0.022, 0.030), 0.014, 0.028, m["dark_steel"], rot=(0, 0, 0), verts=14, parent=slide)
    # High-detail sniper scope with dual rings, turrets, parallax & sunshade
    add_picatinny_rail("ScopeRail", -0.05, 0.16, 0.066, 0.024, m["dark_steel"], step=0.022)
    add_box("ScopeMount1", (0.0, -0.015, 0.080), (0.038, 0.028, 0.032), m["steel"], bevel=0.002)
    add_box("ScopeMount2", (0.0, 0.125, 0.080), (0.038, 0.028, 0.032), m["steel"], bevel=0.002)
    add_cyl("ScopeBody", (0.0, 0.062, 0.108), 0.022, 0.35, m["dark_steel"], verts=20)
    add_cyl("ScopeBellFront", (0.0, 0.242, 0.108), 0.036, 0.105, m["dark_steel"], rot=(math.radians(90), 0, 0), r2=0.024, verts=22)
    add_cyl("ScopeSunshade", (0.0, 0.302, 0.108), 0.036, 0.036, m["dark_steel"], verts=22)
    add_cyl("ScopeBellRear", (0.0, -0.105, 0.108), 0.028, 0.072, m["dark_steel"], verts=20)
    add_cyl("ScopeLensF", (0.0, 0.318, 0.108), 0.031, 0.005, m["lens"], verts=20)
    add_cyl("ScopeLensR", (0.0, -0.142, 0.108), 0.023, 0.005, m["lens"], verts=18)
    add_cyl("ScopeTurretTop", (0.0, 0.056, 0.138), 0.013, 0.026, m["steel"], rot=(0, 0, 0), verts=14)
    add_cyl("ScopeTurretSide", (0.030, 0.056, 0.108), 0.012, 0.024, m["steel"], rot=(0, math.radians(90), 0), verts=14)
    mag = add_box("Magazine", (0.0, 0.108, -0.048), (0.034, 0.080, 0.074), m["dark_steel"], bevel=0.003)
    add_box("MagFloor", (0.0, 0.108, -0.086), (0.038, 0.084, 0.010), m["polymer"], bevel=0.002, parent=mag)
    add_cyl("BipodL", (-0.026, 0.40, -0.042), 0.007, 0.19, m["steel"], rot=(math.radians(78), 0, math.radians(-10)), verts=10)
    add_cyl("BipodR", (0.026, 0.40, -0.042), 0.007, 0.19, m["steel"], rot=(math.radians(78), 0, math.radians(10)), verts=10)
    add_weapon_points(
        muzzle=(0.0, 1.04, 0.042),
        eject=(0.032, 0.062, 0.046),
        r_grip=(0.010, -0.078, -0.052),
        l_grip=(-0.018, 0.285, -0.032),
        bolt_grab=(0.068, -0.022, 0.032),
    )
    export_glb("awp.glb")


def build_ssg08():
    clear_scene()
    m = std_mats()
    add_box("Receiver", (0.0, 0.02, 0.024), (0.042, 0.25, 0.052), m["dark_steel"], bevel=0.004)
    add_box("EjectionRecess", (0.022, 0.036, 0.028), (0.005, 0.074, 0.018), m["bore"], bevel=0.001, segs=1)
    add_box("Chassis", (0.0, 0.08, -0.012), (0.046, 0.46, 0.042), m["olive"], bevel=0.005)
    add_extruded_poly("Stock", [(-0.145, 0.022), (-0.145, -0.032), (-0.365, -0.076), (-0.365, 0.018)], 0.038, m["polymer"], bevel=0.0055)
    add_box("ButtPad", (0.0, -0.372, -0.029), (0.040, 0.016, 0.096), m["grip_tex"], bevel=0.003)
    add_box("CheekRest", (0.0, -0.255, 0.028), (0.036, 0.125, 0.018), m["grip_tex"], bevel=0.003)
    add_cyl("Barrel", (0.0, 0.46, 0.028), 0.0108, 0.64, m["steel"], verts=16)
    add_hollow_barrel_tip("MuzzleBrake", (0.0, 0.785, 0.028), 0.0155, 0.0075, 0.062, m["dark_steel"], m["bore"], verts=14)
    slide = add_box("Slide", (0.032, -0.032, 0.030), (0.042, 0.014, 0.014), m["chrome"], bevel=0.002)
    add_cyl("BoltKnob", (0.056, -0.032, 0.022), 0.011, 0.022, m["dark_steel"], rot=(0, 0, 0), verts=12, parent=slide)
    mag = add_box("Magazine", (0.0, 0.042, -0.058), (0.026, 0.056, 0.078), m["dark_steel"], bevel=0.0025)
    add_box("MagFloor", (0.0, 0.042, -0.098), (0.030, 0.060, 0.009), m["polymer"], bevel=0.0015, parent=mag)
    add_finger_grip("Grip", (0.0, -0.102, -0.058), 0.032, 0.042, 0.102, 22.0, m["polymer"], m["grip_tex"], grooves=2)
    add_trigger_guard("TrigGuard", -0.018, -0.026, 0.066, 0.030, 0.016, m["dark_steel"])
    add_box("Trigger", (0.0, -0.028, -0.036), (0.007, 0.009, 0.022), m["chrome"], rot=(math.radians(-14), 0, 0), bevel=0.001)
    add_box("ScopeMount1", (0.0, -0.04, 0.066), (0.028, 0.024, 0.028), m["dark_steel"], bevel=0.002)
    add_box("ScopeMount2", (0.0, 0.08, 0.066), (0.028, 0.024, 0.028), m["dark_steel"], bevel=0.002)
    add_cyl("ScopeTube", (0.0, 0.032, 0.094), 0.019, 0.25, m["dark_steel"], verts=18)
    add_cyl("ScopeBellF", (0.0, 0.168, 0.094), 0.026, 0.080, m["dark_steel"], rot=(math.radians(90), 0, 0), r2=0.020, verts=18)
    add_cyl("ScopeLensF", (0.0, 0.208, 0.094), 0.022, 0.005, m["lens"], verts=16)
    add_cyl("ScopeTurret", (0.0, 0.028, 0.120), 0.010, 0.022, m["steel"], rot=(0, 0, 0), verts=12)
    add_weapon_points(
        muzzle=(0.0, 0.82, 0.028),
        eject=(0.030, 0.036, 0.028),
        r_grip=(0.010, -0.098, -0.048),
        l_grip=(-0.016, 0.21, -0.026),
        bolt_grab=(0.058, -0.032, 0.024),
    )
    export_glb("ssg08.glb")


def build_deagle():
    clear_scene()
    m = std_mats()
    add_box("Frame", (0.0, 0.082, 0.000), (0.034, 0.225, 0.030), m["steel"], bevel=0.0035)
    add_box("UnderRail", (0.0, 0.145, -0.018), (0.026, 0.082, 0.008), m["dark_steel"], bevel=0.0012)
    slide = add_extruded_poly("Slide", [
        (-0.048, 0.014), (0.218, 0.014), (0.228, 0.042), (0.216, 0.060), (-0.048, 0.060)
    ], 0.038, m["chrome"], bevel=0.0045)
    add_box("TopRib", (0.0, 0.088, 0.058), (0.024, 0.225, 0.008), m["dark_steel"], bevel=0.002, parent=slide)
    add_box("EjectionRecess", (0.019, 0.062, 0.038), (0.005, 0.062, 0.020), m["bore"], bevel=0.001, segs=1, parent=slide)
    for i in range(6):
        sy = -0.028 + i * 0.0085
        add_box(f"RearSerr_{i}", (0.0, sy, 0.036), (0.0405, 0.0035, 0.026), m["dark_steel"], bevel=0.0005, segs=1, parent=slide)
    for vy in [0.11, 0.14, 0.17]:
        add_box(f"VentL_{vy:.2f}", (-0.020, vy, 0.038), (0.004, 0.015, 0.022), m["bore"], bevel=0.0005, segs=1, parent=slide)
        add_box(f"VentR_{vy:.2f}", (0.020, vy, 0.038), (0.004, 0.015, 0.022), m["bore"], bevel=0.0005, segs=1, parent=slide)
    add_cyl("BarrelBore", (0.0, 0.227, 0.038), 0.0095, 0.006, m["bore"], verts=14, parent=slide)
    add_box("Hammer", (0.0, -0.052, 0.034), (0.012, 0.018, 0.024), m["steel"], rot=(math.radians(-24), 0, 0), bevel=0.002)
    add_box("RearSight", (0.0, -0.030, 0.068), (0.026, 0.016, 0.013), m["dark_steel"], bevel=0.0015, parent=slide)
    add_box("FrontSight", (0.0, 0.206, 0.068), (0.009, 0.015, 0.013), m["dark_steel"], bevel=0.0015, parent=slide)
    add_box("FrontDot", (0.0, 0.201, 0.071), (0.004, 0.004, 0.004), m["tritium"], bevel=0.0, parent=slide)
    add_finger_grip("Grip", (0.0, -0.022, -0.072), 0.036, 0.056, 0.125, 18.0, m["polymer"], m["grip_tex"], grooves=3)
    mag = add_box("Magazine", (0.0, -0.032, -0.102), (0.028, 0.044, 0.076), m["dark_steel"], rot=(math.radians(-18), 0, 0), bevel=0.002)
    add_box("MagPlate", (0.0, -0.045, -0.141), (0.034, 0.052, 0.012), m["polymer"], rot=(math.radians(-18), 0, 0), bevel=0.002, parent=mag)
    add_trigger_guard("TrigGuard", 0.048, -0.012, 0.066, 0.034, 0.017, m["steel"])
    add_box("Trigger", (0.0, 0.035, -0.024), (0.007, 0.010, 0.026), m["chrome"], rot=(math.radians(-18), 0, 0), bevel=0.001)
    add_weapon_points(
        muzzle=(0.0, 0.245, 0.038),
        eject=(0.028, 0.062, 0.040),
        r_grip=(0.010, -0.018, -0.052),
        l_grip=(-0.024, 0.006, -0.056),
        bolt_grab=(-0.016, -0.010, 0.038),
    )
    export_glb("desert_eagle.glb")


def build_pistol(name, suppressed=False):
    clear_scene()
    m = std_mats()
    slide_mat = m["steel"] if suppressed else m["dark_steel"]
    frame_mat = m["polymer"]
    add_box("Frame", (0.0, 0.065, 0.000), (0.029, 0.192, 0.028), frame_mat, bevel=0.0032)
    add_box("UnderRail", (0.0, 0.125, -0.017), (0.025, 0.070, 0.009), m["dark_steel"], bevel=0.0012)
    for ry in [0.105, 0.122, 0.139]:
        add_box(f"RailNotch_{ry:.3f}", (0.0, ry, -0.022), (0.026, 0.006, 0.004), m["bore"], bevel=0.0, segs=1)
    # Chamfered slide + front & rear serrations + recessed ejection port
    slide = add_box("Slide", (0.0, 0.070, 0.032), (0.030, 0.198, 0.034), slide_mat, bevel=0.0045, segs=2)
    add_box("SlideTopCut", (0.0, 0.072, 0.049), (0.021, 0.190, 0.005), m["dark_steel"], bevel=0.001, segs=1, parent=slide)
    for i in range(6):
        add_box(f"RearSerr_{i}", (0.0, -0.018 + i * 0.0085, 0.033), (0.0325, 0.0035, 0.022), m["bore"], bevel=0.0004, segs=1, parent=slide)
    for i in range(4):
        add_box(f"FrontSerr_{i}", (0.0, 0.118 + i * 0.0085, 0.033), (0.0325, 0.0032, 0.020), m["bore"], bevel=0.0004, segs=1, parent=slide)
    add_box("EjectionRecess", (0.0155, 0.064, 0.035), (0.004, 0.056, 0.018), m["chrome"], bevel=0.0008, parent=slide)
    add_box("Beavertail", (0.0, -0.035, 0.014), (0.024, 0.024, 0.012), frame_mat, rot=(math.radians(18), 0, 0), bevel=0.003)
    add_box("Hammer", (0.0, -0.034, 0.032), (0.010, 0.016, 0.022), m["chrome"], rot=(math.radians(-22), 0, 0), bevel=0.002)
    add_cyl("BarrelBore", (0.0, 0.168, 0.032), 0.0065, 0.006, m["bore"], verts=12, parent=slide)
    # Tritium 3-dot sights
    add_box("RearSightL", (-0.009, -0.018, 0.053), (0.006, 0.012, 0.009), m["dark_steel"], bevel=0.001, parent=slide)
    add_box("RearSightR", (0.009, -0.018, 0.053), (0.006, 0.012, 0.009), m["dark_steel"], bevel=0.001, parent=slide)
    add_box("RearDotL", (-0.009, -0.023, 0.055), (0.003, 0.002, 0.003), m["tritium"], bevel=0.0, parent=slide)
    add_box("RearDotR", (0.009, -0.023, 0.055), (0.003, 0.002, 0.003), m["tritium"], bevel=0.0, parent=slide)
    add_box("FrontSight", (0.0, 0.156, 0.053), (0.006, 0.012, 0.009), m["dark_steel"], bevel=0.001, parent=slide)
    add_box("FrontDot", (0.0, 0.151, 0.055), (0.0035, 0.003, 0.0035), m["tritium"], bevel=0.0, parent=slide)
    add_finger_grip("Grip", (0.0, -0.018, -0.066), 0.030, 0.048, 0.118, 17.0, frame_mat, m["grip_tex"], grooves=3)
    mag = add_box("Magazine", (0.0, -0.027, -0.095), (0.024, 0.038, 0.068), m["dark_steel"], rot=(math.radians(-17), 0, 0), bevel=0.002)
    add_box("MagPlate", (0.0, -0.038, -0.130), (0.030, 0.046, 0.010), m["polymer"], rot=(math.radians(-17), 0, 0), bevel=0.002, parent=mag)
    add_trigger_guard("TrigGuard", 0.042, -0.012, 0.058, 0.030, 0.015, frame_mat)
    add_box("Trigger", (0.0, 0.032, -0.020), (0.0065, 0.008, 0.022), m["chrome"], rot=(math.radians(-16), 0, 0), bevel=0.001)
    muzzle_y = 0.184
    if suppressed:
        add_hollow_barrel_tip("Suppressor", (0.0, 0.254, 0.030), 0.0185, 0.0075, 0.180, m["dark_steel"], m["bore"], verts=18)
        for ry in [0.175, 0.205, 0.318]:
            add_cyl(f"SupCollar_{ry:.2f}", (0.0, ry, 0.030), 0.0205, 0.014, m["steel"], verts=18)
        muzzle_y = 0.354
    add_weapon_points(
        muzzle=(0.0, muzzle_y, 0.030),
        eject=(0.024, 0.064, 0.035),
        r_grip=(0.010, -0.016, -0.048),
        l_grip=(-0.022, 0.004, -0.052),
        bolt_grab=(-0.015, -0.002, 0.034),
    )
    export_glb(name)


def build_mp9():
    clear_scene()
    m = std_mats()
    add_box("Receiver", (0.0, 0.052, 0.020), (0.045, 0.275, 0.068), m["polymer"], bevel=0.0055)
    add_picatinny_rail("Top", -0.065, 0.175, 0.058, 0.024, m["dark_steel"], step=0.022)
    add_box("EjectionRecess", (0.023, 0.075, 0.024), (0.005, 0.058, 0.022), m["bore"], bevel=0.001, segs=1)
    add_box("Slide", (0.020, 0.112, 0.034), (0.018, 0.078, 0.014), m["chrome"], bevel=0.002)
    add_finger_grip("FrontGrip", (0.0, 0.155, -0.062), 0.028, 0.034, 0.095, -6.0, m["polymer"], m["grip_tex"], grooves=2)
    add_finger_grip("Grip", (0.0, -0.020, -0.068), 0.034, 0.048, 0.116, 10.0, m["polymer"], m["grip_tex"], grooves=3)
    add_trigger_guard("TrigGuard", 0.035, -0.014, 0.060, 0.032, 0.016, m["polymer"])
    add_box("Trigger", (0.0, 0.026, -0.024), (0.007, 0.008, 0.022), m["chrome"], rot=(math.radians(-14), 0, 0), bevel=0.001)
    mag = add_box("Magazine", (0.0, -0.035, -0.155), (0.026, 0.038, 0.160), m["dark_steel"], rot=(math.radians(-10), 0, 0), bevel=0.002)
    add_box("MagPlate", (0.0, -0.050, -0.236), (0.031, 0.044, 0.010), m["polymer"], rot=(math.radians(-10), 0, 0), bevel=0.002, parent=mag)
    add_hollow_barrel_tip("Barrel", (0.0, 0.232, 0.024), 0.0125, 0.0065, 0.105, m["steel"], m["bore"], verts=16)
    add_box("StockStrut", (0.028, -0.045, 0.010), (0.010, 0.20, 0.016), m["dark_steel"], bevel=0.002)
    add_box("StockButt", (0.034, -0.140, -0.005), (0.014, 0.018, 0.072), m["grip_tex"], bevel=0.002)
    add_holo_optic("Holo", 0.038, 0.062, m, scale=0.72)
    add_weapon_points(
        muzzle=(0.0, 0.295, 0.024),
        eject=(0.030, 0.075, 0.024),
        r_grip=(0.010, -0.016, -0.048),
        l_grip=(-0.014, 0.155, -0.064),
        bolt_grab=(0.032, 0.112, 0.034),
    )
    export_glb("mp9.glb")


def build_p90():
    clear_scene()
    m = std_mats()
    add_extruded_poly("Receiver", [
        (-0.225, -0.078), (0.065, -0.078), (0.145, -0.056), (0.205, -0.018),
        (0.205, 0.038), (-0.085, 0.042), (-0.225, 0.026)
    ], 0.048, m["polymer"], bevel=0.0075, segs=2)
    add_box("UpperRail", (0.0, 0.125, 0.056), (0.034, 0.145, 0.022), m["dark_steel"], bevel=0.002)
    add_holo_optic("Holo", 0.122, 0.066, m, scale=0.78)
    # Translucent top-mounted horizontal 5.7mm magazine with visible brass rounds!
    mag = add_box("Magazine", (0.0, -0.042, 0.052), (0.038, 0.246, 0.026), m["amber_mag"], bevel=0.004)
    for ri in range(10):
        ry = -0.135 + ri * 0.020
        add_cyl(f"P90Round_{ri}", (0.0, ry, 0.052), 0.0038, 0.030, m["brass"], rot=(0, math.radians(90), 0), verts=8, parent=mag)
    add_box("Slide", (0.0, 0.105, 0.020), (0.054, 0.052, 0.016), m["steel"], bevel=0.002)
    add_box("EjectionPortBot", (0.0, -0.145, -0.078), (0.028, 0.044, 0.006), m["bore"], bevel=0.0, segs=1)
    add_box("ButtPad", (0.0, -0.232, -0.026), (0.048, 0.016, 0.102), m["grip_tex"], bevel=0.004)
    add_cyl("Barrel", (0.0, 0.232, 0.016), 0.0105, 0.095, m["steel"], verts=16)
    add_hollow_barrel_tip("Compensator", (0.0, 0.278, 0.016), 0.0138, 0.0065, 0.042, m["dark_steel"], m["bore"], verts=14)
    add_weapon_points(
        muzzle=(0.0, 0.308, 0.016),
        eject=(0.028, -0.115, -0.068),
        r_grip=(0.010, -0.020, -0.046),
        l_grip=(-0.016, 0.128, -0.038),
        bolt_grab=(0.028, 0.105, 0.020),
    )
    export_glb("p90.glb")


def build_nova():
    clear_scene()
    m = std_mats()
    add_box("Receiver", (0.0, 0.04, 0.018), (0.048, 0.228, 0.068), m["dark_steel"], bevel=0.0055)
    add_box("EjectionRecess", (0.024, 0.072, 0.022), (0.006, 0.078, 0.024), m["bore"], bevel=0.001, segs=1)
    add_box("BoltCarrier", (0.023, 0.072, 0.022), (0.004, 0.064, 0.018), m["chrome"], bevel=0.0005, segs=1)
    add_hollow_barrel_tip("Barrel", (0.0, 0.415, 0.034), 0.016, 0.011, 0.57, m["steel"], m["bore"], verts=18)
    # Ventilated top barrel rib
    add_box("VentRib", (0.0, 0.415, 0.052), (0.010, 0.54, 0.006), m["dark_steel"], bevel=0.001, segs=1)
    add_cyl("MagTube", (0.0, 0.365, -0.002), 0.0148, 0.47, m["dark_steel"], verts=16)
    add_box("BarrelClamp", (0.0, 0.585, 0.016), (0.036, 0.022, 0.058), m["dark_steel"], bevel=0.002)
    # Ribbed pump forend ("Slide")
    pump = add_box("Slide", (0.0, 0.295, -0.002), (0.054, 0.172, 0.052), m["grip_tex"], bevel=0.010, segs=2)
    for i in range(6):
        add_box(f"PumpRib_{i}", (0.0, 0.235 + i * 0.022, -0.004), (0.057, 0.009, 0.044), m["polymer"], bevel=0.002, segs=1, parent=pump)
    add_extruded_poly("Stock", [(-0.072, 0.024), (-0.072, -0.022), (-0.345, -0.098), (-0.355, -0.005), (-0.162, 0.028)], 0.042, m["polymer"], bevel=0.006)
    add_box("ButtPad", (0.0, -0.354, -0.052), (0.044, 0.018, 0.098), m["grip_tex"], bevel=0.004)
    add_finger_grip("Grip", (0.0, -0.088, -0.062), 0.036, 0.052, 0.105, 38.0, m["polymer"], m["grip_tex"], grooves=2)
    add_trigger_guard("TrigGuard", -0.012, -0.018, 0.062, 0.030, 0.017, m["dark_steel"])
    add_box("Trigger", (0.0, -0.022, -0.028), (0.007, 0.009, 0.022), m["chrome"], rot=(math.radians(-16), 0, 0), bevel=0.001)
    add_box("Magazine", (0.0, 0.088, -0.016), (0.028, 0.064, 0.012), m["brass"], bevel=0.002)
    add_box("FrontBead", (0.0, 0.680, 0.058), (0.008, 0.010, 0.010), m["tritium"], bevel=0.001)
    add_weapon_points(
        muzzle=(0.0, 0.715, 0.034),
        eject=(0.034, 0.072, 0.022),
        r_grip=(0.010, -0.082, -0.046),
        l_grip=(-0.016, 0.295, -0.022),
        bolt_grab=(-0.016, 0.295, -0.022),
    )
    export_glb("nova.glb")


def build_knife():
    clear_scene()
    m = std_mats()
    # Recurve drop-point tactical combat knife with fuller groove & spine serrations
    add_extruded_poly("Blade", [
        (0.030, 0.015), (0.145, 0.018), (0.205, 0.014), (0.272, 0.002),
        (0.228, -0.019), (0.140, -0.016), (0.042, -0.024)
    ], 0.0065, m["blade"], bevel=0.0022, segs=2)
    add_box("BladeFuller", (0.0, 0.118, 0.003), (0.0072, 0.118, 0.0045), m["dark_steel"], bevel=0.0008, segs=1)
    for si in range(5):
        add_box(f"SpineTooth_{si}", (0.0, 0.058 + si * 0.012, 0.018), (0.006, 0.006, 0.006), m["steel"], rot=(math.radians(28), 0, 0), bevel=0.0005, segs=1)
    add_box("Guard", (0.0, 0.032, -0.004), (0.024, 0.018, 0.068), m["dark_steel"], bevel=0.003)
    add_finger_grip("Handle", (0.0, -0.042, -0.008), 0.026, 0.138, 0.038, -8.0, m["polymer"], m["grip_tex"], grooves=4)
    add_cyl("PommelRing", (0.0, -0.122, -0.020), 0.018, 0.018, m["dark_steel"], rot=(0, math.radians(90), 0), verts=16)
    add_cyl("PommelHole", (0.0, -0.122, -0.020), 0.009, 0.020, m["bore"], rot=(0, math.radians(90), 0), verts=12)
    add_weapon_points(
        muzzle=(0.0, 0.275, 0.002),
        eject=None,
        r_grip=(0.010, -0.036, -0.008),
        l_grip=None,
        bolt_grab=None,
    )
    export_glb("knife.glb")


def main():
    print("Rebuilding 13 sculpted box-UV weapon GLBs (no baked hands)...")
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
    if "--include-props" in sys.argv:
        print("Skipping c4/grenade overwrite (preserve C4 LCD texture).")
    print("ALL 13 WEAPON GLBS BUILT!")


if __name__ == "__main__":
    main()
