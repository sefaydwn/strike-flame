extends Node3D
class_name TacticalMap

const MAP_EXTENT := 34.0
const WALL_COLOR := Color("#b7a184")
const FLOOR_COLOR := Color("#77756c")
const COVER_COLOR := Color("#756b5c")
const SITE_A_COLOR := Color("#d59b48")
const SITE_B_COLOR := Color("#4bbbc4")
const PRODUCTION_FLOOR_SCAN_MIN := -32.0
const PRODUCTION_FLOOR_SCAN_MAX := 32.0
const PRODUCTION_FLOOR_SCAN_STEP := 1.0
const PRODUCTION_FLOOR_SCAN_CELLS := 64

var selected_map := "Office"
var single_site_mode := false
var _material_cache: Dictionary = {}
var _resolved_production_spawns: Dictionary = {}
var _resolved_team_spawn_formations: Dictionary = {}
var _production_walkable_samples: Array[Vector3] = []
var _production_navigation_samples: Array[Vector3] = []
var _baked_navigation_candidates: Array[Vector3] = []
var _baked_navigation_candidates_ready := false
var _production_floor_grid: Dictionary = {}
var _production_floor_scan_complete := false

func _ready() -> void:
	add_to_group("tactical_map")
	var selected_mode := str(get_tree().get_meta("selected_game_mode", "5v5 Rekabetçi")).strip_edges()
	single_site_mode = selected_mode.begins_with("1v1") or selected_mode.begins_with("2v2")
	var requested_map := str(get_tree().get_meta("selected_map", "Dust II")).strip_edges().to_lower()
	match requested_map:
		"office":
			selected_map = "Office"
		"inferno":
			selected_map = "Inferno"
		"sandyard":
			selected_map = "Sandyard"
		"vertigo":
			selected_map = "Vertigo"
		_:
			selected_map = "Dust II"
	_build_environment()
	_build_layout()
	var floor_found := has_node("Ground")
	set_meta("fallback_layout_built", floor_found)
	set_meta("active_map_name", selected_map)
	if not floor_found and not bool(get_meta("using_production_map", false)):
		push_error("TacticalMap: Ground mesh was not created; rebuilding emergency floor.")
		_add_box("Ground_Emergency", Vector3(0.0, -0.55, 0.0), Vector3(68.0, 1.0, 68.0), _material(Color("#77756c")))
	print("TacticalMap ready: %s | production: %s | fallback floor: %s" % [selected_map, str(get_meta("using_production_map", false)), str(floor_found)])
	var game_settings := get_node_or_null("/root/GameSettings")
	if is_instance_valid(game_settings):
		game_settings.call_deferred("apply_graphics")

func _build_environment() -> void:
	var world := WorldEnvironment.new()
	world.name = "MapWorldEnvironment"
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	var sky_top := Color("#526b83")
	var sky_horizon := Color("#c6b59a")
	var ground_horizon := Color("#a89a82")
	var ambient_color := Color("#c8bca8")
	var sun_energy := 1.25
	match selected_map:
		"Inferno":
			sky_top = Color("#60758a")
			sky_horizon = Color("#e0b99a")
			ground_horizon = Color("#9b7967")
			ambient_color = Color("#d7b9a1")
			sun_energy = 1.12
		"Sandyard":
			sky_top = Color("#6487a1")
			sky_horizon = Color("#ead4a9")
			ground_horizon = Color("#c5a574")
			ambient_color = Color("#e0c99e")
			sun_energy = 1.38
		"Vertigo":
			sky_top = Color("#4b667f")
			sky_horizon = Color("#9aaab2")
			ground_horizon = Color("#707b80")
			ambient_color = Color("#aebdc4")
			sun_energy = 1.05
	sky_material.sky_top_color = sky_top
	sky_material.sky_horizon_color = sky_horizon
	sky_material.ground_bottom_color = Color("#282d31")
	sky_material.ground_horizon_color = ground_horizon
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = ambient_color
	environment.ambient_light_energy = 0.72
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment = environment
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	sun.light_energy = sun_energy
	sun.shadow_enabled = true
	add_child(sun)

func _build_layout() -> void:
	# Prefer the authored production environment. The old greybox was being
	# drawn over the imported Dust II GLB, making the whole map look like one
	# flat-coloured block. Only construct the procedural arena when no usable
	# production map exists.
	var production_loaded := _try_load_production_map()
	set_meta("using_production_map", production_loaded)
	if production_loaded:
		# Keep only gameplay navigation/spawn helpers around the real map. The
		# GLB itself supplies the architecture, surface textures and collision.
		print("Using production environment for %s; procedural greybox disabled." % selected_map)
		return

	var floor_material := _material(_floor_tint())
	_add_box("Ground", Vector3(0.0, -0.55, 0.0), Vector3(68.0, 1.0, 68.0), floor_material)
	_add_box("North perimeter", Vector3(0.0, 2.5, -33.0), Vector3(68.0, 6.0, 1.0), _material(WALL_COLOR))
	_add_box("South perimeter", Vector3(0.0, 2.5, 33.0), Vector3(68.0, 6.0, 1.0), _material(WALL_COLOR))
	_add_box("West perimeter", Vector3(-33.0, 2.5, 0.0), Vector3(1.0, 6.0, 68.0), _material(WALL_COLOR))
	_add_box("East perimeter", Vector3(33.0, 2.5, 0.0), Vector3(1.0, 6.0, 68.0), _material(WALL_COLOR))

	match selected_map:
		"Office":
			_office_layout()
			_office_visual_pass()
			_office_environment_pass()
		"Inferno":
			_inferno_layout()
			_inferno_visual_pass()
		"Sandyard":
			_sandyard_layout()
			_sandyard_visual_pass()
		"Vertigo":
			_vertigo_layout()
			_vertigo_visual_pass()
		_:
			_dust_layout()
			_dust_visual_pass()
			_dust_environment_pass()

	_add_site_marker("A", Vector3(-22.0, 0.015, -19.0), SITE_A_COLOR)
	if not single_site_mode:
		_add_site_marker("B", Vector3(22.0, 0.015, 19.0), SITE_B_COLOR)
	_add_landmark("Central lane", Vector3(0.0, 0.02, 0.0))


func _try_load_production_map() -> bool:
	# Only maps with a verified packaged production scene may use the GLB path.
	# Other selections must build their own named fallback, never silently show Dust II.
	if selected_map != "Dust II" and selected_map != "Office":
		return false
	var map_key := "office" if selected_map == "Office" else "dust_ii"
	var production_scene: Node3D
	var asset_pipeline := get_node_or_null("/root/AssetPipeline")
	if is_instance_valid(asset_pipeline):
		production_scene = asset_pipeline.call("instantiate_map", map_key) as Node3D
	else:
		# Headless --script test runs do not always register autoload names as
		# global identifiers. Load the packaged wrapper directly in that case.
		var wrapper_path := "res://assets/production/maps/" + map_key + ".tscn"
		if not ResourceLoader.exists(wrapper_path):
			return false
		var wrapper_pack := ResourceLoader.load(wrapper_path) as PackedScene
		if wrapper_pack != null:
			production_scene = wrapper_pack.instantiate() as Node3D
	if production_scene == null:
		return false
	production_scene.name = selected_map.replace(" ", "_") + "_Production"
	add_child(production_scene)

	# A wrapper scene can instantiate successfully while its GLB import fails
	# inside _ready(). Only treat the production map as loaded when the wrapper
	# confirms that its visual model and collision meshes are ready.
	if not bool(production_scene.get_meta("model_loaded", false)):
		push_warning("%s production model did not initialize; using the readable tactical fallback." % selected_map)
		production_scene.queue_free()
		return false

	set_meta("production_asset_scene_loaded", true)
	return true

func _dust_layout() -> void:
	# Dust II greybox: three readable lanes with deliberate openings between them.
	# Keep this geometry list shared with navigation so bots do not path through walls.
	for item in _dust_layout_boxes():
		_add_box(str(item[0]), item[1], item[2], _material(WALL_COLOR))
	_add_cover(Vector3(-24.0, 0.0, -21.0), Vector3(4.0, 1.8, 3.0))
	_add_cover(Vector3(-21.0, 0.0, -14.0), Vector3(3.0, 1.5, 3.0))
	_add_cover(Vector3(-24.0, 0.0, 1.0), Vector3(3.0, 1.4, 3.0))
	_add_cover(Vector3(22.0, 0.0, 15.0), Vector3(4.0, 1.7, 3.0))
	_add_cover(Vector3(24.0, 0.0, 25.0), Vector3(3.0, 1.4, 3.0))
	_add_cover(Vector3(0.0, 0.0, 7.0), Vector3(3.0, 1.4, 3.0))
	_add_cover(Vector3(-4.0, 0.0, -7.0), Vector3(3.0, 1.4, 3.0))
	_add_cover(Vector3(4.0, 0.0, -22.0), Vector3(4.0, 1.6, 3.0))
	_add_route_marker("A Long", Vector3(-24.0, 0.035, 8.0), Color("#d59b48"))
	_add_route_marker("Mid Doors", Vector3(0.0, 0.035, -15.0), Color("#c6b58e"))
	_add_route_marker("B Tunnels", Vector3(24.0, 0.035, 8.0), Color("#4bbbc4"))
	_add_route_marker("Catwalk", Vector3(-10.0, 0.035, -12.0), Color("#c6b58e"))

func _dust_layout_boxes() -> Array[Array]:
	# Segmented walls deliberately preserve doorways and cross-lane rotations.
	# T Spawn is south (+Z), CT Spawn is north (-Z); A is west and B is east.
	return [
		# A Long: two long sandstone facades, open at both ends.
		["A Long west facade", Vector3(-30.0, 2.5, -5.0), Vector3(1.0, 5.0, 42.0)],
		["A Long east facade north upper", Vector3(-18.0, 2.5, -24.0), Vector3(1.0, 5.0, 4.0)],
		["A Long east facade north lower", Vector3(-18.0, 2.5, -11.0), Vector3(1.0, 5.0, 6.0)],
		["A Long east facade south", Vector3(-18.0, 2.5, 10.0), Vector3(1.0, 5.0, 14.0)],
		["A site rear wall", Vector3(-24.0, 2.5, -29.0), Vector3(12.0, 5.0, 1.0)],
		# Mid walls are broken into sections so Short, Lower Mid and CT routes connect.
		["Mid west upper", Vector3(-6.0, 2.5, -19.0), Vector3(1.0, 5.0, 10.0)],
		["Mid west lower", Vector3(-6.0, 2.5, 18.0), Vector3(1.0, 5.0, 12.0)],
		["Mid east upper", Vector3(6.0, 2.5, -19.0), Vector3(1.0, 5.0, 10.0)],
		["Mid east lower", Vector3(6.0, 2.5, 18.0), Vector3(1.0, 5.0, 12.0)],
		["Mid north crosswall west", Vector3(-4.0, 2.5, -24.0), Vector3(4.0, 5.0, 1.0)],
		["Mid north crosswall east", Vector3(4.0, 2.5, -24.0), Vector3(4.0, 5.0, 1.0)],
		# B Tunnels form a corridor with a south entrance and a north rotation exit.
		["B Tunnels west facade", Vector3(18.0, 2.5, 15.0), Vector3(1.0, 5.0, 34.0)],
		["B Tunnels east facade", Vector3(30.0, 2.5, 15.0), Vector3(1.0, 5.0, 34.0)]
	]


func _dust_visual_pass() -> void:
	# Non-colliding architectural dressing: facade bands, pilasters and inset panels.
	# Gameplay collision remains owned by the greybox wall list above.
	var trim := _material(Color("#d2b997"))
	var trim_shadow := _material(Color("#806d55"))
	var inset := _material(Color("#9d876b"))
	var facades := [
		[Vector3(-29.42, 0.0, -5.0), 42.0],
		[Vector3(-18.58, 0.0, -24.0), 4.0],
		[Vector3(-18.58, 0.0, -11.0), 6.0],
		[Vector3(-18.58, 0.0, 10.0), 14.0],
		[Vector3(-5.42, 0.0, -19.0), 10.0],
		[Vector3(-5.42, 0.0, 18.0), 12.0],
		[Vector3(5.42, 0.0, -19.0), 10.0],
		[Vector3(5.42, 0.0, 18.0), 12.0],
		[Vector3(18.58, 0.0, 15.0), 34.0],
		[Vector3(29.42, 0.0, 15.0), 34.0]
	]
	for facade_index in range(facades.size()):
		var facade: Array = facades[facade_index]
		var face_x: float = facade[0].x
		var center_z: float = facade[0].z
		var length: float = facade[1]
		var direction := 1.0 if face_x < 0.0 else -1.0
		_add_detail_box("Facade plinth", Vector3(face_x, 0.28, center_z), Vector3(0.12, 0.34, length - 1.0), trim_shadow)
		_add_detail_box("Facade upper cornice", Vector3(face_x, 4.72, center_z), Vector3(0.18, 0.24, length - 0.5), trim)
		_add_detail_box("Facade roof cap", Vector3(face_x, 5.08, center_z), Vector3(0.34, 0.18, length + 0.2), trim_shadow)
		var post_count := maxi(2, int(length / 8.0))
		for post_index in range(post_count + 1):
			var post_z := center_z - length * 0.5 + 1.0 + float(post_index) * (length - 2.0) / float(post_count)
			_add_detail_box("Facade pilaster", Vector3(face_x + direction * 0.075, 2.48, post_z), Vector3(0.16, 4.25, 0.34), trim)
			_add_detail_box("Pilaster capital", Vector3(face_x + direction * 0.11, 4.48, post_z), Vector3(0.24, 0.22, 0.62), trim_shadow)
		for panel_index in range(post_count):
			var panel_z := center_z - length * 0.5 + 1.0 + (float(panel_index) + 0.5) * (length - 2.0) / float(post_count)
			_add_detail_box("Recessed facade panel", Vector3(face_x + direction * 0.035, 2.65, panel_z), Vector3(0.045, 2.3, maxf(1.4, (length - 2.0) / float(post_count) - 1.0)), inset)

	# Distinctive Dust II route landmarks: long approach, short stairs,
	# lower-mid connector, and the two tunnel mouths. All trim is textured
	# and deliberately kept outside the central player movement lanes.
	var arch_stone := _material(Color("#d7c19b"))
	var arch_shadow := _material(Color("#79664f"))
	# A Long gate frame and upper lintel.
	_add_detail_box("A Long gate left pier", Vector3(-29.0, 2.0, 13.0), Vector3(1.0, 4.0, 1.0), arch_stone)
	_add_detail_box("A Long gate right pier", Vector3(-19.0, 2.0, 13.0), Vector3(1.0, 4.0, 1.0), arch_stone)
	_add_detail_box("A Long gate lintel", Vector3(-24.0, 4.0, 13.0), Vector3(10.0, 0.65, 1.0), arch_stone)
	_add_detail_box("A Long gate shadow", Vector3(-24.0, 3.55, 12.42), Vector3(8.0, 0.12, 0.12), arch_shadow)
	# Short/Catwalk stair sidewalls and landing edge.
	_add_detail_box("Catwalk stair sidewall left", Vector3(-12.0, 0.85, -12.0), Vector3(0.35, 1.7, 9.0), arch_stone)
	_add_detail_box("Catwalk stair sidewall right", Vector3(-8.0, 0.85, -12.0), Vector3(0.35, 1.7, 9.0), arch_stone)
	_add_detail_box("Catwalk landing fascia", Vector3(-10.0, 1.45, -7.0), Vector3(4.8, 0.35, 2.0), arch_shadow)
	# Mid-to-lower-mid connector marker frame, leaving the passage clear.
	_add_detail_box("Lower mid connector left", Vector3(-5.35, 1.7, 8.0), Vector3(0.42, 3.4, 0.55), arch_stone)
	_add_detail_box("Lower mid connector right", Vector3(-0.65, 1.7, 8.0), Vector3(0.42, 3.4, 0.55), arch_stone)
	_add_detail_box("Lower mid connector lintel", Vector3(-3.0, 3.35, 8.0), Vector3(5.1, 0.45, 0.7), arch_stone)
	# B tunnel mouth ribs give the route a readable repeated silhouette.
	for tunnel_side in [-1.0, 1.0]:
		var tunnel_x: float = 24.0 + float(tunnel_side) * 5.0
		_add_detail_box("B tunnel entrance pier", Vector3(tunnel_x, 1.8, 1.8), Vector3(0.55, 3.6, 0.7), arch_stone)
	_add_detail_box("B tunnel entrance lintel", Vector3(24.0, 3.65, 1.8), Vector3(10.5, 0.55, 0.75), arch_stone)
	# Site floor markings are thin textured strips, not collision geometry.
	_add_detail_box("A site boundary front", Vector3(-22.0, 0.025, -14.0), Vector3(10.0, 0.035, 0.16), _material(Color("#b78b4c")))
	_add_detail_box("A site boundary side", Vector3(-27.0, 0.025, -19.0), Vector3(0.16, 0.035, 10.0), _material(Color("#b78b4c")))
	_add_detail_box("B site boundary front", Vector3(22.0, 0.025, 14.0), Vector3(10.0, 0.035, 0.16), _material(Color("#579da0")))
	_add_detail_box("B site boundary side", Vector3(27.0, 0.025, 19.0), Vector3(0.16, 0.035, 10.0), _material(Color("#579da0")))

	# Raised site identity boards and route-specific color accents.
	_add_detail_box("A site sign backing", Vector3(-22.0, 2.15, -27.9), Vector3(0.18, 1.1, 2.8), trim_shadow)
	_add_detail_box("B site sign backing", Vector3(27.9, 2.15, 19.0), Vector3(2.8, 1.1, 0.18), trim_shadow)
	_add_site_label("A", Vector3(-21.86, 2.15, -27.9), Color("#f0b85f"))
	_add_site_label("B", Vector3(27.9, 2.15, 19.0), Color("#6dd0d3"))

func _dust_environment_pass() -> void:
	# Dust II architecture dressing: decorative meshes preserve the existing
	# collision/navigation layout and keep primary combat sightlines readable.
	var sandstone := _material(Color("#c6ad88"))
	var light_stone := _material(Color("#ddc7a1"))
	var dark_stone := _material(Color("#75634e"))
	var wood := _material(Color("#594634"))
	var metal := _material(Color("#42484a"))
	var cloth := _material(Color("#a98b5d"))

	_add_detail_box("A Long parapet", Vector3(-24.0, 0.62, 10.0), Vector3(7.0, 1.2, 0.45), dark_stone)
	_add_detail_box("A Long rooftop", Vector3(-24.0, 5.35, -10.0), Vector3(13.0, 0.35, 19.0), sandstone)
	_add_detail_box("A Long tower", Vector3(-24.0, 7.0, -18.0), Vector3(8.0, 3.0, 7.0), light_stone)
	_add_detail_box("A Long tower shadow", Vector3(-24.0, 5.48, -18.0), Vector3(8.4, 0.18, 7.4), dark_stone)

	_add_detail_box("Mid door left", Vector3(-1.35, 2.0, -23.45), Vector3(2.55, 3.8, 0.22), wood)
	_add_detail_box("Mid door right", Vector3(1.35, 2.0, -23.45), Vector3(2.55, 3.8, 0.22), wood)
	_add_detail_box("Mid door brace left", Vector3(-1.35, 2.0, -23.30), Vector3(0.12, 3.4, 0.12), metal)
	_add_detail_box("Mid door brace right", Vector3(1.35, 2.0, -23.30), Vector3(0.12, 3.4, 0.12), metal)
	_add_detail_box("Mid door lintel", Vector3(0.0, 4.05, -23.4), Vector3(6.4, 0.35, 0.55), light_stone)

	for step_index in range(5):
		var step_z := -16.0 + float(step_index) * 1.55
		var step := MeshInstance3D.new()
		step.name = "Catwalk stair dressing"
		var step_mesh := BoxMesh.new()
		step_mesh.size = Vector3(3.0, 0.18 + float(step_index) * 0.12, 1.5)
		step.mesh = step_mesh
		step.position = Vector3(-10.0, 0.08 + float(step_index) * 0.12, step_z)
		step.material_override = light_stone
		add_child(step)

	for rib_index in range(5):
		var rib_z := 3.0 + float(rib_index) * 5.0
		_add_detail_box("B tunnel ceiling rib", Vector3(24.0, 4.65, rib_z), Vector3(11.0, 0.28, 0.32), dark_stone)
		_add_detail_box("B tunnel wall inset", Vector3(24.0, 2.4, rib_z), Vector3(0.08, 2.6, 3.2), sandstone)

	for site in [[Vector3(-22.0, 0.0, -19.0), true], [Vector3(22.0, 0.0, 19.0), false]]:
		var site_center: Vector3 = site[0]
		var is_a: bool = site[1]
		var site_wood: Material = wood if is_a else cloth
		_add_detail_box("Site crate large", site_center + Vector3(3.2, 0.65, 1.8), Vector3(2.2, 1.3, 1.8), site_wood)
		_add_detail_box("Site crate small", site_center + Vector3(-2.8, 0.42, -2.0), Vector3(1.5, 0.84, 1.5), sandstone)
		_add_detail_box("Site concrete block", site_center + Vector3(0.0, 0.48, 3.4), Vector3(3.0, 0.96, 1.2), dark_stone)
		_add_detail_box("Site sign post", site_center + Vector3(-4.0, 1.4, 0.0), Vector3(0.16, 2.8, 0.16), metal)

	for lamp_x in [-28.0, 28.0]:
		_add_detail_box("Courtyard lamp post", Vector3(lamp_x, 3.2, 26.0), Vector3(0.16, 6.4, 0.16), metal)
		_add_detail_box("Courtyard lamp head", Vector3(lamp_x, 6.35, 26.0), Vector3(0.8, 0.22, 0.5), light_stone)
	for crate_pos in [Vector3(-12.0, 0.55, 20.0), Vector3(12.0, 0.55, -20.0), Vector3(27.0, 0.55, -5.0)]:
		_add_detail_box("Scattered wooden crate", crate_pos, Vector3(1.4, 1.1, 1.4), wood)

func _add_detail_box(label: String, center: Vector3, dimensions: Vector3, material: Material) -> void:
	var instance := MeshInstance3D.new()
	instance.name = label
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	instance.mesh = mesh
	instance.material_override = material
	instance.position = center
	add_child(instance)

func _add_site_label(value: String, at: Vector3, color: Color) -> void:
	var label := Label3D.new()
	label.name = "Site " + value + " sign"
	label.text = value
	label.font_size = 64
	label.outline_size = 6
	label.outline_modulate = Color("#4a3c2d", 0.92)
	label.modulate = color
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = at
	add_child(label)

func _add_route_marker(label: String, center: Vector3, color: Color) -> void:
	var marker := MeshInstance3D.new()
	marker.name = "Route " + label
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.65
	mesh.bottom_radius = 0.65
	mesh.height = 0.035
	marker.mesh = mesh
	marker.position = center
	var marker_material := StandardMaterial3D.new()
	marker_material.albedo_color = Color(color, 0.68)
	marker_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	marker_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	marker_material.emission_enabled = true
	marker_material.emission = color
	marker_material.emission_energy_multiplier = 0.35
	marker.material_override = marker_material
	add_child(marker)

func _office_layout() -> void:
	for item in _office_layout_boxes():
		_add_box(str(item[0]), item[1], item[2], _material(WALL_COLOR))
	_add_cover(Vector3(-20.0, 0.0, -18.0), Vector3(3.0, 1.4, 2.0))
	_add_cover(Vector3(20.0, 0.0, 18.0), Vector3(3.0, 1.4, 2.0))
	_add_cover(Vector3(-8.0, 0.0, 2.0), Vector3(2.0, 1.2, 2.0))
	_add_cover(Vector3(8.0, 0.0, -2.0), Vector3(2.0, 1.2, 2.0))

func _office_layout_boxes() -> Array[Array]:
	# Segmented interior partitions create real doorways between the lobby,
	# main hall and side rooms. Keep this single list authoritative for nav.
	return [
		# Main hall walls: two 3m doorways per side, with broad combat lanes.
		["Main hall west north", Vector3(-7.0, 2.0, -22.5), Vector3(0.7, 4.0, 13.0)],
		["Main hall west center", Vector3(-7.0, 2.0, -8.0), Vector3(0.7, 4.0, 10.0)],
		["Main hall west south", Vector3(-7.0, 2.0, 8.0), Vector3(0.7, 4.0, 10.0)],
		["Main hall east north", Vector3(7.0, 2.0, -22.5), Vector3(0.7, 4.0, 13.0)],
		["Main hall east center", Vector3(7.0, 2.0, -8.0), Vector3(0.7, 4.0, 10.0)],
		["Main hall east south", Vector3(7.0, 2.0, 8.0), Vector3(0.7, 4.0, 10.0)],
		# Outer office partitions have a central doorway into each room wing.
		["West rooms divider north", Vector3(-20.0, 2.0, -15.0), Vector3(0.7, 4.0, 8.0)],
		["West rooms divider south", Vector3(-20.0, 2.0, -4.0), Vector3(0.7, 4.0, 8.0)],
		["East rooms divider north", Vector3(20.0, 2.0, -15.0), Vector3(0.7, 4.0, 8.0)],
		["East rooms divider south", Vector3(20.0, 2.0, -4.0), Vector3(0.7, 4.0, 8.0)],
		["Back hall west", Vector3(-15.0, 2.0, -24.0), Vector3(18.0, 4.0, 0.7)],
		["Back hall east", Vector3(15.0, 2.0, -24.0), Vector3(18.0, 4.0, 0.7)],
		["Lobby west", Vector3(-15.0, 2.0, 9.0), Vector3(16.0, 4.0, 0.7)],
		["Lobby east", Vector3(15.0, 2.0, 9.0), Vector3(16.0, 4.0, 0.7)]
	]

func _office_visual_pass() -> void:
	var trim := _material(Color("#c7c2b4"))
	var dark := _material(Color("#55585a"))
	var glass := _material(Color("#78939a"))
	for x in [-7.35, 7.35, -20.35, 20.35]:
		_add_detail_box("Office skirting", Vector3(x, 0.22, -8.0), Vector3(0.12, 0.32, 42.0), dark)
		_add_detail_box("Office ceiling beam", Vector3(x, 4.45, -8.0), Vector3(0.24, 0.24, 42.0), trim)
	for z in [-20.0, -5.0, 10.0, 24.0]:
		_add_detail_box("Corridor beam", Vector3(0.0, 4.55, z), Vector3(14.0, 0.22, 0.3), dark)
	for x in [-31.8, 31.8]:
		for z in [-20.0, -10.0, 0.0, 10.0]:
			_add_detail_box("Office window", Vector3(x, 2.8, z), Vector3(0.08, 1.3, 3.4), glass)
	_add_detail_box("A sign backing", Vector3(-29.0, 2.2, -18.0), Vector3(0.16, 1.0, 2.4), dark)
	_add_detail_box("B sign backing", Vector3(29.0, 2.2, 18.0), Vector3(2.4, 1.0, 0.16), dark)
	_add_site_label("A", Vector3(-28.85, 2.2, -18.0), Color("#f0b85f"))
	_add_site_label("B", Vector3(29.0, 2.2, 18.0), Color("#6dd0d3"))

func _office_environment_pass() -> void:
	var desk := _material(Color("#695747"))
	var metal := _material(Color("#42484a"))
	for desk_pos in [Vector3(-23.0, 0.45, -12.0), Vector3(-23.0, 0.45, -4.0), Vector3(23.0, 0.45, -12.0), Vector3(23.0, 0.45, -4.0)]:
		_add_detail_box("Office desk", desk_pos, Vector3(3.0, 0.9, 1.6), desk)
		_add_detail_box("Office monitor", desk_pos + Vector3(0.0, 0.85, -0.25), Vector3(0.9, 0.65, 0.12), metal)
	for lamp_z in [-24.0, -12.0, 0.0, 12.0, 24.0]:
		_add_detail_box("Office ceiling light", Vector3(0.0, 4.88, lamp_z), Vector3(2.6, 0.08, 0.55), _material(Color("#eee8d7")))

func _inferno_layout() -> void:
	_add_box("Apartments block", Vector3(-18.0, 3.0, -9.0), Vector3(13.0, 6.0, 18.0), _material(_map_wall_tint()))
	_add_box("Arch divider", Vector3(0.0, 2.0, 0.0), Vector3(2.0, 4.0, 22.0), _material(_map_wall_tint()))
	_add_box("Banana wall", Vector3(18.0, 2.0, 10.0), Vector3(14.0, 4.0, 2.0), _material(_map_wall_tint()))
	_add_cover(Vector3(-4.0, 0.0, -18.0), Vector3(5.0, 1.5, 3.0))
	_add_cover(Vector3(9.0, 0.0, -8.0), Vector3(3.0, 1.7, 5.0))
	_add_cover(Vector3(22.0, 0.0, 18.0), Vector3(4.0, 1.5, 3.0))
	_add_route_marker("Apartments", Vector3(-18.0, 0.035, -22.0), SITE_A_COLOR)
	_add_route_marker("Arch", Vector3(0.0, 0.035, 0.0), Color("#c6b58e"))
	_add_route_marker("Banana", Vector3(22.0, 0.035, 18.0), SITE_B_COLOR)

func _sandyard_layout() -> void:
	_add_box("Market block", Vector3(-17.0, 2.5, 0.0), Vector3(9.0, 5.0, 22.0), _material(_map_wall_tint()))
	_add_box("Warehouse block", Vector3(17.0, 2.5, -1.0), Vector3(10.0, 5.0, 22.0), _material(_map_wall_tint()))
	_add_box("Courtyard divider", Vector3(0.0, 1.5, 13.0), Vector3(22.0, 3.0, 2.0), _material(_map_wall_tint()))
	_add_cover(Vector3(-7.0, 0.0, -19.0), Vector3(4.0, 1.5, 4.0))
	_add_cover(Vector3(8.0, 0.0, 18.0), Vector3(4.0, 1.5, 4.0))
	_add_cover(Vector3(0.0, 0.0, -4.0), Vector3(3.0, 1.2, 3.0))
	_add_route_marker("Market", Vector3(-17.0, 0.035, 16.0), SITE_A_COLOR)
	_add_route_marker("Courtyard", Vector3(0.0, 0.035, 16.0), Color("#c6b58e"))
	_add_route_marker("Warehouse", Vector3(17.0, 0.035, -18.0), SITE_B_COLOR)

func _vertigo_layout() -> void:
	_add_box("West tower", Vector3(-20.0, 3.0, -8.0), Vector3(10.0, 6.0, 19.0), _material(_map_wall_tint()))
	_add_box("East tower", Vector3(20.0, 3.0, 9.0), Vector3(10.0, 6.0, 19.0), _material(_map_wall_tint()))
	_add_box("Raised bridge", Vector3(0.0, 1.0, 0.0), Vector3(19.0, 2.0, 5.0), _material(Color("#8b8981")))
	_add_box("Bridge rail north", Vector3(0.0, 2.0, -2.7), Vector3(19.0, 2.0, 0.5), _material(_map_wall_tint()))
	_add_box("Bridge rail south", Vector3(0.0, 2.0, 2.7), Vector3(19.0, 2.0, 0.5), _material(_map_wall_tint()))
	_add_cover(Vector3(-8.0, 0.0, 16.0), Vector3(4.0, 1.5, 3.0))
	_add_cover(Vector3(9.0, 0.0, -16.0), Vector3(4.0, 1.5, 3.0))
	_add_route_marker("West Tower", Vector3(-20.0, 0.035, 16.0), SITE_A_COLOR)
	_add_route_marker("Bridge", Vector3(0.0, 0.035, 0.0), Color("#c6b58e"))
	_add_route_marker("East Tower", Vector3(20.0, 0.035, -16.0), SITE_B_COLOR)

func _inferno_visual_pass() -> void:
	# Warm southern-European masonry, tiled awnings and readable arch details.
	var terracotta := _material(Color("#a9543f"))
	var pale_stone := _material(Color("#d8b995"))
	var shadow_stone := _material(Color("#765447"))
	var timber := _material(Color("#543b31"))
	var iron := _material(Color("#343b3d"))
	# Apartments facade bands and window recesses, kept outside the main lane.
	for z in [-16.0, -9.0, -2.0]:
		_add_detail_box("Inferno apartment window recess", Vector3(-11.36, 3.55, z), Vector3(0.08, 1.25, 2.2), shadow_stone)
		_add_detail_box("Inferno window sill", Vector3(-11.25, 2.82, z), Vector3(0.28, 0.16, 2.55), pale_stone)
		_add_detail_box("Inferno window lintel", Vector3(-11.25, 4.28, z), Vector3(0.28, 0.18, 2.55), pale_stone)
	_add_detail_box("Apartments lower cornice", Vector3(-18.0, 0.42, -9.0), Vector3(13.2, 0.28, 18.2), shadow_stone)
	_add_detail_box("Apartments roof coping", Vector3(-18.0, 6.12, -9.0), Vector3(13.5, 0.24, 18.5), pale_stone)
	# Arch divider receives a contrasting stone frame without closing its route.
	for z in [-10.6, 10.6]:
		_add_detail_box("Arch stone pier", Vector3(0.0, 2.15, z), Vector3(2.45, 4.3, 0.48), pale_stone)
	_add_detail_box("Arch crown", Vector3(0.0, 4.2, 0.0), Vector3(2.5, 0.28, 1.0), terracotta)
	# Banana-side awning, wall lamps and site props add a distinct silhouette.
	_add_detail_box("Banana awning", Vector3(18.0, 4.15, 8.55), Vector3(10.0, 0.18, 2.1), terracotta)
	for x in [14.0, 18.0, 22.0]:
		_add_detail_box("Banana awning support", Vector3(x, 3.15, 8.6), Vector3(0.12, 2.0, 0.12), timber)
	for site_center in [Vector3(-22.0, 0.0, -19.0), Vector3(22.0, 0.0, 19.0)]:
		_add_detail_box("Inferno site timber crate", site_center + Vector3(3.0, 0.55, 2.2), Vector3(1.8, 1.1, 1.6), timber)
		_add_detail_box("Inferno site stone cover", site_center + Vector3(-2.8, 0.45, -2.2), Vector3(2.0, 0.9, 1.3), shadow_stone)
	for lamp_z in [-18.0, 0.0, 18.0]:
		_add_detail_box("Inferno wall lamp", Vector3(29.0, 3.2, lamp_z), Vector3(0.22, 0.55, 0.35), iron)

func _sandyard_visual_pass() -> void:
	# Sun-bleached market plaster, dark warehouse steel and painted wayfinding.
	var plaster := _material(Color("#e0c18d"))
	var plaster_shadow := _material(Color("#987b55"))
	var canopy := _material(Color("#b84e3d"))
	var steel := _material(Color("#515d63"))
	var steel_light := _material(Color("#9aa4a3"))
	var wood := _material(Color("#765337"))
	# Market shopfront: layered sign, awning and shutter slats.
	_add_detail_box("Market signboard", Vector3(-12.35, 4.05, -2.0), Vector3(0.18, 1.0, 8.0), wood)
	_add_detail_box("Market awning", Vector3(-12.0, 3.45, 2.0), Vector3(2.6, 0.18, 8.0), canopy)
	for z in [-1.0, 1.0, 3.0, 5.0]:
		_add_detail_box("Market shutter slat", Vector3(-12.25, 1.7, z), Vector3(0.12, 0.12, 1.3), steel)
	# Warehouse ribbing and roof girders create an industrial profile.
	_add_detail_box("Warehouse roof fascia", Vector3(17.0, 5.12, -1.0), Vector3(10.4, 0.24, 22.4), steel)
	for z in range(-10, 10, 2):
		_add_detail_box("Warehouse vertical rib", Vector3(11.92, 2.5, float(z) - 1.0), Vector3(0.18, 4.8, 0.22), steel_light)
	for z in [-8.0, -1.0, 6.0]:
		_add_detail_box("Warehouse loading frame", Vector3(11.88, 2.35, z), Vector3(0.22, 3.2, 2.8), steel)
	# Courtyard divider receives capped ends and warm coping stones.
	for x in [-10.0, 0.0, 10.0]:
		_add_detail_box("Courtyard divider cap", Vector3(x, 3.12, 13.0), Vector3(0.32, 0.22, 2.2), plaster)
	_add_detail_box("Courtyard market paving", Vector3(0.0, 0.025, 16.0), Vector3(16.0, 0.05, 2.0), plaster_shadow)
	# Stacked crates stay at the outer edges so combat lanes remain clear.
	for crate_pos in [Vector3(-8.0, 0.55, -22.0), Vector3(9.0, 0.55, 22.0), Vector3(25.0, 0.55, -20.0)]:
		_add_detail_box("Sandyard timber crate", crate_pos, Vector3(1.6, 1.1, 1.6), wood)
	_add_detail_box("Sandyard A sign backing", Vector3(-28.8, 2.4, -18.0), Vector3(0.16, 1.0, 2.0), steel)
	_add_detail_box("Sandyard B sign backing", Vector3(28.8, 2.4, 18.0), Vector3(2.0, 1.0, 0.16), steel)
	_add_site_label("A", Vector3(-28.68, 2.4, -18.0), Color("#f1c16d"))
	_add_site_label("B", Vector3(28.8, 2.4, 18.0), Color("#6dd0d3"))

func _vertigo_visual_pass() -> void:
	# High-rise construction site: concrete, steel reinforcement and safety paint.
	var concrete := _material(Color("#9ba3a4"))
	var concrete_dark := _material(Color("#515b61"))
	var safety_yellow := _material(Color("#e0b83f"))
	var safety_black := _material(Color("#252c30"))
	var glass := _material(Color("#668895"))
	var steel := _material(Color("#424c52"))
	# Tower floor bands and window bays; no collision is added by dressing.
	for x in [-25.1, 25.1]:
		for z in [-14.0, -6.0, 2.0, 10.0]:
			_add_detail_box("Vertigo tower window", Vector3(x, 3.2, z), Vector3(0.08, 1.65, 3.8), glass)
		_add_detail_box("Vertigo tower floor band", Vector3(x, 5.75, -8.0), Vector3(0.24, 0.28, 19.2), concrete_dark)
	# Bridge edge markings and structural cross members.
	for x in range(-8, 10, 3):
		_add_detail_box("Bridge safety stripe", Vector3(float(x), 2.035, -2.42), Vector3(1.2, 0.045, 0.12), safety_yellow)
		_add_detail_box("Bridge underside girder", Vector3(float(x), -0.18, 0.0), Vector3(0.22, 0.34, 5.0), steel)
	_add_detail_box("Bridge north cap", Vector3(0.0, 3.05, -2.7), Vector3(19.2, 0.16, 0.62), safety_yellow)
	_add_detail_box("Bridge south cap", Vector3(0.0, 3.05, 2.7), Vector3(19.2, 0.16, 0.62), safety_yellow)
	# Tower rooftop HVAC and construction materials kept against perimeter walls.
	for unit_pos in [Vector3(-20.0, 6.55, -14.0), Vector3(20.0, 6.55, 14.0)]:
		_add_detail_box("Vertigo HVAC unit", unit_pos, Vector3(2.2, 1.1, 2.4), concrete_dark)
		_add_detail_box("Vertigo HVAC grille", unit_pos + Vector3(0.0, 0.0, 1.22), Vector3(1.4, 0.55, 0.08), steel)
	_add_detail_box("Vertigo A sign backing", Vector3(-28.8, 2.4, -18.0), Vector3(0.16, 1.0, 2.0), concrete_dark)
	_add_detail_box("Vertigo B sign backing", Vector3(28.8, 2.4, 18.0), Vector3(2.0, 1.0, 0.16), concrete_dark)
	_add_site_label("A", Vector3(-28.68, 2.4, -18.0), Color("#f1c16d"))
	_add_site_label("B", Vector3(28.8, 2.4, 18.0), Color("#6dd0d3"))

func get_route_landmarks() -> Dictionary:
	match selected_map:
		"Inferno":
			return {
				"T Spawn": Vector3(0.0, 0.0, 26.0),
				"Apartments": Vector3(-18.0, 0.0, -22.0),
				"Arch": Vector3(0.0, 0.0, 0.0),
				"Banana": Vector3(22.0, 0.0, 18.0),
				"A Site": Vector3(-22.0, 0.0, -19.0),
				"B Site": Vector3(22.0, 0.0, 19.0),
				"CT Spawn": Vector3(0.0, 0.0, -26.0)
			}
		"Sandyard":
			return {
				"T Spawn": Vector3(0.0, 0.0, 26.0),
				"Market": Vector3(-17.0, 0.0, 16.0),
				"Courtyard": Vector3(0.0, 0.0, 16.0),
				"Warehouse": Vector3(17.0, 0.0, -18.0),
				"A Site": Vector3(-22.0, 0.0, -19.0),
				"B Site": Vector3(22.0, 0.0, 19.0),
				"CT Spawn": Vector3(0.0, 0.0, -26.0)
			}
		"Vertigo":
			return {
				"T Spawn": Vector3(0.0, 0.0, 26.0),
				"West Tower": Vector3(-20.0, 0.0, 16.0),
				"Bridge": Vector3(0.0, 0.0, 0.0),
				"East Tower": Vector3(20.0, 0.0, -16.0),
				"A Site": Vector3(-22.0, 0.0, -19.0),
				"B Site": Vector3(22.0, 0.0, 19.0),
				"CT Spawn": Vector3(0.0, 0.0, -26.0)
			}
	if selected_map == "Office":
		return {
			"T Spawn": Vector3(0.0, 0.0, 26.0),
			"Front Entrance": Vector3(0.0, 0.0, 16.0),
			"Lobby": Vector3(0.0, 0.0, 9.0),
			"Main Hall": Vector3(0.0, 0.0, -8.0),
			"Office Rooms": Vector3(-20.0, 0.0, -8.0),
			"Hostage Area": Vector3(20.0, 0.0, -8.0),
			"Back Hall": Vector3(0.0, 0.0, -24.0),
			"A Site": Vector3(-22.0, 0.0, -19.0),
			"B Site": Vector3(22.0, 0.0, 19.0),
			"CT Spawn": Vector3(0.0, 0.0, -26.0)
		}
	return {
		"T Spawn": Vector3(0.0, 0.0, 26.0),
		"A Long": Vector3(-24.0, 0.0, 8.0),
		"Long Doors": Vector3(-24.0, 0.0, 13.0),
		"A Site": Vector3(-22.0, 0.0, -19.0),
		"Short": Vector3(-10.0, 0.0, -8.0),
		"Catwalk": Vector3(-10.0, 0.0, -12.0),
		"Mid": Vector3(0.0, 0.0, -8.0),
		"Mid Doors": Vector3(0.0, 0.0, -15.0),
		"Lower Mid": Vector3(-3.0, 0.0, 8.0),
		"Upper Tunnels": Vector3(24.0, 0.0, 5.0),
		"B Tunnels": Vector3(24.0, 0.0, 8.0),
		"B Site": Vector3(22.0, 0.0, 19.0),
		"CT Spawn": Vector3(0.0, 0.0, -26.0)
	}

func get_bombsite_positions() -> Dictionary:
	var sites := {
		"A": Vector3(-22.0, 0.0, -19.0)
	}
	if not single_site_mode:
		sites["B"] = Vector3(22.0, 0.0, 19.0)

	# The imported Dust II asset is normalized around a floor band above Y=0.
	# Keep the authored X/Z intent, but resolve each objective to the real GLB
	# walkable surface so bots and the human player share the same ground plane.
	if selected_map == "Dust II" and bool(get_meta("using_production_map", false)):
		var reserved_sites: Array[Vector3] = []
		var surface_offsets: Dictionary = {}
		for site_name in sites.keys():
			var authored_position: Vector3 = sites[site_name]
			var resolved_position := _resolve_production_spawn_surface(authored_position, reserved_sites)
			sites[site_name] = resolved_position
			reserved_sites.append(resolved_position)
			surface_offsets[site_name] = Vector2(
				resolved_position.x - authored_position.x,
				resolved_position.z - authored_position.z
			).length()
		set_meta("production_bombsite_surface_offsets", surface_offsets)
	return sites

func _variant_index() -> int:
	return 0

func _map_wall_tint() -> Color:
	match selected_map:
		"Inferno":
			return Color("#b77c62")
		"Sandyard":
			return Color("#c7a36f")
		"Vertigo":
			return Color("#899295")
	return WALL_COLOR

func _floor_tint() -> Color:
	match selected_map:
		"Inferno":
			return Color("#82776d")
		"Sandyard":
			return Color("#c5a574")
		"Vertigo":
			return Color("#737a7d")
	return FLOOR_COLOR

func _material(color: Color) -> StandardMaterial3D:
	# Reliable mobile fallback material: avoid runtime NoiseTexture2D generation.
	# On some Android Compatibility devices procedural textures can appear black
	# or remain unready during the first frames, making the entire map look absent.
	var key := color.to_html()
	if _material_cache.has(key):
		return _material_cache[key] as StandardMaterial3D
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.92
	mat.metallic = 0.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	# Mobile Compatibility rendering can under-light procedural fallback geometry;
	# keep the playable layout readable even when imported PBR assets fail.
	_material_cache[key] = mat
	return mat

func _add_box(label: String, center: Vector3, dimensions: Vector3, material: Material) -> void:
	var body := StaticBody3D.new()
	body.name = label
	body.position = center
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	mesh_instance.mesh = mesh
	mesh_instance.material_override = material
	body.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dimensions
	collision.shape = shape
	body.add_child(collision)
	add_child(body)

func _add_cover(center: Vector3, dimensions: Vector3) -> void:
	_add_box("Tactical cover", center + Vector3.UP * dimensions.y * 0.5, dimensions, _material(COVER_COLOR))

func _add_site_marker(label: String, center: Vector3, color: Color) -> void:
	var marker := MeshInstance3D.new()
	marker.name = "Bomb Site " + label
	var mesh := CylinderMesh.new()
	mesh.top_radius = 4.0
	mesh.bottom_radius = 4.0
	mesh.height = 0.025
	marker.mesh = mesh
	marker.position = center
	# Floor markers avoid procedural noise textures, which can show up as
	# black glyph-like patches on some Android Compatibility devices.
	var marker_material := StandardMaterial3D.new()
	marker_material.albedo_color = Color(color, 0.52)
	marker_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	marker_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	marker_material.emission_enabled = true
	marker_material.emission = color
	marker_material.emission_energy_multiplier = 0.28
	marker.material_override = marker_material
	add_child(marker)

func _add_landmark(label: String, center: Vector3) -> void:
	var marker := MeshInstance3D.new()
	marker.name = label
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1.0, 0.03, 12.0)
	marker.mesh = mesh
	marker.position = center
	marker.material_override = _material(Color("#d4c6a4"))
	add_child(marker)


func get_navigation_obstacles() -> Array[Rect2]:
	var obstacles: Array[Rect2] = [
		_nav_rect(Vector3(0.0, 0.0, -33.0), Vector3(68.0, 6.0, 1.0)),
		_nav_rect(Vector3(0.0, 0.0, 33.0), Vector3(68.0, 6.0, 1.0)),
		_nav_rect(Vector3(-33.0, 0.0, 0.0), Vector3(1.0, 6.0, 68.0)),
		_nav_rect(Vector3(33.0, 0.0, 0.0), Vector3(1.0, 6.0, 68.0))
	]
	var layout_boxes: Array[Array] = []
	match selected_map:
		"Inferno":
			layout_boxes = [
				[Vector3(-18.0, 0.0, -9.0), Vector3(13.0, 6.0, 18.0)],
				[Vector3(0.0, 0.0, 0.0), Vector3(2.0, 4.0, 22.0)],
				[Vector3(18.0, 0.0, 10.0), Vector3(14.0, 4.0, 2.0)],
				[Vector3(-4.0, 0.0, -18.0), Vector3(5.0, 1.5, 3.0)],
				[Vector3(9.0, 0.0, -8.0), Vector3(3.0, 1.7, 5.0)],
				[Vector3(22.0, 0.0, 18.0), Vector3(4.0, 1.5, 3.0)]
			]
		"Sandyard":
			layout_boxes = [
				[Vector3(-17.0, 0.0, 0.0), Vector3(9.0, 5.0, 22.0)],
				[Vector3(17.0, 0.0, -1.0), Vector3(10.0, 5.0, 22.0)],
				[Vector3(0.0, 0.0, 13.0), Vector3(22.0, 3.0, 2.0)],
				[Vector3(-7.0, 0.0, -19.0), Vector3(4.0, 1.5, 4.0)],
				[Vector3(8.0, 0.0, 18.0), Vector3(4.0, 1.5, 4.0)],
				[Vector3(0.0, 0.0, -4.0), Vector3(3.0, 1.2, 3.0)]
			]
		"Office":
			for item in _office_layout_boxes():
				layout_boxes.append([item[1], item[2]])
		"Vertigo":
			layout_boxes = [
				[Vector3(-20.0, 0.0, -8.0), Vector3(10.0, 6.0, 19.0)],
				[Vector3(20.0, 0.0, 9.0), Vector3(10.0, 6.0, 19.0)],
				[Vector3(0.0, 0.0, 0.0), Vector3(19.0, 2.0, 5.0)],
				[Vector3(0.0, 0.0, -2.7), Vector3(19.0, 2.0, 0.5)],
				[Vector3(0.0, 0.0, 2.7), Vector3(19.0, 2.0, 0.5)],
				[Vector3(-8.0, 0.0, 16.0), Vector3(4.0, 1.5, 3.0)],
				[Vector3(9.0, 0.0, -16.0), Vector3(4.0, 1.5, 3.0)]
			]
		_:
			for item in _dust_layout_boxes():
				layout_boxes.append([item[1], item[2]])
	for item in layout_boxes:
		obstacles.append(_nav_rect(item[0], item[1]))

	# Office desks/cover are solid gameplay props; keep bot navigation aligned.
	if selected_map == "Office":
		var office_cover_boxes: Array[Array] = [
			[Vector3(-20.0, 0.0, -18.0), Vector3(3.0, 1.4, 2.0)],
			[Vector3(20.0, 0.0, 18.0), Vector3(3.0, 1.4, 2.0)],
			[Vector3(-8.0, 0.0, 2.0), Vector3(2.0, 1.2, 2.0)],
			[Vector3(8.0, 0.0, -2.0), Vector3(2.0, 1.2, 2.0)]
		]
		for cover in office_cover_boxes:
			obstacles.append(_nav_rect(cover[0], cover[1]))

	# Dust II cover props are solid in the world too. Keep the navigation
	# obstacle grid in sync so bots route around crates instead of walking
	# directly through their collision shapes.
	if selected_map == "Dust II":
		var dust_cover_boxes: Array[Array] = [
			[Vector3(-24.0, 0.0, -21.0), Vector3(4.0, 1.8, 3.0)],
			[Vector3(-21.0, 0.0, -14.0), Vector3(3.0, 1.5, 3.0)],
			[Vector3(-24.0, 0.0, 1.0), Vector3(3.0, 1.4, 3.0)],
			[Vector3(22.0, 0.0, 15.0), Vector3(4.0, 1.7, 3.0)],
			[Vector3(24.0, 0.0, 25.0), Vector3(3.0, 1.4, 3.0)],
			[Vector3(0.0, 0.0, 7.0), Vector3(3.0, 1.4, 3.0)],
			[Vector3(-4.0, 0.0, -7.0), Vector3(3.0, 1.4, 3.0)],
			[Vector3(4.0, 0.0, -22.0), Vector3(4.0, 1.6, 3.0)]
		]
		for cover in dust_cover_boxes:
			obstacles.append(_nav_rect(cover[0], cover[1]))
	return obstacles

func _nav_rect(center: Vector3, dimensions: Vector3) -> Rect2:
	return Rect2(
		Vector2(center.x - dimensions.x * 0.5, center.z - dimensions.z * 0.5),
		Vector2(dimensions.x, dimensions.z)
	)

func clear_production_spawn_cache() -> void:
	_resolved_production_spawns.clear()
	_resolved_team_spawn_formations.clear()
	_baked_navigation_candidates.clear()
	_baked_navigation_candidates_ready = false


func get_team_spawn_points(team: int, count: int, start_index: int = 0) -> Array[Vector3]:
	# The local Alpha player owns slot 0. BotRoster requests Alpha from slot 1,
	# preventing the first Alpha bot from spawning on top of the human player.
	var alpha_points: Array[Vector3]
	var bravo_points: Array[Vector3]
	if selected_map == "Office":
		alpha_points = [
			Vector3(-4.0, 0.0, 25.0),
			Vector3(-2.0, 0.0, 27.0),
			Vector3(0.0, 0.0, 27.5),
			Vector3(2.0, 0.0, 27.0),
			Vector3(4.0, 0.0, 25.0)
		]
		bravo_points = [
			Vector3(-4.0, 0.0, -27.0),
			Vector3(-2.0, 0.0, -27.5),
			Vector3(0.0, 0.0, -27.5),
			Vector3(2.0, 0.0, -27.5),
			Vector3(4.0, 0.0, -27.0)
		]
	else:
		alpha_points = [
			Vector3(-10.0, 0.0, 25.0),
			Vector3(-5.0, 0.0, 27.0),
			Vector3(0.0, 0.0, 27.5),
			Vector3(5.0, 0.0, 27.0),
			Vector3(10.0, 0.0, 25.0)
		]
		bravo_points = [
			Vector3(-10.0, 0.0, -27.0),
			Vector3(-5.0, 0.0, -27.5),
			Vector3(0.0, 0.0, -27.5),
			Vector3(5.0, 0.0, -27.5),
			Vector3(10.0, 0.0, -27.0)
		]
	var source := alpha_points if team == 0 else bravo_points
	var result: Array[Vector3] = []
	if selected_map == "Dust II" and bool(get_meta("using_production_map", false)):
		var team_key := str(team)
		if not _resolved_team_spawn_formations.has(team_key):
			var formation: Array[Vector3] = []
			var reserved_positions: Array[Vector3] = []
			for authored_point in source:
				var resolved_point := _resolve_production_spawn_surface(authored_point, reserved_positions)
				formation.append(resolved_point)
				reserved_positions.append(resolved_point)
			_resolved_team_spawn_formations[team_key] = formation
		var cached_formation: Array = _resolved_team_spawn_formations[team_key]
		for index in range(start_index, mini(start_index + count, cached_formation.size())):
			result.append(cached_formation[index] as Vector3)
	else:
		for index in range(start_index, mini(start_index + count, source.size())):
			result.append(source[index])
	return result


func _ensure_production_floor_samples() -> void:
	if _production_floor_scan_complete:
		return
	_production_floor_scan_complete = true
	var world := get_world_3d()
	if world == null:
		return

	var excluded_rids: Array[RID] = []
	var production := get_node_or_null("Dust_II_Production")
	if is_instance_valid(production):
		var safety_floor := production.get_node_or_null("DustIISafetyFloor") as StaticBody3D
		if is_instance_valid(safety_floor):
			excluded_rids.append(safety_floor.get_rid())

	# The imported GLB's walkable plane is not aligned with the greybox's
	# hand-authored spawn coordinates. Discover the dominant horizontal floor
	# band across the normalized model bounds once, instead of assuming that
	# (-10, 0, 25) is a valid point or trusting the invisible catch floor.
	var height_bands: Dictionary = {}
	var probe_count := 0
	for x_index in range(PRODUCTION_FLOOR_SCAN_CELLS + 1):
		var x := PRODUCTION_FLOOR_SCAN_MIN + float(x_index) * PRODUCTION_FLOOR_SCAN_STEP
		for z_index in range(PRODUCTION_FLOOR_SCAN_CELLS + 1):
			var z := PRODUCTION_FLOOR_SCAN_MIN + float(z_index) * PRODUCTION_FLOOR_SCAN_STEP
			probe_count += 1
			var ray_start := to_global(Vector3(x, 40.0, z))
			var ray_end := to_global(Vector3(float(x), -12.0, float(z)))
			var query := PhysicsRayQueryParameters3D.create(ray_start, ray_end, 1, excluded_rids)
			var hit := world.direct_space_state.intersect_ray(query)
			if hit.is_empty():
				continue
			var hit_normal: Vector3 = hit.get("normal", Vector3.ZERO)
			if hit_normal.dot(Vector3.UP) < 0.72:
				continue
			var hit_position: Vector3 = to_local(hit["position"])
			if hit_position.y < -0.2 or hit_position.y > 12.0:
				continue
			var band := roundi(hit_position.y * 2.0)
			var band_samples: Array = height_bands.get(band, [])
			band_samples.append({
				"cell": Vector2i(x_index, z_index),
				"point": hit_position
			})
			height_bands[band] = band_samples

	var best_band := 0
	var best_count := 0
	for band_value in height_bands.keys():
		var candidate_band := int(band_value)
		var candidate_samples: Array = height_bands[candidate_band]
		if candidate_samples.size() > best_count or (candidate_samples.size() == best_count and candidate_band < best_band):
			best_band = candidate_band
			best_count = candidate_samples.size()

	if best_count > 0:
		var dominant_samples: Array = height_bands[best_band]
		for sample in dominant_samples:
			var sample_entry: Dictionary = sample
			var floor_point: Vector3 = sample_entry["point"]
			var grid_cell: Vector2i = sample_entry["cell"]
			_production_walkable_samples.append(floor_point)
			_production_floor_grid[grid_cell] = floor_point
		for sample_cell_variant in _production_floor_grid.keys():
			var sample_cell: Vector2i = sample_cell_variant
			if _is_production_sample_navigable(sample_cell):
				_production_navigation_samples.append(_production_floor_grid[sample_cell])
	set_meta("production_navigation_sample_count", _production_navigation_samples.size())
	set_meta("production_floor_probe_count", probe_count)
	set_meta("production_floor_sample_count", _production_walkable_samples.size())
	set_meta("production_floor_scan_min", PRODUCTION_FLOOR_SCAN_MIN)
	set_meta("production_floor_scan_step", PRODUCTION_FLOOR_SCAN_STEP)
	if not _production_walkable_samples.is_empty():
		set_meta("production_floor_height", float(best_band) * 0.5)
		print("Dust II walkable surface scan: %d probes, %d floor samples, dominant height %.2f" % [probe_count, _production_walkable_samples.size(), float(best_band) * 0.5])
	else:
		push_warning("Dust II: no upward-facing production floor collisions found in the normalized model bounds.")


func _is_production_sample_navigable(sample_cell: Vector2i) -> bool:
	# The navigation builder emits a tile when at least three of its four
	# floor-probed corners exist. A spawn sample must belong to one such tile;
	# otherwise it may sit on an isolated collision island with no bot route.
	var origin_offsets: Array[Vector2i] = [
		Vector2i.ZERO,
		Vector2i(-1, 0),
		Vector2i(0, -1),
		Vector2i(-1, -1)
	]
	for offset in origin_offsets:
		var origin := sample_cell + offset
		if origin.x < 0 or origin.y < 0 or origin.x >= PRODUCTION_FLOOR_SCAN_CELLS or origin.y >= PRODUCTION_FLOOR_SCAN_CELLS:
			continue
		var valid_corners := 0
		var corners: Array[Vector2i] = [
			origin,
			origin + Vector2i(1, 0),
			origin + Vector2i(0, 1),
			origin + Vector2i(1, 1)
		]
		for corner in corners:
			if _production_floor_grid.has(corner):
				valid_corners += 1
		if valid_corners >= 3:
			return true
	return false


func get_production_floor_grid() -> Dictionary:
	_ensure_production_floor_samples()
	return _production_floor_grid.duplicate()


func _resolve_production_spawn_surface(desired: Vector3, reserved_positions: Array[Vector3] = []) -> Vector3:
	set_meta("last_spawn_surface_resolved", false)
	var cache_key := str(desired.x) + ":" + str(desired.z)
	if _resolved_production_spawns.has(cache_key):
		set_meta("last_spawn_surface_resolved", true)
		set_meta("production_spawn_surface_hits", int(get_meta("production_spawn_surface_hits", 0)) + 1)
		return _resolved_production_spawns[cache_key] as Vector3

	_ensure_production_floor_samples()
	var navigation_region := get_tree().get_first_node_in_group("production_navigation_region") as NavigationRegion3D
	if is_instance_valid(navigation_region) and navigation_region.navigation_mesh != null:
		var baked_mesh := navigation_region.navigation_mesh
		if not _baked_navigation_candidates_ready:
			var baked_vertices := baked_mesh.get_vertices()
			for polygon_index in range(baked_mesh.get_polygon_count()):
				var polygon := baked_mesh.get_polygon(polygon_index)
				if polygon.size() < 3:
					continue
				var polygon_center := Vector3.ZERO
				for vertex_index in polygon:
					polygon_center += baked_vertices[vertex_index]
				polygon_center /= float(polygon.size())
				var world_center := navigation_region.global_transform * polygon_center
				var snapped_center := NavigationServer3D.region_get_closest_point(navigation_region.get_rid(), world_center)
				if snapped_center != Vector3.ZERO:
					_baked_navigation_candidates.append(snapped_center)
			_baked_navigation_candidates_ready = true
		var baked_candidates: Array[Vector3] = _baked_navigation_candidates
		if not baked_candidates.is_empty():
			var nearest_baked_point := baked_candidates[0]
			var nearest_baked_distance := INF
			var minimum_baked_separation := 3.0
			for pass_index in range(2):
				nearest_baked_distance = INF
				for candidate in baked_candidates:
					var too_close_to_reserved := false
					for reserved in reserved_positions:
						if Vector2(candidate.x - reserved.x, candidate.z - reserved.z).length() < minimum_baked_separation:
							too_close_to_reserved = true
							break
					if too_close_to_reserved:
						continue
					var candidate_distance := Vector2(candidate.x - desired.x, candidate.z - desired.z).length_squared()
					if candidate_distance < nearest_baked_distance:
						nearest_baked_distance = candidate_distance
						nearest_baked_point = candidate
				if nearest_baked_distance < INF:
					break
				minimum_baked_separation = 1.8
			if nearest_baked_distance < INF:
				var baked_resolved := nearest_baked_point + Vector3.UP * 0.05
				_resolved_production_spawns[cache_key] = baked_resolved
				set_meta("production_spawn_surface_hits", int(get_meta("production_spawn_surface_hits", 0)) + 1)
				set_meta("last_spawn_surface_resolved", true)
				return baked_resolved

	var spawn_candidates: Array[Vector3] = _production_navigation_samples
	if spawn_candidates.is_empty():
		push_warning("Dust II: no connected navmesh samples found; falling back to all verified floor hits for spawn placement.")
		spawn_candidates = _production_walkable_samples
	if spawn_candidates.is_empty():
		return desired

	var nearest_point := spawn_candidates[0]
	var nearest_distance := INF
	var minimum_separation := 3.0
	for pass_index in range(2):
		nearest_distance = INF
		for sample in spawn_candidates:
			var too_close := false
			for reserved in reserved_positions:
				var separation := Vector2(sample.x - reserved.x, sample.z - reserved.z).length()
				if separation < minimum_separation:
					too_close = true
					break
			if too_close:
				continue
			var delta := Vector2(sample.x - desired.x, sample.z - desired.z)
			var distance_squared := delta.length_squared()
			if distance_squared < nearest_distance:
				nearest_distance = distance_squared
				nearest_point = sample
		if nearest_distance < INF:
			break
		minimum_separation = 1.8

	# If a future map asset has too few floor samples for the requested roster,
	# choose the sample with the greatest clearance from already reserved slots.
	# This last-resort path is deterministic and will not silently duplicate a bot.
	if nearest_distance == INF and not reserved_positions.is_empty():
		var best_clearance := -INF
		for sample in spawn_candidates:
			var minimum_clearance := INF
			for reserved in reserved_positions:
				var clearance := Vector2(sample.x - reserved.x, sample.z - reserved.z).length()
				minimum_clearance = minf(minimum_clearance, clearance)
			if minimum_clearance > best_clearance:
				best_clearance = minimum_clearance
				nearest_point = sample
		if best_clearance < 1.8:
			push_warning("Dust II has insufficient unique walkable samples for the full team roster; closest available slots may be crowded.")

	# Snap to a sampled point on the real GLB floor. The catch floor is excluded
	# from discovery, so it can no longer hide a bad authored spawn location.
	var resolved := nearest_point + Vector3.UP * 0.05
	_resolved_production_spawns[cache_key] = resolved
	set_meta("production_spawn_surface_hits", int(get_meta("production_spawn_surface_hits", 0)) + 1)
	set_meta("last_spawn_surface_resolved", true)
	if OS.is_debug_build():
		var correction_distance := Vector2(resolved.x - desired.x, resolved.z - desired.z).length()
		print("Dust II spawn resolved: desired=%s actual=%s floor=%.2f offset=%.2fm" % [str(desired), str(resolved), float(get_meta("production_floor_height", resolved.y - 0.05)), correction_distance])
	return resolved
