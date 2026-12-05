extends Node3D
## Original low-poly operator display model for the main menu.
## Gameplay character assets can replace this scene without changing the hub layout.

func _ready() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.0, 0.0, 0.0, 0.0)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#8794a8")
	environment.ambient_light_energy = 0.72
	world.environment = environment
	add_child(world)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-28.0, -24.0, 0.0)
	key.light_energy = 1.35
	key.shadow_enabled = true
	add_child(key)
	var fill := OmniLight3D.new()
	fill.position = Vector3(-2.2, 2.5, 2.0)
	fill.light_color = Color("#9db9d9")
	fill.light_energy = 1.2
	fill.omni_range = 7.0
	add_child(fill)
	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 1.55, 5.3)
	camera.look_at(Vector3(0.0, 1.0, 0.0), Vector3.UP)
	camera.fov = 34.0
	camera.current = true
	add_child(camera)

	var jacket := _mat(Color("#a95631"), 0.0, 0.78)
	var jacket_dark := _mat(Color("#633d32"))
	var pants := _mat(Color("#77745f"))
	var cloth := _mat(Color("#c5c5b5"))
	var dark := _mat(Color("#171c22"), 0.12, 0.38)
	var skin := _mat(Color("#bd8c68"))
	var metal := _mat(Color("#252a30"), 0.72, 0.3)
	var red := _mat(Color("#8d2730"), 0.1, 0.5)
	var lens := _mat(Color("#0b1118"), 0.45, 0.12)

	# Legs and boots.
	_capsule("LeftLeg", Vector3(-0.19, 0.48, 0.0), Vector3(0.15, 0.58, 0.15), pants)
	_capsule("RightLeg", Vector3(0.19, 0.48, 0.0), Vector3(0.15, 0.58, 0.15), pants)
	_box("LeftBoot", Vector3(-0.19, 0.08, -0.04), Vector3(0.22, 0.15, 0.34), dark)
	_box("RightBoot", Vector3(0.19, 0.08, -0.04), Vector3(0.22, 0.15, 0.34), dark)
	# Torso and tactical vest.
	_capsule("Jacket", Vector3(0.0, 1.22, 0.0), Vector3(0.43, 0.62, 0.25), jacket)
	_box("Vest", Vector3(0.12, 1.28, -0.035), Vector3(0.36, 0.48, 0.12), dark)
	_box("VestPanel", Vector3(0.12, 1.43, -0.105), Vector3(0.25, 0.16, 0.025), jacket_dark)
	_box("ChestPocket", Vector3(-0.20, 1.42, -0.11), Vector3(0.15, 0.18, 0.035), jacket_dark)
	_box("Belt", Vector3(0.0, 0.91, 0.0), Vector3(0.78, 0.09, 0.28), jacket_dark)
	# Neck, wrapped head, goggles and beanie.
	_capsule("Neck", Vector3(0.0, 1.68, 0.0), Vector3(0.12, 0.14, 0.12), skin)
	_capsule("HeadWrap", Vector3(0.0, 1.91, 0.0), Vector3(0.22, 0.30, 0.20), cloth)
	_capsule("Beanie", Vector3(0.0, 2.12, 0.0), Vector3(0.235, 0.13, 0.21), cloth)
	_box("GoggleBand", Vector3(0.0, 1.99, -0.175), Vector3(0.39, 0.055, 0.035), dark)
	_box("LeftLens", Vector3(-0.095, 1.99, -0.198), Vector3(0.14, 0.065, 0.025), lens)
	_box("RightLens", Vector3(0.095, 1.99, -0.198), Vector3(0.14, 0.065, 0.025), lens)
	# Arms bent forward around the rifle.
	_capsule("LeftUpperArm", Vector3(-0.48, 1.36, -0.02), Vector3(0.14, 0.33, 0.14), jacket)
	_capsule("LeftForearm", Vector3(-0.42, 1.08, -0.31), Vector3(0.105, 0.30, 0.105), skin)
	_capsule("RightUpperArm", Vector3(0.48, 1.36, -0.02), Vector3(0.14, 0.33, 0.14), jacket)
	_capsule("RightForearm", Vector3(0.43, 1.08, -0.29), Vector3(0.105, 0.30, 0.105), skin)
	_capsule("LeftGlove", Vector3(-0.37, 1.02, -0.48), Vector3(0.12, 0.11, 0.10), dark)
	_capsule("RightGlove", Vector3(0.35, 1.03, -0.48), Vector3(0.12, 0.11, 0.10), dark)
	# Distinct diagonal AK-style display prop (visual-only, not a gameplay weapon).
	var rifle := Node3D.new()
	rifle.position = Vector3(0.02, 1.12, -0.54)
	rifle.rotation_degrees = Vector3(0.0, 0.0, -19.0)
	add_child(rifle)
	_box("RifleReceiver", Vector3(0.0, 0.0, 0.0), Vector3(0.68, 0.10, 0.12), metal, rifle)
	_box("RifleStock", Vector3(-0.43, 0.0, 0.0), Vector3(0.26, 0.09, 0.10), red, rifle)
	_box("RifleHandguard", Vector3(0.48, 0.0, 0.0), Vector3(0.38, 0.12, 0.13), red, rifle)
	_box("RifleBarrel", Vector3(0.91, 0.0, 0.0), Vector3(0.58, 0.035, 0.04), metal, rifle)
	_box("RifleMagazine", Vector3(0.18, -0.19, 0.0), Vector3(0.14, 0.30, 0.08), red, rifle)
	_box("RifleSight", Vector3(0.1, 0.10, 0.0), Vector3(0.08, 0.08, 0.07), dark, rifle)

func _mat(color: Color, metallic: float = 0.0, roughness: float = 0.82) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	return material

func _capsule(label: String, at: Vector3, dimensions: Vector3, material: Material, parent: Node3D = null) -> void:
	var mesh := CapsuleMesh.new()
	mesh.radius = dimensions.x
	mesh.height = dimensions.y * 2.0
	var instance := MeshInstance3D.new()
	instance.name = label
	instance.mesh = mesh
	instance.position = at
	instance.scale.z = dimensions.z / maxf(dimensions.x, 0.001)
	instance.material_override = material
	(parent if parent != null else self).add_child(instance)

func _box(label: String, at: Vector3, dimensions: Vector3, material: Material, parent: Node3D = null) -> void:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	var instance := MeshInstance3D.new()
	instance.name = label
	instance.mesh = mesh
	instance.position = at
	instance.material_override = material
	(parent if parent != null else self).add_child(instance)
