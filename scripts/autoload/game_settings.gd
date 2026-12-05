extends Node
## Persistent graphics, camera and touch-control settings.

const SETTINGS_PATH := "user://strike_flame_settings.cfg"

var graphics_quality := "Orta"
var target_fps := 60
var look_sensitivity := 1.0
var gyro_enabled := false
var gyro_sensitivity := 1.6
var gyro_mode := "Sürekli"
var joystick_scale := 1.0
var button_scale := 1.0

func _ready() -> void:
	_load_settings()
	call_deferred("apply_graphics")

func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return
	graphics_quality = str(config.get_value("graphics", "quality", graphics_quality))
	target_fps = int(config.get_value("graphics", "fps", target_fps))
	look_sensitivity = float(config.get_value("controls", "look_sensitivity", look_sensitivity))
	gyro_enabled = bool(config.get_value("controls", "gyro_enabled", gyro_enabled))
	gyro_sensitivity = float(config.get_value("controls", "gyro_sensitivity", gyro_sensitivity))
	gyro_mode = str(config.get_value("controls", "gyro_mode", gyro_mode))
	joystick_scale = float(config.get_value("controls", "joystick_scale", joystick_scale))
	button_scale = float(config.get_value("controls", "button_scale", button_scale))

func save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("graphics", "quality", graphics_quality)
	config.set_value("graphics", "fps", target_fps)
	config.set_value("controls", "look_sensitivity", look_sensitivity)
	config.set_value("controls", "gyro_enabled", gyro_enabled)
	config.set_value("controls", "gyro_sensitivity", gyro_sensitivity)
	config.set_value("controls", "gyro_mode", gyro_mode)
	config.set_value("controls", "joystick_scale", joystick_scale)
	config.set_value("controls", "button_scale", button_scale)
	var error := config.save(SETTINGS_PATH)
	if error != OK:
		push_warning("Could not save game settings: " + error_string(error))
	apply_graphics()

func apply_graphics() -> void:
	Engine.max_fps = clampi(target_fps, 30, 120)
	var viewport := get_viewport()
	if not is_instance_valid(viewport):
		return
	match graphics_quality:
		"Düşük":
			viewport.scaling_3d_scale = 0.72
			viewport.msaa_3d = Viewport.MSAA_DISABLED
			_set_scene_shadows(false)
		"Yüksek":
			viewport.scaling_3d_scale = 1.0
			viewport.msaa_3d = Viewport.MSAA_2X
			_set_scene_shadows(true)
		_:
			viewport.scaling_3d_scale = 0.88
			viewport.msaa_3d = Viewport.MSAA_DISABLED
			_set_scene_shadows(false)

func _set_scene_shadows(enabled: bool) -> void:
	for candidate in get_tree().root.find_children("*", "DirectionalLight3D", true, false):
		var light := candidate as DirectionalLight3D
		if is_instance_valid(light):
			light.shadow_enabled = enabled
