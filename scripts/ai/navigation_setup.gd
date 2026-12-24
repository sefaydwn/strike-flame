extends NavigationRegion3D

const NAV_MIN := -32.0
const NAV_MAX := 32.0
const CELL_SIZE := 1.0
const AGENT_CLEARANCE := 0.72

func _ready() -> void:
	add_to_group("navigation_setup")
	await get_tree().physics_frame
	var map := get_tree().get_first_node_in_group("tactical_map") as TacticalMap
	if is_instance_valid(map) and map.selected_map == "Dust II" and bool(map.get_meta("using_production_map", false)):
		_bake_production_navigation(map)
		return

	var nav_mesh := NavigationMesh.new()
	nav_mesh.agent_radius = 0.38
	nav_mesh.agent_height = 1.8
	nav_mesh.agent_max_climb = 0.4
	nav_mesh.agent_max_slope = 45.0
	nav_mesh.cell_size = 0.25
	nav_mesh.cell_height = 0.25
	var obstacles: Array[Rect2] = []
	if is_instance_valid(map):
		obstacles = map.get_navigation_obstacles()
	_build_walkable_grid(nav_mesh, obstacles)
	set_meta("walkable_polygon_count", nav_mesh.get_polygon_count())
	set_meta("navigation_bake_complete", true)
	_install_generated_region(nav_mesh, global_transform)


func _bake_production_navigation(map: TacticalMap) -> void:
	# Keep the raycast surface grid for safe spawn/objective placement, but let
	# Godot's Recast pipeline build the bot mesh from the imported map's actual
	# static collision geometry. This preserves corridors and wall openings
	# that a sparse top-down point grid cannot reliably connect.
	var floor_grid: Dictionary = map.call("get_production_floor_grid")
	var floor_height := float(map.get_meta("production_floor_height", 2.5))
	set_meta("production_floor_height", floor_height)
	set_meta("production_floor_sample_count", floor_grid.size())

	var source_root := map.get_node_or_null("Dust_II_Production/DustII_Imported") as Node3D
	if not is_instance_valid(source_root):
		set_meta("navigation_bake_complete", true)
		push_error("Dust II navigation bake could not find the imported collision geometry root.")
		return

	var nav_mesh := NavigationMesh.new()
	nav_mesh.agent_radius = 0.5
	nav_mesh.agent_height = 2.0
	nav_mesh.agent_max_climb = 0.5
	nav_mesh.agent_max_slope = 48.0
	nav_mesh.cell_size = 0.25
	nav_mesh.cell_height = 0.25
	nav_mesh.filter_ledge_spans = true
	nav_mesh.filter_low_hanging_obstacles = true
	nav_mesh.filter_walkable_low_height_spans = true
	nav_mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nav_mesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_ROOT_NODE_CHILDREN
	nav_mesh.geometry_collision_mask = 1

	var source_geometry := NavigationMeshSourceGeometryData3D.new()
	set_meta("navigation_bake_started", true)
	NavigationServer3D.parse_source_geometry_data(
		nav_mesh,
		source_geometry,
		source_root,
		Callable(self, "_on_production_geometry_parsed").bind(nav_mesh, source_geometry, source_root.global_transform)
	)


func _on_production_geometry_parsed(nav_mesh: NavigationMesh, source_geometry: NavigationMeshSourceGeometryData3D, source_transform: Transform3D) -> void:
	set_meta("navigation_source_parsed", true)
	NavigationServer3D.bake_from_source_geometry_data_async(
		nav_mesh,
		source_geometry,
		Callable(self, "_on_production_navigation_baked").bind(nav_mesh, source_transform)
	)


func _on_production_navigation_baked(nav_mesh: NavigationMesh, source_transform: Transform3D) -> void:
	var polygon_count := nav_mesh.get_polygon_count()
	set_meta("walkable_polygon_count", polygon_count)
	set_meta("production_navigation_baked", polygon_count > 0)
	set_meta("navigation_bake_complete", true)
	if polygon_count <= 0:
		push_error("Dust II Recast navigation bake produced no walkable polygons from imported static colliders.")
		return
	print("Dust II Recast navigation bake completed: %d polygons." % polygon_count)
	_install_generated_region(nav_mesh, source_transform)


func _install_generated_region(nav_mesh: NavigationMesh, region_transform: Transform3D) -> void:
	# The scene's placeholder region enters World3D before the mesh is ready.
	# Replace it with a region that owns its complete mesh before registration.
	enabled = false
	var existing := get_node_or_null("GeneratedNavigationRegion")
	if is_instance_valid(existing):
		existing.queue_free()
	var generated_region := NavigationRegion3D.new()
	generated_region.name = "GeneratedNavigationRegion"
	generated_region.add_to_group("production_navigation_region")
	generated_region.navigation_mesh = nav_mesh
	generated_region.navigation_layers = navigation_layers
	generated_region.enabled = true
	add_child(generated_region)
	# Parsed geometry is local to the imported map root; apply the same world
	# transform to the sibling region so baked polygons land on the visible GLB.
	generated_region.global_transform = region_transform
	NavigationServer3D.region_set_use_async_iterations(generated_region.get_rid(), false)
	set_meta("generated_navigation_region", generated_region.name)
	var tactical_map := get_tree().get_first_node_in_group("tactical_map") as TacticalMap
	if is_instance_valid(tactical_map) and tactical_map.has_method("clear_production_spawn_cache"):
		tactical_map.clear_production_spawn_cache()


func _build_walkable_grid(nav_mesh: NavigationMesh, obstacles: Array[Rect2]) -> void:
	var cell_count := int(ceil((NAV_MAX - NAV_MIN) / CELL_SIZE))
	var vertices := PackedVector3Array()
	for z_index in range(cell_count + 1):
		for x_index in range(cell_count + 1):
			vertices.append(Vector3(
				NAV_MIN + x_index * CELL_SIZE,
				0.02,
				NAV_MIN + z_index * CELL_SIZE
			))
	nav_mesh.vertices = vertices

	for z_index in range(cell_count):
		for x_index in range(cell_count):
			var min_x := NAV_MIN + x_index * CELL_SIZE
			var min_z := NAV_MIN + z_index * CELL_SIZE
			var tile := Rect2(Vector2(min_x, min_z), Vector2(CELL_SIZE, CELL_SIZE))
			var blocked := false
			for obstacle in obstacles:
				if tile.intersects(obstacle.grow(AGENT_CLEARANCE)):
					blocked = true
					break
			if blocked:
				continue
			var top_left := z_index * (cell_count + 1) + x_index
			var top_right := top_left + 1
			var bottom_left := top_left + cell_count + 1
			var bottom_right := bottom_left + 1
			nav_mesh.add_polygon(PackedInt32Array([
				top_left,
				bottom_left,
				bottom_right,
				top_right
			]))
