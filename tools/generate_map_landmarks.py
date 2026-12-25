"""Generate crisp, mobile-friendly low-poly 3D landmark GLBs for Dust II, Inferno, and Vertigo.
Run with: blender --background --python tools/generate_map_landmarks.py
All geometry is 100% original procedural architecture/props designed for Godot 4.5 GL Compatibility.
"""
import math
import os
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler

OUT_DIR = "/home/antigravity/sefaydwn/strike-flame/assets/props"
os.makedirs(OUT_DIR, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name, color, roughness=0.75, metallic=0.0, emission=None, emission_strength=0.0):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if emission and emission_strength > 0.0:
        bsdf.inputs["Emission Color"].default_value = (*emission, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def add_mesh_obj(name, bm, mat):
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    return obj


def add_box_bm(bm, center, size, rot_euler=(0, 0, 0)):
    mat = Matrix.Translation(center) @ Euler(rot_euler).to_matrix().to_4x4() @ Matrix.Diagonal((*size, 1.0))
    bmesh.ops.create_cube(bm, size=1.0, matrix=mat)


def add_cyl_bm(bm, center, r_bot, r_top, depth, segs=12, rot_euler=(0, 0, 0)):
    mat = Matrix.Translation(center) @ Euler(rot_euler).to_matrix().to_4x4()
    bmesh.ops.create_cone(
        bm,
        cap_ends=True,
        cap_tris=False,
        segments=segs,
        radius1=r_bot,
        radius2=r_top,
        depth=depth,
        matrix=mat,
    )


def export_glb(filename):
    path = os.path.join(OUT_DIR, filename)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True)
    tris = sum(
        sum(max(0, len(p.vertices) - 2) for p in obj.data.polygons)
        for obj in bpy.context.scene.objects
        if obj.type == "MESH"
    )
    print(f"GENERATED {filename}: {tris} tris ({os.path.getsize(path) // 1024} KB)")


def build_inferno_fountain():
    clear_scene()
    stone = make_mat("FountainStone", (0.56, 0.52, 0.46), 0.85, 0.0)
    stone_dark = make_mat("FountainTrim", (0.38, 0.35, 0.31), 0.88, 0.0)
    water = make_mat("FountainWater", (0.14, 0.46, 0.58), 0.14, 0.25, (0.12, 0.45, 0.56), 0.25)

    bm_s = bmesh.new()
    # Octagonal stepped outer curb
    add_cyl_bm(bm_s, (0, 0, 0.10), 2.35, 2.28, 0.20, 8)
    add_cyl_bm(bm_s, (0, 0, 0.46), 1.98, 2.02, 0.54, 8)
    # 8 rim coping walls around basin edge
    for i in range(8):
        ang = i * (math.pi / 4.0) + math.pi / 8.0
        cx = math.cos(ang) * 1.85
        cy = math.sin(ang) * 1.85
        add_box_bm(bm_s, (cx, cy, 0.72), (0.36, 1.56, 0.24), (0, 0, ang))
    # Fluted central pedestal + tiered bowls
    add_cyl_bm(bm_s, (0, 0, 0.90), 0.50, 0.36, 0.85, 8)
    add_cyl_bm(bm_s, (0, 0, 1.38), 0.36, 0.98, 0.26, 10)
    add_cyl_bm(bm_s, (0, 0, 1.72), 0.26, 0.20, 0.52, 8)
    add_cyl_bm(bm_s, (0, 0, 2.02), 0.22, 0.54, 0.18, 10)
    add_cyl_bm(bm_s, (0, 0, 2.22), 0.14, 0.05, 0.26, 8)
    add_mesh_obj("FountainStoneBody", bm_s, stone)

    bm_t = bmesh.new()
    add_cyl_bm(bm_t, (0, 0, 0.22), 2.15, 2.15, 0.06, 8)
    add_cyl_bm(bm_t, (0, 0, 1.50), 1.02, 1.00, 0.07, 10)
    add_mesh_obj("FountainTrim", bm_t, stone_dark)

    bm_w = bmesh.new()
    add_cyl_bm(bm_w, (0, 0, 0.68), 1.74, 1.74, 0.06, 8)
    add_cyl_bm(bm_w, (0, 0, 1.48), 0.86, 0.86, 0.05, 10)
    add_mesh_obj("FountainWater", bm_w, water)
    export_glb("inferno_fountain.glb")


def build_dust2_palm():
    clear_scene()
    bark = make_mat("PalmBark", (0.36, 0.26, 0.17), 0.92, 0.0)
    leaf = make_mat("PalmLeaf", (0.20, 0.36, 0.15), 0.72, 0.0)

    bm_t = bmesh.new()
    seg_h = 0.78
    x_off = 0.0
    for i in range(9):
        t = i / 8.0
        r1 = 0.26 * (1.0 - t * 0.45)
        r2 = 0.22 * (1.0 - t * 0.45)
        tilt = math.radians(4.0 + i * 1.4)
        add_cyl_bm(bm_t, (x_off, 0, i * seg_h + seg_h * 0.5), r1, r2, seg_h + 0.06, 7, (0, tilt, 0))
        x_off += math.sin(tilt) * seg_h * 0.75
    add_mesh_obj("PalmTrunk", bm_t, bark)

    top = Vector((x_off, 0, 9 * seg_h))
    bm_l = bmesh.new()
    for ring, count, length, pitch in [(0, 7, 2.7, 0.25), (1, 6, 2.0, 0.65), (2, 4, 1.25, 1.05)]:
        for i in range(count):
            ang = (i / count) * math.tau + ring * 0.5
            # 3 arched blade segments per frond
            pos = top.copy()
            for s in range(3):
                sl = length / 3.0
                w = (0.58 - s * 0.14) if ring < 2 else 0.38
                cur_pitch = pitch - s * 0.36
                dx = math.cos(ang) * math.cos(cur_pitch) * sl
                dy = math.sin(ang) * math.cos(cur_pitch) * sl
                dz = math.sin(cur_pitch) * sl
                mid = pos + Vector((dx, dy, dz)) * 0.5
                add_box_bm(bm_l, mid, (sl * 1.05, w, 0.06), (0, -cur_pitch, ang))
                pos = pos + Vector((dx, dy, dz))
    add_mesh_obj("PalmFronds", bm_l, leaf)
    export_glb("dust2_palm.glb")


def build_inferno_cypress():
    clear_scene()
    bark = make_mat("CypressBark", (0.28, 0.20, 0.14), 0.92, 0.0)
    foliage = make_mat("CypressLeaf", (0.14, 0.26, 0.13), 0.80, 0.0)
    foliage2 = make_mat("CypressLeafTop", (0.19, 0.32, 0.16), 0.78, 0.0)

    bm_t = bmesh.new()
    add_cyl_bm(bm_t, (0, 0, 1.4), 0.22, 0.14, 2.8, 7)
    add_mesh_obj("CypressTrunk", bm_t, bark)

    bm_f = bmesh.new()
    tiers = [
        (1.9, 0.92, 0.98, 1.5),
        (3.1, 0.98, 0.86, 1.7),
        (4.4, 0.88, 0.68, 1.8),
        (5.7, 0.68, 0.44, 1.7),
        (6.8, 0.44, 0.08, 1.4),
    ]
    for z, r1, r2, h in tiers:
        add_cyl_bm(bm_f, (0, 0, z), r1, r2, h, 8, (0, 0, z * 0.3))
    add_mesh_obj("CypressFoliage", bm_f, foliage)

    bm_f2 = bmesh.new()
    for i in range(5):
        ang = i * math.tau / 5.0
        add_cyl_bm(bm_f2, (math.cos(ang) * 0.36, math.sin(ang) * 0.36, 3.6 + (i % 2) * 0.9), 0.48, 0.22, 1.3, 6)
    add_mesh_obj("CypressHighlight", bm_f2, foliage2)
    export_glb("inferno_cypress.glb")


def build_sandbag_stack():
    clear_scene()
    burlap = make_mat("BurlapBag", (0.58, 0.48, 0.34), 0.92, 0.0)
    burlap_d = make_mat("BurlapDark", (0.46, 0.38, 0.26), 0.95, 0.0)

    bm1 = bmesh.new()
    bm2 = bmesh.new()
    for row in range(4):
        n = 4 if row % 2 == 0 else 3
        z = 0.14 + row * 0.23
        off = 0.0 if row % 2 == 0 else 0.32
        for i in range(n):
            x = (i - (n - 1) * 0.5) * 0.68
            y = (0.14 if row % 2 == 0 else -0.04) + (0.04 if i % 2 == 0 else -0.04)
            target = bm1 if (row + i) % 2 == 0 else bm2
            mat = Matrix.Translation((x, y, z)) @ Euler((0, 0, 0.05 * ((i + row) % 3 - 1))).to_matrix().to_4x4() @ Matrix.Diagonal((0.66, 0.38, 0.24, 1.0))
            bmesh.ops.create_cube(target, size=1.0, matrix=mat)
    for bm in (bm1, bm2):
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=0.06, segments=1, affect="EDGES", clamp_overlap=True)
    add_mesh_obj("SandbagsLight", bm1, burlap)
    add_mesh_obj("SandbagsDark", bm2, burlap_d)
    export_glb("sandbag_stack.glb")


def build_flatbed_truck():
    clear_scene()
    body_mat = make_mat("TruckPaint", (0.28, 0.34, 0.38), 0.55, 0.25)
    bed_mat = make_mat("TruckWood", (0.44, 0.31, 0.19), 0.86, 0.0)
    dark_mat = make_mat("TruckSteel", (0.14, 0.16, 0.18), 0.72, 0.45)
    glass = make_mat("TruckGlass", (0.22, 0.36, 0.46), 0.12, 0.65)
    canvas = make_mat("TruckCanvas", (0.52, 0.46, 0.34), 0.90, 0.0)

    bm_b = bmesh.new()
    # Cab + hood + bumpers
    add_box_bm(bm_b, (0, 1.65, 1.32), (2.10, 1.70, 1.55))
    add_box_bm(bm_b, (0, 2.85, 0.96), (2.02, 0.95, 0.82))
    add_mesh_obj("TruckCab", bm_b, body_mat)

    bm_g = bmesh.new()
    add_box_bm(bm_g, (0, 2.48, 1.68), (1.82, 0.10, 0.68), (-0.18, 0, 0))
    add_box_bm(bm_g, (-1.04, 1.75, 1.68), (0.06, 1.10, 0.58))
    add_box_bm(bm_g, (1.04, 1.75, 1.68), (0.06, 1.10, 0.58))
    add_mesh_obj("TruckGlass", bm_g, glass)

    bm_w = bmesh.new()
    add_box_bm(bm_w, (0, -0.85, 1.05), (2.22, 3.30, 0.24))
    add_box_bm(bm_w, (-1.06, -0.85, 1.48), (0.12, 3.30, 0.68))
    add_box_bm(bm_w, (1.06, -0.85, 1.48), (0.12, 3.30, 0.68))
    add_box_bm(bm_w, (0, -2.44, 1.48), (2.22, 0.12, 0.68))
    add_mesh_obj("TruckBed", bm_w, bed_mat)

    bm_c = bmesh.new()
    add_box_bm(bm_c, (0, -0.55, 2.28), (2.12, 2.65, 1.02))
    bmesh.ops.bevel(bm_c, geom=bm_c.edges[:], offset=0.14, segments=1, affect="EDGES", clamp_overlap=True)
    add_mesh_obj("TruckCargo", bm_c, canvas)

    bm_d = bmesh.new()
    add_box_bm(bm_d, (0, 0.2, 0.68), (1.75, 5.2, 0.36))
    add_box_bm(bm_d, (0, 3.35, 0.56), (2.16, 0.26, 0.28))
    for wx in (-1.02, 1.02):
        for wy in (2.15, -1.25):
            add_cyl_bm(bm_d, (wx, wy, 0.50), 0.50, 0.50, 0.34, 12, (0, math.pi / 2.0, 0))
    add_mesh_obj("TruckChassis", bm_d, dark_mat)
    export_glb("flatbed_truck.glb")


def build_vertigo_crane():
    clear_scene()
    yellow = make_mat("CraneYellow", (0.86, 0.62, 0.10), 0.48, 0.35)
    steel = make_mat("CraneSteel", (0.20, 0.24, 0.28), 0.55, 0.65)
    cab_glass = make_mat("CraneGlass", (0.25, 0.55, 0.72), 0.12, 0.55)

    bm_y = bmesh.new()
    # Mast lattice (4 corner posts + cross struts) up 26m
    for px in (-0.9, 0.9):
        for py in (-0.9, 0.9):
            add_box_bm(bm_y, (px, py, 13.0), (0.22, 0.22, 26.0))
    for z in range(2, 26, 3):
        add_box_bm(bm_y, (0, -0.9, z), (1.9, 0.14, 0.14))
        add_box_bm(bm_y, (0, 0.9, z), (1.9, 0.14, 0.14))
        add_box_bm(bm_y, (-0.9, 0, z), (0.14, 1.9, 0.14))
        add_box_bm(bm_y, (0.9, 0, z), (0.14, 1.9, 0.14))
        add_box_bm(bm_y, (0, -0.9, z + 1.5), (2.4, 0.10, 0.10), (0, 0.78, 0))
        add_box_bm(bm_y, (0, 0.9, z + 1.5), (2.4, 0.10, 0.10), (0, -0.78, 0))
    # Horizontal jib boom (+X 24m, counter-jib -X 9m)
    for py in (-0.7, 0.7):
        add_box_bm(bm_y, (7.5, py, 26.0), (33.0, 0.20, 0.20))
    add_box_bm(bm_y, (7.5, 0, 27.6), (33.0, 0.22, 0.22))
    for x in range(-8, 24, 3):
        add_box_bm(bm_y, (x, -0.7, 26.8), (0.14, 0.14, 1.7), (0, 0.32 if x % 6 == 0 else -0.32, 0))
        add_box_bm(bm_y, (x, 0.7, 26.8), (0.14, 0.14, 1.7), (0, -0.32 if x % 6 == 0 else 0.32, 0))
    # Apex spire + cab frame
    add_box_bm(bm_y, (0, 0, 29.8), (0.65, 0.65, 4.4))
    add_box_bm(bm_y, (1.4, 1.5, 25.0), (1.8, 1.5, 2.1))
    add_mesh_obj("CraneBody", bm_y, yellow)

    bm_s = bmesh.new()
    # Counterweight concrete blocks
    add_box_bm(bm_s, (-7.8, 0, 26.4), (3.4, 2.1, 1.8))
    # Stay cables + trolley + hook cable
    add_box_bm(bm_s, (10.5, 0, 29.5), (22.0, 0.08, 0.08), (0, 0.21, 0))
    add_box_bm(bm_s, (-4.2, 0, 29.5), (9.2, 0.08, 0.08), (0, -0.45, 0))
    add_box_bm(bm_s, (14.5, 0, 25.5), (1.4, 1.3, 0.5))
    add_box_bm(bm_s, (14.5, 0, 19.5), (0.08, 0.08, 11.8))
    add_box_bm(bm_s, (14.5, 0, 13.5), (0.6, 0.6, 0.8))
    add_mesh_obj("CraneSteel", bm_s, steel)

    bm_g = bmesh.new()
    add_box_bm(bm_g, (2.32, 1.5, 25.15), (0.10, 1.25, 1.35))
    add_mesh_obj("CraneCabGlass", bm_g, cab_glass)
    export_glb("vertigo_crane.glb")


def build_market_cart():
    clear_scene()
    wood = make_mat("CartWood", (0.46, 0.30, 0.16), 0.86, 0.0)
    iron = make_mat("CartIron", (0.16, 0.17, 0.19), 0.68, 0.55)
    crate = make_mat("CartCrate", (0.62, 0.45, 0.26), 0.84, 0.0)

    bm_w = bmesh.new()
    add_box_bm(bm_w, (0, 0, 0.72), (1.35, 2.05, 0.12))
    add_box_bm(bm_w, (-0.62, 0, 0.98), (0.10, 2.05, 0.46))
    add_box_bm(bm_w, (0.62, 0, 0.98), (0.10, 2.05, 0.46))
    add_box_bm(bm_w, (0, -0.98, 0.98), (1.32, 0.10, 0.46))
    add_box_bm(bm_w, (-0.52, 1.45, 0.66), (0.09, 1.15, 0.09))
    add_box_bm(bm_w, (0.52, 1.45, 0.66), (0.09, 1.15, 0.09))
    add_mesh_obj("CartWood", bm_w, wood)

    bm_i = bmesh.new()
    for sx in (-0.76, 0.76):
        add_cyl_bm(bm_i, (sx, -0.25, 0.48), 0.48, 0.48, 0.12, 12, (0, math.pi / 2.0, 0))
    add_box_bm(bm_i, (0, -0.25, 0.48), (1.60, 0.10, 0.10))
    add_mesh_obj("CartIron", bm_i, iron)

    bm_c = bmesh.new()
    add_box_bm(bm_c, (-0.18, -0.35, 1.05), (0.68, 0.72, 0.56), (0, 0, 0.12))
    add_box_bm(bm_c, (0.18, 0.42, 0.98), (0.60, 0.64, 0.44), (0, 0, -0.08))
    add_mesh_obj("CartCrates", bm_c, crate)
    export_glb("market_cart.glb")


def build_ac_unit():
    clear_scene()
    casing = make_mat("ACCasing", (0.76, 0.74, 0.69), 0.72, 0.15)
    dark = make_mat("ACGrille", (0.14, 0.16, 0.18), 0.65, 0.55)
    bm_c = bmesh.new()
    add_box_bm(bm_c, (0, 0, 0.36), (0.94, 0.38, 0.66))
    add_box_bm(bm_c, (-0.36, 0, 0.03), (0.10, 0.44, 0.06))
    add_box_bm(bm_c, (0.36, 0, 0.03), (0.10, 0.44, 0.06))
    add_mesh_obj("ACBody", bm_c, casing)
    bm_g = bmesh.new()
    add_cyl_bm(bm_g, (-0.12, -0.195, 0.36), 0.24, 0.24, 0.04, 14, (math.pi / 2.0, 0, 0))
    for k in range(4):
        add_box_bm(bm_g, (0.28, -0.195, 0.20 + k * 0.10), (0.24, 0.03, 0.04))
    add_mesh_obj("ACGrille", bm_g, dark)
    export_glb("ac_unit.glb")


def build_oil_barrel():
    clear_scene()
    paint = make_mat("BarrelRed", (0.62, 0.16, 0.12), 0.52, 0.42)
    rim = make_mat("BarrelSteel", (0.24, 0.26, 0.29), 0.48, 0.78)
    bm_b = bmesh.new()
    add_cyl_bm(bm_b, (0, 0, 0.45), 0.30, 0.30, 0.90, 14)
    add_mesh_obj("BarrelBody", bm_b, paint)
    bm_r = bmesh.new()
    for rz in (0.04, 0.30, 0.60, 0.86):
        add_cyl_bm(bm_r, (0, 0, rz), 0.316, 0.316, 0.045, 14)
    add_cyl_bm(bm_r, (0.14, 0.06, 0.91), 0.04, 0.04, 0.04, 8)
    add_mesh_obj("BarrelRims", bm_r, rim)
    export_glb("oil_barrel.glb")


def build_traffic_cone():
    clear_scene()
    orange = make_mat("ConeOrange", (0.94, 0.34, 0.05), 0.52, 0.0)
    stripe = make_mat("ConeWhite", (0.94, 0.95, 0.96), 0.35, 0.1)
    base = make_mat("ConeBase", (0.10, 0.11, 0.12), 0.82, 0.0)
    bm_o = bmesh.new()
    add_cyl_bm(bm_o, (0, 0, 0.36), 0.16, 0.045, 0.66, 10)
    add_mesh_obj("ConeBody", bm_o, orange)
    bm_s = bmesh.new()
    add_cyl_bm(bm_s, (0, 0, 0.46), 0.125, 0.095, 0.13, 10)
    add_mesh_obj("ConeStripe", bm_s, stripe)
    bm_b = bmesh.new()
    add_box_bm(bm_b, (0, 0, 0.025), (0.38, 0.38, 0.05))
    add_mesh_obj("ConeBase", bm_b, base)
    export_glb("traffic_cone.glb")


def build_floodlight_tripod():
    clear_scene()
    yellow = make_mat("LampYellow", (0.92, 0.68, 0.10), 0.45, 0.35)
    steel = make_mat("LampSteel", (0.18, 0.21, 0.24), 0.55, 0.72)
    lens = make_mat("LampGlow", (1.0, 0.95, 0.82), 0.12, 0.0, (1.0, 0.90, 0.66), 2.4)
    bm_s = bmesh.new()
    add_cyl_bm(bm_s, (0, 0, 1.15), 0.035, 0.03, 1.65, 8)
    for i in range(3):
        ang = i * math.tau / 3.0
        add_box_bm(bm_s, (math.cos(ang) * 0.28, math.sin(ang) * 0.28, 0.32), (0.68, 0.04, 0.04), (0, 0.92, ang))
    add_box_bm(bm_s, (0, 0, 1.98), (0.72, 0.05, 0.05))
    add_mesh_obj("LampStand", bm_s, steel)
    bm_y = bmesh.new()
    add_box_bm(bm_y, (-0.22, 0, 2.12), (0.28, 0.16, 0.22))
    add_box_bm(bm_y, (0.22, 0, 2.12), (0.28, 0.16, 0.22))
    add_mesh_obj("LampHeads", bm_y, yellow)
    bm_l = bmesh.new()
    add_box_bm(bm_l, (-0.22, -0.088, 2.12), (0.22, 0.02, 0.16))
    add_box_bm(bm_l, (0.22, -0.088, 2.12), (0.22, 0.02, 0.16))
    add_mesh_obj("LampLenses", bm_l, lens)
    export_glb("floodlight_tripod.glb")


def build_dust2_minaret():
    clear_scene()
    sand = make_mat("TowerSand", (0.76, 0.65, 0.49), 0.88, 0.0)
    trim = make_mat("TowerTrim", (0.58, 0.47, 0.34), 0.86, 0.0)
    dome = make_mat("TowerDome", (0.24, 0.44, 0.48), 0.48, 0.35)
    bm_s = bmesh.new()
    add_box_bm(bm_s, (0, 0, 5.0), (4.6, 4.6, 10.0))
    add_cyl_bm(bm_s, (0, 0, 15.5), 1.65, 1.35, 12.0, 10)
    add_cyl_bm(bm_s, (0, 0, 23.0), 1.20, 1.05, 4.0, 10)
    add_mesh_obj("MinaretBody", bm_s, sand)
    bm_t = bmesh.new()
    add_box_bm(bm_t, (0, 0, 10.1), (5.2, 5.2, 0.7))
    add_cyl_bm(bm_t, (0, 0, 21.2), 2.15, 2.05, 0.6, 10)
    add_mesh_obj("MinaretTrim", bm_t, trim)
    bm_d = bmesh.new()
    add_cyl_bm(bm_d, (0, 0, 26.2), 1.25, 0.15, 3.2, 12)
    add_cyl_bm(bm_d, (0, 0, 28.4), 0.08, 0.04, 1.8, 6)
    add_mesh_obj("MinaretDome", bm_d, dome)
    export_glb("dust2_minaret.glb")


def build_inferno_belltower():
    clear_scene()
    stucco = make_mat("BellStucco", (0.80, 0.67, 0.50), 0.86, 0.0)
    tile = make_mat("BellTile", (0.64, 0.28, 0.18), 0.78, 0.0)
    bronze = make_mat("BellBronze", (0.36, 0.28, 0.16), 0.42, 0.72)
    bm_w = bmesh.new()
    add_box_bm(bm_w, (0, 0, 9.0), (5.2, 5.2, 18.0))
    # 4 corner belfry piers around open bell arch chamber
    for px in (-1.9, 1.9):
        for py in (-1.9, 1.9):
            add_box_bm(bm_w, (px, py, 20.5), (1.3, 1.3, 5.2))
    add_mesh_obj("BellTowerBody", bm_w, stucco)
    bm_r = bmesh.new()
    add_cyl_bm(bm_r, (0, 0, 24.4), 3.9, 0.25, 3.4, 4, (0, 0, math.pi / 4.0))
    add_box_bm(bm_r, (0, 0, 18.0), (5.8, 5.8, 0.55))
    add_mesh_obj("BellTowerRoof", bm_r, tile)
    bm_b = bmesh.new()
    add_cyl_bm(bm_b, (0, 0, 20.2), 1.05, 0.55, 1.6, 10)
    add_mesh_obj("BellBronze", bm_b, bronze)
    export_glb("inferno_belltower.glb")


def build_vertigo_banner():
    clear_scene()
    steel = make_mat("GantrySteel", (0.20, 0.24, 0.28), 0.52, 0.72)
    y_mat = make_mat("GantryYellow", (0.92, 0.68, 0.10), 0.55, 0.12)
    d_mat = make_mat("GantryDark", (0.12, 0.15, 0.18), 0.78, 0.10)
    bm_s = bmesh.new()
    add_box_bm(bm_s, (-2.8, 0, 2.2), (0.22, 0.22, 4.4))
    add_box_bm(bm_s, (2.8, 0, 2.2), (0.22, 0.22, 4.4))
    add_box_bm(bm_s, (0, 0, 4.2), (6.0, 0.18, 0.22))
    add_box_bm(bm_s, (0, 0, 2.8), (6.0, 0.18, 0.18))
    add_mesh_obj("GantryFrame", bm_s, steel)
    bm_y = bmesh.new()
    add_box_bm(bm_y, (0, 0, 3.5), (5.2, 0.08, 1.15))
    add_mesh_obj("GantrySign", bm_y, y_mat)
    bm_d = bmesh.new()
    for i in range(5):
        add_box_bm(bm_d, (-2.0 + i * 1.0, -0.05, 3.5), (0.36, 0.04, 1.12), (0, 0.42, 0))
    add_mesh_obj("GantryStripes", bm_d, d_mat)
    export_glb("vertigo_banner.glb")


if __name__ == "__main__":
    build_inferno_fountain()
    build_dust2_palm()
    build_inferno_cypress()
    build_sandbag_stack()
    build_flatbed_truck()
    build_vertigo_crane()
    build_market_cart()
    build_ac_unit()
    build_oil_barrel()
    build_traffic_cone()
    build_floodlight_tripod()
    build_dust2_minaret()
    build_inferno_belltower()
    build_vertigo_banner()
