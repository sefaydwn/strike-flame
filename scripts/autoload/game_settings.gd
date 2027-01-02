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
var haptics_enabled: bool = true
var btn_scale: float = 1.0 # 0.75 - 1.35 touch button scale
var btn_opacity: float = 0.90 # 0.35 - 1.0 touch button opacity
var _last_haptic_ms: int = 0

const HUD_BUTTON_KEYS: Array[String] = ["joy", "fire", "fire_l", "aim", "walk", "jump", "crouch", "reload", "grenade", "inspect", "use", "quick_switch", "knife", "drop", "nade_next"]
const HUD_OPTIONAL_DEFAULT_OFF: Array[String] = ["quick_switch", "knife", "drop", "nade_next"]
const HUD_REQUIRED_KEYS: Array[String] = ["joy", "fire"]
const HUD_PRESETS: Dictionary = {
	"default": {},
	"claw_3": {
		"fire_l": {"x": 0.14, "y": 0.22, "scale": 1.22, "alpha": 0.95},
		"fire": {"x": 0.88, "y": 0.72, "scale": 0.88, "alpha": 0.75},
		"aim": {"x": 0.90, "y": 0.44, "scale": 1.08, "alpha": 1.0},
		"crouch": {"x": 0.78, "y": 0.80, "scale": 1.05, "alpha": 1.0},
		"jump": {"x": 0.78, "y": 0.58, "scale": 1.05, "alpha": 1.0},
		"reload": {"x": 0.80, "y": 0.33, "scale": 0.95, "alpha": 1.0},
		"walk": {"x": 0.11, "y": 0.45, "scale": 0.95, "alpha": 0.90},
		"joy": {"x": 0.16, "y": 0.74, "scale": 1.0, "alpha": 1.0},
	},
	"claw_4": {
		"fire_l": {"x": 0.13, "y": 0.21, "scale": 1.28, "alpha": 1.0},
		"fire": {"x": 0.91, "y": 0.78, "scale": 0.78, "alpha": 0.60},
		"aim": {"x": 0.87, "y": 0.22, "scale": 1.18, "alpha": 1.0},
		"crouch": {"x": 0.76, "y": 0.23, "scale": 1.08, "alpha": 1.0},
		"jump": {"x": 0.89, "y": 0.43, "scale": 1.08, "alpha": 1.0},
		"reload": {"x": 0.78, "y": 0.42, "scale": 0.96, "alpha": 1.0},
		"grenade": {"x": 0.67, "y": 0.36, "scale": 0.95, "alpha": 1.0},
		"walk": {"x": 0.24, "y": 0.24, "scale": 0.95, "alpha": 0.90},
		"use": {"x": 0.62, "y": 0.62, "scale": 1.05, "alpha": 1.0},
		"quick_switch": {"x": 0.65, "y": 0.23, "scale": 0.96, "alpha": 0.95, "visible": true},
		"joy": {"x": 0.16, "y": 0.75, "scale": 1.0, "alpha": 1.0},
	},
}
var custom_hud_layout: Dictionary = {}

# Crosshair customization
var crosshair_color := Color("#3de89a")
var crosshair_size := 7.0
var crosshair_gap := 4.5
var crosshair_thickness := 2.0
var crosshair_dot := true
var crosshair_dynamic := true
var crosshair_outline: bool = true
var crosshair_alpha: float = 0.95

# Audio & Graphics
var master_volume := 0.85
var sfx_volume := 0.90
var ui_volume: float = 0.85
var music_volume: float = 0.55
var ambience_volume: float = 0.65
var audio_profile: int = 0 # 0=STANDART, 1=AYAK SESİ ODAKLI, 2=GECE MODU
var fov := 82.0
var viewmodel_preset: int = 0 # 0=KLASİK, 1=KOMPAKT, 2=ESPOR
var graphics_quality := 2 # 0=Düşük, 1=Orta, 2=Yüksek
var texture_detail := 2 # 0=Düşük, 1=Orta, 2=Yüksek
var effect_detail := 2 # 0=Düşük, 1=Orta, 2=Yüksek
var blur_quality: int = 2 # 0=KAPALI, 1=DÜŞÜK, 2=YÜKSEK
var fps_target := 60 # 30, 60, 90, 120
var show_perf_overlay: bool = false
var hud_visibility := 2 # 0=Minimal, 1=Dengeli, 2=Tam
var radar_rotate: bool = true
var radar_zoom: float = 1.0 # 0.70 - 1.35
var show_damage_numbers: bool = true
var auto_equip_pickup: bool = true
var gyro_mode: int = 0 # 0=KAPALI, 1=HER ZAMAN, 2=DÜRBÜNDE
var aim_smoothing := 0.25 # 0.0 - 1.0
var bot_difficulty := 1 # 0=Kolay, 1=Normal, 2=Zor

func _ready() -> void:
	load_settings()
	apply_audio()
	apply_graphics()

func is_hud_button_default_visible(key: String) -> bool:
	return not (key in HUD_OPTIONAL_DEFAULT_OFF)

func is_hud_button_required(key: String) -> bool:
	return key in HUD_REQUIRED_KEYS

func _sanitize_hud_entry(raw: Dictionary, key: String = "") -> Dictionary:
	var def_vis: bool = is_hud_button_default_visible(key)
	var vis: bool = true if is_hud_button_required(key) else bool(raw.get("visible", def_vis))
	return {
		"x": clampf(float(raw.get("x", 0.5)), 0.06, 0.94),
		"y": clampf(float(raw.get("y", 0.5)), 0.12, 0.90),
		"scale": clampf(float(raw.get("scale", 1.0)), 0.65, 1.50),
		"alpha": clampf(float(raw.get("alpha", 1.0)), 0.25, 1.0),
		"visible": vis,
	}

func is_hud_button_visible(key: String) -> bool:
	if is_hud_button_required(key):
		return true
	if custom_hud_layout.has(key) and custom_hud_layout[key] is Dictionary:
		return bool((custom_hud_layout[key] as Dictionary).get("visible", is_hud_button_default_visible(key)))
	return is_hud_button_default_visible(key)

func get_hud_button_override(key: String) -> Dictionary:
	if custom_hud_layout.has(key) and custom_hud_layout[key] is Dictionary:
		return _sanitize_hud_entry(custom_hud_layout[key] as Dictionary, key)
	return {}

func set_hud_button_override(key: String, pos_norm: Vector2, scale_mul: float = 1.0, alpha_mul: float = 1.0, is_vis: bool = true) -> void:
	if not (key in HUD_BUTTON_KEYS):
		return
	custom_hud_layout[key] = _sanitize_hud_entry({
		"x": pos_norm.x,
		"y": pos_norm.y,
		"scale": scale_mul,
		"alpha": alpha_mul,
		"visible": is_vis,
	}, key)

func apply_hud_preset(preset_id: String, save_now: bool = true) -> void:
	custom_hud_layout.clear()
	if HUD_PRESETS.has(preset_id):
		var preset: Dictionary = HUD_PRESETS[preset_id] as Dictionary
		for raw_k in preset:
			var k: String = str(raw_k)
			if k in HUD_BUTTON_KEYS and preset[raw_k] is Dictionary:
				custom_hud_layout[k] = _sanitize_hud_entry(preset[raw_k] as Dictionary, k)
	if save_now:
		save_settings()
	else:
		settings_changed.emit()

func reset_hud_layout(save_now: bool = true) -> void:
	custom_hud_layout.clear()
	if save_now:
		save_settings()
	else:
		settings_changed.emit()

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
	haptics_enabled = bool(cfg.get_value("controls", "haptics_enabled", haptics_enabled))
	btn_scale = clampf(float(cfg.get_value("controls", "btn_scale", btn_scale)), 0.75, 1.35)
	btn_opacity = clampf(float(cfg.get_value("controls", "btn_opacity", btn_opacity)), 0.35, 1.0)
	var layout_json: String = str(cfg.get_value("hud_layout", "buttons_json", ""))
	if not layout_json.is_empty():
		var parsed: Variant = JSON.parse_string(layout_json)
		if parsed is Dictionary:
			custom_hud_layout.clear()
			var pd: Dictionary = parsed as Dictionary
			for raw_k in pd:
				var k: String = str(raw_k)
				if k in HUD_BUTTON_KEYS and pd[raw_k] is Dictionary:
					custom_hud_layout[k] = _sanitize_hud_entry(pd[raw_k] as Dictionary, k)
	crosshair_color = cfg.get_value("crosshair", "color", crosshair_color)
	crosshair_size = float(cfg.get_value("crosshair", "size", crosshair_size))
	crosshair_gap = float(cfg.get_value("crosshair", "gap", crosshair_gap))
	crosshair_thickness = float(cfg.get_value("crosshair", "thickness", crosshair_thickness))
	crosshair_dot = bool(cfg.get_value("crosshair", "dot", crosshair_dot))
	crosshair_dynamic = bool(cfg.get_value("crosshair", "dynamic", crosshair_dynamic))
	crosshair_outline = bool(cfg.get_value("crosshair", "outline", crosshair_outline))
	crosshair_alpha = clampf(float(cfg.get_value("crosshair", "alpha", crosshair_alpha)), 0.25, 1.0)
	master_volume = float(cfg.get_value("audio", "master_volume", master_volume))
	sfx_volume = float(cfg.get_value("audio", "sfx_volume", sfx_volume))
	ui_volume = clampf(float(cfg.get_value("audio", "ui_volume", ui_volume)), 0.0, 1.0)
	music_volume = clampf(float(cfg.get_value("audio", "music_volume", music_volume)), 0.0, 1.0)
	ambience_volume = clampf(float(cfg.get_value("audio", "ambience_volume", ambience_volume)), 0.0, 1.0)
	audio_profile = clampi(int(cfg.get_value("audio", "audio_profile", audio_profile)), 0, 2)
	fov = clampf(float(cfg.get_value("graphics", "fov", fov)), 68.0, 105.0)
	viewmodel_preset = clampi(int(cfg.get_value("graphics", "viewmodel_preset", viewmodel_preset)), 0, 2)
	graphics_quality = clampi(int(cfg.get_value("graphics", "quality", graphics_quality)), 0, 2)
	texture_detail = clampi(int(cfg.get_value("graphics", "texture_detail", texture_detail)), 0, 2)
	effect_detail = clampi(int(cfg.get_value("graphics", "effect_detail", effect_detail)), 0, 2)
	blur_quality = clampi(int(cfg.get_value("graphics", "blur_quality", blur_quality)), 0, 2)
	fps_target = int(cfg.get_value("graphics", "fps_target", fps_target))
	show_perf_overlay = bool(cfg.get_value("graphics", "show_perf_overlay", show_perf_overlay))
	if not (fps_target in [30, 60, 90, 120]):
		fps_target = 60
	hud_visibility = clampi(int(cfg.get_value("gameplay", "hud_visibility", hud_visibility)), 0, 2)
	radar_rotate = bool(cfg.get_value("gameplay", "radar_rotate", radar_rotate))
	radar_zoom = clampf(float(cfg.get_value("gameplay", "radar_zoom", radar_zoom)), 0.70, 1.35)
	show_damage_numbers = bool(cfg.get_value("gameplay", "show_damage_numbers", show_damage_numbers))
	auto_equip_pickup = bool(cfg.get_value("gameplay", "auto_equip_pickup", auto_equip_pickup))
	gyro_mode = clampi(int(cfg.get_value("controls", "gyro_mode", 1 if gyro_enabled else 0)), 0, 2)
	gyro_enabled = (gyro_mode > 0)
	bot_difficulty = clampi(int(cfg.get_value("gameplay", "bot_difficulty", bot_difficulty)), 0, 2)

func save_settings() -> void:
	gyro_enabled = (gyro_mode > 0)
	var cfg := ConfigFile.new()
	cfg.set_value("controls", "look_sensitivity", look_sensitivity)
	cfg.set_value("controls", "scope_sensitivity", scope_sensitivity)
	cfg.set_value("controls", "invert_y", invert_y)
	cfg.set_value("controls", "gyro_enabled", gyro_enabled)
	cfg.set_value("controls", "gyro_mode", gyro_mode)
	cfg.set_value("controls", "gyro_sensitivity", gyro_sensitivity)
	cfg.set_value("controls", "aim_assist", aim_assist)
	cfg.set_value("controls", "aim_smoothing", aim_smoothing)
	cfg.set_value("controls", "dynamic_joystick", dynamic_joystick)
	cfg.set_value("controls", "left_handed", left_handed)
	cfg.set_value("controls", "fire_drag_aim", fire_drag_aim)
	cfg.set_value("controls", "haptics_enabled", haptics_enabled)
	cfg.set_value("controls", "btn_scale", btn_scale)
	cfg.set_value("controls", "btn_opacity", btn_opacity)
	cfg.set_value("hud_layout", "buttons_json", JSON.stringify(custom_hud_layout))
	cfg.set_value("crosshair", "color", crosshair_color)
	cfg.set_value("crosshair", "size", crosshair_size)
	cfg.set_value("crosshair", "gap", crosshair_gap)
	cfg.set_value("crosshair", "thickness", crosshair_thickness)
	cfg.set_value("crosshair", "dot", crosshair_dot)
	cfg.set_value("crosshair", "dynamic", crosshair_dynamic)
	cfg.set_value("crosshair", "outline", crosshair_outline)
	cfg.set_value("crosshair", "alpha", crosshair_alpha)
	cfg.set_value("audio", "master_volume", master_volume)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("audio", "ui_volume", ui_volume)
	cfg.set_value("audio", "music_volume", music_volume)
	cfg.set_value("audio", "ambience_volume", ambience_volume)
	cfg.set_value("audio", "audio_profile", audio_profile)
	cfg.set_value("graphics", "fov", fov)
	cfg.set_value("graphics", "viewmodel_preset", viewmodel_preset)
	cfg.set_value("graphics", "quality", graphics_quality)
	cfg.set_value("graphics", "texture_detail", texture_detail)
	cfg.set_value("graphics", "effect_detail", effect_detail)
	cfg.set_value("graphics", "blur_quality", blur_quality)
	cfg.set_value("graphics", "fps_target", fps_target)
	cfg.set_value("graphics", "show_perf_overlay", show_perf_overlay)
	cfg.set_value("gameplay", "hud_visibility", hud_visibility)
	cfg.set_value("gameplay", "radar_rotate", radar_rotate)
	cfg.set_value("gameplay", "radar_zoom", radar_zoom)
	cfg.set_value("gameplay", "show_damage_numbers", show_damage_numbers)
	cfg.set_value("gameplay", "auto_equip_pickup", auto_equip_pickup)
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
	gyro_mode = 0
	gyro_sensitivity = 1.35
	aim_assist = true
	aim_smoothing = 0.25
	dynamic_joystick = true
	left_handed = false
	fire_drag_aim = true
	haptics_enabled = true
	btn_scale = 1.0
	btn_opacity = 0.90
	custom_hud_layout.clear()
	crosshair_color = Color("#3de89a")
	crosshair_size = 7.0
	crosshair_gap = 4.5
	crosshair_thickness = 2.0
	crosshair_dot = true
	crosshair_dynamic = true
	crosshair_outline = true
	crosshair_alpha = 0.95
	master_volume = 0.85
	sfx_volume = 0.90
	ui_volume = 0.85
	music_volume = 0.55
	ambience_volume = 0.65
	audio_profile = 0
	fov = 82.0
	viewmodel_preset = 0
	graphics_quality = 2
	texture_detail = 2
	effect_detail = 2
	blur_quality = 2
	fps_target = 60
	show_perf_overlay = false
	hud_visibility = 2
	radar_rotate = true
	radar_zoom = 1.0
	show_damage_numbers = true
	auto_equip_pickup = true
	bot_difficulty = 1
	save_settings()

static func get_haptic_duration_ms(event_kind: String) -> int:
	match event_kind:
		"fire":
			return 12
		"fire_heavy":
			return 22
		"hit":
			return 16
		"headshot":
			return 32
		"kill":
			return 26
		"damage":
			return 28
		"bomb":
			return 45
	return 0

func trigger_haptic(event_kind: String, min_interval_ms: int = 38) -> bool:
	var ms: int = get_haptic_duration_ms(event_kind)
	if not haptics_enabled or ms <= 0:
		return false
	var now_ms: int = Time.get_ticks_msec()
	var high_priority: bool = event_kind in ["headshot", "kill", "bomb"]
	if not high_priority and now_ms - _last_haptic_ms < min_interval_ms:
		return false
	_last_haptic_ms = now_ms
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)
	return true

func apply_graphics() -> void:
	Engine.max_fps = fps_target

func apply_audio() -> void:
	var master_bus: int = AudioServer.get_bus_index("Master")
	if master_bus >= 0:
		AudioServer.set_bus_volume_db(master_bus, linear_to_db(maxf(master_volume, 0.0001)))
		AudioServer.set_bus_mute(master_bus, master_volume <= 0.005)
	var sfx_bus: int = AudioServer.get_bus_index("SFX")
	if sfx_bus >= 0:
		AudioServer.set_bus_volume_db(sfx_bus, linear_to_db(maxf(sfx_volume, 0.0001)))
		AudioServer.set_bus_mute(sfx_bus, sfx_volume <= 0.005)
		if AudioServer.get_bus_effect_count(sfx_bus) >= 2:
			var eq_fx: AudioEffect = AudioServer.get_bus_effect(sfx_bus, 1)
			if eq_fx is AudioEffectEQ6:
				var eq: AudioEffectEQ6 = eq_fx as AudioEffectEQ6
				var gains: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
				if audio_profile == 1: # AYAK SESİ ODAKLI
					gains = [-3.0, -2.5, 0.0, 2.5, 2.5, 1.0]
				elif audio_profile == 2: # GECE MODU
					gains = [-4.0, -2.0, 0.0, 0.0, -1.5, -2.5]
				for bi in range(6):
					eq.set_band_gain_db(bi, gains[bi])
	var ui_bus: int = AudioServer.get_bus_index("UI")
	if ui_bus >= 0:
		AudioServer.set_bus_volume_db(ui_bus, linear_to_db(maxf(ui_volume, 0.0001)))
		AudioServer.set_bus_mute(ui_bus, ui_volume <= 0.005)
	var music_bus: int = AudioServer.get_bus_index("Music")
	if music_bus >= 0:
		AudioServer.set_bus_volume_db(music_bus, linear_to_db(maxf(music_volume, 0.0001)))
		AudioServer.set_bus_mute(music_bus, music_volume <= 0.005)
	var amb_bus: int = AudioServer.get_bus_index("Ambience")
	if amb_bus >= 0:
		AudioServer.set_bus_volume_db(amb_bus, linear_to_db(maxf(ambience_volume, 0.0001)))
		AudioServer.set_bus_mute(amb_bus, ambience_volume <= 0.005)
