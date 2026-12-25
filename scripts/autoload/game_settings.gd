extends Node
## Persistent user settings for mobile touch controls, gyro, aim assist, crosshair, audio & graphics.

const SAVE_PATH := "user://settings.cfg"

signal settings_changed

var look_sensitivity := 1.0
var scope_sensitivity := 0.55
var invert_y := false
var gyro_enabled := false
var gyro_sensitivity := 1.35
var aim_assist := true
var dynamic_joystick := true
var left_handed := false
var fire_drag_aim := true # Standoff 2 style: hold fire button and drag to track targets
var btn_scale: float = 1.0 # 0.75 - 1.35 touch button scale
var btn_opacity: float = 0.90 # 0.35 - 1.0 touch button opacity

# Crosshair customization
var crosshair_color := Color("#3de89a")
var crosshair_size := 7.0
var crosshair_gap := 4.5
var crosshair_thickness := 2.0
var crosshair_dot := true
var crosshair_dynamic := true

# Audio & Graphics
var master_volume := 0.85
var sfx_volume := 0.90
var fov := 82.0
var graphics_quality := 2 # 0=Düşük, 1=Orta, 2=Yüksek
var texture_detail := 2 # 0=Düşük, 1=Orta, 2=Yüksek
var effect_detail := 2 # 0=Düşük, 1=Orta, 2=Yüksek
var fps_target := 60 # 30, 60, 90, 120
var hud_visibility := 2 # 0=Minimal, 1=Dengeli, 2=Tam
var aim_smoothing := 0.25 # 0.0 - 1.0
var bot_difficulty := 1 # 0=Kolay, 1=Normal, 2=Zor

func _ready() -> void:
	load_settings()
	apply_audio()
	apply_graphics()

func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	look_sensitivity = float(cfg.get_value("controls", "look_sensitivity", look_sensitivity))
	scope_sensitivity = float(cfg.get_value("controls", "scope_sensitivity", scope_sensitivity))
	invert_y = bool(cfg.get_value("controls", "invert_y", invert_y))
	gyro_enabled = bool(cfg.get_value("controls", "gyro_enabled", gyro_enabled))
	gyro_sensitivity = float(cfg.get_value("controls", "gyro_sensitivity", gyro_sensitivity))
	aim_assist = bool(cfg.get_value("controls", "aim_assist", aim_assist))
	aim_smoothing = clampf(float(cfg.get_value("controls", "aim_smoothing", aim_smoothing)), 0.0, 1.0)
	dynamic_joystick = bool(cfg.get_value("controls", "dynamic_joystick", dynamic_joystick))
	left_handed = bool(cfg.get_value("controls", "left_handed", left_handed))
	fire_drag_aim = bool(cfg.get_value("controls", "fire_drag_aim", fire_drag_aim))
	btn_scale = clampf(float(cfg.get_value("controls", "btn_scale", btn_scale)), 0.75, 1.35)
	btn_opacity = clampf(float(cfg.get_value("controls", "btn_opacity", btn_opacity)), 0.35, 1.0)
	crosshair_color = cfg.get_value("crosshair", "color", crosshair_color)
	crosshair_size = float(cfg.get_value("crosshair", "size", crosshair_size))
	crosshair_gap = float(cfg.get_value("crosshair", "gap", crosshair_gap))
	crosshair_thickness = float(cfg.get_value("crosshair", "thickness", crosshair_thickness))
	crosshair_dot = bool(cfg.get_value("crosshair", "dot", crosshair_dot))
	crosshair_dynamic = bool(cfg.get_value("crosshair", "dynamic", crosshair_dynamic))
	master_volume = float(cfg.get_value("audio", "master_volume", master_volume))
	sfx_volume = float(cfg.get_value("audio", "sfx_volume", sfx_volume))
	fov = clampf(float(cfg.get_value("graphics", "fov", fov)), 68.0, 105.0)
	graphics_quality = clampi(int(cfg.get_value("graphics", "quality", graphics_quality)), 0, 2)
	texture_detail = clampi(int(cfg.get_value("graphics", "texture_detail", texture_detail)), 0, 2)
	effect_detail = clampi(int(cfg.get_value("graphics", "effect_detail", effect_detail)), 0, 2)
	fps_target = int(cfg.get_value("graphics", "fps_target", fps_target))
	if not (fps_target in [30, 60, 90, 120]):
		fps_target = 60
	hud_visibility = clampi(int(cfg.get_value("gameplay", "hud_visibility", hud_visibility)), 0, 2)
	bot_difficulty = clampi(int(cfg.get_value("gameplay", "bot_difficulty", bot_difficulty)), 0, 2)

func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("controls", "look_sensitivity", look_sensitivity)
	cfg.set_value("controls", "scope_sensitivity", scope_sensitivity)
	cfg.set_value("controls", "invert_y", invert_y)
	cfg.set_value("controls", "gyro_enabled", gyro_enabled)
	cfg.set_value("controls", "gyro_sensitivity", gyro_sensitivity)
	cfg.set_value("controls", "aim_assist", aim_assist)
	cfg.set_value("controls", "aim_smoothing", aim_smoothing)
	cfg.set_value("controls", "dynamic_joystick", dynamic_joystick)
	cfg.set_value("controls", "left_handed", left_handed)
	cfg.set_value("controls", "fire_drag_aim", fire_drag_aim)
	cfg.set_value("controls", "btn_scale", btn_scale)
	cfg.set_value("controls", "btn_opacity", btn_opacity)
	cfg.set_value("crosshair", "color", crosshair_color)
	cfg.set_value("crosshair", "size", crosshair_size)
	cfg.set_value("crosshair", "gap", crosshair_gap)
	cfg.set_value("crosshair", "thickness", crosshair_thickness)
	cfg.set_value("crosshair", "dot", crosshair_dot)
	cfg.set_value("crosshair", "dynamic", crosshair_dynamic)
	cfg.set_value("audio", "master_volume", master_volume)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("graphics", "fov", fov)
	cfg.set_value("graphics", "quality", graphics_quality)
	cfg.set_value("graphics", "texture_detail", texture_detail)
	cfg.set_value("graphics", "effect_detail", effect_detail)
	cfg.set_value("graphics", "fps_target", fps_target)
	cfg.set_value("gameplay", "hud_visibility", hud_visibility)
	cfg.set_value("gameplay", "bot_difficulty", bot_difficulty)
	cfg.save(SAVE_PATH)
	apply_audio()
	apply_graphics()
	settings_changed.emit()

func reset_defaults() -> void:
	look_sensitivity = 1.0
	scope_sensitivity = 0.55
	invert_y = false
	gyro_enabled = false
	gyro_sensitivity = 1.35
	aim_assist = true
	aim_smoothing = 0.25
	dynamic_joystick = true
	left_handed = false
	fire_drag_aim = true
	btn_scale = 1.0
	btn_opacity = 0.90
	crosshair_color = Color("#3de89a")
	crosshair_size = 7.0
	crosshair_gap = 4.5
	crosshair_thickness = 2.0
	crosshair_dot = true
	crosshair_dynamic = true
	master_volume = 0.85
	sfx_volume = 0.90
	fov = 82.0
	graphics_quality = 2
	texture_detail = 2
	effect_detail = 2
	fps_target = 60
	hud_visibility = 2
	bot_difficulty = 1
	save_settings()

func apply_graphics() -> void:
	Engine.max_fps = fps_target

func apply_audio() -> void:
	var bus := AudioServer.get_bus_index("Master")
	if bus >= 0:
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(master_volume, 0.0001)))
		AudioServer.set_bus_mute(bus, master_volume <= 0.005)
