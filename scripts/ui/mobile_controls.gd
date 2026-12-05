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

const BUTTONS := {
	"fire": {"center": Vector2(0.87, 0.73), "radius": 0.075, "label": "FIRE"},
	"jump": {"center": Vector2(0.87, 0.49), "radius": 0.055, "label": "JUMP"},
	"aim": {"center": Vector2(0.72, 0.27), "radius": 0.052, "label": "AIM"},
	"sprint": {"center": Vector2(0.42, 0.90), "radius": 0.046, "label": "RUN"},
	"reload": {"center": Vector2(0.72, 0.88), "radius": 0.05, "label": "R"},
	"crouch": {"center": Vector2(0.69, 0.68), "radius": 0.05, "label": "C"},
	"weapon_switch": {"center": Vector2(0.70, 0.49), "radius": 0.047, "label": "SW"},
	"use": {"center": Vector2(0.54, 0.82), "radius": 0.052, "label": "USE"},
	"grenade_throw": {"center": Vector2(0.54, 0.66), "radius": 0.048, "label": "GR"},
	"grenade_cycle": {"center": Vector2(0.54, 0.53), "radius": 0.042, "label": "G+"}
}

func _game_settings() -> Node:
	return get_node_or_null("/root/GameSettings")

func _setting_value(setting_name: String, fallback: Variant) -> Variant:
	var settings := _game_settings()
	return settings.get(setting_name) if is_instance_valid(settings) else fallback

func _is_left_handed() -> bool:
	return str(_setting_value("control_handedness", "Sağ el")) == "Sol el"

func _joystick_origin(viewport_size: Vector2) -> Vector2:
	var x_position := 0.80 if _is_left_handed() else 0.20
	return Vector2(viewport_size.x * x_position, viewport_size.y * 0.78)

func _button_center(action: String, viewport_size: Vector2) -> Vector2:
	var data: Dictionary = BUTTONS[action]
	var center := Vector2(data.center)
	if _is_left_handed():
		center.x = 1.0 - center.x
	return center * viewport_size

func _effective_joystick_origin(viewport_size: Vector2) -> Vector2:
	if str(_setting_value("joystick_mode", "Sabit")) == "Dinamik" and _joystick_touch != -1:
		return _dynamic_joystick_origin
	return _joystick_origin(viewport_size)

func _ready() -> void:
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
	var normalized := position / viewport_size

	for action in BUTTONS:
		var data: Dictionary = BUTTONS[action]
		var button_radius := _button_radius(float(data.radius), minf(viewport_size.x, viewport_size.y))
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

func _set_action_strength(action: String, strength: float) -> void:
	if strength > float(_setting_value("joystick_deadzone", 0.12)):
		Input.action_press(action, strength)
	else:
		Input.action_release(action)

func _set_button_action(action: String, pressed: bool) -> void:
	if action == "sprint" and str(_setting_value("sprint_mode", "Basılı tut")) == "Dokunarak aç/kapat":
		if pressed:
			_sprint_toggled = not _sprint_toggled
			if _sprint_toggled:
				Input.action_press(action)
			else:
				Input.action_release(action)
		return
	if pressed:
		Input.action_press(action)
	else:
		Input.action_release(action)

func _draw() -> void:
	var viewport_size := get_viewport_rect().size
	var scale_factor := minf(viewport_size.x, viewport_size.y)
	var joystick_origin := _effective_joystick_origin(viewport_size)
	var stick_radius := _joystick_radius(viewport_size)
	draw_circle(joystick_origin, stick_radius, Color(0.04, 0.07, 0.10, 0.20))
	draw_arc(joystick_origin, stick_radius, 0.0, TAU, 48, Color(0.78, 0.86, 0.91, 0.48), 2.0)
	draw_circle(joystick_origin + _stick_vector * stick_radius, stick_radius * 0.34, Color(0.72, 0.83, 0.89, 0.48))

	for action in BUTTONS:
		var data: Dictionary = BUTTONS[action]
		var center := _button_center(action, viewport_size)
		var radius := _button_radius(float(data.radius), scale_factor)
		var active := _button_touches.values().has(action)
		var fill := Color(0.82, 0.32, 0.12, 0.62) if active else Color(0.05, 0.08, 0.12, 0.30)
		draw_circle(center, radius, fill)
		draw_arc(center, radius, 0.0, TAU, 36, Color(0.88, 0.92, 0.95, 0.78), 2.0)
		var font := ThemeDB.fallback_font
		var font_size := maxi(14, int(scale_factor * 0.022))
		var label: String = data.label
		var text_size := font.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
		draw_string(font, center - Vector2(text_size.x * 0.5, -font_size * 0.35), label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE)

func _joystick_radius(viewport_size: Vector2) -> float:
	var scale := float(_setting_value("joystick_scale", 1.0))
	var maximum_radius := maxf(72.0, joystick_radius * scale)
	return clampf(minf(viewport_size.x, viewport_size.y) * 0.105 * scale, 72.0, maximum_radius)

func _button_radius(normalized_radius: float, scale_factor: float) -> float:
	# A fixed 48 px minimum caused adjacent actions to overlap on common
	# phone landscape viewports. Keep hit targets comfortably tappable while
	# allowing the normalized layout to control spacing on compact screens.
	return maxf(22.0, normalized_radius * scale_factor * float(_setting_value("button_scale", 1.0)))

func _exit_tree() -> void:
	_release_all_controls()

func _release_all_controls() -> void:
	_set_movement_actions(Vector2.ZERO)
	for action in _button_action_counts.keys():
		_set_button_action(String(action), false)
	_button_action_counts.clear()
	_button_touches.clear()
	Input.action_release("sprint")
	_sprint_toggled = false
	_joystick_touch = -1
	_look_touch = -1
	_stick_vector = Vector2.ZERO
