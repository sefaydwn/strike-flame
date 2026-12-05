extends NavigationRegion3D

const NAV_MIN := -31.0
const NAV_MAX := 31.0
const CELL_SIZE := 2.0
const AGENT_CLEARANCE := 0.72

func _ready() -> void:
	var nav_mesh := NavigationMesh.new()
	nav_mesh.agent_radius = 0.38
	nav_mesh.agent_height = 1.8
	nav_mesh.agent_max_climb = 0.4
	nav_mesh.agent_max_slope = 45.0
	nav_mesh.cell_size = 0.25
	nav_mesh.cell_height = 0.25
	var map := get_tree().get_first_node_in_group("tactical_map") as TacticalMap
	var obstacles: Array[Rect2] = []
	if is_instance_valid(map):
		obstacles = map.get_navigation_obstacles()
	_build_walkable_grid(nav_mesh, obstacles)
	navigation_mesh = nav_mesh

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
