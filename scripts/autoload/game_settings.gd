extends Node
## Persistent graphics, camera and touch-control settings.

const SETTINGS_PATH := "user://strike_flame_settings.cfg"

var graphics_quality := "Orta"
var render_scale := 0.88
var anisotropic_filtering_level := 2
var target_fps := 60
var look_sensitivity := 1.0
var look_vertical_sensitivity := 1.0
var aim_sensitivity := 0.72
var invert_look_y := false
var gyro_enabled := false
var gyro_sensitivity := 1.6
var gyro_vertical_sensitivity := 1.6
var gyro_invert_y := false
var gyro_deadzone := 0.02
var gyro_mode := "Sürekli"
var joystick_scale := 1.0
var joystick_deadzone := 0.12
var joystick_mode := "Sabit"
var sprint_mode := "Basılı tut"
var control_handedness := "Sağ el"
var button_scale := 1.0
var camera_fov := 85.0

func _ready() -> void:
	# Android devices have many aspect ratios; fill the physical display instead
	# of letterboxing the 16:9 reference viewport with black side bars.
	if OS.has_feature("android"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	_load_settings()
	call_deferred("apply_graphics")

func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return
	graphics_quality = str(config.get_value("graphics", "quality", graphics_quality))
	render_scale = float(config.get_value("graphics", "render_scale", render_scale))
	anisotropic_filtering_level = int(config.get_value("graphics", "anisotropic_filtering_level", anisotropic_filtering_level))
	target_fps = int(config.get_value("graphics", "fps", target_fps))
	look_sensitivity = float(config.get_value("controls", "look_sensitivity", look_sensitivity))
	look_vertical_sensitivity = float(config.get_value("controls", "look_vertical_sensitivity", look_vertical_sensitivity))
	aim_sensitivity = float(config.get_value("controls", "aim_sensitivity", aim_sensitivity))
	invert_look_y = bool(config.get_value("controls", "invert_look_y", invert_look_y))
	gyro_enabled = bool(config.get_value("controls", "gyro_enabled", gyro_enabled))
	gyro_sensitivity = float(config.get_value("controls", "gyro_sensitivity", gyro_sensitivity))
	gyro_vertical_sensitivity = float(config.get_value("controls", "gyro_vertical_sensitivity", gyro_vertical_sensitivity))
	gyro_invert_y = bool(config.get_value("controls", "gyro_invert_y", gyro_invert_y))
	gyro_deadzone = float(config.get_value("controls", "gyro_deadzone", gyro_deadzone))
	gyro_mode = str(config.get_value("controls", "gyro_mode", gyro_mode))
	joystick_scale = float(config.get_value("controls", "joystick_scale", joystick_scale))
	joystick_deadzone = float(config.get_value("controls", "joystick_deadzone", joystick_deadzone))
	joystick_mode = str(config.get_value("controls", "joystick_mode", joystick_mode))
	sprint_mode = str(config.get_value("controls", "sprint_mode", sprint_mode))
	control_handedness = str(config.get_value("controls", "control_handedness", control_handedness))
	button_scale = float(config.get_value("controls", "button_scale", button_scale))
	camera_fov = float(config.get_value("graphics", "camera_fov", camera_fov))

func save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("graphics", "quality", graphics_quality)
	config.set_value("graphics", "render_scale", render_scale)
	config.set_value("graphics", "anisotropic_filtering_level", anisotropic_filtering_level)
	config.set_value("graphics", "fps", target_fps)
	config.set_value("controls", "look_sensitivity", look_sensitivity)
	config.set_value("controls", "look_vertical_sensitivity", look_vertical_sensitivity)
	config.set_value("controls", "aim_sensitivity", aim_sensitivity)
	config.set_value("controls", "invert_look_y", invert_look_y)
	config.set_value("controls", "gyro_enabled", gyro_enabled)
	config.set_value("controls", "gyro_sensitivity", gyro_sensitivity)
	config.set_value("controls", "gyro_vertical_sensitivity", gyro_vertical_sensitivity)
	config.set_value("controls", "gyro_invert_y", gyro_invert_y)
	config.set_value("controls", "gyro_deadzone", gyro_deadzone)
	config.set_value("controls", "gyro_mode", gyro_mode)
	config.set_value("controls", "joystick_scale", joystick_scale)
	config.set_value("controls", "joystick_deadzone", joystick_deadzone)
	config.set_value("controls", "joystick_mode", joystick_mode)
	config.set_value("controls", "sprint_mode", sprint_mode)
	config.set_value("controls", "control_handedness", control_handedness)
	config.set_value("controls", "button_scale", button_scale)
	config.set_value("graphics", "camera_fov", camera_fov)
	var error := config.save(SETTINGS_PATH)
	if error != OK:
		push_warning("Could not save game settings: " + error_string(error))
	apply_graphics()

func apply_graphics() -> void:
	Engine.max_fps = clampi(target_fps, 30, 120)
	var viewport := get_viewport()
	if not is_instance_valid(viewport):
		return
	viewport.scaling_3d_scale = clampf(render_scale, 0.65, 1.0)
	viewport.anisotropic_filtering_level = clampi(anisotropic_filtering_level, 1, 4)
	match graphics_quality:
		"Düşük":
			viewport.msaa_3d = Viewport.MSAA_DISABLED
			_set_scene_shadows(false)
		"Yüksek":
			viewport.msaa_3d = Viewport.MSAA_4X
			_set_scene_shadows(true)
		_:
			viewport.msaa_3d = Viewport.MSAA_2X
			_set_scene_shadows(false)
	_apply_camera_fov()

func _apply_camera_fov() -> void:
	var player := get_tree().get_first_node_in_group("local_player")
	if not is_instance_valid(player):
		return
	var camera := player.get_node_or_null("Head/Camera3D")
	if is_instance_valid(camera):
		camera.set("fov", clampf(camera_fov, 70.0, 110.0))

func _set_scene_shadows(enabled: bool) -> void:
	for candidate in get_tree().root.find_children("*", "DirectionalLight3D", true, false):
		var light := candidate as DirectionalLight3D
		if is_instance_valid(light):
			light.shadow_enabled = enabled
	for candidate in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var geometry := candidate as GeometryInstance3D
		if is_instance_valid(geometry):
			geometry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if enabled else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
