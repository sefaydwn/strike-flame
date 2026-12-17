extends Control
class_name MobileControls

## Lightweight multi-touch HUD. Left lower quadrant = movement joystick;
## right side = camera look; labeled circles = combat actions.

@export var joystick_radius := 92.0
@export var look_sensitivity_multiplier := 1.0

var _joystick_touch := -1
var _look_touch := -1
var _button_touches: Dictionary = {}
var _button_action_counts: Dictionary = {}
var _stick_vector := Vector2.ZERO
var _player: Node = null
var _dynamic_joystick_origin := Vector2.ZERO
var _sprint_toggled := false
var _joystick_sprint_active := false
var _sprint_button_held := false

const SAFE_AREA_LAYOUT := preload("res://scripts/ui/safe_area_layout.gd")

const BUTTONS := {
	"fire": {"center": Vector2(0.88, 0.73), "radius": 0.068, "label": "ATEŞ"},
	"jump": {"center": Vector2(0.88, 0.51), "radius": 0.050, "label": "ZIPLA"},
	"sprint": {"center": Vector2(0.88, 0.29), "radius": 0.046, "label": "KOŞ"},
	"aim": {"center": Vector2(0.73, 0.25), "radius": 0.047, "label": "NİŞAN"},
	"reload": {"center": Vector2(0.73, 0.88), "radius": 0.045, "label": "DOLDUR"},
	"crouch": {"center": Vector2(0.69, 0.67), "radius": 0.045, "label": "EĞİL"},
	"weapon_switch": {"center": Vector2(0.70, 0.48), "radius": 0.044, "label": "SİLAH"},
	"use": {"center": Vector2(0.53, 0.83), "radius": 0.047, "label": "KULLAN"},
	"grenade_throw": {"center": Vector2(0.53, 0.64), "radius": 0.045, "label": "BOMBA"}
}

func _game_settings() -> Node:
	return get_node_or_null("/root/GameSettings")

func _setting_value(setting_name: String, fallback: Variant) -> Variant:
	var settings := _game_settings()
	return settings.get(setting_name) if is_instance_valid(settings) else fallback

func _safe_area_rect(viewport_size: Vector2) -> Rect2:
	return SAFE_AREA_LAYOUT.get_viewport_rect(viewport_size)

func _is_left_handed() -> bool:
	return str(_setting_value("control_handedness", "Sağ el")) == "Sol el"

func _joystick_origin(viewport_size: Vector2) -> Vector2:
	var safe_rect := _safe_area_rect(viewport_size)
	var x_position := 0.80 if _is_left_handed() else 0.20
	return safe_rect.position + Vector2(safe_rect.size.x * x_position, safe_rect.size.y * 0.78)

func _button_center(action: String, viewport_size: Vector2) -> Vector2:
	var data: Dictionary = BUTTONS[action]
	var center := Vector2(data.center)
	if _is_left_handed():
		center.x = 1.0 - center.x
	var safe_rect := _safe_area_rect(viewport_size)
	return safe_rect.position + center * safe_rect.size

func _effective_joystick_origin(viewport_size: Vector2) -> Vector2:
	if str(_setting_value("joystick_mode", "Sabit")) == "Dinamik" and _joystick_touch != -1:
		return _dynamic_joystick_origin
	return _joystick_origin(viewport_size)


func _ready() -> void:
	add_to_group("mobile_controls")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not InputMap.has_action("use"):
		InputMap.add_action("use")
	_player = get_tree().get_first_node_in_group("local_player")
	queue_redraw()

func _process(delta: float) -> void:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("local_player")
	if not bool(_setting_value("gyro_enabled", false)) or not is_instance_valid(_player):
		return
	if str(_setting_value("gyro_mode", "Sürekli")) == "Sağ alanda dokunurken" and _look_touch == -1:
		return
	if OS.has_feature("mobile"):
		var angular_velocity := Input.get_gyroscope()
		var gyro_deadzone := float(_setting_value("gyro_deadzone", 0.02))
		var gyro_aim_multiplier := float(_setting_value("aim_sensitivity", 0.72)) if Input.is_action_pressed("aim") else 1.0
		if absf(angular_velocity.x) < gyro_deadzone:
			angular_velocity.x = 0.0
		if absf(angular_velocity.y) < gyro_deadzone:
			angular_velocity.y = 0.0
		if angular_velocity.length_squared() > 0.000001:
			_player.apply_gyro_look(
				angular_velocity,
				delta,
				float(_setting_value("gyro_sensitivity", 1.6)) * gyro_aim_multiplier,
				float(_setting_value("gyro_vertical_sensitivity", 1.6)) * gyro_aim_multiplier,
				bool(_setting_value("gyro_invert_y", false))
			)

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_begin_touch(event.index, event.position)
		else:
			_end_touch(event.index)
	elif event is InputEventScreenDrag:
		if event.index == _joystick_touch:
			_update_joystick(event.position)
		elif event.index == _look_touch and is_instance_valid(_player):
			var touch_delta := Vector2(
				event.relative.x * float(_setting_value("look_sensitivity", 1.0)),
				event.relative.y * float(_setting_value("look_vertical_sensitivity", 1.0))
			)
			if bool(_setting_value("invert_look_y", false)):
				touch_delta.y *= -1.0
			var aim_multiplier := float(_setting_value("aim_sensitivity", 0.72)) if Input.is_action_pressed("aim") else 1.0
			_player.apply_touch_look(touch_delta * look_sensitivity_multiplier * aim_multiplier)

func _begin_touch(index: int, position: Vector2) -> void:
	var viewport_size := get_viewport_rect().size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return
	var safe_rect := _safe_area_rect(viewport_size)
	if not safe_rect.has_point(position):
		return
	var normalized := (position - safe_rect.position) / safe_rect.size

	for action in BUTTONS:
		var data: Dictionary = BUTTONS[action]
		var button_radius := _button_radius(float(data.radius), minf(safe_rect.size.x, safe_rect.size.y))
		if position.distance_to(_button_center(action, viewport_size)) <= button_radius:
			_button_touches[index] = action
			var active_count := int(_button_action_counts.get(action, 0)) + 1
			_button_action_counts[action] = active_count
			if active_count == 1:
				_set_button_action(action, true)
			queue_redraw()
			return

	var joystick_side := normalized.x > 0.57 if _is_left_handed() else normalized.x < 0.43
	if joystick_side and normalized.y > 0.48 and _joystick_touch == -1:
		_joystick_touch = index
		if str(_setting_value("joystick_mode", "Sabit")) == "Dinamik":
			_dynamic_joystick_origin = position
		_update_joystick(position)
	elif not joystick_side and _look_touch == -1:
		_look_touch = index

func _end_touch(index: int) -> void:
	if index == _joystick_touch:
		_joystick_touch = -1
		_dynamic_joystick_origin = Vector2.ZERO
		_stick_vector = Vector2.ZERO
		_set_movement_actions(Vector2.ZERO)
		queue_redraw()
	if index == _look_touch:
		_look_touch = -1
	if _button_touches.has(index):
		var action: String = _button_touches[index]
		var active_count := maxi(int(_button_action_counts.get(action, 1)) - 1, 0)
		if active_count == 0:
			_button_action_counts.erase(action)
			_set_button_action(action, false)
		else:
			_button_action_counts[action] = active_count
		_button_touches.erase(index)
		queue_redraw()

func _update_joystick(position: Vector2) -> void:
	var viewport_size := get_viewport_rect().size
	var origin := _effective_joystick_origin(viewport_size)
	var radius := _joystick_radius(viewport_size)
	var delta := position - origin
	_stick_vector = delta.limit_length(radius) / radius
	_set_movement_actions(_stick_vector)
	queue_redraw()

func _set_movement_actions(value: Vector2) -> void:
	_set_action_strength("move_left", maxf(-value.x, 0.0))
	_set_action_strength("move_right", maxf(value.x, 0.0))
	_set_action_strength("move_forward", maxf(-value.y, 0.0))
	_set_action_strength("move_back", maxf(value.y, 0.0))
	# Sprint is pressure-based on the movement stick, so it needs no extra button.
	var should_sprint := value.length() >= 0.88
	if should_sprint != _joystick_sprint_active:
		_joystick_sprint_active = should_sprint
		_refresh_sprint_action()

func _set_action_strength(action: String, strength: float) -> void:
	if strength > float(_setting_value("joystick_deadzone", 0.12)):
		Input.action_press(action, strength)
	else:
		Input.action_release(action)

func _set_button_action(action: String, pressed: bool) -> void:
	if action == "jump":
		if pressed:
			if not is_instance_valid(_player):
				_player = get_tree().get_first_node_in_group("local_player")
			if is_instance_valid(_player) and _player.has_method("request_jump"):
				_player.request_jump()
		return
	if action == "sprint":
		if str(_setting_value("sprint_mode", "Basılı tut")) == "Dokunarak aç/kapat":
			if pressed:
				_sprint_toggled = not _sprint_toggled
		else:
			_sprint_button_held = pressed
		_refresh_sprint_action()
		return
	if pressed:
		Input.action_press(action)
	else:
		Input.action_release(action)

func _refresh_sprint_action() -> void:
	# Sprint has three independent mobile sources. Releasing one source must
	# never cancel another source that is still active.
	var sprint_mode := str(_setting_value("sprint_mode", "Basılı tut"))
	var button_active := _sprint_toggled if sprint_mode == "Dokunarak aç/kapat" else _sprint_button_held
	if button_active or _joystick_sprint_active:
		Input.action_press("sprint")
	else:
		Input.action_release("sprint")

func _draw() -> void:
	var viewport_size := get_viewport_rect().size
	var scale_factor := minf(_safe_area_rect(viewport_size).size.x, _safe_area_rect(viewport_size).size.y)
	var joystick_origin := _effective_joystick_origin(viewport_size)
	var stick_radius := _joystick_radius(viewport_size)
	var joystick_color := Color("#48b8e8")
	draw_circle(joystick_origin, stick_radius + 5.0, Color(0.015, 0.035, 0.06, 0.24))
	draw_circle(joystick_origin, stick_radius, Color(0.025, 0.075, 0.12, 0.42))
	draw_arc(joystick_origin, stick_radius, 0.0, TAU, 56, Color(joystick_color, 0.88), 2.6)
	draw_circle(joystick_origin + _stick_vector * stick_radius, stick_radius * 0.34, Color(joystick_color, 0.72))
	draw_arc(joystick_origin + _stick_vector * stick_radius, stick_radius * 0.34, 0.0, TAU, 36, Color("#d8f5ff", 0.9), 1.8)
	for action in BUTTONS:
		var data: Dictionary = BUTTONS[action]
		var center := _button_center(action, viewport_size)
		var radius := _button_radius(float(data.radius), scale_factor)
		var active := _button_touches.values().has(action)
		var accent := _button_accent(action)
		var fill_alpha := 0.82 if active else 0.48
		draw_circle(center, radius + 4.0, Color(0.01, 0.025, 0.045, 0.25))
		draw_circle(center, radius, Color(accent, fill_alpha * 0.42))
		draw_arc(center, radius, 0.0, TAU, 48, Color(accent, 0.98 if active else 0.86), 2.8 if active else 2.2)
		draw_arc(center, radius - 5.0, -PI * 0.82, PI * 0.82, 36, Color("#ffffff", 0.22), 1.0)
		var font := ThemeDB.fallback_font
		var font_size := maxi(11, int(scale_factor * 0.018))
		var label: String = data.label
		var text_size := font.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
		var text_position := center - Vector2(text_size.x * 0.5, -font_size * 0.34)
		draw_string(font, text_position + Vector2(0.0, 1.5), label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0.0, 0.0, 0.0, 0.72))
		draw_string(font, text_position, label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("#f5fbff"))

func _button_accent(action: String) -> Color:
	match action:
		"fire":
			return Color("#ff5a55")
		"jump":
			return Color("#55c7ff")
		"sprint":
			return Color("#f0b84b")
		"aim":
			return Color("#7ce6dd")
		"reload":
			return Color("#f3c56b")
		"crouch":
			return Color("#b89cff")
		"weapon_switch":
			return Color("#65d5a6")
		"use":
			return Color("#9ad66f")
		"grenade_throw":
			return Color("#ff9b55")
	return Color("#9fb3c4")

func _joystick_radius(viewport_size: Vector2) -> float:
	var scale := float(_setting_value("joystick_scale", 1.0))
	var maximum_radius := maxf(72.0, joystick_radius * scale)
	var safe_size := _safe_area_rect(viewport_size).size
	return clampf(minf(safe_size.x, safe_size.y) * 0.105 * scale, 72.0, maximum_radius)

func _button_radius(normalized_radius: float, scale_factor: float) -> float:
	# A fixed 48 px minimum caused adjacent actions to overlap on common
	# phone landscape viewports. Keep hit targets comfortably tappable while
	# allowing the normalized layout to control spacing on compact screens.
	return maxf(22.0, normalized_radius * scale_factor * float(_setting_value("button_scale", 1.0)))

func _notification(what: int) -> void:
	# Android can pause/background the app while fingers are still holding
	# virtual controls. Some devices do not deliver a matching touch-release
	# event after focus returns, so release every synthetic action immediately.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_release_all_controls()


func _exit_tree() -> void:
	_release_all_controls()

func _release_all_controls() -> void:
	_set_movement_actions(Vector2.ZERO)
	for action in _button_action_counts.keys():
		_set_button_action(String(action), false)
	_button_action_counts.clear()
	_button_touches.clear()
	_joystick_sprint_active = false
	_sprint_button_held = false
	_sprint_toggled = false
	_refresh_sprint_action()
	_joystick_touch = -1
	_look_touch = -1
	_stick_vector = Vector2.ZERO
