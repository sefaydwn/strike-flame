extends NavigationRegion3D

const NAV_MIN := -32.0
const NAV_MAX := 32.0
const CELL_SIZE := 2.0
const AGENT_CLEARANCE := 0.72

func _ready() -> void:
	# Wait for imported Dust II trimesh colliders to enter the physics space
	# before asking the map for its sampled walkable floor.
	await get_tree().physics_frame
	var nav_mesh := NavigationMesh.new()
	nav_mesh.agent_radius = 0.38
	nav_mesh.agent_height = 1.8
	nav_mesh.agent_max_climb = 0.4
	nav_mesh.agent_max_slope = 45.0
	nav_mesh.cell_size = 0.25
	nav_mesh.cell_height = 0.25
	var map := get_tree().get_first_node_in_group("tactical_map") as TacticalMap
	if is_instance_valid(map) and map.selected_map == "Dust II" and bool(map.get_meta("using_production_map", false)):
		var floor_grid: Dictionary = map.call("get_production_floor_grid")
		var floor_height := float(map.get_meta("production_floor_height", 2.5))
		var polygon_count := _build_production_walkable_grid(nav_mesh, floor_grid, floor_height)
		set_meta("production_floor_height", floor_height)
		set_meta("walkable_polygon_count", polygon_count)
		set_meta("production_floor_sample_count", floor_grid.size())
		if polygon_count == 0:
			push_warning("Dust II navigation: production floor grid is empty; bots will use the safety fallback grid.")
			_build_walkable_grid(nav_mesh, map.get_navigation_obstacles())
	else:
		var obstacles: Array[Rect2] = []
		if is_instance_valid(map):
			obstacles = map.get_navigation_obstacles()
		_build_walkable_grid(nav_mesh, obstacles)
	navigation_mesh = nav_mesh


func _build_production_walkable_grid(nav_mesh: NavigationMesh, floor_grid: Dictionary, floor_height: float) -> int:
	var cell_count := int(ceil((NAV_MAX - NAV_MIN) / CELL_SIZE))
	var vertices := PackedVector3Array()
	for z_index in range(cell_count + 1):
		for x_index in range(cell_count + 1):
			var grid_key := Vector2i(x_index, z_index)
			var fallback_point := Vector3(NAV_MIN + x_index * CELL_SIZE, floor_height, NAV_MIN + z_index * CELL_SIZE)
			# Floor probes can differ by a few decimeters due to mesh seams,
			# uneven source collision and stair edges. The production navigation
			# surface represents the dominant ground plane, not the exact visual
			# micro-height of each ray hit.
			vertices.append(Vector3(fallback_point.x, floor_height + 0.02, fallback_point.z))
	nav_mesh.vertices = vertices

	var polygon_count := 0
	for z_index in range(cell_count):
		for x_index in range(cell_count):
			var top_left_key := Vector2i(x_index, z_index)
			var top_right_key := Vector2i(x_index + 1, z_index)
			var bottom_left_key := Vector2i(x_index, z_index + 1)
			var bottom_right_key := Vector2i(x_index + 1, z_index + 1)
			var has_top_left := floor_grid.has(top_left_key)
			var has_top_right := floor_grid.has(top_right_key)
			var has_bottom_left := floor_grid.has(bottom_left_key)
			var has_bottom_right := floor_grid.has(bottom_right_key)
			var valid_corners := int(has_top_left) + int(has_top_right) + int(has_bottom_left) + int(has_bottom_right)
			if valid_corners < 3:
				continue
			var top_left := z_index * (cell_count + 1) + x_index
			var top_right := top_left + 1
			var bottom_left := top_left + cell_count + 1
			var bottom_right := bottom_left + 1

			# The sampled GLB floor can slope slightly inside a 2 m cell.
			# Recast-style navigation polygons must be planar, so never submit a
			# non-planar quad. Triangulate a fully sampled cell, or use only the
			# three corners that were verified by a real floor raycast.
			if valid_corners == 4:
				nav_mesh.add_polygon(PackedInt32Array([top_left, bottom_left, bottom_right]))
				nav_mesh.add_polygon(PackedInt32Array([top_left, bottom_right, top_right]))
				polygon_count += 2
			elif not has_top_left:
				nav_mesh.add_polygon(PackedInt32Array([bottom_left, bottom_right, top_right]))
				polygon_count += 1
			elif not has_bottom_left:
				nav_mesh.add_polygon(PackedInt32Array([top_left, bottom_right, top_right]))
				polygon_count += 1
			elif not has_bottom_right:
				nav_mesh.add_polygon(PackedInt32Array([top_left, bottom_left, top_right]))
				polygon_count += 1
			else:
				nav_mesh.add_polygon(PackedInt32Array([top_left, bottom_left, bottom_right]))
				polygon_count += 1
	return polygon_count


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
