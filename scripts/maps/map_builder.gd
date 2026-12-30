extends Node3D
class_name MapBuilder
## Shared PBR material factory, multi-elevation architectural builders (angled walls,
## sloped ramps, smooth-collision stairs, curved arches, detailed buildings with pitched
## roofs/windows/balconies, awnings, lanterns), Poly Haven + Blender prop loader,
## polygon radar geometry registry, and NavigationRegion3D baker.

var map_id: String = "sandstone"
var map_bounds := Rect2(-44.0, -44.0, 88.0, 88.0)
var alpha_spawns: Array[Vector3] = [] # CT / Defend side
var bravo_spawns: Array[Vector3] = [] # T / Attack side
var alpha_yaw: float = PI
var bravo_yaw: float = 0.0
var site_a := Vector3(-20.0, 0.0, -18.0)
var site_b := Vector3(20.0, 0.0, -18.0)
var single_site: bool = false
var has_bombsites: bool = true
var radar_walls: Array[Rect2] = []
var radar_polys: Array = [] # Array of PackedVector2Array for angled walls & buildings
var radar_floors: Array = [] # Array of {poly: PackedVector2Array, color: Color} for walkways/ramps
var nav_region: NavigationRegion3D
var geometry_root: Node3D
var decor_root: Node3D

var _mat_cache: Dictionary = {}
var _prop_cache: Dictionary = {}
var _spawn_cache: Dictionary = {}
var _spawn_cache_navigation_iteration: int = -1
var _pre_bake_iteration: int = 0
var _clearance_cap: CapsuleShape3D = null
var _clearance_query: PhysicsShapeQueryParameters3D = null
var _playable_boundary_added: bool = false

func _init() -> void:
	nav_region = NavigationRegion3D.new()
	nav_region.name = "NavRegion"
	geometry_root = Node3D.new()
	geometry_root.name = "LevelGeometry"
	decor_root = Node3D.new()
	decor_root.name = "Decor"

func setup_roots() -> void:
	add_to_group("tactical_map")
	add_child(nav_region)
	nav_region.add_child(geometry_root)
	add_child(decor_root)
	if is_instance_valid(GameSettings) and not GameSettings.settings_changed.is_connected(apply_visual_settings):
		GameSettings.settings_changed.connect(apply_visual_settings)

func make_pbr(tex_name: String, tint: Color = Color.WHITE, tile_scale: float = 0.28, roughness_mult: float = 1.0, metallic: float = 0.0, normal_scale: float = 0.85) -> StandardMaterial3D:
	var key: String = "%s_%s_%.3f_%.3f_%.3f_%.3f" % [tex_name, tint.to_html(), tile_scale, roughness_mult, metallic, normal_scale]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.metallic = metallic
	mat.roughness = clampf(roughness_mult, 0.05, 1.0)
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3(tile_scale, tile_scale, tile_scale)
	var alb_path: String = "res://assets/textures/%s_albedo.jpg" % tex_name
	var nrm_path: String = "res://assets/textures/%s_normal.jpg" % tex_name
	var rgh_path: String = "res://assets/textures/%s_rough.jpg" % tex_name
	if ResourceLoader.exists(alb_path):
		mat.albedo_texture = ResourceLoader.load(alb_path)
	if ResourceLoader.exists(nrm_path):
		mat.normal_enabled = true
		mat.normal_texture = ResourceLoader.load(nrm_path)
		mat.normal_scale = normal_scale
		mat.set_meta("has_nrm", true)
	if ResourceLoader.exists(rgh_path):
		mat.roughness_texture = ResourceLoader.load(rgh_path)
	_mat_cache[key] = mat
	return mat

func make_textured_solid(color: Color, kind: String = "fabric", tile_scale: float = 0.65, roughness: float = 0.84, metallic: float = 0.0) -> StandardMaterial3D:
	var key: String = "TS_%s_%s_%.2f_%.2f_%.2f" % [color.to_html(), kind, tile_scale, roughness, metallic]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.albedo_texture = SkinVisuals.get_surface_texture(kind)
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3(tile_scale, tile_scale, tile_scale)
	mat.roughness = roughness
	mat.metallic = metallic
	_mat_cache[key] = mat
	return mat

func make_solid(color: Color, roughness: float = 0.72, metallic: float = 0.0, emission: Color = Color.BLACK, emission_energy: float = 0.0) -> StandardMaterial3D:
	var key: String = "S_%s_%.3f_%.3f_%s_%.3f" % [color.to_html(), roughness, metallic, emission.to_html(), emission_energy]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	if emission_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emission
		mat.emission_energy_multiplier = emission_energy
	_mat_cache[key] = mat
	return mat

func apply_visual_settings() -> void:
	var q: int = GameSettings.graphics_quality if is_instance_valid(GameSettings) else 2
	var td: int = GameSettings.texture_detail if is_instance_valid(GameSettings) else 2
	var ed: int = GameSettings.effect_detail if is_instance_valid(GameSettings) else 2

	var sun := get_node_or_null("SunLight") as DirectionalLight3D
	if is_instance_valid(sun):
		sun.shadow_enabled = (q >= 1)
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		sun.directional_shadow_max_distance = 44.0 if q >= 2 else 30.0

	var we := get_node_or_null("WorldEnv") as WorldEnvironment
	if is_instance_valid(we) and we.environment != null:
		we.environment.fog_enabled = (q >= 1)
		we.environment.glow_enabled = false

	if is_instance_valid(decor_root):
		for child in decor_root.get_children():
			if child is CPUParticles3D:
				var cp := child as CPUParticles3D
				cp.emitting = (ed >= 1)
				cp.visible = (ed >= 1)
			elif child is OmniLight3D:
				(child as OmniLight3D).visible = (q >= 1)

	var tf: BaseMaterial3D.TextureFilter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC if td >= 2 else BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for v in _mat_cache.values():
		if v is StandardMaterial3D:
			var sm := v as StandardMaterial3D
			sm.texture_filter = tf
			if sm.has_meta("has_nrm"):
				sm.normal_enabled = (td >= 1)

	# Also apply texture filter to embedded GLB map materials (e.g. SandstoneMap)
	for root_n in [geometry_root, decor_root]:
		if not is_instance_valid(root_n):
			continue
		for mi_raw in root_n.find_children("*", "MeshInstance3D", true, false):
			var mi := mi_raw as MeshInstance3D
			if mi == null or mi.mesh == null:
				continue
			for si in range(mi.mesh.get_surface_count()):
				var mat: Material = mi.get_surface_override_material(si)
				if mat == null:
					mat = mi.mesh.surface_get_material(si)
				if mat is StandardMaterial3D:
					var sm2 := mat as StandardMaterial3D
					sm2.texture_filter = tf
					if sm2.normal_texture != null and not sm2.has_meta("has_nrm"):
						sm2.set_meta("has_nrm", true)
					if sm2.has_meta("has_nrm"):
						sm2.normal_enabled = (td >= 1)

func add_radar_floor_rect(center_xz: Vector2, size_xz: Vector2, col: Color) -> void:
	var hw: float = size_xz.x * 0.5
	var hd: float = size_xz.y * 0.5
	var poly := PackedVector2Array([
		center_xz + Vector2(-hw, -hd),
		center_xz + Vector2(hw, -hd),
		center_xz + Vector2(hw, hd),
		center_xz + Vector2(-hw, hd),
	])
	radar_floors.append({"poly": poly, "color": col})

func add_radar_quad(p1: Vector2, p2: Vector2, half_width: float, is_floor: bool = false, col: Color = Color(0.55, 0.65, 0.74, 0.45)) -> void:
	var dir: Vector2 = p2 - p1
	if dir.length_squared() < 0.001:
		return
	var perp: Vector2 = Vector2(-dir.y, dir.x).normalized() * half_width
	var poly := PackedVector2Array([p1 + perp, p2 + perp, p2 - perp, p1 - perp])
	if is_floor:
		radar_floors.append({"poly": poly, "color": col})
	else:
		radar_polys.append(poly)

func add_box(node_name: String, center: Vector3, size: Vector3, mat: Material, collide: bool = true, add_to_radar: bool = false, cast_shadow: bool = true, rot_deg: Vector3 = Vector3.ZERO) -> Node3D:
	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = node_name
	var box := BoxMesh.new()
	box.size = size
	mesh_inst.mesh = box
	mesh_inst.material_override = mat
	mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	if collide:
		var body := StaticBody3D.new()
		body.name = node_name + "_Body"
		body.position = center
		body.rotation_degrees = rot_deg
		body.collision_layer = 1
		body.collision_mask = 1
		body.add_child(mesh_inst)
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		col.shape = shape
		body.add_child(col)
		geometry_root.add_child(body)
		if add_to_radar and size.y >= 1.1:
			if absf(rot_deg.y) < 1.0:
				radar_walls.append(Rect2(center.x - size.x * 0.5, center.z - size.z * 0.5, size.x, size.z))
			else:
				var rad: float = deg_to_rad(rot_deg.y)
				var ax: Vector2 = Vector2(cos(rad), -sin(rad)) * (size.x * 0.5)
				var az: Vector2 = Vector2(sin(rad), cos(rad)) * (size.z * 0.5)
				var c2 := Vector2(center.x, center.z)
				radar_polys.append(PackedVector2Array([c2 - ax - az, c2 + ax - az, c2 + ax + az, c2 - ax + az]))
		return body
	else:
		mesh_inst.position = center
		mesh_inst.rotation_degrees = rot_deg
		decor_root.add_child(mesh_inst)
		return mesh_inst

func add_wall(node_name: String, x1: float, z1: float, x2: float, z2: float, height: float, mat: Material, trim_mat: Material = null, y_base: float = 0.0) -> void:
	var cx: float = (x1 + x2) * 0.5
	var cz: float = (z1 + z2) * 0.5
	var sx: float = maxf(absf(x2 - x1), 0.15)
	var sz: float = maxf(absf(z2 - z1), 0.15)
	add_box(node_name, Vector3(cx, y_base + height * 0.5, cz), Vector3(sx, height, sz), mat, true, true)
	if trim_mat != null:
		add_box(node_name + "_Cap", Vector3(cx, y_base + height + 0.12, cz), Vector3(sx + 0.18, 0.24, sz + 0.18), trim_mat, false, false, true)
		add_box(node_name + "_Plinth", Vector3(cx, y_base + 0.22, cz), Vector3(sx + 0.10, 0.44, sz + 0.10), trim_mat, false, false, false)

func add_angled_wall(node_name: String, p1: Vector2, p2: Vector2, thickness: float, height: float, mat: Material, trim_mat: Material = null, y_base: float = 0.0, add_radar: bool = true) -> void:
	var delta: Vector2 = p2 - p1
	var length: float = delta.length()
	if length < 0.05:
		return
	var mid: Vector2 = (p1 + p2) * 0.5
	var yaw_deg: float = -rad_to_deg(atan2(delta.y, delta.x))
	add_box(node_name, Vector3(mid.x, y_base + height * 0.5, mid.y), Vector3(length + 0.12, height, thickness), mat, true, add_radar, true, Vector3(0.0, yaw_deg, 0.0))
	if trim_mat != null:
		add_box(node_name + "_Cap", Vector3(mid.x, y_base + height + 0.12, mid.y), Vector3(length + 0.24, 0.24, thickness + 0.20), trim_mat, false, false, true, Vector3(0.0, yaw_deg, 0.0))
		add_box(node_name + "_Plinth", Vector3(mid.x, y_base + 0.20, mid.y), Vector3(length + 0.14, 0.40, thickness + 0.10), trim_mat, false, false, false, Vector3(0.0, yaw_deg, 0.0))

func add_platform(node_name: String, center_xz: Vector2, size_xz: Vector2, top_y: float, thickness: float, mat: Material, radar_col: Color = Color(0.55, 0.50, 0.42, 0.35), add_radar: bool = true) -> void:
	add_box(node_name, Vector3(center_xz.x, top_y - thickness * 0.5, center_xz.y), Vector3(size_xz.x, thickness, size_xz.y), mat, true, false, true)
	if add_radar:
		add_radar_floor_rect(center_xz, size_xz, radar_col)

func add_ramp(node_name: String, start_pos: Vector3, end_pos: Vector3, width: float, mat: Material, curb_mat: Material = null, radar_col: Color = Color(0.62, 0.56, 0.46, 0.38)) -> void:
	var vec: Vector3 = end_pos - start_pos
	var horiz_len: float = Vector2(vec.x, vec.z).length()
	var ramp_len: float = vec.length()
	if ramp_len < 0.2:
		return
	var mid: Vector3 = (start_pos + end_pos) * 0.5
	var yaw: float = atan2(vec.x, vec.z)
	var pitch: float = -atan2(vec.y, maxf(horiz_len, 0.01))
	var thickness: float = 0.45

	var body := StaticBody3D.new()
	body.name = node_name + "_RampBody"
	body.position = mid + Vector3(0.0, -thickness * 0.5 * cos(pitch), 0.0)
	body.rotation = Vector3(pitch, yaw, 0.0)
	body.collision_layer = 1
	body.collision_mask = 1

	var mi := MeshInstance3D.new()
	var bx := BoxMesh.new()
	bx.size = Vector3(width, thickness, ramp_len + 0.16)
	mi.mesh = bx
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	body.add_child(mi)

	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = bx.size
	col.shape = sh
	body.add_child(col)

	if curb_mat != null:
		for sx in [-1.0, 1.0]:
			var curb := MeshInstance3D.new()
			var cbx := BoxMesh.new()
			cbx.size = Vector3(0.24, 0.52, ramp_len + 0.16)
			curb.mesh = cbx
			curb.material_override = curb_mat
			curb.position = Vector3(sx * (width * 0.5 + 0.08), 0.30, 0.0)
			body.add_child(curb)

	geometry_root.add_child(body)
	add_radar_quad(Vector2(start_pos.x, start_pos.z), Vector2(end_pos.x, end_pos.z), width * 0.5, true, radar_col)

func add_stairs(node_name: String, start_pos: Vector3, end_pos: Vector3, width: float, steps: int, mat: Material, curb_mat: Material = null) -> void:
	# Smooth invisible collision ramp (so player + NavMesh glide smoothly!)
	var vec: Vector3 = end_pos - start_pos
	var horiz_len: float = Vector2(vec.x, vec.z).length()
	var ramp_len: float = vec.length()
	if ramp_len < 0.2 or steps < 2:
		return
	var mid: Vector3 = (start_pos + end_pos) * 0.5
	var yaw: float = atan2(vec.x, vec.z)
	var pitch: float = -atan2(vec.y, maxf(horiz_len, 0.01))

	var body := StaticBody3D.new()
	body.name = node_name + "_StairCol"
	body.position = mid + Vector3(0.0, -0.22, 0.0)
	body.rotation = Vector3(pitch, yaw, 0.0)
	body.collision_layer = 1
	body.collision_mask = 1
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(width, 0.44, ramp_len + 0.20)
	col.shape = sh
	body.add_child(col)
	geometry_root.add_child(body)

	# Visual solid stepped treads from bottom elevation up to top elevation
	var step_h: float = absf(end_pos.y - start_pos.y) / float(steps)
	var tread_d: float = horiz_len / float(steps)
	var y_low: float = minf(start_pos.y, end_pos.y)
	var rot_deg := Vector3(0.0, rad_to_deg(yaw), 0.0)
	for i in range(steps):
		var t: float = (float(i) + 0.5) / float(steps)
		var p: Vector3 = start_pos.lerp(end_pos, t)
		var top_y: float = start_pos.y + (end_pos.y - start_pos.y) * ((float(i) + 1.0) / float(steps))
		var h: float = maxf(top_y - y_low + 0.15, step_h)
		add_box("%s_S%d" % [node_name, i], Vector3(p.x, top_y - h * 0.5, p.z), Vector3(width, h, tread_d + 0.08), mat, false, false, true, rot_deg)
	if curb_mat != null:
		var rail_dir: Vector3 = Vector3(cos(yaw), 0.0, -sin(yaw))
		for sx in [-1.0, 1.0]:
			var off: Vector3 = rail_dir * (sx * (width * 0.5 + 0.10))
			var curb_b := MeshInstance3D.new()
			var cbx := BoxMesh.new()
			cbx.size = Vector3(0.22, 0.45, ramp_len + 0.18)
			curb_b.mesh = cbx
			curb_b.material_override = curb_mat
			curb_b.position = mid + off + Vector3(0.0, 0.22, 0.0)
			curb_b.rotation = Vector3(pitch, yaw, 0.0)
			decor_root.add_child(curb_b)
	add_radar_quad(Vector2(start_pos.x, start_pos.z), Vector2(end_pos.x, end_pos.z), width * 0.5, true, Color(0.72, 0.66, 0.54, 0.42))

func add_archway(node_name: String, center: Vector3, span: float, depth: float, height: float, wall_mat: Material, trim_mat: Material, rotated_90: bool = false) -> void:
	# Multi-segment curved stone archway (much more authentic than a flat rectangular lintel!)
	var half_span: float = span * 0.5
	var pillar_w: float = 1.1
	var arch_r: float = half_span - pillar_w * 0.35
	var spring_y: float = maxf(height - arch_r * 0.72, 2.2)
	var top_h: float = height + 0.9

	var segs: int = 5
	for side in [-1.0, 1.0]:
		var px: float = side * half_span if not rotated_90 else 0.0
		var pz: float = side * half_span if rotated_90 else 0.0
		var sz := Vector3(pillar_w, top_h, depth) if not rotated_90 else Vector3(depth, top_h, pillar_w)
		add_box("%s_P%d" % [node_name, int(side)], center + Vector3(px, top_h * 0.5, pz), sz, wall_mat, true, true)
		var csz := Vector3(pillar_w + 0.20, 0.24, depth + 0.20) if not rotated_90 else Vector3(depth + 0.20, 0.24, pillar_w + 0.20)
		add_box("%s_PC%d" % [node_name, int(side)], center + Vector3(px, top_h + 0.12, pz), csz, trim_mat, false, false, false)

	# Curved voussoir arch ring
	for i in range(segs):
		var a: float = lerpf(0.20, PI - 0.20, float(i) / float(segs - 1))
		var u: float = cos(a) * arch_r
		var v: float = sin(a) * arch_r * 0.72 + spring_y
		var ang_deg: float = rad_to_deg(a - PI * 0.5)
		var pos: Vector3 = center + (Vector3(u, v, 0.0) if not rotated_90 else Vector3(0.0, v, u))
		var sz: Vector3 = Vector3(arch_r * 0.62, 0.56, depth + 0.18) if not rotated_90 else Vector3(depth + 0.18, 0.56, arch_r * 0.62)
		var rot := Vector3(0.0, 0.0, ang_deg) if not rotated_90 else Vector3(-ang_deg, 0.0, 0.0)
		add_box("%s_V%d" % [node_name, i], pos, sz, trim_mat, false, false, true, rot)

	# Spandrel header lintel above arch (collidable so players/nades stay grounded inside arch opening)
	var sp_sz := Vector3(span + pillar_w + 0.1, 1.05, depth) if not rotated_90 else Vector3(depth, 1.05, span + pillar_w + 0.1)
	add_box(node_name + "_Header", center + Vector3(0.0, top_h - 0.25, 0.0), sp_sz, wall_mat, true, false, true)
	var cap_sz := Vector3(span + pillar_w + 0.35, 0.24, depth + 0.28) if not rotated_90 else Vector3(depth + 0.28, 0.24, span + pillar_w + 0.35)
	add_box(node_name + "_Cap", center + Vector3(0.0, top_h + 0.36, 0.0), cap_sz, trim_mat, false, false, true)

func add_building(node_name: String, center_xz: Vector2, size: Vector3, wall_mat: Material, trim_mat: Material, roof_mat: Material = null, y_base: float = 0.0, pitched_roof: bool = false, shutter_col: Color = Color("#315b78"), add_windows: bool = true) -> void:
	# Multi-story architectural block with cornice molding, plinth, optional pitched terracotta roof & recessed shuttered windows
	var cx: float = center_xz.x
	var cz: float = center_xz.y
	add_box(node_name, Vector3(cx, y_base + size.y * 0.5, cz), size, wall_mat, true, true)
	add_box(node_name + "_Plinth", Vector3(cx, y_base + 0.26, cz), Vector3(size.x + 0.18, 0.52, size.z + 0.18), trim_mat, false, false, false)
	add_box(node_name + "_Cornice", Vector3(cx, y_base + size.y + 0.14, cz), Vector3(size.x + 0.34, 0.28, size.z + 0.34), trim_mat, false, false, true)
	if size.y >= 6.0:
		add_box(node_name + "_MidBelt", Vector3(cx, y_base + size.y * 0.50, cz), Vector3(size.x + 0.22, 0.22, size.z + 0.22), trim_mat, false, false, false)

	if roof_mat != null:
		if pitched_roof:
			# Two sloped roof planes meeting along longest axis
			var along_x: bool = size.x >= size.z
			var half_span: float = (size.z if along_x else size.x) * 0.5 + 0.35
			var roof_h: float = minf(half_span * 0.42, 2.2)
			var slope_len: float = sqrt(half_span * half_span + roof_h * roof_h)
			var ang: float = rad_to_deg(atan2(roof_h, half_span))
			for s in [-1.0, 1.0]:
				if along_x:
					add_box("%s_Rf%d" % [node_name, int(s)], Vector3(cx, y_base + size.y + 0.26 + roof_h * 0.5, cz + s * half_span * 0.5), Vector3(size.x + 0.65, 0.24, slope_len), roof_mat, false, false, true, Vector3(s * ang, 0.0, 0.0))
				else:
					add_box("%s_Rf%d" % [node_name, int(s)], Vector3(cx + s * half_span * 0.5, y_base + size.y + 0.26 + roof_h * 0.5, cz), Vector3(slope_len, 0.24, size.z + 0.65), roof_mat, false, false, true, Vector3(0.0, 0.0, -s * ang))
		else:
			# Flat roof parapet cap
			add_box(node_name + "_Roof", Vector3(cx, y_base + size.y + 0.36, cz), Vector3(size.x - 0.1, 0.26, size.z - 0.1), roof_mat, false, false, false)

	if add_windows and size.y >= 4.4:
		var glass_mat: StandardMaterial3D = make_textured_solid(Color("#192734"), "painted_metal", 0.9, 0.22, 0.55)
		var shut_mat: StandardMaterial3D = make_pbr("wood_planks", shutter_col, 0.85, 0.82)
		var wy: float = y_base + (size.y * 0.66 if size.y < 7.0 else size.y * 0.72)
		# Place pairs of clean architectural windows on longer faces
		var nx: int = clampi(int(size.x / 5.0), 1, 3)
		for i in range(nx):
			var wx: float = cx + (float(i) - float(nx - 1) * 0.5) * 4.0
			for sz_sign in [-1.0, 1.0]:
				var wz: float = cz + sz_sign * (size.z * 0.5 + 0.05)
				add_box("%s_WinZ_%d_%d" % [node_name, i, int(sz_sign)], Vector3(wx, wy, wz), Vector3(1.15, 1.55, 0.08), glass_mat, false, false, false)
				add_box("%s_ShZ_%d_%d" % [node_name, i, int(sz_sign)], Vector3(wx, wy, wz - sz_sign * 0.01), Vector3(1.65, 1.62, 0.05), shut_mat, false, false, false)
				add_box("%s_SillZ_%d_%d" % [node_name, i, int(sz_sign)], Vector3(wx, wy - 0.86, wz + sz_sign * 0.08), Vector3(1.78, 0.14, 0.22), trim_mat, false, false, false)
		var nz: int = clampi(int(size.z / 5.0), 1, 3)
		for i in range(nz):
			var wz2: float = cz + (float(i) - float(nz - 1) * 0.5) * 4.0
			for sx_sign in [-1.0, 1.0]:
				var wx2: float = cx + sx_sign * (size.x * 0.5 + 0.05)
				add_box("%s_WinX_%d_%d" % [node_name, i, int(sx_sign)], Vector3(wx2, wy, wz2), Vector3(0.08, 1.55, 1.15), glass_mat, false, false, false)
				add_box("%s_ShX_%d_%d" % [node_name, i, int(sx_sign)], Vector3(wx2 - sx_sign * 0.01, wy, wz2), Vector3(0.05, 1.62, 1.65), shut_mat, false, false, false)
				add_box("%s_SillX_%d_%d" % [node_name, i, int(sx_sign)], Vector3(wx2 + sx_sign * 0.08, wy - 0.86, wz2), Vector3(0.22, 0.14, 1.78), trim_mat, false, false, false)

func add_railing(node_name: String, p1: Vector3, p2: Vector3, height: float, mat: Material) -> void:
	var vec: Vector3 = p2 - p1
	var len_xz: float = Vector2(vec.x, vec.z).length()
	if len_xz < 0.2:
		return
	var mid: Vector3 = (p1 + p2) * 0.5
	var yaw_deg: float = -rad_to_deg(atan2(vec.z, vec.x))
	var top_body: Node3D = add_box(node_name + "_Top", mid + Vector3(0.0, height, 0.0), Vector3(len_xz, 0.08, 0.08), mat, true, false, false, Vector3(0.0, yaw_deg, 0.0))
	top_body.set_meta("surface", "metal")
	add_box(node_name + "_Mid", mid + Vector3(0.0, height * 0.52, 0.0), Vector3(len_xz, 0.06, 0.06), mat, false, false, false, Vector3(0.0, yaw_deg, 0.0))
	var posts: int = maxi(int(len_xz / 2.2) + 1, 2)
	for i in range(posts):
		var t: float = float(i) / float(posts - 1)
		var pp: Vector3 = p1.lerp(p2, t)
		add_box("%s_P%d" % [node_name, i], pp + Vector3(0.0, height * 0.5, 0.0), Vector3(0.09, height, 0.09), mat, false, false, false)

func add_awning(node_name: String, center: Vector3, size: Vector3, color: Color, tilt_x: float = 0.22, rot_y_deg: float = 0.0) -> void:
	var mat: StandardMaterial3D = make_textured_solid(color, "fabric", 0.75, 0.88, 0.0)
	var steel_br: StandardMaterial3D = make_textured_solid(Color("#2d343d"), "painted_metal", 1.1, 0.48, 0.70)
	var holder := Node3D.new()
	holder.name = node_name
	holder.position = center
	holder.rotation_degrees = Vector3(rad_to_deg(tilt_x), rot_y_deg, 0.0)
	decor_root.add_child(holder)

	var cloth := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	cloth.mesh = b
	cloth.material_override = mat
	cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	holder.add_child(cloth)

	var valance := MeshInstance3D.new()
	var vb := BoxMesh.new()
	vb.size = Vector3(size.x, 0.22, 0.06)
	valance.mesh = vb
	valance.material_override = mat
	valance.position = Vector3(0.0, -0.09, size.z * 0.5)
	valance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(valance)

	for sx in [-1.0, 1.0]:
		var br := MeshInstance3D.new()
		var brb := BoxMesh.new()
		brb.size = Vector3(0.08, 0.10, size.z * 0.85)
		br.mesh = brb
		br.material_override = steel_br
		br.position = Vector3(sx * maxf(size.x * 0.40, 0.4), -0.09, 0.0)
		br.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(br)

func add_site_decal(letter: String, center: Vector3, color: Color) -> void:
	var border_mat: StandardMaterial3D = make_solid(color, 0.7, 0.0, color, 0.28)
	var w: float = 5.6
	var t: float = 0.18
	add_box("Site_%s_N" % letter, center + Vector3(0, 0.015, -w * 0.5), Vector3(w, 0.03, t), border_mat, false, false, false)
	add_box("Site_%s_S" % letter, center + Vector3(0, 0.015, w * 0.5), Vector3(w, 0.03, t), border_mat, false, false, false)
	add_box("Site_%s_W" % letter, center + Vector3(-w * 0.5, 0.015, 0), Vector3(t, 0.03, w), border_mat, false, false, false)
	add_box("Site_%s_E" % letter, center + Vector3(w * 0.5, 0.015, 0), Vector3(t, 0.03, w), border_mat, false, false, false)

	var label := Label3D.new()
	label.text = letter
	label.font_size = 240
	label.pixel_size = 0.011
	label.modulate = Color(color, 0.92)
	label.outline_size = 18
	label.outline_modulate = Color(0.05, 0.06, 0.08, 0.85)
	label.rotation_degrees = Vector3(-90, 0, 0)
	label.position = center + Vector3(0, 0.035, 0)
	decor_root.add_child(label)

	var beacon := Label3D.new()
	beacon.text = "BÖLGE " + letter
	beacon.font_size = 64
	beacon.pixel_size = 0.008
	beacon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	beacon.modulate = Color(color, 0.92)
	beacon.outline_size = 12
	beacon.outline_modulate = Color(0.03, 0.05, 0.07, 0.9)
	beacon.position = center + Vector3(0, 3.6, 0)
	decor_root.add_child(beacon)

func add_callout_sign(text: String, pos: Vector3, color: Color, yaw_deg: float = 0.0) -> void:
	var sl := Label3D.new()
	sl.text = text
	sl.font_size = 54
	sl.pixel_size = 0.0078
	sl.modulate = color
	sl.outline_size = 12
	sl.outline_modulate = Color(0.04, 0.05, 0.07, 0.9)
	sl.position = pos
	sl.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	decor_root.add_child(sl)

func add_lamp(node_name: String, pos: Vector3, color: Color, energy: float = 2.6, range_m: float = 11.0, hang: bool = true) -> void:
	if hang:
		add_box(node_name + "_Cord", pos + Vector3(0, 0.65, 0), Vector3(0.05, 1.3, 0.05), make_solid(Color("#1d2228"), 0.8), false, false, false)
	var bulb := MeshInstance3D.new()
	bulb.name = node_name + "_Bulb"
	var sph := SphereMesh.new()
	sph.radius = 0.14
	sph.height = 0.24
	bulb.mesh = sph
	bulb.material_override = make_solid(color, 0.2, 0.0, color, 3.5)
	bulb.position = pos
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	decor_root.add_child(bulb)

	var light := OmniLight3D.new()
	light.name = node_name + "_Light"
	light.position = pos + Vector3(0, -0.25, 0)
	light.light_color = color
	light.light_energy = energy
	light.omni_range = range_m
	light.omni_attenuation = 1.4
	light.shadow_enabled = false
	decor_root.add_child(light)

func add_crate_cover(node_name: String, pos: Vector3, size: Vector3, mat: Material, add_to_radar: bool = true, rot_y_deg: float = 0.0) -> void:
	var body: Node3D = add_box(node_name, pos + Vector3(0, size.y * 0.5, 0), size, mat, true, add_to_radar, true, Vector3(0.0, rot_y_deg, 0.0))
	var band: StandardMaterial3D = make_pbr("corrugated_metal", Color("#48382a"), 0.75, 0.56, 0.42)
	add_box(node_name + "_BandTop", pos + Vector3(0, size.y - 0.07, 0), Vector3(size.x + 0.05, 0.10, size.z + 0.05), band, false, false, false, Vector3(0.0, rot_y_deg, 0.0))
	add_box(node_name + "_BandBot", pos + Vector3(0, 0.07, 0), Vector3(size.x + 0.05, 0.10, size.z + 0.05), band, false, false, false, Vector3(0.0, rot_y_deg, 0.0))
	body.set_meta("cover_type", "wood")
	body.set_meta("surface", "wood")

func place_prop(prop_id: String, pos: Vector3, yaw_deg: float = 0.0, target_height: float = 1.0, collide: bool = true) -> void:
	var path: String = "res://assets/props/%s.glb" % prop_id
	if not ResourceLoader.exists(path):
		return
	if not _prop_cache.has(prop_id):
		_prop_cache[prop_id] = ResourceLoader.load(path)
	var packed: PackedScene = _prop_cache[prop_id]
	if packed == null:
		return
	var inst := packed.instantiate() as Node3D
	if inst == null:
		return
	var aabb: AABB = _calc_aabb(inst)
	var scale_f: float = 1.0
	if aabb.size.y > 0.01:
		scale_f = target_height / aabb.size.y
	inst.scale = Vector3.ONE * scale_f
	inst.rotation_degrees = Vector3(0, yaw_deg, 0)
	inst.position = Vector3(pos.x, pos.y - aabb.position.y * scale_f, pos.z)
	for m in inst.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if target_height >= 0.8 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	if collide and aabb.size.length() > 0.1:
		var body := StaticBody3D.new()
		body.name = "Prop_" + prop_id
		body.position = Vector3(pos.x, pos.y, pos.z)
		body.rotation_degrees = Vector3(0, yaw_deg, 0)
		inst.position = Vector3(0, -aabb.position.y * scale_f, 0)
		inst.rotation_degrees = Vector3.ZERO
		body.add_child(inst)
		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		var csize: Vector3 = aabb.size * scale_f
		box.size = Vector3(maxf(csize.x, 0.3), maxf(csize.y, 0.3), maxf(csize.z, 0.3))
		col.shape = box
		col.position = Vector3(0, box.size.y * 0.5, 0)
		body.add_child(col)
		geometry_root.add_child(body)
	else:
		decor_root.add_child(inst)

func _calc_aabb(root: Node3D) -> AABB:
	var found: bool = false
	var combined := AABB()
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		var box: AABB = mi.get_aabb()
		if not found:
			combined = box
			found = true
		else:
			combined = combined.merge(box)
	return combined if found else AABB(Vector3.ZERO, Vector3.ONE)

func build_sky_and_sun(sky_top: Color, sky_horizon: Color, ground_horizon: Color, sun_rot: Vector3, sun_color: Color, sun_energy: float, ambient_color: Color, ambient_energy: float, fog_color: Color, fog_density: float) -> void:
	var we := WorldEnvironment.new()
	we.name = "WorldEnv"
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = sky_top
	sm.sky_horizon_color = sky_horizon
	sm.sky_curve = 0.14
	sm.ground_horizon_color = ground_horizon
	sm.ground_bottom_color = ground_horizon.darkened(0.55)
	sm.sun_angle_max = 18.0
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.30
	env.ambient_light_color = ambient_color
	env.ambient_light_energy = ambient_energy
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.02
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.07
	env.adjustment_saturation = 1.10
	env.fog_enabled = true
	env.fog_light_color = fog_color
	env.fog_density = fog_density
	env.fog_sky_affect = 0.25
	var q_init: int = GameSettings.graphics_quality if is_instance_valid(GameSettings) else 2
	env.glow_enabled = false
	env.glow_intensity = 0.30
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 1.08
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.name = "SunLight"
	sun.rotation_degrees = sun_rot
	sun.light_color = sun_color
	sun.light_energy = sun_energy * 1.14
	sun.shadow_enabled = (q_init >= 1)
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 44.0 if q_init >= 2 else 30.0
	add_child(sun)

func add_atmosphere(mote_color: Color, amount: int = 24, extents: Vector3 = Vector3(44, 12, 44), drift: Vector3 = Vector3(0.6, -0.15, 0.35)) -> void:
	var p := CPUParticles3D.new()
	p.name = "AtmosphereMotes"
	p.amount = amount
	p.lifetime = 8.0
	p.preprocess = 3.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = extents
	p.direction = drift.normalized()
	p.spread = 32.0
	p.initial_velocity_min = 0.25
	p.initial_velocity_max = 0.95
	p.gravity = Vector3(0, drift.y, 0)
	var bm := QuadMesh.new()
	bm.size = Vector2(0.18, 0.18)
	p.mesh = bm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = FXPool.get_soft_puff_texture()
	m.albedo_color = mote_color
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	p.material_override = m
	p.position = Vector3(0, 5.0, 0)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	decor_root.add_child(p)

func load_glb_scene(glb_path: String, default_surface: String = "stone") -> void:
	if not ResourceLoader.exists(glb_path):
		push_warning("MapBuilder: missing " + glb_path)
		return
	var packed: PackedScene = ResourceLoader.load(glb_path) as PackedScene
	if packed == null:
		return
	var inst: Node3D = packed.instantiate() as Node3D
	if inst == null:
		return
	add_child(inst)

	var root_inv: Transform3D = inst.global_transform.affine_inverse()
	var found_meshes: Array = inst.find_children("*", "MeshInstance3D", true, false)
	for raw in found_meshes:
		var mi: MeshInstance3D = raw as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var nm: String = mi.name
		var low: String = nm.to_lower()
		var local_xf: Transform3D = root_inv * mi.global_transform

		var dup := MeshInstance3D.new()
		dup.name = nm
		dup.mesh = mi.mesh
		dup.transform = local_xf
		for si in range(mi.mesh.get_surface_count()):
			var ov: Material = mi.get_surface_override_material(si)
			if ov != null:
				dup.set_surface_override_material(si, ov)

		# Alpha-masked fences and transparent glass must still block movement.
		# Only foliage-style cutouts, decals and water are deliberately non-solid.
		if (low.contains("cutout") and not low.contains("fence") and not low.contains("barrier")) or low.contains("decal") or low.contains("water"):
			dup.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if low.contains("cutout") else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			decor_root.add_child(dup)
		else:
			dup.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			var body := StaticBody3D.new()
			body.name = nm + "_Body"
			body.collision_layer = 1
			body.collision_mask = 1
			body.transform = local_xf
			dup.transform = Transform3D.IDENTITY
			body.add_child(dup)

			var n_tris: int = 0
			for si in range(mi.mesh.get_surface_count()):
				var arr: Array = mi.mesh.surface_get_arrays(si)
				if arr.size() > Mesh.ARRAY_INDEX and arr[Mesh.ARRAY_INDEX] is PackedInt32Array and (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() > 0:
					n_tris += (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
				elif arr.size() > Mesh.ARRAY_VERTEX and arr[Mesh.ARRAY_VERTEX] is PackedVector3Array:
					n_tris += (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
			var aabb: AABB = mi.mesh.get_aabb()
			var max_axis: float = maxf(aabb.size.x, maxf(aabb.size.y, aabb.size.z))
			var vol: float = aabb.size.x * aabb.size.y * aabb.size.z
			var col := CollisionShape3D.new()
			if n_tris > 2500 and vol < 30.0 and max_axis < 8.0:
				var box := BoxShape3D.new()
				box.size = Vector3(maxf(aabb.size.x, 0.05), maxf(aabb.size.y, 0.05), maxf(aabb.size.z, 0.05))
				col.shape = box
				col.position = aabb.get_center()
				body.add_child(col)
			else:
				var shape: ConcavePolygonShape3D = mi.mesh.create_trimesh_shape()
				if shape != null:
					shape.backface_collision = true
					col.shape = shape
					body.add_child(col)
			var surf: String = default_surface
			if low.contains("wood"):
				surf = "wood"
			elif low.contains("metal") or low.contains("silo") or low.contains("container") or low.contains("corrugated"):
				surf = "metal"
			elif low.contains("sand") or low.contains("solid_0"):
				surf = "sand" if map_id == "sandstone" else default_surface
			body.set_meta("surface", surf)
			geometry_root.add_child(body)

	inst.free()

func load_radar_json(radar_path: String) -> void:
	radar_walls.clear()
	if not FileAccess.file_exists(radar_path):
		return
	var txt: String = FileAccess.get_file_as_string(radar_path)
	var parsed: Variant = JSON.parse_string(txt)
	if not (parsed is Dictionary):
		return
	var d: Dictionary = parsed as Dictionary
	var arr: Variant = d.get("walls", [])
	if arr is Array:
		for item in (arr as Array):
			if item is Array and (item as Array).size() >= 4:
				var r: Array = item as Array
				radar_walls.append(Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3])))

func _add_playable_boundary() -> void:
	if _playable_boundary_added or not is_instance_valid(geometry_root) or not is_instance_valid(decor_root):
		return
	if map_bounds.size.x < 8.0 or map_bounds.size.y < 8.0:
		return
	_playable_boundary_added = true

	# A continuous collision perimeter prevents players and bots leaving the playable
	# rectangle, including from raised walkways and roofs. The visible lower fence makes
	# the limit readable without placing an opaque wall across the skyline.
	var wall_bottom: float = -18.0
	var wall_top: float = 48.0
	var wall_height: float = wall_top - wall_bottom
	var wall_y: float = (wall_bottom + wall_top) * 0.5
	var thickness: float = 0.5
	var visual_height: float = 3.2
	var x0: float = map_bounds.position.x
	var x1: float = map_bounds.position.x + map_bounds.size.x
	var z0: float = map_bounds.position.y
	var z1: float = map_bounds.position.y + map_bounds.size.y
	var z_length: float = map_bounds.size.y + thickness * 2.0
	var x_length: float = map_bounds.size.x + thickness * 2.0

	var barrier_mat := StandardMaterial3D.new()
	barrier_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	barrier_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	barrier_mat.albedo_color = Color(1.0, 0.62, 0.22, 0.18)
	barrier_mat.emission_enabled = true
	barrier_mat.emission = Color(0.55, 0.23, 0.045)
	barrier_mat.emission_energy_multiplier = 0.28
	barrier_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var sides: Array[Dictionary] = [
		{
			"name": "West",
			"collision_center": Vector3(x0 + thickness * 0.5, wall_y, (z0 + z1) * 0.5),
			"collision_size": Vector3(thickness, wall_height, z_length),
			"visual_center": Vector3(x0 + 0.07, visual_height * 0.5, (z0 + z1) * 0.5),
			"visual_size": Vector3(0.12, visual_height, z_length),
		},
		{
			"name": "East",
			"collision_center": Vector3(x1 - thickness * 0.5, wall_y, (z0 + z1) * 0.5),
			"collision_size": Vector3(thickness, wall_height, z_length),
			"visual_center": Vector3(x1 - 0.07, visual_height * 0.5, (z0 + z1) * 0.5),
			"visual_size": Vector3(0.12, visual_height, z_length),
		},
		{
			"name": "North",
			"collision_center": Vector3((x0 + x1) * 0.5, wall_y, z0 + thickness * 0.5),
			"collision_size": Vector3(x_length, wall_height, thickness),
			"visual_center": Vector3((x0 + x1) * 0.5, visual_height * 0.5, z0 + 0.07),
			"visual_size": Vector3(x_length, visual_height, 0.12),
		},
		{
			"name": "South",
			"collision_center": Vector3((x0 + x1) * 0.5, wall_y, z1 - thickness * 0.5),
			"collision_size": Vector3(x_length, wall_height, thickness),
			"visual_center": Vector3((x0 + x1) * 0.5, visual_height * 0.5, z1 - 0.07),
			"visual_size": Vector3(x_length, visual_height, 0.12),
		},
	]

	for side in sides:
		var side_name: String = str(side["name"])
		var boundary_body := StaticBody3D.new()
		boundary_body.name = "PlayBoundary_" + side_name
		boundary_body.collision_layer = 1
		boundary_body.collision_mask = 1
		boundary_body.add_to_group("playable_map_boundary")
		var collision := CollisionShape3D.new()
		collision.name = "CollisionShape3D"
		var wall_shape := BoxShape3D.new()
		wall_shape.size = side["collision_size"] as Vector3
		collision.shape = wall_shape
		boundary_body.add_child(collision)
		boundary_body.position = side["collision_center"] as Vector3
		geometry_root.add_child(boundary_body)

		var visual := MeshInstance3D.new()
		visual.name = "PlayBoundaryVisual_" + side_name
		var visual_box := BoxMesh.new()
		visual_box.size = side["visual_size"] as Vector3
		visual.mesh = visual_box
		visual.material_override = barrier_mat
		visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		visual.position = side["visual_center"] as Vector3
		decor_root.add_child(visual)

func bake_navigation() -> void:
	_add_playable_boundary()
	if is_inside_tree() and get_world_3d() != null:
		var nav_map: RID = get_world_3d().navigation_map
		_pre_bake_iteration = NavigationServer3D.map_get_iteration_id(nav_map)
		if not is_equal_approx(NavigationServer3D.map_get_cell_size(nav_map), 0.125):
			NavigationServer3D.map_set_cell_size(nav_map, 0.125)
		if not is_equal_approx(NavigationServer3D.map_get_cell_height(nav_map), 0.125):
			NavigationServer3D.map_set_cell_height(nav_map, 0.125)
	var nm := NavigationMesh.new()
	nm.cell_size = 0.125
	nm.cell_height = 0.125
	nm.agent_radius = 0.375
	nm.agent_height = 1.625
	nm.agent_max_climb = 0.50
	nm.agent_max_slope = 55.0
	nm.filter_baking_aabb = AABB(
		Vector3(map_bounds.position.x - 2.0, -9.0, map_bounds.position.y - 2.0),
		Vector3(map_bounds.size.x + 4.0, 26.0, map_bounds.size.y + 4.0)
	)
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_ROOT_NODE_CHILDREN
	nav_region.navigation_mesh = nm
	_spawn_cache.clear()
	_spawn_cache_navigation_iteration = -1
	nav_region.bake_navigation_mesh(false)
	apply_visual_settings()

func _get_spawn_anchor(nav_map: RID) -> Vector3:
	# Select a walkable anchor on the main playable floor. Prefer Bombsite A on
	# objective maps so elevated spawn terraces cannot snap the center probe onto a container roof.
	if has_bombsites:
		var site_pt: Vector3 = NavigationServer3D.map_get_closest_point(nav_map, site_a + Vector3.UP * 0.35)
		if NavigationServer3D.map_get_closest_point_owner(nav_map, site_pt).is_valid() and _spawn_has_clearance(site_pt):
			return site_pt
	var center: Vector2 = map_bounds.get_center()
	var y_hint: float = 0.0
	if not alpha_spawns.is_empty() and not bravo_spawns.is_empty():
		y_hint = (alpha_spawns[0].y + bravo_spawns[0].y) * 0.5
	var y_probes: Array[float] = [y_hint, 0.0]
	for y in y_probes:
		var probe := Vector3(center.x, y, center.y)
		var point: Vector3 = NavigationServer3D.map_get_closest_point(nav_map, probe)
		if NavigationServer3D.map_get_closest_point_owner(nav_map, point).is_valid() and _spawn_has_clearance(point):
			return point
	# Some custom maps have a blocked geometric center. Find a nearby reachable floor.
	for radius in [2.0, 4.0, 6.0, 8.0, 10.0, 12.0]:
		for i in range(16):
			var angle: float = TAU * float(i) / 16.0
			var probe := Vector3(center.x + cos(angle) * radius, y_hint + 0.45, center.y + sin(angle) * radius)
			var point: Vector3 = NavigationServer3D.map_get_closest_point(nav_map, probe)
			if NavigationServer3D.map_get_closest_point_owner(nav_map, point).is_valid() and _spawn_has_clearance(point):
				return point
	return Vector3.INF

func _spawn_has_clearance(point: Vector3) -> bool:
	# PlayerController uses a 1.72m standing capsule. Check the centre and four
	# shoulder points so a spawn cannot be inside a container wall or under a low ceiling.
	var world: World3D = get_world_3d()
	if world == null:
		return false
	var space: PhysicsDirectSpaceState3D = world.direct_space_state
	if space == null:
		return false
	var offsets: Array[Vector2] = [
		Vector2.ZERO,
		Vector2(0.23, 0.0),
		Vector2(-0.23, 0.0),
		Vector2(0.0, 0.23),
		Vector2(0.0, -0.23),
	]
	for offset in offsets:
		var from := Vector3(point.x + offset.x, point.y + 0.34, point.z + offset.y)
		var to := Vector3(point.x + offset.x, point.y + 1.86, point.z + offset.y)
		var query := PhysicsRayQueryParameters3D.create(from, to, 1)
		query.collide_with_areas = false
		if not space.intersect_ray(query).is_empty():
			return false
	var floor_q := PhysicsRayQueryParameters3D.create(
		point + Vector3(0.0, 0.55, 0.0),
		point - Vector3(0.0, 0.55, 0.0),
		1
	)
	floor_q.collide_with_areas = false
	if space.intersect_ray(floor_q).is_empty():
		return false
	if _clearance_cap == null:
		_clearance_cap = CapsuleShape3D.new()
		_clearance_cap.radius = 0.34
		_clearance_cap.height = 1.66
	if _clearance_query == null:
		_clearance_query = PhysicsShapeQueryParameters3D.new()
		_clearance_query.shape = _clearance_cap
		_clearance_query.collision_mask = 1
		_clearance_query.collide_with_areas = false
	_clearance_query.transform = Transform3D(Basis.IDENTITY, point + Vector3(0.0, 0.94, 0.0))
	if not space.intersect_shape(_clearance_query, 1).is_empty():
		return false
	return true

func _spawn_has_route(nav_map: RID, point: Vector3, anchor: Vector3) -> bool:
	if not NavigationServer3D.map_get_closest_point_owner(nav_map, point).is_valid():
		return false
	var path: PackedVector3Array = NavigationServer3D.map_get_path(nav_map, point, anchor, true)
	return not path.is_empty() and path[path.size() - 1].distance_to(anchor) <= 1.5

func _resolve_spawn_point(seed: Vector3, nav_map: RID, anchor: Vector3, occupied: Array[Vector3]) -> Vector3:
	# Search the authored location first, then progressively wider rings on the
	# same team side. Each candidate is grounded, clear for a standing player,
	# inside the playable bounds, and connected to the central map.
	var inner_bounds: Rect2 = map_bounds.grow(-0.75)
	var radii: Array[float] = [0.0, 1.25, 2.5, 3.75, 5.0, 6.25, 8.0, 10.0, 12.0, 14.0, 16.0, 18.0, 20.0]
	for radius in radii:
		var directions: int = 1 if is_zero_approx(radius) else 16
		for d in range(directions):
			var offset := Vector2.ZERO
			if radius > 0.0:
				var angle: float = TAU * float(d) / float(directions)
				offset = Vector2(cos(angle), sin(angle)) * radius
			var xz: Vector2 = Vector2(seed.x, seed.z) + offset
			if not inner_bounds.has_point(xz):
				continue
			var nav_point: Vector3 = NavigationServer3D.map_get_closest_point(nav_map, Vector3(xz.x, seed.y + 0.45, xz.y))
			if not NavigationServer3D.map_get_closest_point_owner(nav_map, nav_point).is_valid():
				continue
			if Vector2(nav_point.x - xz.x, nav_point.z - xz.y).length() > 1.35:
				continue
			if absf(nav_point.y - seed.y) > 1.2:
				continue
			if not _spawn_has_route(nav_map, nav_point, anchor) or not _spawn_has_clearance(nav_point):
				continue
			var overlaps_spawn: bool = false
			for prior in occupied:
				if Vector2(prior.x - nav_point.x, prior.z - nav_point.z).length() < 0.9:
					overlaps_spawn = true
					break
			if not overlaps_spawn:
				return nav_point + Vector3.UP * 0.08
	return Vector3.INF

func _resolve_team_fallback(team: int, nav_map: RID, anchor: Vector3, occupied: Array[Vector3]) -> Vector3:
	# If a particular authored cluster is unusable, preserve that team's side
	# of the map while searching for a valid point connected to the map anchor.
	var src: Array[Vector3] = alpha_spawns if team == 0 else bravo_spawns
	var team_center := Vector2.ZERO
	for p in src:
		team_center += Vector2(p.x, p.z)
	team_center /= float(maxi(src.size(), 1))
	var map_center: Vector2 = map_bounds.get_center()
	var direction: Vector2 = (team_center - map_center).normalized()
	if direction.length_squared() < 0.01:
		direction = Vector2.LEFT if team == 0 else Vector2.RIGHT
	var origin := map_center + direction * (minf(map_bounds.size.x, map_bounds.size.y) * 0.28)
	var y_hint: float = src[0].y if not src.is_empty() else anchor.y
	var radii: Array[float] = [0.0, 2.0, 4.0, 6.0, 8.0, 10.0, 12.0, 14.0, 16.0, 18.0, 20.0]
	for radius in radii:
		for i in range(24 if radius > 0.0 else 1):
			var angle: float = TAU * float(i) / 24.0
			var offset := Vector2.ZERO if is_zero_approx(radius) else Vector2(cos(angle), sin(angle)) * radius
			var xz: Vector2 = origin + offset
			if not map_bounds.grow(-0.75).has_point(xz):
				continue
			var nav_point: Vector3 = NavigationServer3D.map_get_closest_point(nav_map, Vector3(xz.x, y_hint + 0.45, xz.y))
			if not NavigationServer3D.map_get_closest_point_owner(nav_map, nav_point).is_valid():
				continue
			if Vector2(nav_point.x - xz.x, nav_point.z - xz.y).length() > 1.5:
				continue
			if absf(nav_point.y - y_hint) > 1.8:
				continue
			if not _spawn_has_route(nav_map, nav_point, anchor) or not _spawn_has_clearance(nav_point):
				continue
			var overlaps_spawn: bool = false
			for prior in occupied:
				if Vector2(prior.x - nav_point.x, prior.z - nav_point.z).length() < 0.9:
					overlaps_spawn = true
					break
			if not overlaps_spawn:
				return nav_point + Vector3.UP * 0.08
	return Vector3.INF

func get_spawns(team: int, count: int) -> Array[Vector3]:
	var src: Array[Vector3] = alpha_spawns if team == 0 else bravo_spawns
	var out: Array[Vector3] = []
	if src.is_empty() or count <= 0:
		return out
	# Keep scene-construction fallback until the baked NavigationServer map is synchronized.
	if not is_inside_tree() or get_world_3d() == null:
		for i in range(count):
			out.append(src[i % src.size()])
		return out
	var nav_map: RID = get_world_3d().navigation_map
	var iteration: int = NavigationServer3D.map_get_iteration_id(nav_map) if nav_map.is_valid() else 0
	if not nav_map.is_valid() or iteration <= 0 or iteration <= _pre_bake_iteration:
		for i in range(count):
			out.append(src[i % src.size()])
		return out
	var probe_center := Vector3(map_bounds.get_center().x, 0.0, map_bounds.get_center().y)
	var sync_owner: RID = NavigationServer3D.map_get_closest_point_owner(nav_map, probe_center)
	if not sync_owner.is_valid() or (nav_region != null and sync_owner != nav_region.get_rid()):
		for i in range(count):
			out.append(src[i % src.size()])
		return out
	if iteration != _spawn_cache_navigation_iteration:
		_spawn_cache.clear()
		_spawn_cache_navigation_iteration = iteration
	var cached_full: Array[Vector3] = []
	if _spawn_cache.has(team):
		cached_full = (_spawn_cache[team] as Array[Vector3]).duplicate()
	if cached_full.size() >= count:
		for i in range(count):
			out.append(cached_full[i])
		return out
	var anchor: Vector3 = _get_spawn_anchor(nav_map)
	if anchor == Vector3.INF:
		push_warning("MapBuilder: no clear navigation anchor for %s (iter=%d); using authored spawns." % [map_id, iteration])
		for i in range(count):
			out.append(src[i % src.size()])
		return out
	var target_count: int = maxi(maxi(src.size(), 6), count)
	for i in range(cached_full.size(), target_count):
		var seed: Vector3 = src[i % src.size()]
		var resolved: Vector3 = _resolve_spawn_point(seed, nav_map, anchor, cached_full)
		if resolved == Vector3.INF:
			resolved = _resolve_team_fallback(team, nav_map, anchor, cached_full)
		if resolved == Vector3.INF:
			push_error("MapBuilder: no safe reachable spawn for %s team %d slot %d." % [map_id, team, i])
			resolved = anchor + Vector3.UP * 0.08
		cached_full.append(resolved)
	_spawn_cache[team] = cached_full.duplicate()
	for i in range(count):
		out.append(cached_full[i])
	return out

func get_bombsite_positions() -> Dictionary:
	if not has_bombsites:
		return {}
	if single_site:
		return {"A": site_a}
	return {"A": site_a, "B": site_b}

func get_callout_name(_pos: Vector3) -> String:
	return map_id.to_upper()

func get_radar_data() -> Dictionary:
	return {
		"bounds": map_bounds,
		"walls": radar_walls,
		"polys": radar_polys,
		"floors": radar_floors,
		"sites": get_bombsite_positions(),
		"name": map_id.to_upper(),
	}
