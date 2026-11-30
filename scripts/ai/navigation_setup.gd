extends NavigationRegion3D

func _ready() -> void:
	var nav_mesh := NavigationMesh.new()
	nav_mesh.agent_radius = 0.38
	nav_mesh.agent_height = 1.8
	nav_mesh.agent_max_climb = 0.4
	nav_mesh.agent_max_slope = 45.0
	nav_mesh.cell_size = 0.25
	nav_mesh.cell_height = 0.1
	nav_mesh.vertices = PackedVector3Array([
		Vector3(-18.0, 0.02, -18.0),
		Vector3(-18.0, 0.02, 18.0),
		Vector3(18.0, 0.02, 18.0),
		Vector3(18.0, 0.02, -18.0)
	])
	nav_mesh.add_polygon(PackedInt32Array([0, 1, 2, 3]))
	navigation_mesh = nav_mesh
