extends Node3D
## The main-menu showcase uses the same team operator rig as live gameplay.

var _operator: OperatorVisual

func _ready() -> void:
	_build_lighting()
	_operator = OperatorVisual.new()
	_operator.name = "MenuOperatorModel"
	_operator.team = 0
	_operator.weapon_key = "ak47"
	_operator.visual_scale = 1.0
	_operator.enable_idle_breathing = true
	add_child(_operator)
	_operator.set_equipment(100, true, false)
	_operator.set_quality_profile("Yüksek")
	_operator.set_motion(Vector3.ZERO, false, false, true)

	var camera := Camera3D.new()
	camera.name = "ShowcaseCamera"
	camera.position = Vector3(2.15, 1.46, 5.65)
	camera.fov = 38.0
	camera.current = true
	add_child(camera)
	camera.look_at(Vector3(0.0, 1.04, 0.0), Vector3.UP)

func _process(_delta: float) -> void:
	if is_instance_valid(_operator):
		_operator.rotation.y = sin(Time.get_ticks_msec() / 1000.0 * 0.22) * 0.12
		_operator.set_motion(Vector3.ZERO, false, false, true)

func _build_lighting() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.0, 0.0, 0.0, 0.0)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#8794a8")
	environment.ambient_light_energy = 0.72
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment = environment
	add_child(world)

	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-28.0, -24.0, 0.0)
	key.light_energy = 1.35
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 18.0
	add_child(key)

	var fill := OmniLight3D.new()
	fill.position = Vector3(-2.2, 2.5, 2.0)
	fill.light_color = Color("#9db9d9")
	fill.light_energy = 1.2
	fill.omni_range = 7.0
	add_child(fill)

	var rim := OmniLight3D.new()
	rim.position = Vector3(2.1, 2.0, -1.8)
	rim.light_color = Color("#55c4cb")
	rim.light_energy = 1.7
	rim.omni_range = 6.0
	add_child(rim)
