extends Node3D
class_name MapBuilder
## Shared PBR material factory, architectural builders, Poly Haven prop loader,
## radar geometry registry, and NavigationRegion3D baker.

var map_id: String = "dust2"
var map_bounds := Rect2(-34.0, -34.0, 68.0, 68.0)
var alpha_spawns: Array[Vector3] = [] # CT / Defend side (north -Z)
var bravo_spawns: Array[Vector3] = [] # T / Attack side (south +Z)
var site_a := Vector3(-19.0, 0.0, -14.0)
var site_b := Vector3(19.0, 0.0, -14.0)
var radar_walls: Array[Rect2] = []
var nav_region: NavigationRegion3D
var geometry_root: Node3D
var decor_root: Node3D

var _mat_cache: Dictionary = {}
var _prop_cache: Dictionary = {}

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

func make_pbr(tex_name: String, tint: Color = Color.WHITE, tile_scale: float = 0.28, roughness_mult: float = 1.0, metallic: float = 0.0, normal_scale: float = 0.85) -> StandardMaterial3D:
	var key := "%s_%s_%.2f_%.2f_%.2f" % [tex_name, tint.to_html(), tile_scale, roughness_mult, metallic]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.metallic = metallic
	mat.roughness = clampf(roughness_mult, 0.05, 1.0)
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3(tile_scale, tile_scale, tile_scale)
	var alb_path := "res://assets/textures/%s_albedo.jpg" % tex_name
	var nrm_path := "res://assets/textures/%s_normal.jpg" % tex_name
	var rgh_path := "res://assets/textures/%s_rough.jpg" % tex_name
	if ResourceLoader.exists(alb_path):
		mat.albedo_texture = ResourceLoader.load(alb_path)
	if ResourceLoader.exists(nrm_path):
		mat.normal_enabled = true
		mat.normal_texture = ResourceLoader.load(nrm_path)
		mat.normal_scale = normal_scale
	if ResourceLoader.exists(rgh_path):
		mat.roughness_texture = ResourceLoader.load(rgh_path)
	_mat_cache[key] = mat
	return mat

func make_solid(color: Color, roughness: float = 0.72, metallic: float = 0.0, emission: Color = Color.BLACK, emission_energy: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	if emission_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emission
		mat.emission_energy_multiplier = emission_energy
	return mat

func add_box(node_name: String, center: Vector3, size: Vector3, mat: Material, collide: bool = true, add_to_radar: bool = false, cast_shadow: bool = true) -> Node3D:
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
		body.collision_layer = 1
		body.collision_mask = 1
		body.add_child(mesh_inst)
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		col.shape = shape
		body.add_child(col)
		geometry_root.add_child(body)
		if add_to_radar and size.y >= 1.2:
			radar_walls.append(Rect2(center.x - size.x * 0.5, center.z - size.z * 0.5, size.x, size.z))
		return body
	else:
		mesh_inst.position = center
		decor_root.add_child(mesh_inst)
		return mesh_inst

func add_wall(node_name: String, x1: float, z1: float, x2: float, z2: float, height: float, mat: Material, trim_mat: Material = null, y_base: float = 0.0) -> void:
	var cx := (x1 + x2) * 0.5
	var cz := (z1 + z2) * 0.5
	var sx := maxf(absf(x2 - x1), 0.1)
	var sz := maxf(absf(z2 - z1), 0.1)
	add_box(node_name, Vector3(cx, y_base + height * 0.5, cz), Vector3(sx, height, sz), mat, true, true)
	if trim_mat != null:
		# Architectural cornice cap + bottom plinth base for crisp CS2/Mirage silhouette!
		add_box(node_name + "_Cap", Vector3(cx, y_base + height + 0.12, cz), Vector3(sx + 0.18, 0.24, sz + 0.18), trim_mat, false, false, true)
		add_box(node_name + "_Plinth", Vector3(cx, y_base + 0.22, cz), Vector3(sx + 0.10, 0.44, sz + 0.10), trim_mat, false, false, false)

func add_archway(node_name: String, center: Vector3, span: float, depth: float, height: float, wall_mat: Material, trim_mat: Material, rotated_90: bool = false) -> void:
	var half_span := span * 0.5
	var pillar_w := 1.1
	var lintel_h := 1.4
	if not rotated_90:
		add_box(node_name + "_PL", center + Vector3(-half_span, height * 0.5, 0), Vector3(pillar_w, height, depth), wall_mat, true, true)
		add_box(node_name + "_PR", center + Vector3(half_span, height * 0.5, 0), Vector3(pillar_w, height, depth), wall_mat, true, true)
		add_box(node_name + "_Top", center + Vector3(0, height + lintel_h * 0.5, 0), Vector3(span + pillar_w + 0.2, lintel_h, depth + 0.18), trim_mat, true, false)
	else:
		add_box(node_name + "_PL", center + Vector3(0, height * 0.5, -half_span), Vector3(depth, height, pillar_w), wall_mat, true, true)
		add_box(node_name + "_PR", center + Vector3(0, height * 0.5, half_span), Vector3(depth, height, pillar_w), wall_mat, true, true)
		add_box(node_name + "_Top", center + Vector3(0, height + lintel_h * 0.5, 0), Vector3(depth + 0.18, lintel_h, span + pillar_w + 0.2), trim_mat, true, false)

func add_awning(node_name: String, center: Vector3, size: Vector3, color: Color, tilt_x: float = 0.22) -> void:
	var mat := make_solid(color, 0.88, 0.0)
	var mesh := MeshInstance3D.new()
	mesh.name = node_name
	var b := BoxMesh.new()
	b.size = size
	mesh.mesh = b
	mesh.material_override = mat
	mesh.position = center
	mesh.rotation.x = tilt_x
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	decor_root.add_child(mesh)

func add_site_decal(letter: String, center: Vector3, color: Color) -> void:
	# Painted floor boundary box + bold glowing floor/sign letter for instant objective clarity
	var border_mat := make_solid(color, 0.7, 0.0, color, 0.25)
	var w := 5.6
	var t := 0.18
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

	# Floating compact site beacon marker visible from across lane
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
	light.shadow_enabled = false # keep mobile GL compatibility lightning-fast!
	decor_root.add_child(light)

func add_crate_cover(node_name: String, pos: Vector3, size: Vector3, mat: Material, add_to_radar: bool = true) -> void:
	var body := add_box(node_name, pos + Vector3(0, size.y * 0.5, 0), size, mat, true, add_to_radar, true)
	# Cross wood trim bands so crates look authentic & grounded
	var band := make_solid(Color("#382a1e"), 0.82)
	add_box(node_name + "_BandTop", pos + Vector3(0, size.y - 0.07, 0), Vector3(size.x + 0.05, 0.10, size.z + 0.05), band, false, false, false)
	add_box(node_name + "_BandBot", pos + Vector3(0, 0.07, 0), Vector3(size.x + 0.05, 0.10, size.z + 0.05), band, false, false, false)
	body.set_meta("cover_type", "wood")

func place_prop(prop_id: String, pos: Vector3, yaw_deg: float = 0.0, target_height: float = 1.0, collide: bool = true) -> void:
	var path := "res://assets/props/%s.glb" % prop_id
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
	var aabb := _calc_aabb(inst)
	var scale_f := 1.0
	if aabb.size.y > 0.01:
		scale_f = target_height / aabb.size.y
	inst.scale = Vector3.ONE * scale_f
	inst.rotation_degrees = Vector3(0, yaw_deg, 0)
	inst.position = Vector3(pos.x, pos.y - aabb.position.y * scale_f, pos.z)
	# Reduce draw cost on mobile by limiting shadow casting to medium+ props
	for m in inst.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if target_height >= 0.7 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	if collide and aabb.size.length() > 0.1:
		var body := StaticBody3D.new()
		body.name = "Prop_" + prop_id
		body.position = Vector3(pos.x, pos.y, pos.z)
		body.rotation_degrees = Vector3(0, yaw_deg, 0)
		inst.position = Vector3(0, -aabb.position.y * scale_f, 0)
		body.add_child(inst)
		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		var csize := aabb.size * scale_f
		box.size = Vector3(maxf(csize.x, 0.3), maxf(csize.y, 0.3), maxf(csize.z, 0.3))
		col.shape = box
		col.position = Vector3(0, box.size.y * 0.5, 0)
		body.add_child(col)
		geometry_root.add_child(body)
	else:
		decor_root.add_child(inst)

func _calc_aabb(root: Node3D) -> AABB:
	var found := false
	var combined := AABB()
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		var box := mi.get_aabb()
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
	env.ambient_light_sky_contribution = 0.28
	env.ambient_light_color = ambient_color
	env.ambient_light_energy = ambient_energy
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.88
	env.fog_enabled = true
	env.fog_light_color = fog_color
	env.fog_density = fog_density
	env.fog_sky_affect = 0.25
	env.glow_enabled = false
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.name = "SunLight"
	sun.rotation_degrees = sun_rot
	sun.light_color = sun_color
	sun.light_energy = sun_energy
	sun.shadow_enabled = (GameSettings.graphics_quality >= 1) if is_instance_valid(GameSettings) else true
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 38.0
	add_child(sun)

func bake_navigation() -> void:
	var nm := NavigationMesh.new()
	nm.agent_radius = 0.35
	nm.agent_height = 1.75
	nm.agent_max_climb = 0.50
	nm.agent_max_slope = 45.0
	nm.cell_size = 0.35
	nm.cell_height = 0.25
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_ROOT_NODE_CHILDREN
	nav_region.navigation_mesh = nm
	nav_region.bake_navigation_mesh(false)

func get_spawns(team: int, count: int) -> Array[Vector3]:
	var src := alpha_spawns if team == 0 else bravo_spawns
	var out: Array[Vector3] = []
	for i in range(count):
		out.append(src[i % src.size()])
	return out

func get_bombsite_positions() -> Dictionary:
	return {"A": site_a, "B": site_b}

func get_radar_data() -> Dictionary:
	return {
		"bounds": map_bounds,
		"walls": radar_walls,
		"sites": get_bombsite_positions(),
		"name": map_id.to_upper(),
	}
