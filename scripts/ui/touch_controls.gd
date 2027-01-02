extends Control
class_name TouchControls
## Sleek Standoff 2 / CS2 Mobile multi-touch controls:
## - Dynamic floating movement joystick
## - Right-screen smooth swipe-to-look + optional gyroscope
## - Dual ergonomic fire buttons (right button supports drag-to-aim while firing!)
## - HUD safe-zone touch guards + modal input blocking
## - Live active grenade icon & ADS/Scope button highlight

const SAFE := preload("res://scripts/ui/safe_area.gd")

var player: PlayerController
var input_blocked: bool = false
var _was_blocked: bool = false
var _icons: Dictionary = {}
var _nade_icons: Dictionary = {}
var _joy_touch: int = -1
var _joy_origin: Vector2 = Vector2.ZERO
var _joy_vec: Vector2 = Vector2.ZERO
var _look_touch: int = -1
var _btn_touches: Dictionary = {} # touch_idx -> action_name
var _fire_drag_touch: int = -1
var _grenade_select_touch: int = -1
var _grenade_select_origin: Vector2 = Vector2.ZERO
var _grenade_wheel_open: bool = false
var _grenade_wheel_selected: String = ""
var _last_ui_sig: String = ""
var _gyro_filtered: Vector3 = Vector3.ZERO
var _gyro_filter_ready: bool = false

# Normalized inside SafeArea rect (x, y, radius fraction of short edge, icon key)
const BTN_DEFS := {
	"fire": {"pos": Vector2(0.86, 0.68), "r": 0.088, "icon": "fire", "accent": Color("#ff9b2f")},
	"fire_l": {"pos": Vector2(0.19, 0.24), "r": 0.058, "icon": "fire", "accent": Color("#ff9b2f")},
	"aim": {"pos": Vector2(0.91, 0.43), "r": 0.064, "icon": "aim", "accent": Color("#3cd3e6")},
	"walk": {"pos": Vector2(0.94, 0.26), "r": 0.048, "icon": "walk", "accent": Color("#79c9d2")},
	"jump": {"pos": Vector2(0.74, 0.52), "r": 0.060, "icon": "jump", "accent": Color("#e8f2fa")},
	"crouch": {"pos": Vector2(0.70, 0.80), "r": 0.060, "icon": "crouch", "accent": Color("#e8f2fa")},
	"reload": {"pos": Vector2(0.78, 0.32), "r": 0.058, "icon": "reload", "accent": Color("#e8f2fa")},
	"grenade": {"pos": Vector2(0.65, 0.39), "r": 0.055, "icon": "grenade", "accent": Color("#3de89a")},
	"inspect": {"pos": Vector2(0.31, 0.78), "r": 0.048, "icon": "inspect", "accent": Color("#a9c0d0")},
	"use": {"pos": Vector2(0.58, 0.61), "r": 0.064, "icon": "use", "accent": Color("#ffab38")},
	"quick_switch": {"pos": Vector2(0.65, 0.50), "r": 0.052, "icon": "switch_wpn", "accent": Color("#3cd3e6")},
	"knife": {"pos": Vector2(0.60, 0.72), "r": 0.052, "icon": "w_knife", "accent": Color("#ffcf56")},
	"drop": {"pos": Vector2(0.50, 0.76), "r": 0.048, "icon": "use", "accent": Color("#ff6b57")},
	"nade_next": {"pos": Vector2(0.65, 0.27), "r": 0.048, "icon": "grenade", "accent": Color("#3de89a")},
}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = true
	for raw_key in BTN_DEFS:
		var key: String = str(raw_key)
		var def: Dictionary = BTN_DEFS[key]
		var icon_name: String = str(def["icon"])
		_icons[key] = UITheme.load_icon(icon_name)
	_nade_icons["he_grenade"] = UITheme.load_icon("w_he")
	_nade_icons["flashbang"] = UITheme.load_icon("w_flash")
	_nade_icons["smoke_grenade"] = UITheme.load_icon("w_smoke")
	_nade_icons["molotov"] = UITheme.load_icon("w_molotov")
	if is_instance_valid(GameSettings):
		GameSettings.settings_changed.connect(queue_redraw)
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_release_all()

func _release_all() -> void:
	# Releasing the use control must also cancel an in-progress C4 defuse.
	# This runs on focus loss, modal blocking, and other forced input releases.
	if is_instance_valid(player):
		player.set_touch_firing(false)
		if player.has_method("try_bomb_action"):
			player.try_bomb_action(false)
		if player.has_method("cancel_grenade_aim"):
			player.cancel_grenade_aim()
	_joy_touch = -1
	_look_touch = -1
	_fire_drag_touch = -1
	_grenade_select_touch = -1
	_grenade_wheel_open = false
	_grenade_wheel_selected = ""
	_joy_vec = Vector2.ZERO
	_btn_touches.clear()
	for a in ["move_left", "move_right", "move_forward", "move_back", "fire", "use", "walk"]:
		Input.action_release(a)
	queue_redraw()

func _process(delta: float) -> void:
	if input_blocked:
		if not _was_blocked:
			_was_blocked = true
			_release_all()
		return
	_was_blocked = false
	if not is_instance_valid(player):
		return
	if OS.has_feature("mobile") and is_instance_valid(GameSettings) and GameSettings.gyro_enabled:
		# get_gyroscope() reports angular velocity in rad/s; filter sensor jitter.
		var raw_gyro: Vector3 = Input.get_gyroscope()
		var filter_weight: float = 1.0 - exp(-22.0 * delta)
		if not _gyro_filter_ready:
			_gyro_filtered = raw_gyro
			_gyro_filter_ready = true
		else:
			_gyro_filtered = _gyro_filtered.lerp(raw_gyro, filter_weight)
		if _gyro_filtered.length_squared() > 0.000144:
			player.apply_gyro(_gyro_filtered, delta)
	else:
		_gyro_filter_ready = false
		_gyro_filtered = Vector3.ZERO
	var cur_prim: String = str(player.owned_slots.get("primary", ""))
	var ui_sig: String = "%s|%s|%s|%s|%s" % [player._reloading, player._can_plant_here, player._can_defuse_here, player._near_weapon_name, cur_prim]
	if ui_sig != _last_ui_sig or player._reloading or player._can_plant_here or player._can_defuse_here or not player._near_weapon_name.is_empty():
		_last_ui_sig = ui_sig
		queue_redraw()

func _input(event: InputEvent) -> void:
	if not visible or input_blocked or not is_instance_valid(player):
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_on_touch_down(event.index, event.position)
		else:
			_on_touch_up(event.index)
	elif event is InputEventScreenDrag:
		if event.index == _grenade_select_touch:
			_update_grenade_wheel(event.position)
		elif event.index == _joy_touch:
			_update_joy(event.position)
		elif event.index == _look_touch:
			player.apply_look_delta(event.relative, true)
		elif event.index == _fire_drag_touch and GameSettings.fire_drag_aim:
			player.apply_look_delta(event.relative, true)
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		player.apply_look_delta(event.relative, false)

const JOY_DEFAULT_POS := Vector2(0.16, 0.72)
const JOY_DEFAULT_R := 0.125
const BTN_LABELS := {
	"joy": "HAREKET JOYSTICK",
	"fire": "SAĞ ATEŞ",
	"fire_l": "SOL ATEŞ",
	"aim": "DÜRBÜN / NİŞAN",
	"walk": "SESSİZ YÜRÜ",
	"jump": "ZIPLA",
	"crouch": "ÇÖMEL",
	"reload": "ŞARJÖR",
	"grenade": "BOMBA",
	"inspect": "İNCELE",
	"use": "KUR / İMHA / AL",
	"quick_switch": "HIZLI DEĞİŞ (Q)",
	"knife": "BIÇAK",
	"drop": "SİLAH BIRAK",
	"nade_next": "BOMBA DEĞİŞ",
}

static func get_default_norm_pos(key: String) -> Vector2:
	if key == "joy":
		return JOY_DEFAULT_POS
	if BTN_DEFS.has(key):
		var def: Dictionary = BTN_DEFS[key] as Dictionary
		return def["pos"] as Vector2
	return Vector2(0.5, 0.5)

static func get_default_radius_frac(key: String) -> float:
	if key == "joy":
		return JOY_DEFAULT_R
	if BTN_DEFS.has(key):
		var def: Dictionary = BTN_DEFS[key] as Dictionary
		return float(def["r"])
	return 0.06

static func get_button_label(key: String) -> String:
	return str(BTN_LABELS.get(key, key.to_upper()))

static func get_grenade_wheel_choice(direction: Vector2, available: Array[String]) -> String:
	if available.is_empty() or direction.length_squared() < 0.01:
		return ""
	var angle: float = fposmod(atan2(direction.y, direction.x), TAU)
	var slots: Array[Dictionary] = [
		{"id": "flashbang", "angle": 0.0},
		{"id": "smoke_grenade", "angle": PI * 0.5},
		{"id": "molotov", "angle": PI},
		{"id": "he_grenade", "angle": PI * 1.5},
	]
	var best_id: String = ""
	var best_diff: float = TAU
	for slot in slots:
		var grenade_id: String = str(slot["id"])
		if not available.has(grenade_id):
			continue
		var diff: float = absf(angle_difference(angle, float(slot["angle"])))
		if diff < best_diff:
			best_diff = diff
			best_id = grenade_id
	return best_id


func _btn_center(key: String, sr: Rect2) -> Vector2:
	var p: Vector2 = get_default_norm_pos(key)
	if is_instance_valid(GameSettings):
		var ov: Dictionary = GameSettings.get_hud_button_override(key)
		if not ov.is_empty():
			p = Vector2(float(ov["x"]), float(ov["y"]))
		elif GameSettings.left_handed:
			p.x = 1.0 - p.x
	return sr.position + p * sr.size

func _btn_rad(key: String, sr: Rect2) -> float:
	var r_frac: float = get_default_radius_frac(key)
	var g_sc: float = GameSettings.btn_scale if is_instance_valid(GameSettings) else 1.0
	if key == "joy":
		g_sc = clampf(g_sc, 0.85, 1.25)
	var b_sc: float = 1.0
	if is_instance_valid(GameSettings):
		var ov: Dictionary = GameSettings.get_hud_button_override(key)
		if not ov.is_empty():
			b_sc = float(ov["scale"])
	return r_frac * minf(sr.size.x, sr.size.y) * g_sc * b_sc

func _btn_alpha(key: String) -> float:
	var op: float = GameSettings.btn_opacity if is_instance_valid(GameSettings) else 0.90
	var b_a: float = 1.0
	if is_instance_valid(GameSettings):
		var ov: Dictionary = GameSettings.get_hud_button_override(key)
		if not ov.is_empty():
			b_a = float(ov["alpha"])
	return clampf(op * b_a, 0.15, 1.0)

func _is_over_hud_button(pos: Vector2) -> bool:
	var p_node: Node = get_parent()
	if p_node == null:
		return false
	for ch in p_node.find_children("*", "BaseButton", true, false):
		var btn := ch as BaseButton
		if btn != null and btn.is_visible_in_tree() and not btn.disabled:
			if btn.get_global_rect().grow(4.0).has_point(pos):
				return true
	return false

func _on_touch_down(idx: int, pos: Vector2) -> void:
	if _is_over_hud_button(pos):
		return
	var vp: Vector2 = get_viewport_rect().size
	# Ignore touches inside top-right micro-toolbar or bottom-center weapon/grenade strip
	if pos.y < 54.0 and pos.x > vp.x - 148.0:
		return
	if pos.y > vp.y - 64.0 and pos.x > vp.x * 0.5 - 246.0 and pos.x < vp.x * 0.5 + 246.0:
		return

	var sr: Rect2 = SAFE.get_rect(vp)
	var best_key: String = ""
	var best_dist: float = INF
	for raw_key in BTN_DEFS:
		var key: String = str(raw_key)
		if not _is_btn_enabled(key):
			continue
		if key == "use" and not (player._can_plant_here or player._can_defuse_here or not player._near_weapon_name.is_empty()):
			continue
		if key == "drop" and str(player.owned_slots.get("primary", "")).is_empty():
			continue
		if (key == "grenade" or key == "nade_next") and player.total_grenades() <= 0:
			continue
		var d: float = pos.distance_to(_btn_center(key, sr))
		if d <= _btn_rad(key, sr) and d < best_dist:
			best_dist = d
			best_key = key
	if not best_key.is_empty():
		_btn_touches[idx] = best_key
		if _is_fire_button(best_key) and _fire_drag_touch == -1:
			_fire_drag_touch = idx
		if best_key == "grenade":
			_grenade_select_touch = idx
			_begin_grenade_wheel(pos, sr)
		else:
			_handle_btn(best_key, true)
		queue_redraw()
		return
	var norm: Vector2 = (pos - sr.position) / sr.size
	var left_zone: bool = (norm.x < 0.42) if not GameSettings.left_handed else (norm.x > 0.58)
	var j_def_c: Vector2 = _btn_center("joy", sr)
	var j_r: float = _btn_rad("joy", sr)
	if ((left_zone and norm.y >= 0.45) or pos.distance_to(j_def_c) <= j_r * 1.45) and _joy_touch == -1:
		_joy_touch = idx
		_joy_origin = pos if GameSettings.dynamic_joystick else j_def_c
		_update_joy(pos)
	elif _look_touch == -1:
		_look_touch = idx

func _is_btn_enabled(key: String) -> bool:
	if is_instance_valid(GameSettings):
		return GameSettings.is_hud_button_visible(key)
	return not (key in ["quick_switch", "knife", "drop", "nade_next"])

func _is_fire_button(key: String) -> bool:
	return key == "fire" or key == "fire_l"

func _promote_fire_drag_touch() -> void:
	if _fire_drag_touch != -1 or not is_instance_valid(GameSettings) or not GameSettings.fire_drag_aim:
		return
	for raw_idx in _btn_touches:
		if _is_fire_button(str(_btn_touches[raw_idx])):
			_fire_drag_touch = int(raw_idx)
			return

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
		var key: String = str(_btn_touches[idx])
		_btn_touches.erase(idx)
		if key == "grenade":
			_finish_grenade_wheel()
			_grenade_select_touch = -1
		else:
			_handle_btn(key, false)
		# If two fire buttons are held, promote the remaining finger so drag-aim
		# stays active until the last fire touch is released.
		_promote_fire_drag_touch()
		queue_redraw()

func _begin_grenade_wheel(_touch_pos: Vector2, sr: Rect2) -> void:
	_grenade_wheel_open = true
	_grenade_select_origin = _btn_center("grenade", sr)
	var available: Array[String] = player.get_available_grenades()
	_grenade_wheel_selected = player.selected_grenade if available.has(player.selected_grenade) else (available[0] if not available.is_empty() else "")
	queue_redraw()

func _update_grenade_wheel(pos: Vector2) -> void:
	if not _grenade_wheel_open or not is_instance_valid(player):
		return
	var direction: Vector2 = pos - _grenade_select_origin
	if direction.length() < _btn_rad("grenade", SAFE.get_rect(get_viewport_rect().size)) * 1.05:
		return
	var choice: String = get_grenade_wheel_choice(direction, player.get_available_grenades())
	if not choice.is_empty():
		_grenade_wheel_selected = choice
	queue_redraw()

func _finish_grenade_wheel() -> void:
	if _grenade_wheel_open and is_instance_valid(player) and not _grenade_wheel_selected.is_empty():
		player.arm_grenade(_grenade_wheel_selected)
	_grenade_wheel_open = false
	queue_redraw()

func _update_joy(pos: Vector2) -> void:
	var sr: Rect2 = SAFE.get_rect(get_viewport_rect().size)
	var r: float = maxf(_btn_rad("joy", sr), 12.0)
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
			if down:
				if _grenade_wheel_open:
					player.set_touch_firing(false)
				elif player.is_holding_grenade():
					player.set_touch_firing(false)
					player.begin_grenade_throw(false)
				else:
					player.set_touch_firing(true)
			else:
				if player._grenade_pullback and not player._grenade_underhand:
					player.release_grenade_throw()
				if not _btn_touches.values().has("fire") and not _btn_touches.values().has("fire_l"):
					player.set_touch_firing(false)
		"aim":
			if down:
				if player.is_holding_grenade():
					player.begin_grenade_throw(true)
				else:
					player.toggle_scope()
			else:
				if player._grenade_pullback and player._grenade_underhand:
					player.release_grenade_throw()
		"walk":
			if down:
				Input.action_press("walk")
			else:
				Input.action_release("walk")
		"jump":
			if down:
				player.request_jump()
		"crouch":
			if down:
				player.toggle_crouch()
		"reload":
			if down:
				player.start_reload()
		"grenade":
			if down:
				var sr: Rect2 = SAFE.get_rect(get_viewport_rect().size)
				_begin_grenade_wheel(_btn_center("grenade", sr), sr)
			else:
				_finish_grenade_wheel()
		"inspect":
			if down:
				player.start_inspect()
		"use":
			# Keep the plant/defuse channel alive until the final simultaneous use touch releases.
			if down or not _btn_touches.values().has("use"):
				player.try_bomb_action(down)
		"quick_switch":
			if down:
				player.quick_switch()
		"knife":
			if down:
				player.switch_to_slot("knife")
		"drop":
			if down:
				player.drop_primary_weapon()
		"nade_next":
			if down:
				player.cycle_grenade()

func _draw_grenade_wheel(hud_font: Font, sr: Rect2) -> void:
	if not _grenade_wheel_open or not is_instance_valid(player):
		return
	var base_r: float = _btn_rad("grenade", sr)
	var wheel_r: float = base_r * 2.35
	var center: Vector2 = _grenade_select_origin
	var order: Array[Dictionary] = [
		{"id": "he_grenade", "dir": Vector2.UP, "label": "EL"},
		{"id": "flashbang", "dir": Vector2.RIGHT, "label": "FLAŞ"},
		{"id": "smoke_grenade", "dir": Vector2.DOWN, "label": "SİS"},
		{"id": "molotov", "dir": Vector2.LEFT, "label": "MOLOTOV"},
	]
	var available: Array[String] = player.get_available_grenades()
	draw_circle(center, wheel_r * 1.42, Color(0.025, 0.045, 0.075, 0.88))
	draw_arc(center, wheel_r * 1.42, 0.0, TAU, 64, Color("#3de89a", 0.88), 2.4)
	for slot in order:
		var grenade_id: String = str(slot["id"])
		var slot_center: Vector2 = center + (slot["dir"] as Vector2) * wheel_r
		var owned: bool = available.has(grenade_id)
		var selected: bool = _grenade_wheel_selected == grenade_id
		var accent: Color = Color("#3de89a") if selected else Color("#93a9bc")
		draw_circle(slot_center, base_r * 0.72, Color(0.08, 0.16, 0.20, 0.96) if owned else Color(0.06, 0.07, 0.09, 0.78))
		draw_arc(slot_center, base_r * 0.72, 0.0, TAU, 32, Color(accent, 0.98 if selected else (0.68 if owned else 0.22)), 3.0 if selected else 1.6)
		var tex: Texture2D = _nade_icons.get(grenade_id) as Texture2D
		if tex != null:
			var icon_size: float = base_r * 0.76
			draw_texture_rect(tex, Rect2(slot_center - Vector2.ONE * icon_size * 0.5, Vector2.ONE * icon_size), false, Color.WHITE if owned else Color(0.45, 0.48, 0.52, 0.55))
		var label: String = str(slot["label"])
		draw_string(hud_font, slot_center + Vector2(-base_r, base_r * 0.98), label, HORIZONTAL_ALIGNMENT_CENTER, base_r * 2.0, 9, Color(accent, 1.0 if owned else 0.38))
		if owned:
			var count_pos: Vector2 = slot_center + Vector2(base_r * 0.48, -base_r * 0.48)
			draw_circle(count_pos, 8.0, Color("#10221d"))
			draw_string(hud_font, count_pos + Vector2(-4.0, 3.5), str(int(player.grenades.get(grenade_id, 0))), HORIZONTAL_ALIGNMENT_CENTER, 8.0, 9, Color.WHITE)
	draw_string(hud_font, center + Vector2(-base_r * 1.7, base_r * 0.35), "KAYDIR • SEÇ", HORIZONTAL_ALIGNMENT_CENTER, base_r * 3.4, 10, Color("#e4f5f0"))

func _draw() -> void:
	var sr: Rect2 = SAFE.get_rect(get_viewport_rect().size)
	if sr.size.x <= 0.0:
		return
	var j_op: float = _btn_alpha("joy")
	# Sleek Standoff 2 slate-indigo glassmorphic movement joystick
	var j_center: Vector2 = _joy_origin if _joy_touch != -1 else _btn_center("joy", sr)
	var j_rad: float = _btn_rad("joy", sr)
	draw_circle(j_center, j_rad, Color(0.048, 0.058, 0.082, 0.38 * j_op))
	draw_arc(j_center, j_rad, 0.0, TAU, 48, Color(UITheme.SO2_ACCENT, 0.42 * j_op), 2.2)
	draw_arc(j_center, j_rad - 2.0, -PI * 0.85, -PI * 0.15, 24, Color(1.0, 1.0, 1.0, 0.28 * j_op), 1.6)
	var thumb: Vector2 = j_center + _joy_vec * j_rad
	draw_circle(thumb, j_rad * 0.38, Color(0.86, 0.90, 0.98, (0.46 if _joy_touch != -1 else 0.26) * j_op))
	draw_arc(thumb, j_rad * 0.38, 0.0, TAU, 32, Color(1.0, 1.0, 1.0, 0.74 * j_op), 2.0)

	var hud_font: Font = UITheme.get_font_bold() if UITheme.get_font_bold() != null else ThemeDB.fallback_font
	var show_plant: bool = is_instance_valid(player) and player._can_plant_here
	var show_defuse: bool = is_instance_valid(player) and player._can_defuse_here
	var show_pickup: bool = is_instance_valid(player) and not show_plant and not show_defuse and not player._near_weapon_name.is_empty()
	var show_use: bool = show_plant or show_defuse or show_pickup
	var total_nades: int = player.total_grenades() if is_instance_valid(player) else 0
	var show_nade: bool = total_nades > 0
	var holding_nade: bool = is_instance_valid(player) and player.is_holding_grenade()
	var has_prim: bool = is_instance_valid(player) and not str(player.owned_slots.get("primary", "")).is_empty()
	var ads_on: bool = is_instance_valid(player) and (player._ads_active or player._scope_level > 0)
	var rel_prog: float = player.get_reload_progress() if is_instance_valid(player) else 0.0
	var pulse_u: float = 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.009)

	for raw_key in BTN_DEFS:
		var key: String = str(raw_key)
		if not _is_btn_enabled(key):
			continue
		if key == "use" and not show_use:
			continue
		if key == "drop" and not has_prim:
			continue
		if (key == "grenade" or key == "nade_next") and not show_nade:
			continue
		var op: float = _btn_alpha(key)
		var c: Vector2 = _btn_center(key, sr)
		var base_r: float = _btn_rad(key, sr)
		var pressed_now: bool = _btn_touches.values().has(key)
		var r: float = base_r * (0.92 if pressed_now else 1.0)
		var active: bool = pressed_now or (key == "aim" and ads_on) or (key == "grenade" and holding_nade)
		var def: Dictionary = BTN_DEFS[key]
		var is_fire: bool = (key == "fire" or key == "fire_l")
		var accent: Color = def["accent"]
		if key == "use":
			accent = Color("#3de89a") if show_pickup else (Color("#59c8df") if show_defuse else def["accent"])
		elif holding_nade and is_fire:
			accent = Color("#3de89a")
		elif holding_nade and key == "aim":
			accent = Color("#ffcf56")
		var bg_a: float = (0.64 if active else (0.44 if is_fire else 0.36)) * op
		# Pulsing beacon halo around active C4 KUR / İMHA / AL button
		if key == "use":
			draw_arc(c, r + 5.0 + pulse_u * 6.0, 0.0, TAU, 36, Color(accent, (1.0 - pulse_u) * 0.65 * op), 2.5)
		# Soft outer shadow ring for depth
		draw_circle(c, r + 2.5, Color(0.0, 0.0, 0.0, 0.24 * op))
		draw_circle(c, r, Color(0.08, 0.16, 0.24, 0.66 * op) if (key == "aim" and ads_on) else (Color(0.08, 0.22, 0.17, 0.64 * op) if (key == "grenade" and holding_nade) else Color(0.048, 0.058, 0.082, bg_a)))
		# Top specular glass crescent highlight
		draw_arc(c, r - 2.0, -PI * 0.84, -PI * 0.16, 22, Color(1.0, 1.0, 1.0, (0.34 if not active else 0.58) * op), 1.8)
		draw_arc(c, r, 0.0, TAU, 40, Color(accent, (0.96 if (active or is_fire or key == "use") else 0.44) * op), 2.8 if (active or is_fire or key == "use") else 1.8)
		# Circular reload progress arc around reload button
		if key == "reload" and rel_prog > 0.0:
			draw_arc(c, r + 4.5, -PI * 0.5, -PI * 0.5 + TAU * rel_prog, 32, Color("#59c8df"), 3.4)
		var tex: Texture2D = _icons.get(key)
		if key == "grenade" and is_instance_valid(player):
			var ntex: Texture2D = _nade_icons.get(player.selected_grenade)
			if ntex != null:
				tex = ntex
		if tex != null:
			var isz: float = r * (0.94 if key == "use" else 1.16)
			var iy_off: float = -r * 0.16 if (key == "use" or (holding_nade and (is_fire or key == "aim"))) else 0.0
			draw_texture_rect(tex, Rect2(c + Vector2(-isz * 0.5, -isz * 0.5 + iy_off), Vector2(isz, isz)), false, Color(accent if (active or key == "use" or (holding_nade and (is_fire or key == "aim"))) else Color.WHITE, (0.98 if active else 0.94) * op))
		if holding_nade and is_fire:
			draw_string(hud_font, c + Vector2(-24.0, r * 0.62), "AT", HORIZONTAL_ALIGNMENT_CENTER, 48.0, 12, Color(accent, op))
		elif holding_nade and key == "aim":
			draw_string(hud_font, c + Vector2(-24.0, r * 0.62), "KISA", HORIZONTAL_ALIGNMENT_CENTER, 48.0, 10, Color(accent, op))
		if key == "walk":
			draw_string(hud_font, c + Vector2(-18.0, 4.0), "YÜRÜ", HORIZONTAL_ALIGNMENT_CENTER, 36.0, 10, Color(accent, op))
		elif key == "quick_switch":
			draw_string(hud_font, c + Vector2(-18.0, r * 0.72), "Q", HORIZONTAL_ALIGNMENT_CENTER, 36.0, 11, Color(accent, op))
		elif key == "knife":
			draw_string(hud_font, c + Vector2(-24.0, r * 0.72), "BIÇAK", HORIZONTAL_ALIGNMENT_CENTER, 48.0, 9, Color(accent, op))
		elif key == "drop":
			draw_string(hud_font, c + Vector2(-24.0, r * 0.72), "BIRAK", HORIZONTAL_ALIGNMENT_CENTER, 48.0, 9, Color(accent, op))
		elif key == "nade_next":
			draw_string(hud_font, c + Vector2(-24.0, r * 0.72), "DEĞİŞ", HORIZONTAL_ALIGNMENT_CENTER, 48.0, 9, Color(accent, op))
		if key == "use":
			var lbl: String = "İMHA" if show_defuse else ("KUR" if show_plant else ("DEĞİŞ" if has_prim else "AL"))
			draw_string(hud_font, c + Vector2(-24.0, r * 0.62), lbl, HORIZONTAL_ALIGNMENT_CENTER, 48.0, 12, Color(accent, op))
			if show_pickup and not player._near_weapon_name.is_empty():
				draw_string(hud_font, c + Vector2(-56.0, -r - 8.0), player._near_weapon_name.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 112.0, 11, Color(accent, op))
		elif key == "grenade" and total_nades > 0:
			var bc: Vector2 = c + Vector2(r * 0.66, r * 0.66)
			draw_circle(bc, 10.5, Color(UITheme.SO2_DARK_OPT.r, UITheme.SO2_DARK_OPT.g, UITheme.SO2_DARK_OPT.b, 0.92 * op))
			draw_arc(bc, 10.5, 0.0, TAU, 16, Color(Color("#3de89a"), 0.85 * op), 1.4)
			draw_string(hud_font, bc + Vector2(-6.0, 4.5), str(total_nades), HORIZONTAL_ALIGNMENT_CENTER, 12.0, 11, Color(1.0, 1.0, 1.0, op))

	_draw_grenade_wheel(hud_font, sr)
