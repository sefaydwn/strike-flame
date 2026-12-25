extends Control
class_name TouchControls
## Sleek Standoff 2 / CS2 Mobile multi-touch controls:
## - Dynamic floating movement joystick
## - Right-screen smooth swipe-to-look + optional gyroscope
## - Dual ergonomic fire buttons (right button supports drag-to-aim while firing!)
## - Translucent dark-glass SVG icon buttons (zero clutter, zero ugly cyan wireframes!)

const SAFE := preload("res://scripts/ui/safe_area.gd")

var player: PlayerController
var _icons: Dictionary = {}
var _joy_touch := -1
var _joy_origin := Vector2.ZERO
var _joy_vec := Vector2.ZERO
var _look_touch := -1
var _btn_touches: Dictionary = {} # touch_idx -> action_name
var _fire_drag_touch := -1
var _desktop_dragging := false

# Normalized inside SafeArea rect (x, y, radius fraction of short edge, icon key)
const BTN_DEFS := {
	"fire": {"pos": Vector2(0.87, 0.69), "r": 0.112, "icon": "fire", "accent": Color("#ff9b2f")},
	"fire_l": {"pos": Vector2(0.11, 0.36), "r": 0.078, "icon": "fire", "accent": Color("#ff9b2f")},
	"aim": {"pos": Vector2(0.90, 0.44), "r": 0.074, "icon": "aim", "accent": Color("#3cd3e6")},
	"jump": {"pos": Vector2(0.75, 0.53), "r": 0.068, "icon": "jump", "accent": Color("#e8f2fa")},
	"crouch": {"pos": Vector2(0.69, 0.78), "r": 0.068, "icon": "crouch", "accent": Color("#e8f2fa")},
	"reload": {"pos": Vector2(0.77, 0.33), "r": 0.065, "icon": "reload", "accent": Color("#e8f2fa")},
	"grenade": {"pos": Vector2(0.64, 0.39), "r": 0.060, "icon": "grenade", "accent": Color("#3de89a")},
	"inspect": {"pos": Vector2(0.58, 0.80), "r": 0.052, "icon": "inspect", "accent": Color("#a9c0d0")},
	"use": {"pos": Vector2(0.58, 0.60), "r": 0.068, "icon": "use", "accent": Color("#ffab38")},
}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = true
	for key in BTN_DEFS:
		var icon_name: String = BTN_DEFS[key]["icon"]
		_icons[key] = UITheme.load_icon(icon_name)
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_release_all()

func _release_all() -> void:
	_joy_touch = -1
	_look_touch = -1
	_fire_drag_touch = -1
	_joy_vec = Vector2.ZERO
	_btn_touches.clear()
	for a in ["move_left", "move_right", "move_forward", "move_back", "fire", "use"]:
		Input.action_release(a)
	queue_redraw()

func _process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	if OS.has_feature("mobile") and is_instance_valid(GameSettings) and GameSettings.gyro_enabled:
		var g := Input.get_gyroscope()
		if g.length_squared() > 0.0004:
			player.apply_gyro(g, delta)

func _input(event: InputEvent) -> void:
	if not visible or not is_instance_valid(player):
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_on_touch_down(event.index, event.position)
		else:
			_on_touch_up(event.index)
	elif event is InputEventScreenDrag:
		if event.index == _joy_touch:
			_update_joy(event.position)
		elif event.index == _look_touch:
			player.apply_look_delta(event.relative, true)
		elif event.index == _fire_drag_touch and GameSettings.fire_drag_aim:
			player.apply_look_delta(event.relative, true)
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		player.apply_look_delta(event.relative, false)

func _btn_center(key: String, sr: Rect2) -> Vector2:
	var p: Vector2 = BTN_DEFS[key]["pos"]
	if is_instance_valid(GameSettings) and GameSettings.left_handed:
		p.x = 1.0 - p.x
	return sr.position + p * sr.size

func _btn_rad(key: String, sr: Rect2) -> float:
	return float(BTN_DEFS[key]["r"]) * minf(sr.size.x, sr.size.y)

func _on_touch_down(idx: int, pos: Vector2) -> void:
	var sr := SAFE.get_rect(get_viewport_rect().size)
	for key in BTN_DEFS:
		if key == "use" and not (player._can_plant_here or player._can_defuse_here):
			continue
		if key == "grenade" and player.total_grenades() <= 0:
			continue
		if pos.distance_to(_btn_center(key, sr)) <= _btn_rad(key, sr) * 1.18:
			_btn_touches[idx] = key
			if key == "fire":
				_fire_drag_touch = idx
			_handle_btn(key, true)
			queue_redraw()
			return
	var norm := (pos - sr.position) / sr.size
	var left_zone := norm.x < 0.44 if not GameSettings.left_handed else norm.x > 0.56
	if left_zone and norm.y > 0.40 and _joy_touch == -1:
		_joy_touch = idx
		_joy_origin = pos if GameSettings.dynamic_joystick else sr.position + Vector2(sr.size.x * (0.82 if GameSettings.left_handed else 0.17), sr.size.y * 0.74)
		_update_joy(pos)
	elif _look_touch == -1:
		_look_touch = idx

func _on_touch_up(idx: int) -> void:
	if idx == _joy_touch:
		_joy_touch = -1
		_joy_vec = Vector2.ZERO
		for a in ["move_left", "move_right", "move_forward", "move_back"]:
			Input.action_release(a)
		queue_redraw()
	if idx == _look_touch:
		_look_touch = -1
	if idx == _fire_drag_touch:
		_fire_drag_touch = -1
	if _btn_touches.has(idx):
		var key: String = _btn_touches[idx]
		_btn_touches.erase(idx)
		_handle_btn(key, false)
		queue_redraw()

func _update_joy(pos: Vector2) -> void:
	var sr := SAFE.get_rect(get_viewport_rect().size)
	var r := minf(sr.size.x, sr.size.y) * 0.115
	_joy_vec = (pos - _joy_origin).limit_length(r) / r
	_set_move_action("move_left", maxf(-_joy_vec.x, 0.0))
	_set_move_action("move_right", maxf(_joy_vec.x, 0.0))
	_set_move_action("move_forward", maxf(-_joy_vec.y, 0.0))
	_set_move_action("move_back", maxf(_joy_vec.y, 0.0))
	queue_redraw()

func _set_move_action(a: String, s: float) -> void:
	if s > 0.12:
		Input.action_press(a, s)
	else:
		Input.action_release(a)

func _handle_btn(key: String, down: bool) -> void:
	match key:
		"fire", "fire_l":
			if down: Input.action_press("fire")
			else:
				if not _btn_touches.values().has("fire") and not _btn_touches.values().has("fire_l"):
					Input.action_release("fire")
		"aim":
			if down: player.toggle_scope()
		"jump":
			if down: player.request_jump()
		"crouch":
			if down: player.toggle_crouch()
		"reload":
			if down: player.start_reload()
		"grenade":
			if down: player.throw_grenade()
		"inspect":
			if down: player.start_inspect()
		"use":
			player.try_bomb_action(down)

func _draw() -> void:
	var sr := SAFE.get_rect(get_viewport_rect().size)
	if sr.size.x <= 0.0:
		return
	var s := minf(sr.size.x, sr.size.y)
	# Subtle Standoff 2 glassmorphic joystick
	var j_center := _joy_origin if _joy_touch != -1 else sr.position + Vector2(sr.size.x * (0.82 if GameSettings.left_handed else 0.17), sr.size.y * 0.74)
	var j_rad := s * 0.115
	draw_circle(j_center, j_rad, Color(0.04, 0.065, 0.10, 0.22))
	draw_arc(j_center, j_rad, 0.0, TAU, 48, Color(0.88, 0.95, 1.0, 0.22), 1.8)
	draw_arc(j_center, j_rad - 2.0, -PI * 0.85, -PI * 0.15, 24, Color(1.0, 1.0, 1.0, 0.18), 1.4)
	var thumb := j_center + _joy_vec * j_rad
	draw_circle(thumb, j_rad * 0.36, Color(0.90, 0.96, 1.0, 0.36 if _joy_touch != -1 else 0.20))
	draw_arc(thumb, j_rad * 0.36, 0.0, TAU, 32, Color(1.0, 1.0, 1.0, 0.58), 1.6)

	var show_use := is_instance_valid(player) and (player._can_plant_here or player._can_defuse_here)
	var show_nade := is_instance_valid(player) and player.total_grenades() > 0

	for key in BTN_DEFS:
		if key == "use" and not show_use:
			continue
		if key == "grenade" and not show_nade:
			continue
		var c := _btn_center(key, sr)
		var r := _btn_rad(key, sr)
		var active := _btn_touches.values().has(key)
		var accent: Color = BTN_DEFS[key]["accent"]
		var is_fire := key == "fire" or key == "fire_l"
		var bg_a := 0.52 if active else (0.30 if is_fire else 0.22)
		# Soft outer shadow ring for depth
		draw_circle(c, r + 2.5, Color(0.0, 0.0, 0.0, 0.18))
		draw_circle(c, r, Color(0.045, 0.07, 0.11, bg_a))
		# Top specular glass crescent highlight
		draw_arc(c, r - 2.0, -PI * 0.84, -PI * 0.16, 22, Color(1.0, 1.0, 1.0, 0.28 if not active else 0.48), 1.6)
		draw_arc(c, r, 0.0, TAU, 40, Color(accent, 0.92 if (active or is_fire or key == "use") else 0.34), 2.4 if (active or is_fire) else 1.5)
		var tex: Texture2D = _icons.get(key)
		if tex != null:
			var isz := r * 1.12
			draw_texture_rect(tex, Rect2(c - Vector2(isz, isz) * 0.5, Vector2(isz, isz)), false, Color(accent if (active or key == "use") else Color.WHITE, 0.96 if active else 0.90))
