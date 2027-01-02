extends Control
class_name HUDController
## Standoff 2-style slate-indigo frosted-glass combat HUD (1280x720, zero double-blur):
## - Explicit anchor/offset layout for every phone aspect ratio
## - Live radar minimap, top scorebar w/ round badge & pulsing C4 border, killfeed pills
## - Dynamic crosshair, hitmarker X, headshot/kill flare, reload progress bar, damage arc, AWP scope
## - Bottom-center 3D-card weapon slot strip (zero min-size inflation) + clickable grenade pill
## - Single-pass blurred 3D-card Buy Market, structured 2-team Scoreboard, SO2 Match End screen

const ALPHA_COL := Color("#59c8df")

static var _card_tex_cache: Dictionary = {}

static func _load_weapon_card_or_icon(w_id: String, fallback_icon: String = "") -> Texture2D:
	var cache_key: String = w_id + "|" + fallback_icon
	if _card_tex_cache.has(cache_key):
		return _card_tex_cache[cache_key] as Texture2D
	var card_path: String = "res://assets/ui/cards/w_%s.png" % w_id
	var tex: Texture2D = null
	if ResourceLoader.exists(card_path):
		tex = ResourceLoader.load(card_path) as Texture2D
	elif not fallback_icon.is_empty() and ResourceLoader.exists(fallback_icon):
		tex = ResourceLoader.load(fallback_icon) as Texture2D
	_card_tex_cache[cache_key] = tex
	return tex

class RadarCanvas extends Control:
	var owner_hud: HUDController
	func _draw() -> void:
		if is_instance_valid(owner_hud):
			owner_hud._draw_radar_canvas(self)

var mm: MatchManager
var player: PlayerController
var touch_controls: TouchControls

var _radar_data: Dictionary = {}
var _radar_static_texture: ImageTexture
const RADAR_STATIC_SIZE: int = 256
const RADAR_VIEW_RADIUS: float = 26.0
var _radar_canvas: RadarCanvas
var _radar_zoom_btn: Button
var _radar_overview: bool = false
var _radar_tex_origin: Vector2 = Vector2.ZERO
var _radar_tex_span: float = 1.0
var _spot_scan_timer: float = 0.0
var _top_bar: PanelContainer
var _score_a_lbl: Label
var _score_b_lbl: Label
var _timer_lbl: Label
var _round_lbl: Label
var _hp_lbl: Label
var _armor_lbl: Label
var _hp_bar: ProgressBar
var _armor_bar: ProgressBar
var _money_lbl: Label
var _ammo_mag_lbl: Label
var _ammo_res_lbl: Label
var _wpn_name_lbl: Label
var _slot_btns: Dictionary = {}
var _slot_texs: Dictionary = {}
var _nade_btn: Button
var _killfeed_box: VBoxContainer
var _banner_panel: PanelContainer
var _banner_title: Label
var _banner_sub: Label
var _banner_timer: float = 0.0
var _banner_tween: Tween
var _streak_ribbon: PanelContainer
var _streak_title: Label
var _streak_sub: Label
var _streak_pips_box: HBoxContainer
var _streak_accent: ColorRect
var _streak_timer: float = 0.0
var _streak_tween: Tween
var _hit_timer: float = 0.0
var _hit_is_hs: bool = false
var _hit_is_kill: bool = false
var _kill_icon_timer: float = 0.0
var _kill_icon_hs: bool = false
var _hs_icon: Texture2D
var _skull_icon: Texture2D
const MAX_DMG_INDICATORS: int = 4
const DMG_INDICATOR_DURATION: float = 0.95
var _dmg_indicators: Array[Dictionary] = []
var _bloom: float = 0.0

static func compute_damage_arc_angle(player_pos: Vector3, player_basis: Basis, attacker_pos: Vector3) -> float:
	var to_a: Vector3 = attacker_pos - player_pos
	to_a.y = 0.0
	if to_a.length_squared() < 0.0001:
		return 0.0
	var local_dir: Vector3 = player_basis.inverse() * to_a
	return atan2(local_dir.x, -local_dir.z)

static func compute_scope_geometry(viewport_size: Vector2, scope_level: int) -> Dictionary:
	var center: Vector2 = viewport_size * 0.5
	var radius: float = minf(viewport_size.x, viewport_size.y) * 0.495
	var zoom_label: String = "4.5×" if scope_level >= 2 else "2.2×"
	return {
		"center": center,
		"radius": radius,
		"zoom_label": zoom_label,
		"left_w": maxf(center.x - radius + 5.0, 0.0),
		"right_x": center.x + radius - 1.0,
		"top_h": maxf(center.y - radius + 5.0, 0.0),
		"bot_y": center.y + radius - 1.0,
	}

var _scope_level: int = 0
var _buy_prompt_bar: HBoxContainer
var _buy_btn: Button
var _quick_buy_btn: Button
var _buy_overlay: Control
var _buy_panel: PanelContainer
var _buy_money_lbl: Label
var _buy_rebuy_btn: Button
var _buy_grid: GridContainer
var _buy_team_bar: HBoxContainer
var _buy_tab_btns: Dictionary = {}
var _buy_cat: String = "TÜFEK"
var _buy_team_pill: PanelContainer
var _buy_team_lbl: Label
var _buy_timer_lbl: Label
var _buy_loadout_box: VBoxContainer
var _buy_quick_gear_box: VBoxContainer
var _score_overlay: Control
var _score_panel: PanelContainer
var _score_hdr_lbl: Label
var _score_sub_lbl: Label
var _score_rows_box: VBoxContainer
var _defuse_panel: PanelContainer
var _defuse_bar: ProgressBar
var _defuse_lbl: Label
var _flash_rect: ColorRect
var _smoke_rect: ColorRect
var _smoke_immersion: float = 0.0
var _end_overlay: Control
var _end_panel: PanelContainer
var _end_title: Label
var _end_score: Label
var _end_summary_lbl: Label
var _team_overlay: Control
var _team_rule_lbl: Label
var _radio_btn: Button
var _radio_panel: PanelContainer
var _spec_bar: PanelContainer
var _spec_name_lbl: Label
var _spec_team_lbl: Label
var _spec_callout_lbl: Label
var _spec_stats_lbl: Label
var _spec_pov_btn: Button
var _spec_hp_lbl: Label
var _spec_hp_bar: ProgressBar
var _spec_gear_lbl: Label
var _spec_wpn_tex: TextureRect
var _spec_wpn_lbl: Label
var _last_spec_wpn: String = ""
var _last_spec_sig: String = ""
var _last_spectating_state: bool = false
var _hud_editor: HudEditorOverlay
var _bottom_left_panel: PanelContainer
var _bottom_right_panel: PanelContainer
var _money_panel: PanelContainer
var _train_bar: PanelContainer
var _train_btns: Dictionary = {}
var _train_move_btn: Button
var _train_stat_lbl: Label
var _slot_strip: HBoxContainer
var _drop_btn: Button
var _dmg_report_panel: PanelContainer
var _dmg_report_lbl: Label
var _last_dmg_report_sig: String = ""
var _alive_a: Array = []
var _alive_b: Array = []
var _bomb_planted: bool = false
var _pause_menu: Control
var _cur_weapon_id: String = "usp_s"
var _cur_money: int = 800
var _last_slot_sig: String = ""
var _last_nade_sig: String = ""
var _last_armor_val: int = 0
var _last_helm_val: bool = false
var _last_kit_val: bool = false
var _last_c4_val: bool = false
var _last_killer_wpn: String = ""
var _last_hud_state: Dictionary = {}
var _callout_lbl: Label
var _radar_bg_panel: PanelContainer
var _callout_panel: PanelContainer
var _killer_card: PanelContainer
var _killer_lbl: Label
var _killer_wpn_tex: TextureRect
var _dmg_popups: Array = [] # {pos: Vector3, text: String, col: Color, life: float}
var _dmg_vignette_alpha: float = 0.0
var _perf_lbl: Label
var _perf_update_timer: float = 0.0
var _app_pause_muted_before: bool = false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_hs_icon = UITheme.load_icon("headshot")
	_skull_icon = UITheme.load_icon("skull")

	touch_controls = TouchControls.new()
	add_child(touch_controls)

	_build_radar_bg()
	_build_top_bar()
	_build_perf_indicator()
	_build_training_bar()
	_build_bottom_left()
	_build_bottom_right()
	_build_killfeed()
	_build_radio_ui()
	_build_spectator_bar()
	_build_banner()
	_build_streak_ribbon()
	_build_defuse_ui()
	_build_buy_panel()
	_build_scoreboard()
	_build_end_panel()
	_build_team_select_overlay()
	_hud_editor = HudEditorOverlay.new()
	_hud_editor.z_index = 85
	_hud_editor.editor_closed.connect(func(_saved: bool):
		if is_instance_valid(_pause_menu):
			_pause_menu.visible = true
		_sync_modal_block()
		if is_instance_valid(touch_controls):
			touch_controls.queue_redraw()
	)
	add_child(_hud_editor)
	_build_flash()

	# Unified top-right micro-toolbar (Radio at -138..-100, Score, Menu)
	var pause_btn: Button = _make_top_icon_btn("pause", -50.0, -12.0, 12.0, 48.0, func(): _toggle_pause())
	pause_btn.tooltip_text = "MENÜ"
	add_child(pause_btn)
	var sb_btn: Button = _make_top_icon_btn("scoreboard", -94.0, -56.0, 12.0, 48.0, func(): _toggle_scoreboard())
	sb_btn.tooltip_text = "SKOR"
	add_child(sb_btn)

	# Practical centered Buy & Quick-Set prompt bar right above weapon slot strip (reachable by either thumb)
	_buy_prompt_bar = HBoxContainer.new()
	_buy_prompt_bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_buy_prompt_bar.offset_left = -172.0
	_buy_prompt_bar.offset_right = 172.0
	_buy_prompt_bar.offset_top = -120.0
	_buy_prompt_bar.offset_bottom = -72.0
	_buy_prompt_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_buy_prompt_bar.add_theme_constant_override("separation", 8)
	_buy_prompt_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_buy_prompt_bar.visible = false
	add_child(_buy_prompt_bar)

	_buy_btn = Button.new()
	_buy_btn.text = "SATIN AL  •  $800"
	_buy_btn.icon = UITheme.load_icon("buy")
	_buy_btn.expand_icon = true
	_buy_btn.custom_minimum_size = Vector2(216, 48)
	UITheme.style_tactical_cta(_buy_btn, Color(0.055, 0.072, 0.105, 0.86), UITheme.SO2_GOLD, 15, UITheme.SO2_GOLD)
	_buy_btn.pressed.connect(_toggle_buy)
	_buy_prompt_bar.add_child(_buy_btn)

	_quick_buy_btn = Button.new()
	_quick_buy_btn.text = "HIZLI SET"
	_quick_buy_btn.custom_minimum_size = Vector2(114, 48)
	UITheme.style_tactical_cta(_quick_buy_btn, Color(0.08, 0.22, 0.13, 0.92), UITheme.GREEN, 13, Color("#d8ffec"))
	_quick_buy_btn.pressed.connect(_buy_quick_loadout)
	_buy_prompt_bar.add_child(_quick_buy_btn)

func _build_perf_indicator() -> void:
	_perf_lbl = UITheme.make_label("FPS -- • -- ms", 10, Color("#a9c0d0"), HORIZONTAL_ALIGNMENT_LEFT)
	_perf_lbl.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_perf_lbl.offset_left = 168.0
	_perf_lbl.offset_right = 306.0
	_perf_lbl.offset_top = 12.0
	_perf_lbl.offset_bottom = 30.0
	_perf_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_perf_lbl.visible = false
	add_child(_perf_lbl)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		if is_instance_valid(touch_controls):
			touch_controls.call("_release_all")
		var master_bus: int = AudioServer.get_bus_index("Master")
		if master_bus >= 0:
			_app_pause_muted_before = AudioServer.is_bus_mute(master_bus)
			AudioServer.set_bus_mute(master_bus, true)
		if is_instance_valid(_pause_menu):
			_pause_menu.visible = true
		get_tree().paused = true
		_sync_modal_block()
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		var master_bus: int = AudioServer.get_bus_index("Master")
		if master_bus >= 0:
			AudioServer.set_bus_mute(master_bus, _app_pause_muted_before)

func _build_radar_bg() -> void:
	var rbg := PanelContainer.new()
	_radar_bg_panel = rbg
	rbg.set_anchors_preset(Control.PRESET_TOP_LEFT)
	rbg.offset_left = 12.0
	rbg.offset_top = 12.0
	rbg.offset_right = 158.0
	rbg.offset_bottom = 158.0
	rbg.mouse_filter = Control.MOUSE_FILTER_PASS
	UITheme.apply_lite_glass(rbg, Color(0.045, 0.062, 0.095, 0.94), Color(UITheme.SO2_ACCENT, 0.48), 3, 1, 2)
	add_child(rbg)

	_radar_canvas = RadarCanvas.new()
	_radar_canvas.owner_hud = self
	_radar_canvas.clip_contents = true
	_radar_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_radar_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_radar_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rbg.add_child(_radar_canvas)

	_radar_zoom_btn = Button.new()
	_radar_zoom_btn.flat = true
	_radar_zoom_btn.focus_mode = Control.FOCUS_NONE
	_radar_zoom_btn.tooltip_text = "RADAR GÖRÜNÜMÜ (YAKIN / TÜM HARİTA)"
	_radar_zoom_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_radar_zoom_btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var empty_sb := StyleBoxEmpty.new()
	for st_name in ["normal", "hover", "pressed", "focus", "disabled"]:
		_radar_zoom_btn.add_theme_stylebox_override(st_name, empty_sb)
	_radar_zoom_btn.pressed.connect(func():
		_radar_overview = not _radar_overview
		if is_instance_valid(AudioManager):
			AudioManager.play_ui("ui_click")
		if is_instance_valid(_radar_canvas):
			_radar_canvas.queue_redraw()
	)
	rbg.add_child(_radar_zoom_btn)

	# Callout location pill right below radar
	var cp := PanelContainer.new()
	_callout_panel = cp
	cp.set_anchors_preset(Control.PRESET_TOP_LEFT)
	cp.offset_left = 12.0
	cp.offset_top = 160.0
	cp.offset_right = 158.0
	cp.offset_bottom = 182.0
	cp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.apply_lite_glass(cp, UITheme.SO2_HUD_BG, UITheme.SO2_GLASS_BORDER, 2, 1, 2)
	add_child(cp)
	_callout_lbl = UITheme.make_label("ORTA (MID)", 10, UITheme.SO2_SILVER, HORIZONTAL_ALIGNMENT_CENTER)
	cp.add_child(_callout_lbl)

func _make_top_icon_btn(icon_key: String, l: float, r: float, t: float, bt: float, cb: Callable) -> Button:
	var b := Button.new()
	b.icon = UITheme.load_icon(icon_key)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.expand_icon = true
	UITheme.style_button(b, UITheme.SO2_HUD_BG, UITheme.SO2_GLASS_BORDER, UITheme.SO2_CARD, 2, 12, UITheme.SO2_SILVER)
	b.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	b.offset_left = l
	b.offset_right = r
	b.offset_top = t
	b.offset_bottom = bt
	b.pressed.connect(cb)
	return b

func bind_match(match_mgr: MatchManager, p: PlayerController, pause_ctrl: Control) -> void:
	mm = match_mgr
	player = p
	_pause_menu = pause_ctrl
	touch_controls.player = p
	if is_instance_valid(pause_ctrl) and pause_ctrl.has_signal("hud_editor_requested"):
		pause_ctrl.connect("hud_editor_requested", func():
			if is_instance_valid(_pause_menu):
				_pause_menu.visible = false
			if is_instance_valid(_hud_editor):
				_hud_editor.open_editor()
			_sync_modal_block()
		)
	mm.hud_updated.connect(_on_hud_updated)
	mm.killfeed_event.connect(_on_killfeed)
	mm.round_banner.connect(_on_banner)
	mm.combat_callout.connect(_on_combat_callout)
	mm.match_over.connect(_on_match_over)
	p.health_changed.connect(_on_health)
	p.weapon_state_changed.connect(_on_weapon_state)
	p.hit_event.connect(_on_hit)
	p.damaged_event.connect(_on_damaged)
	p.crosshair_bloom_changed.connect(func(bl: float): _bloom = bl)
	if is_instance_valid(mm.map_node):
		_radar_data = mm.map_node.get_radar_data()
		_build_radar_static_cache()
	_rebuild_buy_grid()
	if is_instance_valid(_radio_btn):
		_radio_btn.visible = (mm.mode == "5v5" or mm.mode == "2v2")
	if mm.state == "TEAM_SELECT":
		_show_team_select(true)
	_sync_modal_block()

func _unhandled_input(event: InputEvent) -> void:
	if is_instance_valid(_hud_editor) and _hud_editor.visible:
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
			_hud_editor.close_editor(false)
			get_viewport().set_input_as_handled()
		return
	if is_instance_valid(_team_overlay) and _team_overlay.visible:
		return
	if event.is_action_pressed("buy_menu"):
		_toggle_buy()
	elif event.is_action_pressed("scoreboard"):
		_toggle_scoreboard()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_SPACE:
		var any_modal: bool = _buy_overlay.visible or _score_overlay.visible or _end_overlay.visible or (is_instance_valid(_pause_menu) and _pause_menu.visible)
		if not any_modal and is_instance_valid(player) and player._spectating:
			player.toggle_spectator_pov()
	elif event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE):
		if _buy_overlay.visible:
			_close_buy()
		elif _score_overlay.visible:
			_score_overlay.visible = false
			_sync_modal_block()
		elif is_instance_valid(_pause_menu) and _pause_menu.visible:
			if _pause_menu.has_method("request_exit_confirmation"):
				_pause_menu.call("request_exit_confirmation")
			else:
				_toggle_pause()
		else:
			_toggle_pause()
		get_viewport().set_input_as_handled()

func _sync_modal_block() -> void:
	if is_instance_valid(touch_controls):
		var paused_open: bool = is_instance_valid(_pause_menu) and _pause_menu.visible
		var radio_open: bool = is_instance_valid(_radio_panel) and _radio_panel.visible
		var team_open: bool = is_instance_valid(_team_overlay) and _team_overlay.visible
		var editor_open: bool = is_instance_valid(_hud_editor) and _hud_editor.visible
		var spectating: bool = is_instance_valid(player) and player._spectating
		touch_controls.input_blocked = _buy_overlay.visible or _score_overlay.visible or _end_overlay.visible or paused_open or radio_open or team_open or editor_open or spectating
		touch_controls.visible = not spectating and not editor_open

func _build_top_bar() -> void:
	_top_bar = PanelContainer.new()
	_top_bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_top_bar.offset_left = -146.0
	_top_bar.offset_right = 146.0
	_top_bar.offset_top = 10.0
	_top_bar.offset_bottom = 60.0
	_top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.apply_lite_glass(_top_bar, UITheme.SO2_HUD_BG, UITheme.SO2_GLASS_BORDER, 3, 1, 5)
	add_child(_top_bar)

	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 10)
	_top_bar.add_child(h)

	var a_box := PanelContainer.new()
	a_box.custom_minimum_size = Vector2(52, 36)
	a_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.apply_lite_glass(a_box, Color(0.06, 0.14, 0.21, 0.78), Color(ALPHA_COL, 0.50), 2, 1, 2)
	_score_a_lbl = UITheme.make_label("0", 23, ALPHA_COL, HORIZONTAL_ALIGNMENT_CENTER)
	a_box.add_child(_score_a_lbl)
	h.add_child(a_box)

	var mid := VBoxContainer.new()
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.add_theme_constant_override("separation", 0)
	_timer_lbl = UITheme.make_label("1:55", 19, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_timer_lbl.custom_minimum_size = Vector2(100, 22)
	mid.add_child(_timer_lbl)
	_round_lbl = UITheme.make_label("RAUND 1", 9, UITheme.SO2_ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	mid.add_child(_round_lbl)
	h.add_child(mid)

	var b_box := PanelContainer.new()
	b_box.custom_minimum_size = Vector2(52, 36)
	b_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.apply_lite_glass(b_box, Color(0.18, 0.13, 0.06, 0.78), Color(UITheme.SO2_GOLD, 0.50), 2, 1, 2)
	_score_b_lbl = UITheme.make_label("0", 23, UITheme.SO2_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	b_box.add_child(_score_b_lbl)
	h.add_child(b_box)

func _build_training_bar() -> void:
	_train_bar = PanelContainer.new()
	_train_bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_train_bar.offset_left = -316.0
	_train_bar.offset_right = 316.0
	_train_bar.offset_top = 72.0
	_train_bar.offset_bottom = 108.0
	_train_bar.visible = false
	UITheme.apply_lite_glass(_train_bar, UITheme.SO2_HUD_BG, UITheme.SO2_ACCENT, 3, 1, 5)
	add_child(_train_bar)

	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 6)
	_train_bar.add_child(h)

	for dd in [["free", "SERBEST"], ["timed_30", "30s"], ["timed_60", "60s"], ["hs_only", "KAFA"]]:
		var did: String = str(dd[0])
		var db := Button.new()
		db.text = str(dd[1])
		db.custom_minimum_size = Vector2(68, 24)
		UITheme.style_button(db, UITheme.SO2_DARK_OPT, UITheme.SO2_LINE, UITheme.SO2_CARD, 2, 10, UITheme.TEXT_MID)
		db.pressed.connect(func():
			AudioManager.play_ui("ui_click")
			if is_instance_valid(mm):
				mm.start_training_drill(did)
		)
		h.add_child(db)
		_train_btns[did] = db

	_train_move_btn = Button.new()
	_train_move_btn.text = "HAREKETLİ"
	_train_move_btn.custom_minimum_size = Vector2(88, 24)
	UITheme.style_button(_train_move_btn, Color(0.10, 0.24, 0.19, 0.92), Color("#3de89a"), UITheme.SO2_CARD, 2, 10, Color("#d8ffec"))
	_train_move_btn.pressed.connect(func():
		AudioManager.play_ui("ui_click")
		if is_instance_valid(mm):
			mm.set_training_moving(not mm.training_moving_targets)
	)
	h.add_child(_train_move_btn)

	_train_stat_lbl = UITheme.make_label("SKOR: 0 • HS: %0 • REKOR: 0", 11, UITheme.SO2_GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	_train_stat_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(_train_stat_lbl)

func _build_bottom_left() -> void:
	var box := PanelContainer.new()
	_bottom_left_panel = box
	box.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	box.offset_left = 14.0
	box.offset_right = 234.0
	box.offset_top = -66.0
	box.offset_bottom = -12.0
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.apply_lite_glass(box, UITheme.SO2_HUD_BG, UITheme.SO2_GLASS_BORDER, 3, 1, 7)
	add_child(box)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	box.add_child(v)

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 8)
	v.add_child(row1)
	_hp_lbl = UITheme.make_label("100", 24, UITheme.GREEN)
	_hp_lbl.custom_minimum_size = Vector2(44, 22)
	row1.add_child(_hp_lbl)
	_hp_bar = _make_bar(UITheme.GREEN, 100.0)
	_hp_bar.custom_minimum_size = Vector2(96, 6)
	row1.add_child(_hp_bar)

	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 6)
	v.add_child(row2)
	_armor_lbl = UITheme.make_label("0", 11, ALPHA_COL)
	_armor_lbl.custom_minimum_size = Vector2(98, 14)
	row2.add_child(_armor_lbl)
	_armor_bar = _make_bar(ALPHA_COL, 100.0)
	_armor_bar.custom_minimum_size = Vector2(72, 5)
	row2.add_child(_armor_bar)

	# Round tactical buy cash pill stacked cleanly under radar & callout (frees claw-fire area)
	var mp := PanelContainer.new()
	_money_panel = mp
	mp.set_anchors_preset(Control.PRESET_TOP_LEFT)
	mp.offset_left = 12.0
	mp.offset_right = 158.0
	mp.offset_top = 185.0
	mp.offset_bottom = 211.0
	mp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.apply_lite_glass(mp, UITheme.SO2_DARK_OPT, UITheme.SO2_GOLD, 2, 1, 2)
	add_child(mp)
	_money_lbl = UITheme.make_label("$800", 14, UITheme.SO2_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	mp.add_child(_money_lbl)

func _make_bar(col: Color, max_v: float) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.max_value = max_v
	pb.value = max_v
	pb.show_percentage = false
	pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pb.custom_minimum_size = Vector2(110, 6)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.0, 0.0, 0.0, 0.52)
	bg.set_corner_radius_all(2)
	var fg := StyleBoxFlat.new()
	fg.bg_color = col
	fg.set_corner_radius_all(2)
	pb.add_theme_stylebox_override("background", bg)
	pb.add_theme_stylebox_override("fill", fg)
	return pb

func _build_bottom_right() -> void:
	var panel := PanelContainer.new()
	_bottom_right_panel = panel
	panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	panel.offset_left = -228.0
	panel.offset_right = -14.0
	panel.offset_top = -66.0
	panel.offset_bottom = -12.0
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.apply_lite_glass(panel, UITheme.SO2_HUD_BG, UITheme.SO2_GLASS_BORDER, 3, 1, 7)
	add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	panel.add_child(v)
	_wpn_name_lbl = UITheme.make_label("USP-S", 11, UITheme.SO2_ACCENT, HORIZONTAL_ALIGNMENT_RIGHT)
	v.add_child(_wpn_name_lbl)
	var ammo_row := HBoxContainer.new()
	ammo_row.alignment = BoxContainer.ALIGNMENT_END
	ammo_row.add_theme_constant_override("separation", 5)
	v.add_child(ammo_row)
	_ammo_mag_lbl = UITheme.make_label("12", 26, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	_ammo_res_lbl = UITheme.make_label("/ 36", 14, UITheme.TEXT_MID, HORIZONTAL_ALIGNMENT_RIGHT)
	ammo_row.add_child(_ammo_mag_lbl)
	ammo_row.add_child(_ammo_res_lbl)

	# Bottom-center weapon slot cards using child TextureRect (avoids 420x240 Button.icon inflation!)
	_slot_strip = HBoxContainer.new()
	_slot_strip.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_slot_strip.offset_left = -242.0
	_slot_strip.offset_right = 242.0
	_slot_strip.offset_top = -60.0
	_slot_strip.offset_bottom = -12.0
	_slot_strip.alignment = BoxContainer.ALIGNMENT_CENTER
	_slot_strip.add_theme_constant_override("separation", 6)
	add_child(_slot_strip)

	var slot_num: Dictionary = {"primary": "1", "secondary": "2", "knife": "3"}
	for slot in ["primary", "secondary", "knife"]:
		var s_key: String = str(slot)
		var b := Button.new()
		b.custom_minimum_size = Vector2(94, 48)
		b.icon = null
		UITheme.style_button(b, UITheme.SO2_DARK_OPT, UITheme.SO2_LINE, UITheme.SO2_CARD, 2, 11)
		b.pressed.connect(func():
			if is_instance_valid(player):
				if player.is_holding_grenade():
					player.switch_to_slot(s_key)
				elif player.active_slot == s_key:
					player.quick_switch()
				else:
					player.switch_to_slot(s_key)
		)

		var tr := TextureRect.new()
		tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tr.offset_left = 5.0
		tr.offset_right = -5.0
		tr.offset_top = 4.0
		tr.offset_bottom = -4.0
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(tr)

		var num_lbl: Label = UITheme.make_label(str(slot_num[s_key]), 9, UITheme.SO2_ACCENT)
		num_lbl.set_anchors_preset(Control.PRESET_TOP_LEFT)
		num_lbl.offset_left = 5.0
		num_lbl.offset_top = 2.0
		num_lbl.offset_right = 18.0
		num_lbl.offset_bottom = 14.0
		num_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(num_lbl)

		_slot_strip.add_child(b)
		_slot_btns[s_key] = b
		_slot_texs[s_key] = tr

	_drop_btn = Button.new()
	_drop_btn.custom_minimum_size = Vector2(54, 48)
	_drop_btn.text = "BIRAK"
	_drop_btn.visible = false
	UITheme.style_button(_drop_btn, Color(0.24, 0.11, 0.10, 0.84), Color(1.0, 0.56, 0.24, 0.72), Color(0.34, 0.15, 0.12, 0.94), 2, 11, Color("#ffd4a8"))
	_drop_btn.pressed.connect(func():
		if is_instance_valid(player):
			player.drop_primary_weapon()
	)
	_slot_strip.add_child(_drop_btn)

	_nade_btn = Button.new()
	_nade_btn.custom_minimum_size = Vector2(68, 48)
	_nade_btn.expand_icon = true
	_nade_btn.text = "1"
	_nade_btn.visible = false
	UITheme.style_button(_nade_btn, Color(0.08, 0.17, 0.14, 0.84), UITheme.GREEN, Color(0.12, 0.28, 0.20, 0.94), 2, 12, UITheme.GREEN)
	_nade_btn.pressed.connect(func():
		if is_instance_valid(player):
			player.cycle_grenade()
			if is_instance_valid(touch_controls):
				touch_controls.queue_redraw()
			_refresh_nade_pill()
	)
	_slot_strip.add_child(_nade_btn)

func _refresh_nade_pill() -> void:
	if not is_instance_valid(_nade_btn) or not is_instance_valid(player):
		return
	var total: int = player.total_grenades()
	var holding: bool = player.is_holding_grenade()
	var sig: String = "%d|%s|%s" % [total, player.selected_grenade, holding]
	if sig == _last_nade_sig:
		return
	_last_nade_sig = sig
	_nade_btn.visible = total > 0
	if total > 0:
		var ico_map: Dictionary = {"he_grenade": "w_he", "flashbang": "w_flash", "smoke_grenade": "w_smoke", "molotov": "w_molotov"}
		var ik: String = str(ico_map.get(player.selected_grenade, "w_he"))
		_nade_btn.icon = UITheme.load_icon(ik)
		_nade_btn.text = str(total)
		UITheme.style_button(
			_nade_btn,
			Color(0.14, 0.34, 0.24, 0.96) if holding else Color(0.08, 0.17, 0.14, 0.80),
			UITheme.GREEN if holding else Color(UITheme.GREEN, 0.55),
			Color(0.18, 0.42, 0.29, 0.98),
			3, 13, Color.WHITE if holding else UITheme.GREEN
		)

func _build_killfeed() -> void:
	_killfeed_box = VBoxContainer.new()
	_killfeed_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_killfeed_box.offset_left = -356.0
	_killfeed_box.offset_right = -12.0
	_killfeed_box.offset_top = 56.0
	_killfeed_box.offset_bottom = 240.0
	_killfeed_box.add_theme_constant_override("separation", 5)
	_killfeed_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_killfeed_box)

func _build_radio_ui() -> void:
	_radio_btn = Button.new()
	_radio_btn.icon = UITheme.load_icon("radio")
	_radio_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_radio_btn.expand_icon = true
	_radio_btn.tooltip_text = "TELSİZ"
	UITheme.style_button(_radio_btn, UITheme.SO2_PANEL, UITheme.SO2_LINE, UITheme.SO2_CARD, 2, 12, UITheme.SO2_SILVER)
	_radio_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_radio_btn.offset_left = -138.0
	_radio_btn.offset_right = -100.0
	_radio_btn.offset_top = 12.0
	_radio_btn.offset_bottom = 48.0
	_radio_btn.pressed.connect(func():
		if is_instance_valid(_radio_panel):
			_radio_panel.visible = not _radio_panel.visible
			AudioManager.play_ui("ui_click")
			_sync_modal_block()
	)
	add_child(_radio_btn)

	_radio_panel = PanelContainer.new()
	_radio_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_radio_panel.offset_left = -186.0
	_radio_panel.offset_right = -12.0
	_radio_panel.offset_top = 54.0
	_radio_panel.offset_bottom = 176.0
	_radio_panel.visible = false
	_radio_panel.z_index = 25
	UITheme.apply_lite_glass(_radio_panel, UITheme.SO2_PANEL, UITheme.SO2_ACCENT, 3, 1, 8)
	add_child(_radio_panel)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 6)
	_radio_panel.add_child(rv)
	for entry in [["A'YA GİT", "A", UITheme.SO2_GOLD], ["B'YE GİT", "B", ALPHA_COL], ["DESTEK!", "HELP", UITheme.GREEN]]:
		var lbl: String = str(entry[0])
		var cmd: String = str(entry[1])
		var col: Color = entry[2]
		var rb := Button.new()
		rb.text = lbl
		rb.custom_minimum_size = Vector2(126, 32)
		UITheme.style_button(rb, UITheme.SO2_DARK_OPT, Color(col, 0.55), UITheme.SO2_CARD, 2, 12, col)
		rb.pressed.connect(func():
			if is_instance_valid(mm):
				mm.command_allies(cmd)
			_radio_panel.visible = false
			AudioManager.play_ui("ui_select")
			_sync_modal_block()
		)
		rv.add_child(rb)

func _build_spectator_bar() -> void:
	_spec_bar = PanelContainer.new()
	_spec_bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_spec_bar.offset_left = -274.0
	_spec_bar.offset_right = 274.0
	_spec_bar.offset_top = -110.0
	_spec_bar.offset_bottom = -14.0
	_spec_bar.visible = false
	UITheme.apply_lite_glass(_spec_bar, UITheme.SO2_PANEL, UITheme.SO2_ACCENT, 4, 1, 8)
	add_child(_spec_bar)

	var outer := HBoxContainer.new()
	outer.alignment = BoxContainer.ALIGNMENT_CENTER
	outer.add_theme_constant_override("separation", 10)
	_spec_bar.add_child(outer)

	var prev_b := Button.new()
	prev_b.text = "◀"
	prev_b.custom_minimum_size = Vector2(42, 74)
	UITheme.style_button(prev_b, UITheme.SO2_DARK_OPT, UITheme.SO2_LINE, UITheme.SO2_CARD, 2, 14, ALPHA_COL)
	prev_b.pressed.connect(func():
		if is_instance_valid(player):
			player.cycle_spectator(-1)
			AudioManager.play_ui("ui_click")
	)
	outer.add_child(prev_b)

	var cv := VBoxContainer.new()
	cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cv.alignment = BoxContainer.ALIGNMENT_CENTER
	cv.add_theme_constant_override("separation", 5)
	outer.add_child(cv)

	var top_r := HBoxContainer.new()
	top_r.add_theme_constant_override("separation", 8)
	cv.add_child(top_r)

	_spec_team_lbl = UITheme.make_label("CT • SAS", 11, ALPHA_COL, HORIZONTAL_ALIGNMENT_LEFT)
	top_r.add_child(_spec_team_lbl)

	_spec_name_lbl = UITheme.make_label("İZLENİYOR", 16, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	top_r.add_child(_spec_name_lbl)

	_spec_callout_lbl = UITheme.make_label("", 11, UITheme.TEXT_MID, HORIZONTAL_ALIGNMENT_LEFT)
	top_r.add_child(_spec_callout_lbl)

	var top_sp := Control.new()
	top_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_r.add_child(top_sp)

	_spec_stats_lbl = UITheme.make_label("0/0/0  •  $800", 12, UITheme.SO2_GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	top_r.add_child(_spec_stats_lbl)

	_spec_pov_btn = Button.new()
	_spec_pov_btn.text = "3. ŞAHIS"
	_spec_pov_btn.custom_minimum_size = Vector2(78, 26)
	UITheme.style_button(_spec_pov_btn, UITheme.SO2_DARK_OPT, UITheme.SO2_ACCENT, UITheme.SO2_CARD, 2, 10, Color("#d8f4ff"))
	_spec_pov_btn.pressed.connect(func():
		if is_instance_valid(player):
			player.toggle_spectator_pov()
	)
	top_r.add_child(_spec_pov_btn)

	var bot_r := HBoxContainer.new()
	bot_r.add_theme_constant_override("separation", 8)
	cv.add_child(bot_r)

	_spec_hp_lbl = UITheme.make_label("100 HP", 15, UITheme.GREEN, HORIZONTAL_ALIGNMENT_LEFT)
	_spec_hp_lbl.custom_minimum_size = Vector2(58, 20)
	bot_r.add_child(_spec_hp_lbl)

	_spec_hp_bar = _make_bar(UITheme.GREEN, 100.0)
	_spec_hp_bar.custom_minimum_size = Vector2(92, 8)
	_spec_hp_bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	bot_r.add_child(_spec_hp_bar)

	_spec_gear_lbl = UITheme.make_label("ZIRH YOK", 11, ALPHA_COL, HORIZONTAL_ALIGNMENT_LEFT)
	_spec_gear_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bot_r.add_child(_spec_gear_lbl)

	_spec_wpn_tex = TextureRect.new()
	_spec_wpn_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_spec_wpn_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_spec_wpn_tex.custom_minimum_size = Vector2(74, 32)
	_spec_wpn_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot_r.add_child(_spec_wpn_tex)

	_spec_wpn_lbl = UITheme.make_label("", 12, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	bot_r.add_child(_spec_wpn_lbl)

	var next_b := Button.new()
	next_b.text = "▶"
	next_b.custom_minimum_size = Vector2(42, 74)
	UITheme.style_button(next_b, UITheme.SO2_DARK_OPT, UITheme.SO2_LINE, UITheme.SO2_CARD, 2, 14, ALPHA_COL)
	next_b.pressed.connect(func():
		if is_instance_valid(player):
			player.cycle_spectator(1)
			AudioManager.play_ui("ui_click")
	)
	outer.add_child(next_b)

	_killer_card = PanelContainer.new()
	_killer_card.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_killer_card.offset_left = -280.0
	_killer_card.offset_right = 280.0
	_killer_card.offset_top = -174.0
	_killer_card.offset_bottom = -116.0
	_killer_card.visible = false
	_killer_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.apply_lite_glass(_killer_card, UITheme.SO2_PANEL, Color(1.0, 0.34, 0.28, 0.78), 3, 1, 8)
	UITheme.add_panel_grain(_killer_card, 0.05)
	add_child(_killer_card)

	var kh := HBoxContainer.new()
	kh.add_theme_constant_override("separation", 12)
	kh.alignment = BoxContainer.ALIGNMENT_CENTER
	kh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_killer_card.add_child(kh)

	_killer_wpn_tex = TextureRect.new()
	_killer_wpn_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_killer_wpn_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_killer_wpn_tex.custom_minimum_size = Vector2(88, 38)
	_killer_wpn_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kh.add_child(_killer_wpn_tex)

	_killer_lbl = UITheme.make_label("", 13, Color("#ffdcd8"), HORIZONTAL_ALIGNMENT_LEFT)
	_killer_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kh.add_child(_killer_lbl)

	_dmg_report_panel = PanelContainer.new()
	_dmg_report_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_dmg_report_panel.offset_left = -280.0
	_dmg_report_panel.offset_right = 280.0
	_dmg_report_panel.offset_top = -232.0
	_dmg_report_panel.offset_bottom = -178.0
	_dmg_report_panel.visible = false
	_dmg_report_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.apply_lite_glass(_dmg_report_panel, UITheme.SO2_PANEL, UITheme.SO2_ACCENT, 3, 1, 8)
	add_child(_dmg_report_panel)

	_dmg_report_lbl = UITheme.make_label("", 12, Color("#dde8ff"), HORIZONTAL_ALIGNMENT_CENTER, false)
	_dmg_report_panel.add_child(_dmg_report_lbl)

func _build_banner() -> void:
	_banner_panel = PanelContainer.new()
	_banner_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_banner_panel.offset_left = -240.0
	_banner_panel.offset_right = 240.0
	_banner_panel.offset_top = 74.0
	_banner_panel.offset_bottom = 148.0
	_banner_panel.visible = false
	_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.apply_lite_glass(_banner_panel, UITheme.SO2_PANEL, UITheme.SO2_ACCENT, 3, 2, 12)
	UITheme.add_panel_grain(_banner_panel, 0.05)
	add_child(_banner_panel)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	_banner_title = UITheme.make_label("", 22, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_banner_sub = UITheme.make_label("", 13, UITheme.SO2_SILVER, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(_banner_title)
	v.add_child(_banner_sub)
	_banner_panel.add_child(v)

func _build_streak_ribbon() -> void:
	_streak_ribbon = PanelContainer.new()
	_streak_ribbon.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_streak_ribbon.offset_left = -156.0
	_streak_ribbon.offset_right = 156.0
	_streak_ribbon.offset_top = 152.0
	_streak_ribbon.offset_bottom = 200.0
	_streak_ribbon.visible = false
	_streak_ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.apply_lite_glass(_streak_ribbon, Color(0.045, 0.058, 0.088, 0.90), UITheme.SO2_GOLD, 3, 1, 0)
	add_child(_streak_ribbon)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_streak_ribbon.add_child(row)

	_streak_accent = ColorRect.new()
	_streak_accent.custom_minimum_size = Vector2(4, 46)
	_streak_accent.color = UITheme.SO2_GOLD
	_streak_accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_streak_accent)

	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 1)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(v)

	_streak_pips_box = HBoxContainer.new()
	_streak_pips_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_streak_pips_box.add_theme_constant_override("separation", 5)
	_streak_pips_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_streak_pips_box)

	_streak_title = UITheme.make_label("", 15, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(_streak_title)
	_streak_sub = UITheme.make_label("", 10, UITheme.SO2_SILVER, HORIZONTAL_ALIGNMENT_CENTER, false)
	v.add_child(_streak_sub)

	var trail_pad := Control.new()
	trail_pad.custom_minimum_size = Vector2(6, 0)
	trail_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(trail_pad)

func _build_defuse_ui() -> void:
	_defuse_panel = PanelContainer.new()
	_defuse_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_defuse_panel.offset_left = -165.0
	_defuse_panel.offset_right = 165.0
	_defuse_panel.offset_top = -186.0
	_defuse_panel.offset_bottom = -134.0
	_defuse_panel.visible = false
	_defuse_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.apply_lite_glass(_defuse_panel, UITheme.SO2_PANEL, ALPHA_COL, 3, 1, 8)
	add_child(_defuse_panel)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 5)
	_defuse_panel.add_child(v)
	_defuse_lbl = UITheme.make_label("BOMBA İMHA EDİLİYOR...", 13, ALPHA_COL, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(_defuse_lbl)
	_defuse_bar = _make_bar(ALPHA_COL, 1.0)
	_defuse_bar.custom_minimum_size = Vector2(260, 8)
	v.add_child(_defuse_bar)

func _buy_header_team_accent() -> Color:
	if is_instance_valid(player) and player.team == 1:
		return UITheme.SO2_GOLD
	return ALPHA_COL

func _get_weapon_role_tag(wd: Dictionary, w_id: String) -> String:
	if w_id == "knife":
		return "YAKIN DÖVÜŞ"
	if bool(wd.get("suppressed", false)):
		return "SUSTURUCULU"
	if bool(wd.get("scope", false)):
		return "DÜRBÜNLÜ"
	if bool(wd.get("burst_capable", false)):
		return "3'LÜ SERİ"
	if int(wd.get("pellets", 1)) > 1:
		return "SAÇMA"
	return "OTOMATİK" if bool(wd.get("auto", false)) else "YARI OTO"

func _get_gear_subtitle(g_id: String) -> String:
	match g_id:
		"kevlar":
			return "ZIRH 100"
		"vesthelm":
			return "ZIRH + KASK"
		"defusekit":
			return "İMHA %50 HIZ"
		"he_grenade":
			return "ALAN HASARI"
		"flashbang":
			return "KÖR EDER"
		"smoke_grenade":
			return "GÖRÜŞ DUVARI"
		"molotov":
			return "ALEV ALANI"
	return "EKİPMAN"

func _build_buy_panel() -> void:
	_buy_overlay = Control.new()
	_buy_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_buy_overlay.visible = false
	_buy_overlay.z_index = 40
	add_child(_buy_overlay)

	var blur_bg: ColorRect = UITheme.make_fullscreen_blur(Color(0.024, 0.036, 0.064, 0.54), 2.3)
	_buy_overlay.add_child(blur_bg)

	_buy_panel = PanelContainer.new()
	_buy_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_buy_panel.offset_left = 24.0
	_buy_panel.offset_right = -24.0
	_buy_panel.offset_top = 16.0
	_buy_panel.offset_bottom = -16.0
	UITheme.apply_frosted_card(_buy_panel, Color(0.045, 0.060, 0.090, 0.58), UITheme.SO2_GLASS_BORDER, 6, 14, ALPHA_COL)
	UITheme.add_panel_grain(_buy_panel, 0.035)
	_buy_overlay.add_child(_buy_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_buy_panel.add_child(v)

	# Sleek frosted top header
	var hdr := HBoxContainer.new()
	hdr.custom_minimum_size = Vector2(0, 48)
	hdr.add_theme_constant_override("separation", 10)
	v.add_child(hdr)

	_buy_team_pill = PanelContainer.new()
	_buy_team_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UITheme.apply_frosted_card(_buy_team_pill, Color(0.06, 0.14, 0.21, 0.72), Color(ALPHA_COL, 0.55), 3, 6, ALPHA_COL)
	_buy_team_lbl = UITheme.make_label("CT • SAS", 12, ALPHA_COL, HORIZONTAL_ALIGNMENT_CENTER)
	_buy_team_lbl.custom_minimum_size = Vector2(88, 22)
	_buy_team_pill.add_child(_buy_team_lbl)
	hdr.add_child(_buy_team_pill)

	var title: Label = UITheme.make_label("EKİPMAN MARKETİ", 20, Color.WHITE)
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hdr.add_child(title)

	var timer_pill := PanelContainer.new()
	timer_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UITheme.apply_lite_glass(timer_pill, UITheme.SO2_DARK_OPT, UITheme.SO2_GLASS_BORDER, 3, 1, 5)
	_buy_timer_lbl = UITheme.make_label("0:15", 14, UITheme.SO2_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_buy_timer_lbl.custom_minimum_size = Vector2(54, 22)
	timer_pill.add_child(_buy_timer_lbl)
	hdr.add_child(timer_pill)

	var h_sp := Control.new()
	h_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(h_sp)

	var cash_pill := PanelContainer.new()
	cash_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UITheme.apply_frosted_card(cash_pill, Color(0.055, 0.062, 0.082, 0.74), Color(UITheme.SO2_GOLD, 0.48), 3, 6, UITheme.SO2_GOLD)
	_buy_money_lbl = UITheme.make_label("$800", 20, UITheme.SO2_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_buy_money_lbl.custom_minimum_size = Vector2(102, 24)
	cash_pill.add_child(_buy_money_lbl)
	hdr.add_child(cash_pill)

	_buy_rebuy_btn = Button.new()
	_buy_rebuy_btn.text = "TEKRAR AL"
	_buy_rebuy_btn.custom_minimum_size = Vector2(116, 38)
	_buy_rebuy_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UITheme.style_button(_buy_rebuy_btn, Color(0.075, 0.145, 0.220, 0.78), Color(UITheme.SO2_ACCENT, 0.58), Color(0.11, 0.22, 0.32, 0.90), 3, 12, Color("#d8f4ff"))
	_buy_rebuy_btn.pressed.connect(_buy_rebuy_loadout)
	hdr.add_child(_buy_rebuy_btn)

	var quick := Button.new()
	quick.text = "HIZLI SET"
	quick.custom_minimum_size = Vector2(116, 38)
	quick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UITheme.style_tactical_cta(quick, UITheme.SO2_GREEN_CTA, Color("#6ef094"), 13, Color.WHITE)
	quick.pressed.connect(_buy_quick_loadout)
	hdr.add_child(quick)

	var close := Button.new()
	close.text = "✕"
	close.custom_minimum_size = Vector2(42, 38)
	close.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UITheme.style_button(close, Color(0.06, 0.08, 0.12, 0.72), UITheme.SO2_GLASS_BORDER, Color(0.28, 0.12, 0.15, 0.88), 3, 16, Color("#e8f0fa"))
	close.pressed.connect(func():
		_close_buy()
		AudioManager.play_ui("ui_click")
	)
	hdr.add_child(close)

	# 3-zone body: Left Category Rail | Center 2-Col Showcase Grid | Right Active Loadout & 1-Tap Quick Gear
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	v.add_child(body)

	var rail_pan := PanelContainer.new()
	rail_pan.custom_minimum_size = Vector2(162, 0)
	UITheme.apply_frosted_card(rail_pan, Color(0.038, 0.052, 0.080, 0.56), UITheme.SO2_GLASS_BORDER, 4, 8)
	body.add_child(rail_pan)

	var rail_v := VBoxContainer.new()
	rail_v.add_theme_constant_override("separation", 6)
	rail_pan.add_child(rail_v)

	var cat_icons: Dictionary = {
		"TABANCA": "w_usp_s",
		"SMG": "w_mp9",
		"POMPALI": "w_nova",
		"TÜFEK": "w_ak47",
		"NİŞANCI": "w_awp",
		"EKİPMAN": "armor",
	}
	var cat_idx: int = 1
	for cat in WeaponDB.CATEGORIES:
		var c_str: String = str(cat)
		var tb := Button.new()
		tb.text = ""
		tb.custom_minimum_size = Vector2(146, 56)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var rh := HBoxContainer.new()
		rh.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		rh.offset_left = 10.0
		rh.offset_right = -8.0
		rh.offset_top = 4.0
		rh.offset_bottom = -4.0
		rh.add_theme_constant_override("separation", 7)
		rh.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tb.add_child(rh)

		var ic := TextureRect.new()
		ic.name = "RailIcon"
		ic.texture = UITheme.load_icon(str(cat_icons.get(c_str, "armor")))
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.custom_minimum_size = Vector2(28, 20)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rh.add_child(ic)

		var tl: Label = UITheme.make_label(c_str, 12, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
		tl.name = "RailTitle"
		tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rh.add_child(tl)

		var nl: Label = UITheme.make_label(str(cat_idx), 10, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_RIGHT)
		nl.name = "RailNum"
		nl.custom_minimum_size = Vector2(12, 0)
		nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rh.add_child(nl)

		tb.pressed.connect(func():
			AudioManager.play_ui("ui_select")
			_buy_cat = c_str
			_refresh_buy_tabs()
			_rebuild_buy_grid()
		)
		rail_v.add_child(tb)
		_buy_tab_btns[c_str] = tb
		cat_idx += 1

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	_buy_grid = GridContainer.new()
	_buy_grid.columns = 2
	_buy_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_buy_grid.add_theme_constant_override("h_separation", 12)
	_buy_grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(_buy_grid)

	# Right active loadout & 1-tap quick-gear sidebar
	var side_pan := PanelContainer.new()
	side_pan.custom_minimum_size = Vector2(268, 0)
	UITheme.apply_frosted_card(side_pan, Color(0.038, 0.052, 0.080, 0.56), UITheme.SO2_GLASS_BORDER, 4, 10)
	body.add_child(side_pan)

	var side_v := VBoxContainer.new()
	side_v.add_theme_constant_override("separation", 8)
	side_pan.add_child(side_v)

	side_v.add_child(UITheme.make_section_header("MEVCUT EKİPMAN", UITheme.SO2_ACCENT))
	_buy_loadout_box = VBoxContainer.new()
	_buy_loadout_box.add_theme_constant_override("separation", 6)
	side_v.add_child(_buy_loadout_box)

	var side_gap := Control.new()
	side_gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side_v.add_child(side_gap)

	side_v.add_child(UITheme.make_section_header("HIZLI EKİPMAN", UITheme.SO2_GOLD))
	_buy_quick_gear_box = VBoxContainer.new()
	_buy_quick_gear_box.add_theme_constant_override("separation", 6)
	side_v.add_child(_buy_quick_gear_box)

	# Bottom frosted team economy strip
	var team_foot := PanelContainer.new()
	team_foot.custom_minimum_size = Vector2(0, 46)
	UITheme.apply_frosted_card(team_foot, Color(0.035, 0.048, 0.074, 0.56), UITheme.SO2_GLASS_BORDER, 4, 5)
	v.add_child(team_foot)
	_buy_team_bar = HBoxContainer.new()
	_buy_team_bar.add_theme_constant_override("separation", 8)
	_buy_team_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	team_foot.add_child(_buy_team_bar)

	_refresh_buy_tabs()
	_refresh_buy_loadout_sidebar()

func _buy_quick_loadout() -> void:
	if not is_instance_valid(mm) or not mm.can_buy_now() or not is_instance_valid(player):
		return
	mm.buy_smart_quick_loadout()
	_refresh_nade_pill()
	_rebuild_buy_grid()

func _buy_rebuy_loadout() -> void:
	if not is_instance_valid(mm) or not mm.can_buy_now() or not is_instance_valid(player):
		return
	mm.rebuy_last_loadout()
	_refresh_nade_pill()
	_rebuild_buy_grid()

func _refresh_buy_team_bar() -> void:
	if is_instance_valid(_buy_rebuy_btn):
		var can_re: bool = is_instance_valid(mm) and mm.has_rebuy_loadout()
		_buy_rebuy_btn.disabled = not can_re
		_buy_rebuy_btn.modulate.a = 1.0 if can_re else 0.45
	if not is_instance_valid(_buy_team_bar):
		return
	for ch in _buy_team_bar.get_children():
		ch.queue_free()
	if not is_instance_valid(mm):
		return
	var team_acc: Color = _buy_header_team_accent()
	var snap: Array[Dictionary] = mm.get_team_economy_snapshot()
	for entry in snap:
		var is_pl: bool = bool(entry.get("is_player", false))
		var chip := PanelContainer.new()
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.custom_minimum_size = Vector2(130, 32)
		UITheme.apply_frosted_card(
			chip,
			Color(team_acc.r * 0.16, team_acc.g * 0.18, team_acc.b * 0.24, 0.72) if is_pl else Color(0.055, 0.072, 0.105, 0.56),
			Color(team_acc, 0.72) if is_pl else UITheme.SO2_LINE,
			3, 5,
			team_acc if is_pl else Color(0, 0, 0, 0)
		)
		var ch_row := HBoxContainer.new()
		ch_row.add_theme_constant_override("separation", 5)
		ch_row.alignment = BoxContainer.ALIGNMENT_CENTER
		chip.add_child(ch_row)
		var nm_lbl: Label = UITheme.make_label(str(entry.get("name", "BOT")), 10, team_acc if is_pl else Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
		ch_row.add_child(nm_lbl)
		var wid_s: String = str(entry.get("weapon", ""))
		var w_short: String = str(WeaponDB.get_weapon(wid_s).get("name", wid_s.to_upper())) if not wid_s.is_empty() else "—"
		if w_short.length() > 7:
			w_short = w_short.substr(0, 7)
		ch_row.add_child(UITheme.make_label(w_short, 9, UITheme.TEXT_MID, HORIZONTAL_ALIGNMENT_CENTER, false))
		var cash_lbl: Label = UITheme.make_label("$%d" % int(entry.get("money", 0)), 10, UITheme.SO2_GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
		ch_row.add_child(cash_lbl)
		var badge_txt: String = ""
		if bool(entry.get("has_c4", false)):
			badge_txt = "C4"
		elif bool(entry.get("has_kit", false)):
			badge_txt = "KİT"
		elif int(entry.get("armor", 0)) >= 50:
			badge_txt = "ZIRH"
		if not badge_txt.is_empty():
			var bcol: Color = UITheme.SO2_GOLD if badge_txt == "C4" else ALPHA_COL
			ch_row.add_child(UITheme.make_label(badge_txt, 8, bcol, HORIZONTAL_ALIGNMENT_RIGHT))
		_buy_team_bar.add_child(chip)

func _refresh_buy_tabs() -> void:
	var acc: Color = _buy_header_team_accent()
	for k in _buy_tab_btns:
		var sel: bool = (str(k) == _buy_cat)
		var tb: Button = _buy_tab_btns[k] as Button
		UITheme.style_rail_btn(tb, sel, acc, 12)
		var ic: TextureRect = tb.find_child("RailIcon", true, false) as TextureRect
		if is_instance_valid(ic):
			ic.modulate = Color.WHITE if sel else Color(0.68, 0.76, 0.86, 0.72)
		var tl: Label = tb.find_child("RailTitle", true, false) as Label
		if is_instance_valid(tl):
			tl.add_theme_color_override("font_color", Color.WHITE if sel else Color("#98a9be"))
		var nl: Label = tb.find_child("RailNum", true, false) as Label
		if is_instance_valid(nl):
			nl.add_theme_color_override("font_color", acc if sel else UITheme.TEXT_DIM)

func _make_loadout_slot_card(slot_tag: String, wid: String, min_h: float, accent: Color) -> PanelContainer:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(0, min_h)
	var has_w: bool = not wid.is_empty()
	UITheme.apply_frosted_card(
		card,
		Color(0.080, 0.106, 0.152, 0.62) if has_w else Color(0.036, 0.048, 0.072, 0.44),
		UITheme.SO2_GLASS_BORDER if has_w else UITheme.SO2_LINE,
		3, 6,
		accent if has_w else Color(0, 0, 0, 0)
	)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	card.add_child(h)

	var tr := TextureRect.new()
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(64, 34)
	tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if has_w:
		var wd: Dictionary = WeaponDB.get_weapon(wid)
		tr.texture = _load_weapon_card_or_icon(wid, str(wd.get("icon", "")))
	else:
		tr.modulate = Color(1, 1, 1, 0.18)
	h.add_child(tr)

	var info := VBoxContainer.new()
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 1)
	h.add_child(info)
	info.add_child(UITheme.make_label(slot_tag, 9, accent if has_w else UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, false))
	var w_nm: String = str(WeaponDB.get_weapon(wid).get("name", wid.to_upper())) if has_w else (slot_tag + " BOŞ")
	info.add_child(UITheme.make_label(w_nm, 13, Color.WHITE if has_w else UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT))
	return card

func _refresh_buy_loadout_sidebar() -> void:
	var acc: Color = _buy_header_team_accent()
	var is_t: bool = is_instance_valid(player) and player.team == 1
	if is_instance_valid(_buy_team_pill) and is_instance_valid(_buy_team_lbl):
		_buy_team_lbl.text = "T • PHOENIX" if is_t else "CT • SAS"
		_buy_team_lbl.add_theme_color_override("font_color", acc)
		UITheme.apply_frosted_card(
			_buy_team_pill,
			Color(acc.r * 0.16, acc.g * 0.14, acc.b * 0.12, 0.72),
			Color(acc, 0.55),
			3, 6, acc
		)
	if is_instance_valid(_buy_panel):
		_buy_panel.set_meta("_top_accent_col", acc)
		_buy_panel.queue_redraw()

	if is_instance_valid(_buy_loadout_box):
		for ch in _buy_loadout_box.get_children():
			ch.queue_free()
		var p_id: String = str(player.owned_slots.get("primary", "")) if is_instance_valid(player) else ""
		var s_id: String = str(player.owned_slots.get("secondary", "")) if is_instance_valid(player) else ""
		_buy_loadout_box.add_child(_make_loadout_slot_card("BİRİNCİL", p_id, 54.0, acc))
		_buy_loadout_box.add_child(_make_loadout_slot_card("İKİNCİL", s_id, 50.0, UITheme.SO2_SILVER))

		var status_row := HBoxContainer.new()
		status_row.add_theme_constant_override("separation", 6)
		_buy_loadout_box.add_child(status_row)

		var arm_v: int = player.armor if is_instance_valid(player) else 0
		var has_h: bool = is_instance_valid(player) and player.has_helmet
		var arm_txt: String = ("ZIRH %d + KASK" % arm_v) if (arm_v > 0 and has_h) else ("ZIRH %d" % arm_v)
		var arm_pill := PanelContainer.new()
		arm_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		arm_pill.custom_minimum_size = Vector2(0, 26)
		UITheme.apply_lite_glass(
			arm_pill,
			Color(0.06, 0.15, 0.21, 0.72) if arm_v > 0 else Color(0.036, 0.048, 0.072, 0.50),
			Color(ALPHA_COL, 0.55) if arm_v > 0 else UITheme.SO2_LINE,
			3, 1, 4
		)
		arm_pill.add_child(UITheme.make_label(arm_txt, 10, ALPHA_COL if arm_v > 0 else UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER))
		status_row.add_child(arm_pill)

		var show_kit_badge: bool = is_instance_valid(mm) and mm.mode != "training" and mm.mode != "tdm" and is_instance_valid(player) and player.team != mm.attacking_team
		if show_kit_badge:
			var has_k: bool = player.has_defuse_kit
			var kit_pill := PanelContainer.new()
			kit_pill.custom_minimum_size = Vector2(82, 26)
			UITheme.apply_lite_glass(
				kit_pill,
				Color(0.07, 0.20, 0.14, 0.74) if has_k else Color(0.036, 0.048, 0.072, 0.50),
				Color(UITheme.GREEN, 0.60) if has_k else UITheme.SO2_LINE,
				3, 1, 4
			)
			kit_pill.add_child(UITheme.make_label("İMHA KİTİ" if has_k else "KİT YOK", 10, UITheme.GREEN if has_k else UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER))
			status_row.add_child(kit_pill)

		var nade_row := HBoxContainer.new()
		nade_row.add_theme_constant_override("separation", 4)
		_buy_loadout_box.add_child(nade_row)
		for ns in [["he_grenade", "HE"], ["flashbang", "FLAŞ"], ["smoke_grenade", "SİS"], ["molotov", "MOL"]]:
			var gid_n: String = str(ns[0])
			var cnt: int = int(player.grenades.get(gid_n, 0)) if is_instance_valid(player) else 0
			var np := PanelContainer.new()
			np.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			np.custom_minimum_size = Vector2(0, 26)
			UITheme.apply_lite_glass(
				np,
				Color(0.07, 0.19, 0.14, 0.72) if cnt > 0 else Color(0.036, 0.048, 0.072, 0.44),
				Color(UITheme.GREEN, 0.55) if cnt > 0 else UITheme.SO2_LINE,
				3, 1, 2
			)
			var n_lbl_txt: String = ("%s ×%d" % [str(ns[1]), cnt]) if cnt > 0 else str(ns[1])
			np.add_child(UITheme.make_label(n_lbl_txt, 9, UITheme.GREEN if cnt > 0 else UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER))
			nade_row.add_child(np)

	if is_instance_valid(_buy_quick_gear_box):
		for ch in _buy_quick_gear_box.get_children():
			ch.queue_free()
		# Full-width armor + helmet quick buy
		_buy_quick_gear_box.add_child(_make_quick_gear_btn("vesthelm", "YELEK + KASK", 42.0))
		# Defuse kit only for CT in bomb modes
		var allow_kit: bool = not (is_instance_valid(mm) and (mm.mode == "training" or mm.mode == "tdm" or (is_instance_valid(player) and player.team == mm.attacking_team)))
		if allow_kit:
			_buy_quick_gear_box.add_child(_make_quick_gear_btn("defusekit", "İMHA KİTİ", 38.0))
		# 2x2 grenade quick-buy grid
		var ggrid := GridContainer.new()
		ggrid.columns = 2
		ggrid.add_theme_constant_override("h_separation", 6)
		ggrid.add_theme_constant_override("v_separation", 6)
		_buy_quick_gear_box.add_child(ggrid)
		for gs in [["smoke_grenade", "SİS"], ["flashbang", "FLAŞ"], ["he_grenade", "HE"], ["molotov", "MOL"]]:
			ggrid.add_child(_make_quick_gear_btn(str(gs[0]), str(gs[1]), 44.0, true))

func _make_quick_gear_btn(g_id: String, short_title: String, min_h: float, compact: bool = false) -> Button:
	var g: Dictionary = WeaponDB.get_gear(g_id)
	var price: int = int(g.get("price", 0))
	var owned: bool = _is_item_owned(g_id, true)
	var afford: bool = _cur_money >= price
	var b := Button.new()
	b.text = ""
	b.custom_minimum_size = Vector2(0, min_h)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bg_c: Color = Color(0.07, 0.21, 0.14, 0.74) if owned else (Color(0.085, 0.115, 0.165, 0.68) if afford else Color(0.04, 0.055, 0.082, 0.46))
	var bd_c: Color = Color(UITheme.GREEN, 0.68) if owned else (UITheme.SO2_GLASS_BORDER if afford else Color(1, 1, 1, 0.07))
	UITheme.style_button(b, bg_c, bd_c, bg_c.lightened(0.08), 3, 11)

	var h := HBoxContainer.new()
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 8.0
	h.offset_right = -8.0
	h.add_theme_constant_override("separation", 6)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(h)

	var ic := TextureRect.new()
	ic.texture = UITheme.load_icon(str(g.get("icon", "")).get_file().get_basename())
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.custom_minimum_size = Vector2(18 if compact else 20, 18 if compact else 20)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ic.modulate = Color.WHITE if (owned or afford) else Color(0.65, 0.70, 0.78, 0.55)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(ic)

	var nm: Label = UITheme.make_label(short_title, 11, Color.WHITE if (owned or afford) else UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(nm)

	var right_txt: String = "✓" if (owned and compact) else ("SAHİP ✓" if owned else ("$%d" % price))
	var right_col: Color = UITheme.GREEN if owned else (UITheme.SO2_GOLD if afford else Color("#c96b63"))
	var pr: Label = UITheme.make_label(right_txt, 11, right_col, HORIZONTAL_ALIGNMENT_RIGHT)
	pr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(pr)

	b.pressed.connect(func():
		if not is_instance_valid(mm):
			return
		mm.buy_gear(g_id)
		_refresh_nade_pill()
		_rebuild_buy_grid()
	)
	return b

func _is_item_owned(id: String, is_gear: bool) -> bool:
	if not is_instance_valid(player):
		return false
	if is_gear:
		match id:
			"kevlar":
				return player.armor >= 100
			"vesthelm":
				return player.armor >= 100 and player.has_helmet
			"defusekit":
				return player.has_defuse_kit
			"he_grenade", "flashbang", "smoke_grenade", "molotov":
				return int(player.grenades.get(id, 0)) > 0
		return false
	return str(player.owned_slots.get("primary", "")) == id or str(player.owned_slots.get("secondary", "")) == id

func _rebuild_buy_grid() -> void:
	_refresh_buy_tabs()
	_refresh_buy_loadout_sidebar()
	_refresh_buy_team_bar()
	if not is_instance_valid(_buy_grid):
		return
	for c in _buy_grid.get_children():
		c.queue_free()
	var is_gear_tab: bool = (_buy_cat == "EKİPMAN")
	var items: Array = []
	if is_gear_tab:
		for gid in WeaponDB.GEAR:
			var gid_s: String = str(gid)
			if gid_s == "defusekit" and is_instance_valid(mm):
				if mm.mode == "training" or mm.mode == "tdm" or (is_instance_valid(player) and player.team == mm.attacking_team):
					continue
			var g: Dictionary = WeaponDB.get_gear(gid_s)
			items.append({
				"id": gid_s,
				"gear": true,
				"name": str(g["name"]),
				"price": int(g["price"]),
				"icon": str(g["icon"]),
				"badge": _get_gear_subtitle(gid_s),
				"chips": [],
			})
	else:
		for wid in WeaponDB.BUY_ORDER:
			var w: Dictionary = WeaponDB.get_weapon(str(wid))
			if str(w.get("category", "")) == _buy_cat:
				var dmg_i: int = int(w["damage"])
				var ap_pct: int = int(round(float(w.get("armor_pen", 0.5)) * 100.0))
				var mag_i: int = int(w.get("mag", 0))
				var res_i: int = int(w.get("reserve", 0))
				items.append({
					"id": str(wid),
					"gear": false,
					"name": str(w["name"]),
					"price": int(w["price"]),
					"icon": str(w["icon"]),
					"badge": _get_weapon_role_tag(w, str(wid)),
					"chips": ["HSR %d" % dmg_i, "ZIRH %%%d" % ap_pct, "%d/%d" % [mag_i, res_i]],
				})

	for it in items:
		var captured: Dictionary = it
		var item_id: String = str(captured["id"])
		var is_gear: bool = bool(captured["gear"])
		var price: int = int(captured["price"])
		var owned: bool = _is_item_owned(item_id, is_gear)
		var afford: bool = _cur_money >= price
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(280, 116 if is_gear else 172)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bg_c: Color = Color(0.07, 0.22, 0.14, 0.72) if owned else (Color(0.085, 0.115, 0.165, 0.62) if afford else Color(0.04, 0.055, 0.082, 0.44))
		var bd_c: Color = UITheme.GREEN if owned else (UITheme.SO2_GLASS_BORDER if afford else Color(1, 1, 1, 0.07))
		var hov_c: Color = bg_c.lightened(0.10)
		UITheme.style_button(btn, bg_c, bd_c, hov_c, 4, 14)

		var scrim: TextureRect = UITheme.make_gradient_scrim(Color(1.0, 1.0, 1.0, 0.045), Color(0.0, 0.0, 0.0, 0.18))
		btn.add_child(scrim)

		var lay := VBoxContainer.new()
		lay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		lay.offset_left = 12.0
		lay.offset_right = -12.0
		lay.offset_top = 10.0
		lay.offset_bottom = -10.0
		lay.add_theme_constant_override("separation", 4)
		lay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(lay)

		var top_row := HBoxContainer.new()
		top_row.add_theme_constant_override("separation", 8)
		top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lay.add_child(top_row)
		var nm: Label = UITheme.make_label(str(captured["name"]), 17 if not is_gear else 15, Color.WHITE if (owned or afford) else UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_row.add_child(nm)

		var badge_txt: String = "SAHİP ✓" if owned else str(captured["badge"])
		var badge_pill := PanelContainer.new()
		badge_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UITheme.apply_lite_glass(
			badge_pill,
			Color(0.07, 0.24, 0.15, 0.80) if owned else Color(0.04, 0.06, 0.09, 0.60),
			Color(UITheme.GREEN, 0.65) if owned else (Color(UITheme.SO2_ACCENT, 0.40) if afford else Color(1, 1, 1, 0.08)),
			2, 1, 4
		)
		var b_lbl: Label = UITheme.make_label(badge_txt, 9, UITheme.GREEN if owned else (UITheme.SO2_ACCENT if afford else UITheme.TEXT_DIM), HORIZONTAL_ALIGNMENT_CENTER)
		b_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge_pill.add_child(b_lbl)
		top_row.add_child(badge_pill)

		var ico := TextureRect.new()
		ico.texture = _load_weapon_card_or_icon(item_id, str(captured["icon"]))
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.custom_minimum_size = Vector2(48, 48) if is_gear else Vector2(200, 84)
		ico.size_flags_vertical = Control.SIZE_EXPAND_FILL
		ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ico.modulate = Color.WHITE if (owned or afford) else Color(0.62, 0.66, 0.74, 0.56)
		lay.add_child(ico)

		var foot := HBoxContainer.new()
		foot.add_theme_constant_override("separation", 5)
		foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lay.add_child(foot)

		var chips: Array = captured["chips"] as Array
		if not chips.is_empty():
			for ch_txt_raw in chips:
				var cp := PanelContainer.new()
				cp.mouse_filter = Control.MOUSE_FILTER_IGNORE
				UITheme.apply_lite_glass(cp, Color(0.036, 0.050, 0.078, 0.62), Color(1, 1, 1, 0.09), 2, 1, 3)
				var cl: Label = UITheme.make_label(str(ch_txt_raw), 9, UITheme.SO2_SILVER if (owned or afford) else UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, false)
				cl.mouse_filter = Control.MOUSE_FILTER_IGNORE
				cp.add_child(cl)
				foot.add_child(cp)
		else:
			var count_txt: String = ""
			if is_gear and item_id in ["he_grenade", "flashbang", "smoke_grenade", "molotov"] and is_instance_valid(player):
				var cur_n: int = int(player.grenades.get(item_id, 0))
				var max_n: int = 2 if item_id == "flashbang" else 1
				count_txt = "%d/%d" % [cur_n, max_n]
			var gear_foot_txt: String = count_txt if not count_txt.is_empty() else ("HAZIR" if owned else "")
			var gl: Label = UITheme.make_label(gear_foot_txt, 10, UITheme.GREEN if (owned and count_txt.is_empty()) else (UITheme.TEXT_MID if (owned or afford) else UITheme.TEXT_DIM), HORIZONTAL_ALIGNMENT_LEFT, false)
			gl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			foot.add_child(gl)

		var f_sp := Control.new()
		f_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		f_sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		foot.add_child(f_sp)

		var price_txt: String = "SAHİP ✓" if owned else ("$%d" % price)
		var price_col: Color = UITheme.GREEN if owned else (UITheme.SO2_GOLD if afford else Color("#d96b63"))
		var pr: Label = UITheme.make_label(price_txt, 16, price_col, HORIZONTAL_ALIGNMENT_RIGHT)
		pr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		foot.add_child(pr)

		btn.pressed.connect(func():
			if not is_instance_valid(mm):
				return
			if is_gear:
				mm.buy_gear(item_id)
			else:
				mm.buy_weapon(item_id)
			_refresh_nade_pill()
			_rebuild_buy_grid()
		)
		_buy_grid.add_child(btn)

func _build_scoreboard() -> void:
	_score_overlay = Control.new()
	_score_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_score_overlay.visible = false
	_score_overlay.z_index = 45
	add_child(_score_overlay)

	var blur_bg: ColorRect = UITheme.make_fullscreen_blur(Color(0.025, 0.038, 0.066, 0.54), 2.2)
	_score_overlay.add_child(blur_bg)

	_score_panel = PanelContainer.new()
	_score_panel.set_anchors_preset(Control.PRESET_CENTER)
	_score_panel.offset_left = -455.0
	_score_panel.offset_right = 455.0
	_score_panel.offset_top = -274.0
	_score_panel.offset_bottom = 274.0
	UITheme.apply_frosted_card(_score_panel, Color(0.048, 0.064, 0.095, 0.62), UITheme.SO2_GLASS_BORDER, 6, 16, UITheme.SO2_ACCENT)
	UITheme.add_panel_grain(_score_panel, 0.04)
	_score_overlay.add_child(_score_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_score_panel.add_child(v)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	v.add_child(hdr)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 1)
	_score_hdr_lbl = UITheme.make_label("SKOR TABLOSU", 21, Color.WHITE)
	_score_sub_lbl = UITheme.make_label("CT • SAS  0  :  0  T • PHOENIX", 12, UITheme.SO2_ACCENT)
	title_box.add_child(_score_hdr_lbl)
	title_box.add_child(_score_sub_lbl)
	hdr.add_child(title_box)

	var close := Button.new()
	close.text = "✕"
	close.custom_minimum_size = Vector2(40, 36)
	UITheme.style_button(close, Color(0.06, 0.08, 0.12, 0.72), UITheme.SO2_GLASS_BORDER, Color(0.28, 0.12, 0.15, 0.88), 3, 15, Color("#e8f0fa"))
	close.pressed.connect(_toggle_scoreboard)
	hdr.add_child(close)

	var div := ColorRect.new()
	div.custom_minimum_size = Vector2(0, 1)
	div.color = UITheme.SO2_LINE
	v.add_child(div)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(scroll)

	_score_rows_box = VBoxContainer.new()
	_score_rows_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_score_rows_box.add_theme_constant_override("separation", 4)
	scroll.add_child(_score_rows_box)

func _is_actor_alive_by_name(actor_name: String) -> bool:
	if actor_name == "SEN":
		return is_instance_valid(player) and player.is_alive()
	if is_instance_valid(mm):
		for b in mm.bots:
			if is_instance_valid(b) and b.bot_name == actor_name:
				return b.is_alive()
	return false

func _refresh_scoreboard(st: Dictionary) -> void:
	if not is_instance_valid(_score_rows_box) or st.is_empty():
		return
	for c in _score_rows_box.get_children():
		c.queue_free()
	var map_name: String = (mm.map_id.to_upper() if is_instance_valid(mm) else "")
	var sa: int = int(st.get("score_a", 0))
	var sb: int = int(st.get("score_b", 0))
	_score_hdr_lbl.text = "SKOR TABLOSU  •  %s" % map_name if not map_name.is_empty() else "SKOR TABLOSU"
	_score_sub_lbl.text = "CT • SAS  %d  :  %d  T • PHOENIX   •   %s" % [sa, sb, str(st.get("mode", "5v5")).to_upper()]

	var stats_dict: Dictionary = st.get("stats", {}) as Dictionary
	var team_a: Array = []
	var team_b: Array = []
	for nm_raw in stats_dict:
		var nm: String = str(nm_raw)
		var r: Dictionary = stats_dict[nm_raw] as Dictionary
		var kills: int = int(r.get("kills", 0))
		var assists: int = int(r.get("assists", 0))
		var deaths: int = int(r.get("deaths", 0))
		var hs: int = int(r.get("hs", 0))
		var mvp: int = int(r.get("mvp", 0))
		var entry := {
			"name": nm,
			"kills": kills,
			"assists": assists,
			"deaths": deaths,
			"hs": hs,
			"mvp": mvp,
			"pts": kills * 100 + assists * 40 + hs * 25 + mvp * 100,
			"alive": _is_actor_alive_by_name(nm),
		}
		if int(r.get("team", 0)) == 0:
			team_a.append(entry)
		else:
			team_b.append(entry)

	var sort_fn := func(a: Dictionary, b: Dictionary) -> bool:
		var ka: int = int(a["kills"])
		var kb: int = int(b["kills"])
		if ka != kb:
			return ka > kb
		return int(a["pts"]) > int(b["pts"])
	team_a.sort_custom(sort_fn)
	team_b.sort_custom(sort_fn)

	_append_score_team("CT • SAS EKİBİ  (%d)" % sa, ALPHA_COL, team_a)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 6)
	_score_rows_box.add_child(gap)
	_append_score_team("T • PHOENIX EKİBİ  (%d)" % sb, UITheme.SO2_GOLD, team_b)

func _append_score_team(header_text: String, col: Color, rows: Array) -> void:
	var hdr_p := PanelContainer.new()
	UITheme.apply_frosted_card(hdr_p, Color(col.r * 0.18, col.g * 0.19, col.b * 0.22, 0.62), Color(col, 0.48), 3, 5, col)
	var hh := HBoxContainer.new()
	hh.add_theme_constant_override("separation", 6)
	hdr_p.add_child(hh)
	var t_lbl: Label = UITheme.make_label(header_text, 13, col)
	t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hh.add_child(t_lbl)
	for ch_spec in [["DURUM", 68.0], ["K", 40.0], ["A", 40.0], ["D", 40.0], ["HS", 40.0], ["MVP", 44.0], ["PUAN", 64.0]]:
		var cl: Label = UITheme.make_label(str(ch_spec[0]), 11, UITheme.SO2_SILVER, HORIZONTAL_ALIGNMENT_CENTER)
		cl.custom_minimum_size = Vector2(float(ch_spec[1]), 0)
		hh.add_child(cl)
	_score_rows_box.add_child(hdr_p)

	for i in range(rows.size()):
		var r: Dictionary = rows[i] as Dictionary
		var nm: String = str(r["name"])
		var is_me: bool = (nm == "SEN")
		var alive: bool = bool(r["alive"])
		var bg: Color = Color(0.085, 0.115, 0.165, 0.56) if (i % 2 == 0) else Color(0.035, 0.048, 0.072, 0.52)
		if is_me:
			bg = Color(0.07, 0.20, 0.14, 0.68)
		var border: Color = UITheme.GREEN if is_me else UITheme.SO2_LINE
		var row_p := PanelContainer.new()
		UITheme.apply_lite_glass(row_p, bg, border, 2, 1, 5)
		var rh := HBoxContainer.new()
		rh.add_theme_constant_override("separation", 6)
		row_p.add_child(rh)

		var name_col: Color = UITheme.GREEN if is_me else (Color.WHITE if alive else UITheme.TEXT_DIM)
		var nl: Label = UITheme.make_label(nm, 13, name_col)
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rh.add_child(nl)

		var st_lbl: Label = UITheme.make_label("CANLI" if alive else "ELENDİ", 11, UITheme.GREEN if alive else UITheme.RED, HORIZONTAL_ALIGNMENT_CENTER)
		st_lbl.custom_minimum_size = Vector2(68.0, 0)
		rh.add_child(st_lbl)

		var mvp_i: int = int(r["mvp"])
		var mvp_txt: String = ("★%d" % mvp_i) if mvp_i > 0 else "0"
		for val_spec in [[str(r["kills"]), 40.0, Color.WHITE], [str(r["assists"]), 40.0, UITheme.SO2_SILVER], [str(r["deaths"]), 40.0, UITheme.TEXT_MID], [str(r["hs"]), 40.0, UITheme.SO2_GOLD], [mvp_txt, 44.0, UITheme.SO2_GOLD if mvp_i > 0 else UITheme.TEXT_DIM], [str(r["pts"]), 64.0, UITheme.SO2_ACCENT]]:
			var vl: Label = UITheme.make_label(str(val_spec[0]), 13, val_spec[2], HORIZONTAL_ALIGNMENT_CENTER)
			vl.custom_minimum_size = Vector2(float(val_spec[1]), 0)
			rh.add_child(vl)
		_score_rows_box.add_child(row_p)

func _build_end_panel() -> void:
	_end_overlay = Control.new()
	_end_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_end_overlay.visible = false
	_end_overlay.z_index = 60
	add_child(_end_overlay)

	var blur_bg: ColorRect = UITheme.make_fullscreen_blur(Color(0.025, 0.038, 0.066, 0.56), 2.2)
	_end_overlay.add_child(blur_bg)

	_end_panel = PanelContainer.new()
	_end_panel.set_anchors_preset(Control.PRESET_CENTER)
	_end_panel.offset_left = -300.0
	_end_panel.offset_right = 300.0
	_end_panel.offset_top = -185.0
	_end_panel.offset_bottom = 185.0
	UITheme.apply_frosted_card(_end_panel, Color(0.048, 0.064, 0.095, 0.64), UITheme.SO2_GLASS_BORDER, 6, 24, UITheme.SO2_GOLD)
	UITheme.add_panel_grain(_end_panel, 0.04)
	_end_overlay.add_child(_end_panel)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 14)
	_end_panel.add_child(v)

	_end_title = UITheme.make_label("ZAFER!", 42, ALPHA_COL, HORIZONTAL_ALIGNMENT_CENTER)
	_end_score = UITheme.make_label("7 : 3", 32, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(_end_title)
	v.add_child(_end_score)

	var stat_card := PanelContainer.new()
	UITheme.apply_lite_glass(stat_card, UITheme.SO2_DARK_OPT, UITheme.SO2_LINE, 3, 1, 10)
	_end_summary_lbl = UITheme.make_label("", 14, UITheme.SO2_SILVER, HORIZONTAL_ALIGNMENT_CENTER)
	stat_card.add_child(_end_summary_lbl)
	v.add_child(stat_card)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 12)
	v.add_child(btn_row)

	var again := Button.new()
	again.text = "TEKRAR OYNA"
	again.custom_minimum_size = Vector2(194, 50)
	UITheme.style_tactical_cta(again, UITheme.SO2_GREEN_CTA, Color("#6ef094"), 16, Color.WHITE)
	again.pressed.connect(func():
		AudioManager.stop_all_3d()
		AudioManager.play_ui("ui_confirm")
		get_tree().reload_current_scene()
	)
	btn_row.add_child(again)

	var menu := Button.new()
	menu.text = "ANA MENÜ"
	menu.custom_minimum_size = Vector2(174, 50)
	UITheme.style_button(menu, UITheme.SO2_DARK_OPT, UITheme.SO2_GLASS_BORDER, UITheme.SO2_CARD, 3, 16)
	menu.pressed.connect(func():
		AudioManager.stop_all_3d()
		AudioManager.play_ui("ui_back")
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	btn_row.add_child(menu)

func _build_team_select_overlay() -> void:
	_team_overlay = Control.new()
	_team_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_team_overlay.visible = false
	_team_overlay.z_index = 86
	add_child(_team_overlay)
	_team_overlay.add_child(UITheme.make_fullscreen_blur(Color(0.024, 0.036, 0.062, 0.54), 2.2))

	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -410.0
	card.offset_right = 410.0
	card.offset_top = -235.0
	card.offset_bottom = 235.0
	UITheme.apply_frosted_card(card, Color(0.048, 0.064, 0.095, 0.60), UITheme.SO2_GLASS_BORDER, 6, 22, UITheme.SO2_ACCENT)
	UITheme.add_panel_grain(card, 0.04)
	_team_overlay.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	card.add_child(v)

	v.add_child(UITheme.make_label("TAKIM SEÇİMİ", 24, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
	_team_rule_lbl = UITheme.make_label("Takımlar eşit dağıtılır (5v5) • Maks. fark: 1", 12, UITheme.SO2_SILVER, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(_team_rule_lbl)

	var sides := HBoxContainer.new()
	sides.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sides.add_theme_constant_override("separation", 16)
	v.add_child(sides)

	sides.add_child(_make_team_card(
		"CT • SAS", "COUNTER-TERRORIST", "SAVUNMA • BOMBA İMHA",
		"CT • SAS SEÇ", ALPHA_COL, 0
	))
	sides.add_child(_make_team_card(
		"T • PHOENIX", "TERRORIST", "SALDIRI • C4 KURULUM",
		"T • PHOENIX SEÇ", UITheme.SO2_GOLD, 1
	))

	var auto_btn := Button.new()
	auto_btn.text = "OTOMATİK SEÇ (EŞİT DAĞIT)"
	auto_btn.custom_minimum_size = Vector2(0, 48)
	UITheme.style_tactical_cta(auto_btn, UITheme.SO2_GREEN_CTA, Color("#6ef094"), 16, Color.WHITE)
	auto_btn.pressed.connect(func(): _pick_team(-1))
	v.add_child(auto_btn)

func _make_team_card(title: String, subtitle: String, role_txt: String, btn_txt: String, accent: Color, team_id: int) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UITheme.apply_frosted_card(pc, Color(accent.r * 0.14, accent.g * 0.16, accent.b * 0.22, 0.58), Color(accent, 0.45), 4, 18, accent)

	var cv := VBoxContainer.new()
	cv.alignment = BoxContainer.ALIGNMENT_CENTER
	cv.add_theme_constant_override("separation", 10)
	pc.add_child(cv)

	cv.add_child(UITheme.make_label(title, 26, accent, HORIZONTAL_ALIGNMENT_CENTER))
	cv.add_child(UITheme.make_label(subtitle, 12, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
	var badge := PanelContainer.new()
	UITheme.apply_lite_glass(badge, Color(0.04, 0.06, 0.10, 0.62), Color(accent, 0.45), 3, 1, 8)
	badge.add_child(UITheme.make_label(role_txt, 12, UITheme.SO2_SILVER, HORIZONTAL_ALIGNMENT_CENTER))
	cv.add_child(badge)

	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 12)
	cv.add_child(sp)

	var b := Button.new()
	b.text = btn_txt
	b.custom_minimum_size = Vector2(0, 44)
	UITheme.style_tactical_cta(b, Color(accent.r * 0.24, accent.g * 0.24, accent.b * 0.28, 0.88), accent, 14, Color.WHITE)
	b.pressed.connect(func(): _pick_team(team_id))
	cv.add_child(b)
	return pc

func _pick_team(t: int) -> void:
	AudioManager.play_ui("ui_confirm")
	_show_team_select(false)
	if is_instance_valid(mm):
		mm.select_player_team(t)
		_rebuild_buy_grid()

func _show_team_select(show: bool) -> void:
	if not is_instance_valid(_team_overlay):
		return
	_team_overlay.visible = show
	if show:
		_buy_overlay.visible = false
		if is_instance_valid(_radio_panel):
			_radio_panel.visible = false
		if is_instance_valid(_team_rule_lbl) and is_instance_valid(mm):
			_team_rule_lbl.text = "Takımlar eşit dağıtılır (%dv%d) • Maks. fark: 1" % [mm.per_team_size, mm.per_team_size]
		if not OS.has_feature("mobile"):
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		var any_modal: bool = _buy_overlay.visible or _score_overlay.visible or _end_overlay.visible or (is_instance_valid(_pause_menu) and _pause_menu.visible)
		if not any_modal and not OS.has_feature("mobile"):
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_sync_modal_block()

func _build_flash() -> void:
	_smoke_rect = ColorRect.new()
	_smoke_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_smoke_rect.color = Color(0.56, 0.61, 0.66, 0.0)
	_smoke_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_smoke_rect.z_index = 88
	add_child(_smoke_rect)

	_flash_rect = ColorRect.new()
	_flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash_rect.color = Color(1, 1, 1, 0)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_rect.z_index = 90
	add_child(_flash_rect)

static func compute_smoke_immersion(cam_pos: Vector3, smoke_bases: Array, smoke_radii: Array, smoke_opacities: Array) -> float:
	var best: float = 0.0
	var count: int = mini(smoke_bases.size(), mini(smoke_radii.size(), smoke_opacities.size()))
	for i in range(count):
		var op: float = clampf(float(smoke_opacities[i]), 0.0, 1.0)
		if op <= 0.02:
			continue
		var base: Vector3 = smoke_bases[i] as Vector3
		var r: float = maxf(float(smoke_radii[i]), 0.5)
		var dy: float = cam_pos.y - base.y
		if dy < -0.6 or dy > 4.5:
			continue
		var v_factor: float = 1.0 if dy <= 3.2 else clampf((4.5 - dy) / 1.3, 0.0, 1.0)
		var hd: float = Vector2(cam_pos.x - base.x, cam_pos.z - base.z).length()
		var h_factor: float = clampf((r + 0.45 - hd) / maxf(r * 0.32 + 0.45, 0.1), 0.0, 1.0)
		best = maxf(best, h_factor * v_factor * op * 0.96)
	return best

func _close_buy() -> void:
	if is_instance_valid(_buy_overlay):
		_buy_overlay.visible = false
	_sync_modal_block()
	if not OS.has_feature("mobile"):
		var any_modal: bool = _score_overlay.visible or _end_overlay.visible or (is_instance_valid(_team_overlay) and _team_overlay.visible) or (is_instance_valid(_pause_menu) and _pause_menu.visible) or (is_instance_valid(_hud_editor) and _hud_editor.visible)
		if not any_modal:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _toggle_buy() -> void:
	if is_instance_valid(_buy_overlay) and _buy_overlay.visible:
		_close_buy()
		AudioManager.play_ui("ui_click")
		return
	if not is_instance_valid(mm) or not mm.can_buy_now():
		return
	_buy_overlay.visible = true
	_sync_modal_block()
	AudioManager.play_ui("ui_click")
	if not OS.has_feature("mobile"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh_buy_tabs()
	_rebuild_buy_grid()

func _toggle_scoreboard() -> void:
	_score_overlay.visible = not _score_overlay.visible
	if _score_overlay.visible:
		_refresh_scoreboard(_last_hud_state)
	_sync_modal_block()
	AudioManager.play_ui("ui_click")

func _toggle_pause() -> void:
	if is_instance_valid(_pause_menu):
		var show_p: bool = not _pause_menu.visible
		_pause_menu.visible = show_p
		get_tree().paused = show_p
		_sync_modal_block()
		if not OS.has_feature("mobile"):
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if show_p else Input.MOUSE_MODE_CAPTURED

func _on_hud_updated(st: Dictionary) -> void:
	_last_hud_state = st
	_score_a_lbl.text = str(st["score_a"])
	_score_b_lbl.text = str(st["score_b"])
	_bomb_planted = bool(st["bomb_planted"])
	var md: String = str(st.get("mode", "5v5"))
	var state_str: String = str(st["state"])
	if is_instance_valid(_team_overlay):
		var want_team: bool = (state_str == "TEAM_SELECT")
		if _team_overlay.visible != want_team:
			_show_team_select(want_team)
	var drill_active: bool = bool(st.get("training_drill_active", false))
	if md == "training":
		if drill_active:
			var dt: int = int(ceil(maxf(float(st.get("training_drill_timer", 0.0)), 0.0)))
			_timer_lbl.text = "%d:%02d" % [dt / 60, dt % 60]
			_timer_lbl.add_theme_color_override("font_color", UITheme.RED if dt <= 5 else UITheme.SO2_GOLD)
		else:
			_timer_lbl.text = "∞"
			_timer_lbl.add_theme_color_override("font_color", Color.WHITE)
	else:
		var t: int = int(ceil(maxf(float(st["timer"]), 0.0)))
		_timer_lbl.text = "%d:%02d" % [t / 60, t % 60]
		_timer_lbl.add_theme_color_override("font_color", UITheme.RED if _bomb_planted else (UITheme.SO2_GOLD if state_str == "BUY" else Color.WHITE))
	if is_instance_valid(_round_lbl):
		var ot_lv: int = int(st.get("overtime_level", 0))
		var p_site: String = str(st.get("planted_site", ""))
		if md == "training":
			_round_lbl.text = "POLİGON"
			_round_lbl.add_theme_color_override("font_color", UITheme.SO2_ACCENT)
		elif md == "tdm":
			_round_lbl.text = "TDM"
			_round_lbl.add_theme_color_override("font_color", UITheme.SO2_ACCENT)
		elif md == "arms_race":
			var ar_lvl: int = int(st.get("arms_race_lvl", 0))
			var ar_max: int = int(st.get("arms_race_max", 13))
			var ar_sub: int = int(st.get("arms_race_sub", 0))
			var ar_need: int = int(st.get("arms_race_need", 2))
			_round_lbl.text = "SVY %d/%d • %d/%d" % [mini(ar_lvl + 1, ar_max), ar_max, ar_sub, ar_need]
			_round_lbl.add_theme_color_override("font_color", UITheme.RED if ar_lvl >= ar_max - 1 else UITheme.SO2_GOLD)
		elif state_str == "TEAM_SELECT":
			_round_lbl.text = "TAKIM SEÇ"
			_round_lbl.add_theme_color_override("font_color", UITheme.SO2_ACCENT)
		elif _bomb_planted:
			_round_lbl.text = ("C4 • %s BÖLGESİ" % p_site) if not p_site.is_empty() else "C4 KURULU"
			_round_lbl.add_theme_color_override("font_color", UITheme.RED)
		elif ot_lv > 0:
			_round_lbl.text = "UZATMA %d • R%d" % [ot_lv, int(st.get("round", 1))]
			_round_lbl.add_theme_color_override("font_color", UITheme.SO2_GOLD)
		else:
			_round_lbl.text = "RAUND %d" % int(st.get("round", 1))
			_round_lbl.add_theme_color_override("font_color", UITheme.SO2_ACCENT)
	if is_instance_valid(_train_bar):
		var show_tr: bool = (md == "training" and not _end_overlay.visible)
		_train_bar.visible = show_tr
		if is_instance_valid(_banner_panel):
			_banner_panel.offset_top = 116.0 if show_tr else 74.0
			_banner_panel.offset_bottom = 188.0 if show_tr else 148.0
		if show_tr:
			var cur_d: String = str(st.get("training_drill", "free"))
			for dk in _train_btns:
				var db: Button = _train_btns[dk] as Button
				var act: bool = (str(dk) == cur_d)
				UITheme.style_button(db, Color(0.11, 0.24, 0.34, 0.94) if act else UITheme.SO2_DARK_OPT, UITheme.SO2_ACCENT if act else UITheme.SO2_LINE, UITheme.SO2_CARD, 2, 10, Color.WHITE if act else UITheme.TEXT_MID)
			if is_instance_valid(_train_move_btn):
				var mov: bool = bool(st.get("training_moving", true))
				_train_move_btn.text = "HAREKETLİ" if mov else "SABİT"
				UITheme.style_button(_train_move_btn, Color(0.10, 0.24, 0.19, 0.92) if mov else UITheme.SO2_DARK_OPT, Color("#3de89a") if mov else UITheme.SO2_LINE, UITheme.SO2_CARD, 2, 10, Color("#d8ffec") if mov else UITheme.TEXT_MID)
			if is_instance_valid(_train_stat_lbl):
				var tk: int = int(st.get("training_drill_kills", 0))
				var ths: int = int(st.get("training_drill_hs", 0))
				var hpct: int = int(round(float(ths) * 100.0 / maxf(float(tk), 1.0))) if tk > 0 else 0
				var best_v: int = ProfileData.get_training_best(cur_d) if is_instance_valid(ProfileData) else 0
				_train_stat_lbl.text = "SKOR: %d • HS: %%%d • REKOR: %d" % [tk, hpct, best_v]
	if is_instance_valid(_money_panel):
		_money_panel.visible = (md != "arms_race")
	_cur_money = int(st["money"])
	_money_lbl.text = "$%d" % _cur_money
	if is_instance_valid(_buy_money_lbl):
		_buy_money_lbl.text = "$%d" % _cur_money
	if is_instance_valid(_buy_timer_lbl):
		if md == "training":
			_buy_timer_lbl.text = "∞"
			_buy_timer_lbl.add_theme_color_override("font_color", UITheme.SO2_ACCENT)
		else:
			var bt: int = int(ceil(maxf(float(st["timer"]), 0.0)))
			_buy_timer_lbl.text = "%d:%02d" % [bt / 60, bt % 60]
			_buy_timer_lbl.add_theme_color_override("font_color", UITheme.RED if bt <= 5 else UITheme.SO2_GOLD)
	var can_buy_now_flag: bool = bool(st["can_buy"])
	var is_spec_now: bool = is_instance_valid(player) and player._spectating
	if is_instance_valid(_buy_btn):
		_buy_btn.text = "SATIN AL  •  $%d" % _cur_money
		_buy_btn.visible = can_buy_now_flag
	if is_instance_valid(_quick_buy_btn):
		_quick_buy_btn.visible = can_buy_now_flag and (md != "training")
	if is_instance_valid(_buy_prompt_bar):
		_buy_prompt_bar.visible = can_buy_now_flag and not is_spec_now
	if not can_buy_now_flag and is_instance_valid(_buy_overlay) and _buy_overlay.visible:
		_close_buy()
	elif is_instance_valid(_buy_overlay) and _buy_overlay.visible:
		_refresh_buy_loadout_sidebar()
	_alive_a = st["a_alive"]
	_alive_b = st["b_alive"]
	var planting_now: bool = bool(st.get("planting", false))
	var defusing: bool = bool(st["defusing"])
	_defuse_panel.visible = planting_now or defusing
	if planting_now:
		_defuse_lbl.text = "BOMBA KURULUYOR..."
		_defuse_lbl.add_theme_color_override("font_color", UITheme.SO2_GOLD)
		_defuse_bar.value = float(st.get("plant_progress", 0.0))
		var sb_p: StyleBoxFlat = _defuse_bar.get_theme_stylebox("fill") as StyleBoxFlat
		if sb_p != null:
			sb_p.bg_color = UITheme.SO2_GOLD
	elif defusing:
		_defuse_lbl.text = "BOMBA İMHA EDİLİYOR..."
		_defuse_lbl.add_theme_color_override("font_color", ALPHA_COL)
		_defuse_bar.value = float(st["defuse_progress"])
		var sb_d: StyleBoxFlat = _defuse_bar.get_theme_stylebox("fill") as StyleBoxFlat
		if sb_d != null:
			sb_d.bg_color = ALPHA_COL

	_refresh_slot_strip()
	if _score_overlay.visible:
		_refresh_scoreboard(st)

func _refresh_slot_strip() -> void:
	if not is_instance_valid(player):
		return
	var p_id: String = str(player.owned_slots.get("primary", ""))
	var s_id: String = str(player.owned_slots.get("secondary", ""))
	var k_id: String = str(player.owned_slots.get("knife", ""))
	var mode_id: String = mm.mode if is_instance_valid(mm) else "5v5"
	if is_instance_valid(_drop_btn):
		_drop_btn.visible = (not p_id.is_empty()) and (mode_id == "5v5" or mode_id == "2v2")
	var holding_nade: bool = player.is_holding_grenade()
	var sig: String = "%s|%s|%s|%s|%s|%s" % [p_id, s_id, k_id, player.active_slot, mode_id, holding_nade]
	if sig != _last_slot_sig:
		_last_slot_sig = sig
		for slot in ["primary", "secondary", "knife"]:
			var s_key: String = str(slot)
			var b: Button = _slot_btns[s_key]
			var tr: TextureRect = _slot_texs[s_key]
			var wid: String = str(player.owned_slots.get(s_key, ""))
			b.visible = not wid.is_empty()
			if not wid.is_empty():
				var w: Dictionary = WeaponDB.get_weapon(wid)
				var ico_path: String = str(w.get("icon", ""))
				tr.texture = _load_weapon_card_or_icon(wid, ico_path)
				var active: bool = (player.active_slot == s_key) and not holding_nade
				tr.modulate = Color.WHITE if active else Color(0.76, 0.80, 0.88, 0.72)
				UITheme.style_button(
					b,
					UITheme.SO2_CARD if active else UITheme.SO2_DARK_OPT,
					ALPHA_COL if active else UITheme.SO2_LINE,
					UITheme.SO2_CARD.lightened(0.10),
					3, 11
				)
	_refresh_nade_pill()

func _refresh_armor_label() -> void:
	if not is_instance_valid(_armor_lbl):
		return
	var kit: bool = is_instance_valid(player) and player.has_defuse_kit
	var has_c4: bool = is_instance_valid(mm) and is_instance_valid(player) and mm.bomb_carrier == player and not mm.bomb_planted
	var extra: String = ""
	if _last_helm_val and _last_armor_val > 0:
		extra += " KASK"
	if kit:
		extra += " KİT"
	if has_c4:
		extra += " [C4]"
	_armor_lbl.text = "%d%s" % [_last_armor_val, extra]

func _on_health(hp: int, arm: int, helm: bool) -> void:
	_hp_lbl.text = str(hp)
	_hp_bar.value = hp
	var hc: Color = UITheme.GREEN if hp > 55 else (UITheme.SO2_GOLD if hp > 28 else UITheme.RED)
	_hp_lbl.add_theme_color_override("font_color", hc)
	_last_armor_val = arm
	_last_helm_val = helm
	_refresh_armor_label()
	_armor_bar.value = arm

func _on_weapon_state(w_id: String, mag: int, res: int, scope_lv: int, reloading: bool) -> void:
	_cur_weapon_id = w_id
	_scope_level = scope_lv
	if is_instance_valid(player) and player.is_holding_grenade():
		_wpn_name_lbl.text = player.get_held_grenade_name() + " • AT / KISA"
		_wpn_name_lbl.add_theme_color_override("font_color", UITheme.GREEN)
		_ammo_mag_lbl.text = str(int(player.grenades.get(player.selected_grenade, 0)))
		_ammo_mag_lbl.add_theme_color_override("font_color", UITheme.GREEN)
		_ammo_res_lbl.text = "BOMBA"
		_refresh_slot_strip()
		if is_instance_valid(touch_controls):
			touch_controls.visible = true
			touch_controls.queue_redraw()
		return
	var w: Dictionary = WeaponDB.get_weapon(w_id)
	var max_mag: int = maxi(int(w.get("mag", 1)), 1)
	var fm_lbl: String = player.get_fire_mode_label(w_id) if is_instance_valid(player) else ""
	_wpn_name_lbl.text = str(w.get("name", w_id.to_upper())) + ((" • " + fm_lbl) if not fm_lbl.is_empty() else "") + ("  [DOLDUR]" if reloading else "")
	var gold_hl: bool = is_instance_valid(player) and (player.is_burst_enabled(w_id) or (WeaponDB.has_detachable_suppressor(w_id) and not player.is_weapon_suppressed(w_id)))
	_wpn_name_lbl.add_theme_color_override("font_color", UITheme.SO2_GOLD if gold_hl else UITheme.SO2_ACCENT)
	_ammo_mag_lbl.text = "∞" if w_id == "knife" else str(mag)
	var low_ammo: bool = (w_id != "knife" and float(mag) <= float(max_mag) * 0.25)
	_ammo_mag_lbl.add_theme_color_override("font_color", UITheme.RED if low_ammo else Color.WHITE)
	_ammo_res_lbl.text = "" if w_id == "knife" else "/ %d" % res
	_refresh_slot_strip()
	if is_instance_valid(touch_controls):
		touch_controls.visible = true

func _on_hit(is_hs: bool, is_kill: bool, dmg: int, hit_pos: Vector3) -> void:
	_hit_timer = 0.24 if is_kill else 0.16
	_hit_is_hs = is_hs
	_hit_is_kill = is_kill
	if is_kill:
		_kill_icon_timer = 0.72
		_kill_icon_hs = is_hs
	if dmg > 0 and (not is_instance_valid(GameSettings) or GameSettings.show_damage_numbers):
		var p_txt: String = ("-%d HS" % dmg) if is_hs else ("-%d" % dmg)
		var p_col: Color = Color("#ffcf56") if is_hs else (Color("#ff5442") if is_kill else Color.WHITE)
		_dmg_popups.append({"pos": hit_pos + Vector3.UP * 0.22, "text": p_txt, "col": p_col, "life": 0.65})
		if _dmg_popups.size() > 8:
			_dmg_popups.pop_front()

func _on_damaged(attacker_pos: Vector3, amt: int) -> void:
	if not is_instance_valid(player):
		return
	var strength: float = clampf(float(amt) / 45.0, 0.45, 1.0)
	var merged: bool = false
	for ind in _dmg_indicators:
		if (ind["pos"] as Vector3).distance_squared_to(attacker_pos) <= 6.25:
			ind["pos"] = attacker_pos
			ind["timer"] = DMG_INDICATOR_DURATION
			ind["duration"] = DMG_INDICATOR_DURATION
			ind["strength"] = minf(maxf(float(ind["strength"]), strength) + 0.15, 1.0)
			merged = true
			break
	if not merged:
		_dmg_indicators.append({
			"pos": attacker_pos,
			"timer": DMG_INDICATOR_DURATION,
			"duration": DMG_INDICATOR_DURATION,
			"strength": strength,
		})
		while _dmg_indicators.size() > MAX_DMG_INDICATORS:
			_dmg_indicators.pop_front()
	_dmg_vignette_alpha = minf(_dmg_vignette_alpha + clampf(float(amt) / 55.0, 0.22, 0.55), 0.72)

func _on_killfeed(k_name: String, k_team: int, v_name: String, v_team: int, w_id: String, is_hs: bool) -> void:
	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var player_is_killer: bool = (k_name == "SEN" or k_name.begins_with("SEN +"))
	var player_is_victim: bool = (v_name == "SEN")
	var highlight: bool = is_hs or player_is_killer or player_is_victim
	var accent_col: Color = UITheme.GREEN if player_is_killer else (UITheme.RED if player_is_victim else (UITheme.SO2_GOLD if is_hs else Color(0.32, 0.42, 0.54, 0.72)))
	var border: Color = accent_col if highlight else UITheme.SO2_LINE
	UITheme.apply_lite_glass(pill, UITheme.SO2_DARK_OPT, border, 2, 1, 5)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_END
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 6)
	pill.add_child(h)
	var bar := ColorRect.new()
	bar.custom_minimum_size = Vector2(3, 16)
	bar.color = accent_col
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(bar)
	h.add_child(UITheme.make_label(k_name, 12, ALPHA_COL if k_team == 0 else UITheme.SO2_GOLD))
	var w: Dictionary = WeaponDB.get_weapon(w_id)
	var ico_path: String = str(w.get("icon", ""))
	if ico_path.is_empty():
		if w_id == "c4":
			ico_path = "res://assets/icons/w_c4.svg"
		elif w_id == "molotov":
			ico_path = "res://assets/icons/w_molotov.svg"
		else:
			ico_path = "res://assets/icons/w_he.svg"
	if ResourceLoader.exists(ico_path):
		var tr := TextureRect.new()
		tr.texture = ResourceLoader.load(ico_path) as Texture2D
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.custom_minimum_size = Vector2(36, 16)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(tr)
	var k_tags: Array[String] = []
	if is_instance_valid(mm):
		k_tags = mm.last_kill_tags
	for tag_id in k_tags:
		var badge: Dictionary = MatchManager.format_kill_tag_badge(str(tag_id))
		if badge.is_empty():
			continue
		var bcol: Color = badge["col"] as Color
		var tp := PanelContainer.new()
		tp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UITheme.apply_lite_glass(tp, Color(0.06, 0.08, 0.12, 0.92), bcol, 2, 1, 3)
		var tl: Label = UITheme.make_label(str(badge["text"]), 9, bcol, HORIZONTAL_ALIGNMENT_CENTER)
		tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tp.add_child(tl)
		h.add_child(tp)
	if is_hs:
		var hs_tr := TextureRect.new()
		hs_tr.texture = _hs_icon
		hs_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		hs_tr.custom_minimum_size = Vector2(16, 16)
		hs_tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(hs_tr)
	h.add_child(UITheme.make_label(v_name, 12, ALPHA_COL if v_team == 0 else UITheme.SO2_GOLD))
	_killfeed_box.add_child(pill)
	var trim_guard: int = 0
	while _killfeed_box.get_child_count() > 4 and trim_guard < 16:
		trim_guard += 1
		var oldest_pill: Node = _killfeed_box.get_child(0)
		_killfeed_box.remove_child(oldest_pill)
		oldest_pill.queue_free()
	get_tree().create_timer(5.5).timeout.connect(func():
		if is_instance_valid(pill):
			var p_parent: Node = pill.get_parent()
			if is_instance_valid(p_parent):
				p_parent.remove_child(pill)
			pill.queue_free()
	)

func _on_banner(title: String, sub: String, col: Color) -> void:
	_banner_title.text = title
	_banner_title.add_theme_color_override("font_color", col)
	_banner_sub.text = sub
	var sb: StyleBoxFlat = _banner_panel.get_theme_stylebox("panel") as StyleBoxFlat
	if sb != null:
		sb.border_color = col
	_banner_panel.visible = true
	_banner_timer = 2.8
	if is_instance_valid(_banner_tween):
		_banner_tween.kill()
	_banner_panel.modulate.a = 0.0
	_banner_panel.offset_top = 58.0
	_banner_panel.offset_bottom = 132.0
	_banner_tween = create_tween().set_parallel(true).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_banner_tween.tween_property(_banner_panel, "modulate:a", 1.0, 0.24)
	_banner_tween.tween_property(_banner_panel, "offset_top", 74.0, 0.24)
	_banner_tween.tween_property(_banner_panel, "offset_bottom", 148.0, 0.24)

func _on_combat_callout(title: String, sub: String, count: int, col: Color) -> void:
	if not is_instance_valid(_streak_ribbon):
		return
	_streak_title.text = title
	_streak_title.add_theme_color_override("font_color", col)
	_streak_sub.text = sub
	if is_instance_valid(_streak_accent):
		_streak_accent.color = col
	var sb: StyleBoxFlat = _streak_ribbon.get_theme_stylebox("panel") as StyleBoxFlat
	if sb != null:
		sb.border_color = Color(col.r, col.g, col.b, 0.85)
	if is_instance_valid(_streak_pips_box):
		for ch in _streak_pips_box.get_children():
			ch.queue_free()
		var pip_count: int = clampi(count, 1, 5)
		for _i in range(pip_count):
			var pip: Label = UITheme.make_label("◆", 9, col, HORIZONTAL_ALIGNMENT_CENTER, false)
			pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_streak_pips_box.add_child(pip)
	_streak_ribbon.visible = true
	_streak_timer = 2.4
	if is_instance_valid(_streak_tween):
		_streak_tween.kill()
	_streak_ribbon.modulate.a = 0.0
	_streak_ribbon.offset_top = 142.0
	_streak_ribbon.offset_bottom = 190.0
	_streak_tween = create_tween().set_parallel(true).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_streak_tween.tween_property(_streak_ribbon, "modulate:a", 1.0, 0.20)
	_streak_tween.tween_property(_streak_ribbon, "offset_top", 152.0, 0.20)
	_streak_tween.tween_property(_streak_ribbon, "offset_bottom", 200.0, 0.20)

func _on_match_over(won: bool, sa: int, sb: int) -> void:
	_end_title.text = "ZAFER!" if won else "MAĞLUBİYET"
	var p_col: Color = ALPHA_COL if (not is_instance_valid(player) or player.team == 0) else UITheme.SO2_GOLD
	var col: Color = p_col if won else UITheme.RED
	_end_title.add_theme_color_override("font_color", col)
	var style: StyleBoxFlat = _end_panel.get_theme_stylebox("panel") as StyleBoxFlat
	if style != null:
		style.border_color = col
	_end_score.text = "%d  :  %d" % [sa, sb]
	if is_instance_valid(_end_summary_lbl) and is_instance_valid(mm):
		var sum: Dictionary = mm.get_match_summary()
		_end_summary_lbl.text = "MVP: %s   •   Skorun: %d / %d (%d HS)   •   +%d XP" % [
			str(sum.get("mvp_name", "SEN")),
			int(sum.get("kills", 0)),
			int(sum.get("deaths", 0)),
			int(sum.get("hs", 0)),
			int(sum.get("cr_earned", 0))
		]
	_end_overlay.visible = true
	if is_instance_valid(_radio_panel):
		_radio_panel.visible = false
	_sync_modal_block()
	_end_panel.modulate.a = 0.0
	var tw: Tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(_end_panel, "modulate:a", 1.0, 0.28)
	if not OS.has_feature("mobile"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _process(delta: float) -> void:
	_sync_modal_block()
	if is_instance_valid(_perf_lbl):
		_perf_update_timer += delta
		if _perf_update_timer >= 0.5:
			_perf_update_timer = 0.0
			_perf_lbl.visible = is_instance_valid(GameSettings) and GameSettings.show_perf_overlay
			if _perf_lbl.visible:
				var fps: int = Engine.get_frames_per_second()
				var frame_ms: float = 1000.0 / maxf(float(fps), 1.0)
				_perf_lbl.text = "FPS %d • %.1f ms" % [fps, frame_ms]
	if _banner_timer > 0.0:
		_banner_timer -= delta
		if _banner_timer <= 0.0:
			_banner_panel.visible = false
	if _streak_timer > 0.0:
		_streak_timer -= delta
		if _streak_timer <= 0.0 and is_instance_valid(_streak_ribbon):
			_streak_ribbon.visible = false
	_update_player_radar_spotting(delta)
	_hit_timer = maxf(_hit_timer - delta, 0.0)
	_kill_icon_timer = maxf(_kill_icon_timer - delta, 0.0)
	for i in range(_dmg_indicators.size() - 1, -1, -1):
		var ind: Dictionary = _dmg_indicators[i]
		ind["timer"] = float(ind["timer"]) - delta
		if float(ind["timer"]) <= 0.0:
			_dmg_indicators.remove_at(i)
	_dmg_vignette_alpha = maxf(_dmg_vignette_alpha - delta * 1.15, 0.0)
	for i in range(_dmg_popups.size() - 1, -1, -1):
		var pop: Dictionary = _dmg_popups[i]
		pop["life"] = float(pop["life"]) - delta
		pop["pos"] = (pop["pos"] as Vector3) + Vector3.UP * (0.95 * delta)
		if float(pop["life"]) <= 0.0:
			_dmg_popups.remove_at(i)
	if is_instance_valid(player):
		var spectating: bool = player._spectating
		if spectating:
			_dmg_indicators.clear()
		if spectating != _last_spectating_state:
			_last_spectating_state = spectating
			_last_spec_sig = ""
			_sync_modal_block()
		var s_info: Dictionary = player.get_spectator_info() if spectating else {}
		if is_instance_valid(_callout_lbl):
			var s_co: String = str(s_info.get("callout", "")) if spectating else ""
			if not s_co.is_empty():
				_callout_lbl.text = s_co
			elif is_instance_valid(mm) and is_instance_valid(mm.map_node):
				_callout_lbl.text = mm.map_node.get_callout_name(player.global_position)
		if is_instance_valid(_spec_bar):
			var show_spec: bool = spectating and not _end_overlay.visible
			_spec_bar.visible = show_spec
			if show_spec:
				var s_name: String = str(s_info.get("name", player.get_spectator_name()))
				var s_team: int = int(s_info.get("team", player.team))
				var s_hp: int = clampi(int(s_info.get("health", 0)), 0, 100)
				var s_arm: int = clampi(int(s_info.get("armor", 0)), 0, 100)
				var s_helm: bool = bool(s_info.get("has_helmet", false))
				var s_kit: bool = bool(s_info.get("has_defuse_kit", false))
				var s_c4: bool = bool(s_info.get("has_c4", false))
				var s_wid: String = str(s_info.get("weapon_id", ""))
				var s_cash: int = int(s_info.get("money", 0))
				var s_k: int = int(s_info.get("kills", 0))
				var s_a: int = int(s_info.get("assists", 0))
				var s_d: int = int(s_info.get("deaths", 0))
				var s_co2: String = str(s_info.get("callout", ""))
				var s_fp: bool = bool(s_info.get("first_person", false))
				var s_sig: String = "%s|%d|%d|%d|%s|%s|%s|%s|%d|%d|%d|%d|%s|%s" % [s_name, s_team, s_hp, s_arm, s_helm, s_kit, s_c4, s_wid, s_cash, s_k, s_a, s_d, s_co2, s_fp]
				if s_sig != _last_spec_sig:
					_last_spec_sig = s_sig
					var t_col: Color = ALPHA_COL if s_team == 0 else UITheme.SO2_GOLD
					var t_txt: String = "CT • SAS" if s_team == 0 else "T • PHOENIX"
					if is_instance_valid(_spec_team_lbl):
						_spec_team_lbl.text = t_txt
						_spec_team_lbl.add_theme_color_override("font_color", t_col)
					var sb_card: StyleBoxFlat = _spec_bar.get_theme_stylebox("panel") as StyleBoxFlat
					if sb_card != null:
						sb_card.border_color = t_col
					if is_instance_valid(_spec_name_lbl):
						_spec_name_lbl.text = s_name if not s_name.is_empty() else "İZLENİYOR"
					if is_instance_valid(_spec_callout_lbl):
						_spec_callout_lbl.text = ("• " + s_co2) if not s_co2.is_empty() else ""
					if is_instance_valid(_spec_stats_lbl):
						_spec_stats_lbl.text = "%d/%d/%d  •  $%d" % [s_k, s_a, s_d, s_cash]
					if is_instance_valid(_spec_pov_btn):
						_spec_pov_btn.text = "1. ŞAHIS" if s_fp else "3. ŞAHIS"
					var hp_col: Color = UITheme.GREEN if s_hp > 50 else (UITheme.SO2_GOLD if s_hp > 25 else UITheme.RED)
					if is_instance_valid(_spec_hp_lbl):
						_spec_hp_lbl.text = "%d HP" % s_hp
						_spec_hp_lbl.add_theme_color_override("font_color", hp_col)
					if is_instance_valid(_spec_hp_bar):
						_spec_hp_bar.value = float(s_hp)
						var sb_hp: StyleBoxFlat = _spec_hp_bar.get_theme_stylebox("fill") as StyleBoxFlat
						if sb_hp != null:
							sb_hp.bg_color = hp_col
					if is_instance_valid(_spec_gear_lbl):
						var g_txt: String = ("ZIRH+KASK %d" % s_arm) if (s_arm > 0 and s_helm) else (("ZIRH %d" % s_arm) if s_arm > 0 else "ZIRH YOK")
						if s_kit:
							g_txt += " • İMHA KİTİ"
						elif s_c4:
							g_txt += " • C4"
						_spec_gear_lbl.text = g_txt
						_spec_gear_lbl.add_theme_color_override("font_color", UITheme.SO2_GOLD if s_c4 else ALPHA_COL)
					var sw_data: Dictionary = WeaponDB.get_weapon(s_wid)
					if is_instance_valid(_spec_wpn_lbl):
						_spec_wpn_lbl.text = str(sw_data.get("name", s_wid.to_upper()))
					if is_instance_valid(_spec_wpn_tex) and s_wid != _last_spec_wpn:
						_last_spec_wpn = s_wid
						_spec_wpn_tex.texture = _load_weapon_card_or_icon(s_wid, str(sw_data.get("icon", ""))) if not s_wid.is_empty() else null
		if is_instance_valid(_killer_card) and is_instance_valid(mm):
			var ki: Dictionary = mm.last_killer_info
			var show_k: bool = spectating and not _end_overlay.visible and not ki.is_empty()
			_killer_card.visible = show_k
			if show_k and is_instance_valid(_killer_lbl):
				var kw_id: String = str(ki.get("weapon", ""))
				var kw_data: Dictionary = WeaponDB.get_weapon(kw_id)
				var kw_name: String = str(kw_data.get("name", ""))
				if kw_name.is_empty():
					kw_name = "C4 PATLAMASI" if kw_id == "c4" else ("Molotov" if kw_id == "molotov" else ("El Bombası" if kw_id == "he_grenade" else kw_id.to_upper()))
				var hs_tag: String = " [HS]" if bool(ki.get("is_hs", false)) else ""
				_killer_lbl.text = "SENİ VURAN: %s  •  %s%s\nKalan Can: %d HP" % [str(ki.get("name", "RAKİP")), kw_name, hs_tag, int(ki.get("hp_left", 0))]
				if is_instance_valid(_killer_wpn_tex) and kw_id != _last_killer_wpn:
					_last_killer_wpn = kw_id
					var fb_ico: String = str(kw_data.get("icon", ""))
					if fb_ico.is_empty():
						fb_ico = "res://assets/icons/w_c4.svg" if kw_id == "c4" else ("res://assets/icons/w_molotov.svg" if kw_id == "molotov" else "res://assets/icons/w_he.svg")
					_killer_wpn_tex.texture = _load_weapon_card_or_icon(kw_id, fb_ico)
		if is_instance_valid(_dmg_report_panel) and is_instance_valid(_dmg_report_lbl) and is_instance_valid(mm):
			var show_rep: bool = (spectating or mm.state == "ROUND_END") and not _end_overlay.visible and (mm.mode == "5v5" or mm.mode == "2v2")
			if show_rep:
				var rep: Dictionary = mm.get_player_damage_report()
				var g_arr: Array = rep.get("given", []) as Array
				var t_arr: Array = rep.get("taken", []) as Array
				var g_parts: Array[String] = []
				for gr in g_arr:
					var gd: Dictionary = gr as Dictionary
					g_parts.append("%s: %d (%d)" % [str(gd["name"]), int(gd["dmg"]), int(gd["hits"])])
				var t_parts: Array[String] = []
				for tr in t_arr:
					var td: Dictionary = tr as Dictionary
					t_parts.append("%s: %d (%d)" % [str(td["name"]), int(td["dmg"]), int(td["hits"])])
				var g_txt: String = "VERİLEN: " + (", ".join(g_parts.slice(0, 3)) if not g_parts.is_empty() else "—")
				var t_txt: String = "ALINAN: " + (", ".join(t_parts.slice(0, 3)) if not t_parts.is_empty() else "—")
				var r_sig: String = g_txt + "\n" + t_txt
				_dmg_report_panel.visible = (not g_parts.is_empty() or not t_parts.is_empty())
				if r_sig != _last_dmg_report_sig:
					_last_dmg_report_sig = r_sig
					_dmg_report_lbl.text = r_sig
			else:
				_dmg_report_panel.visible = false
				_last_dmg_report_sig = ""
		if is_instance_valid(_bottom_left_panel):
			_bottom_left_panel.visible = not spectating
		if is_instance_valid(_bottom_right_panel):
			_bottom_right_panel.visible = not spectating
		if is_instance_valid(_slot_strip):
			_slot_strip.visible = not spectating
		if is_instance_valid(_buy_prompt_bar):
			var can_b_vis: bool = is_instance_valid(mm) and mm.can_buy_now()
			_buy_prompt_bar.visible = can_b_vis and not spectating and not _end_overlay.visible
			if _buy_prompt_bar.visible and is_instance_valid(_buy_btn):
				var sb_buy: StyleBoxFlat = _buy_btn.get_theme_stylebox("normal") as StyleBoxFlat
				if sb_buy != null:
					if mm.state == "BUY":
						var bp: float = 0.65 + 0.35 * sin(Time.get_ticks_msec() * 0.008)
						sb_buy.border_color = Color(UITheme.SO2_GOLD.r, UITheme.SO2_GOLD.g, UITheme.SO2_GOLD.b, bp)
					else:
						sb_buy.border_color = UITheme.SO2_GOLD
		if is_instance_valid(_radio_btn):
			_radio_btn.visible = not spectating and not _end_overlay.visible
		if spectating and is_instance_valid(_radio_panel) and _radio_panel.visible:
			_radio_panel.visible = false
		if is_instance_valid(touch_controls):
			var editor_vis: bool = is_instance_valid(_hud_editor) and _hud_editor.visible
			touch_controls.visible = not spectating and not editor_vis
		var has_c4: bool = is_instance_valid(mm) and mm.bomb_carrier == player and not mm.bomb_planted
		if player.has_defuse_kit != _last_kit_val or has_c4 != _last_c4_val:
			_last_kit_val = player.has_defuse_kit
			_last_c4_val = has_c4
			_refresh_armor_label()
	var hud_vis_p: int = GameSettings.hud_visibility if is_instance_valid(GameSettings) else 2
	if is_instance_valid(_radar_bg_panel):
		_radar_bg_panel.visible = hud_vis_p >= 1
	if is_instance_valid(_callout_panel):
		_callout_panel.visible = hud_vis_p >= 1
	if is_instance_valid(_top_bar):
		var tb_sb: StyleBoxFlat = _top_bar.get_theme_stylebox("panel") as StyleBoxFlat
		if tb_sb != null:
			if _bomb_planted:
				var pulse: float = 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.012)
				tb_sb.bg_color = Color(0.20, 0.05, 0.06, 0.80)
				tb_sb.border_color = Color(1.0, 0.26, 0.22, pulse)
				tb_sb.set_border_width_all(2)
			else:
				tb_sb.bg_color = UITheme.SO2_PANEL
				tb_sb.border_color = UITheme.SO2_LINE
				tb_sb.set_border_width_all(1)
	if is_instance_valid(_smoke_rect) and is_instance_valid(player):
		var target_imm: float = 0.0
		if is_inside_tree():
			var s_bases: Array[Vector3] = []
			var s_radii: Array[float] = []
			var s_ops: Array[float] = []
			for sc in get_tree().get_nodes_in_group("smoke_clouds"):
				if is_instance_valid(sc) and sc is Node3D:
					s_bases.append((sc as Node3D).global_position)
					s_radii.append(float(sc.get_meta("radius", 4.6)))
					s_ops.append(float(sc.get_meta("opacity", 1.0)))
			if not s_bases.is_empty():
				var cam_p: Vector3 = player.camera.global_position if is_instance_valid(player.camera) else (player.global_position + Vector3.UP * 1.5)
				target_imm = compute_smoke_immersion(cam_p, s_bases, s_radii, s_ops)
		_smoke_immersion = move_toward(_smoke_immersion, target_imm, delta * 3.8)
		_smoke_rect.color = Color(0.56, 0.61, 0.66, _smoke_immersion)
	if is_instance_valid(_flash_rect) and is_instance_valid(player):
		_flash_rect.color = Color(1, 1, 1, clampf(player._flash_alpha, 0.0, 1.0))
	if is_instance_valid(_radar_canvas) and is_instance_valid(_radar_bg_panel) and _radar_bg_panel.visible:
		_radar_canvas.queue_redraw()
	queue_redraw()

func _draw_sniper_scope(vs: Vector2) -> void:
	var sg: Dictionary = compute_scope_geometry(vs, _scope_level)
	var center: Vector2 = sg["center"] as Vector2
	var r: float = float(sg["radius"])
	var r_mask: float = r - 0.5

	# 1. 4 outer solid-black bleed slabs (zero gaps on 16:9 or ultrawide 20:9/21:9)
	draw_rect(Rect2(-4.0, -4.0, maxf(center.x - r_mask + 6.0, 0.0), vs.y + 8.0), Color.BLACK)
	draw_rect(Rect2(center.x + r_mask - 2.0, -4.0, maxf(vs.x - (center.x + r_mask) + 6.0, 0.0), vs.y + 8.0), Color.BLACK)
	draw_rect(Rect2(-4.0, -4.0, vs.x + 8.0, maxf(center.y - r_mask + 6.0, 0.0)), Color.BLACK)
	draw_rect(Rect2(-4.0, center.y + r_mask - 2.0, vs.x + 8.0, maxf(vs.y - (center.y + r_mask) + 6.0, 0.0)), Color.BLACK)

	# 2. 4 quadrant corner spandrel triangle fans (96 convex triangles sealing all 4 square corners)
	var segs: int = 24
	for q_spec in [
		[0.0, PI * 0.5, Vector2(1.0, 1.0)],
		[PI * 0.5, PI, Vector2(-1.0, 1.0)],
		[PI, PI * 1.5, Vector2(-1.0, -1.0)],
		[PI * 1.5, TAU, Vector2(1.0, -1.0)],
	]:
		var a_start: float = float(q_spec[0])
		var a_end: float = float(q_spec[1])
		var dir_sign: Vector2 = q_spec[2] as Vector2
		var corner: Vector2 = center + dir_sign * (r_mask + 4.0)
		var step: float = (a_end - a_start) / float(segs)
		for s in range(segs):
			var a0: float = a_start + float(s) * step - 0.004
			var a1: float = a_start + float(s + 1) * step + 0.004
			var p0: Vector2 = center + Vector2(cos(a0), sin(a0)) * r_mask
			var p1: Vector2 = center + Vector2(cos(a1), sin(a1)) * r_mask
			draw_colored_polygon(PackedVector2Array([corner, p0, p1]), Color.BLACK)

	# 3. Silky 20-step exponential inner lens vignette + subtle metallic rim bevel
	for vi in range(20):
		var t: float = float(vi) / 19.0
		var v_rad: float = r - 1.5 - t * 48.0
		var v_alpha: float = pow(1.0 - t, 2.5) * 0.68
		draw_arc(center, v_rad, 0.0, TAU, 96, Color(0.0, 0.0, 0.0, v_alpha), 3.4, true)
	draw_arc(center, r, 0.0, TAU, 96, Color(0.18, 0.24, 0.30, 0.48), 1.6, true)

	# 4. Movement-speed reticle blur lines (CS2 optical feedback while moving scoped)
	var spd: float = Vector2(player.velocity.x, player.velocity.z).length() if is_instance_valid(player) else 0.0
	var blur_a: float = clampf((spd - 0.6) / 3.5, 0.0, 0.32)
	if blur_a > 0.02:
		var blur_col := Color(0.0, 0.0, 0.0, blur_a * 0.55)
		var blur_w: float = 5.5 + blur_a * 8.0
		draw_line(Vector2(center.x - r, center.y), Vector2(center.x + r, center.y), blur_col, blur_w)
		draw_line(Vector2(center.x, center.y - r), Vector2(center.x, center.y + r), blur_col, blur_w)

	# 5. Main fine crosshair + thickened outer duplex posts (Left, Right, Bottom)
	var line_w: float = 1.6 if _scope_level == 1 else 1.3
	draw_line(Vector2(center.x - r, center.y), Vector2(center.x + r, center.y), Color(0.0, 0.0, 0.0, 0.92), line_w)
	draw_line(Vector2(center.x, center.y - r), Vector2(center.x, center.y + r), Color(0.0, 0.0, 0.0, 0.92), line_w)
	draw_line(Vector2(center.x - r, center.y), Vector2(center.x - r * 0.62, center.y), Color(0.0, 0.0, 0.0, 0.96), 4.5)
	draw_line(Vector2(center.x + r * 0.62, center.y), Vector2(center.x + r, center.y), Color(0.0, 0.0, 0.0, 0.96), 4.5)
	draw_line(Vector2(center.x, center.y + r * 0.62), Vector2(center.x, center.y + r), Color(0.0, 0.0, 0.0, 0.96), 4.5)

	# 6. Precision Mil-Dot ticks along both axes
	for i in range(-5, 6):
		if i == 0:
			continue
		var off: float = float(i) * (r * 0.105)
		var is_major: bool = (absi(i) % 2 == 0)
		var half_len: float = 6.5 if is_major else 3.8
		var tick_w: float = 1.6 if is_major else 1.2
		draw_line(Vector2(center.x + off, center.y - half_len), Vector2(center.x + off, center.y + half_len), Color(0.0, 0.0, 0.0, 0.88), tick_w)
		draw_line(Vector2(center.x - half_len, center.y + off), Vector2(center.x + half_len, center.y + off), Color(0.0, 0.0, 0.0, 0.88), tick_w)

	# 7. Fine center red aiming dot + subtle high-contrast zoom stage label inside lower-right lens
	draw_circle(center, 1.8, Color(1.0, 0.23, 0.19, 0.88))
	var font: Font = UITheme.get_font_bold() if UITheme.get_font_bold() != null else ThemeDB.fallback_font
	var zl_pos: Vector2 = center + Vector2(r * 0.34, r * 0.56)
	var zl_txt: String = str(sg["zoom_label"])
	draw_string(font, zl_pos + Vector2(1.0, 1.0), zl_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.0, 0.0, 0.0, 0.82))
	draw_string(font, zl_pos, zl_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.92, 0.96, 1.0, 0.90))

func _draw() -> void:
	var vs: Vector2 = size if (size.x > 1.0 and size.y > 1.0) else get_viewport_rect().size
	var center: Vector2 = vs * 0.5

	# 1. Full-Screen Circular Sniper Scope Overlay
	if _scope_level > 0:
		_draw_sniper_scope(vs)
	else:
		# 2. Crisp Customizable Dynamic Crosshair
		var c_raw: Color = GameSettings.crosshair_color if is_instance_valid(GameSettings) else Color("#3de89a")
		var c_alpha: float = GameSettings.crosshair_alpha if is_instance_valid(GameSettings) else 0.95
		var c_outline: bool = GameSettings.crosshair_outline if is_instance_valid(GameSettings) else true
		var c_col: Color = Color(c_raw.r, c_raw.g, c_raw.b, c_alpha)
		var c_sz: float = GameSettings.crosshair_size if is_instance_valid(GameSettings) else 7.0
		var c_gap: float = (GameSettings.crosshair_gap if is_instance_valid(GameSettings) else 4.5) + (_bloom * 7.5 if GameSettings.crosshair_dynamic else 0.0)
		var c_th: float = GameSettings.crosshair_thickness if is_instance_valid(GameSettings) else 2.0
		for d in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
			if c_outline:
				draw_line(center + d * c_gap, center + d * (c_gap + c_sz), Color(0, 0, 0, 0.72 * c_alpha), c_th + 1.8)
			draw_line(center + d * c_gap, center + d * (c_gap + c_sz), c_col, c_th)
		if GameSettings.crosshair_dot:
			if c_outline:
				draw_circle(center, 2.2, Color(0, 0, 0, 0.78 * c_alpha))
			draw_circle(center, 1.3, c_col)

	# 3. Crisp Hitmarker X (gold on headshot, red on kill)
	if _hit_timer > 0.0:
		var ha: float = clampf(_hit_timer / 0.16, 0.0, 1.0)
		var hcol: Color = Color("#ffcf56", ha) if _hit_is_hs else (Color("#ff4d3d", ha) if _hit_is_kill else Color(1, 1, 1, ha))
		var g: float = 6.0
		var l: float = 13.0 if (_hit_is_hs or _hit_is_kill) else 9.0
		for sx in [-1.0, 1.0]:
			for sy in [-1.0, 1.0]:
				var dir: Vector2 = Vector2(float(sx), float(sy)).normalized()
				draw_line(center + dir * g, center + dir * (g + l), hcol, 2.6)

	# 3b. Brief Headshot / Kill icon flare above crosshair
	if _kill_icon_timer > 0.0:
		var ka: float = clampf(_kill_icon_timer / 0.25, 0.0, 1.0)
		var ktex: Texture2D = _hs_icon if _kill_icon_hs else _skull_icon
		if ktex != null:
			var kcol: Color = Color("#ffcf56", ka) if _kill_icon_hs else Color("#ff5b4d", ka)
			var ksz: float = 28.0 if _kill_icon_hs else 24.0
			draw_texture_rect(ktex, Rect2(center + Vector2(-ksz * 0.5, -58.0), Vector2(ksz, ksz)), false, kcol)

	# 3c. Crisp Reload Progress Bar right below crosshair
	if is_instance_valid(player):
		var rp: float = player.get_reload_progress()
		if rp > 0.0:
			var bx: float = center.x - 42.0
			var by: float = center.y + 30.0
			draw_rect(Rect2(bx - 1.0, by - 1.0, 86.0, 7.0), Color(0.0, 0.0, 0.0, 0.62), true)
			draw_rect(Rect2(bx, by, 84.0 * rp, 5.0), ALPHA_COL, true)

	# 4. World-Tracked Multi-Source Directional Damage Arcs
	if is_instance_valid(player) and not player._spectating and not _dmg_indicators.is_empty():
		for ind in _dmg_indicators:
			var dur: float = maxf(float(ind["duration"]), 0.01)
			var alpha: float = clampf(float(ind["timer"]) / dur, 0.0, 1.0) * float(ind["strength"])
			var ang: float = compute_damage_arc_angle(player.global_position, player.global_basis, ind["pos"] as Vector3) - PI * 0.5
			var arc_col := Color(1.0, 0.24, 0.18, alpha * 0.88)
			draw_arc(center, 78.0, ang - 0.38, ang + 0.38, 18, arc_col, 5.5)
			var dir_v := Vector2(cos(ang), sin(ang))
			var perp_v := Vector2(-dir_v.y, dir_v.x)
			var tip: Vector2 = center + dir_v * 95.0
			var base_l: Vector2 = center + dir_v * 85.0 - perp_v * 7.0
			var base_r: Vector2 = center + dir_v * 85.0 + perp_v * 7.0
			draw_colored_polygon(PackedVector2Array([tip, base_l, base_r]), Color(1.0, 0.32, 0.24, alpha * 0.94))

	var hud_vis: int = GameSettings.hud_visibility if is_instance_valid(GameSettings) else 2
	_draw_vignette(vs)
	if hud_vis >= 2:
		_draw_world_markers(vs)
		_draw_dmg_popups()

	# Alive team pips flanking slim 292px top scorebar
	if hud_vis >= 1:
		for i in range(_alive_a.size()):
			var px: float = center.x - 166.0 - float(i) * 14.0
			draw_rect(Rect2(px, 27, 8, 14), ALPHA_COL if bool(_alive_a[i]) else Color(0.24, 0.28, 0.36, 0.42))
		for i in range(_alive_b.size()):
			var px: float = center.x + 158.0 + float(i) * 14.0
			draw_rect(Rect2(px, 27, 8, 14), UITheme.SO2_GOLD if bool(_alive_b[i]) else Color(0.30, 0.27, 0.24, 0.42))

static func project_world_to_radar(world_pos: Vector3, viewer_pos: Vector3, viewer_basis: Basis, canvas_size: Vector2, tex_origin: Vector2, tex_span: float, rotate_mode: bool, view_radius: float, clamp_margin: float = 7.0) -> Dictionary:
	var raw: Vector2
	var center: Vector2 = canvas_size * 0.5
	if rotate_mode:
		var fwd := Vector2(-viewer_basis.z.x, -viewer_basis.z.z)
		if fwd.length_squared() < 0.0001:
			fwd = Vector2(0.0, -1.0)
		else:
			fwd = fwd.normalized()
		var right := Vector2(viewer_basis.x.x, viewer_basis.x.z)
		if right.length_squared() < 0.0001:
			right = Vector2(1.0, 0.0)
		else:
			right = right.normalized()
		var delta := Vector2(world_pos.x - viewer_pos.x, world_pos.z - viewer_pos.z)
		var scale_px: float = (minf(canvas_size.x, canvas_size.y) * 0.5) / maxf(view_radius, 1.0)
		raw = center + Vector2(delta.dot(right), -delta.dot(fwd)) * scale_px
	else:
		var side: float = minf(canvas_size.x, canvas_size.y)
		var off: Vector2 = (canvas_size - Vector2(side, side)) * 0.5
		var span: float = maxf(tex_span, 0.01)
		raw = off + Vector2((world_pos.x - tex_origin.x) / span, (world_pos.z - tex_origin.y) / span) * side

	var max_x: float = maxf(clamp_margin, canvas_size.x - clamp_margin)
	var max_y: float = maxf(clamp_margin, canvas_size.y - clamp_margin)
	var clamped_pos := Vector2(clampf(raw.x, clamp_margin, max_x), clampf(raw.y, clamp_margin, max_y))
	var was_clamped: bool = (clamped_pos.distance_squared_to(raw) > 0.01)
	var dir_v: Vector2 = (raw - center)
	if dir_v.length_squared() < 0.0001:
		dir_v = Vector2(0.0, -1.0)
	else:
		dir_v = dir_v.normalized()
	return {"pos": clamped_pos, "clamped": was_clamped, "dir": dir_v}

func _segment_hits_smoke(a: Vector3, b: Vector3) -> bool:
	if not is_inside_tree():
		return false
	var ab: Vector3 = b - a
	var ab_len_sq: float = ab.length_squared()
	if ab_len_sq < 0.001:
		return false
	for sc in get_tree().get_nodes_in_group("smoke_clouds"):
		if not is_instance_valid(sc) or not (sc is Node3D):
			continue
		if float(sc.get_meta("opacity", 1.0)) < 0.35:
			continue
		var c: Vector3 = (sc as Node3D).global_position + Vector3.UP * float(sc.get_meta("center_y_offset", 1.65))
		var sr: float = float(sc.get_meta("radius", 4.6))
		var t: float = clampf((c - a).dot(ab) / ab_len_sq, 0.0, 1.0)
		var closest: Vector3 = a + ab * t
		if closest.distance_to(c) < sr:
			return true
	return false

func _update_player_radar_spotting(delta: float) -> void:
	_spot_scan_timer -= delta
	if _spot_scan_timer > 0.0:
		return
	_spot_scan_timer = 0.15
	if not is_instance_valid(mm) or not is_instance_valid(player) or not player.is_alive() or player._spectating:
		return
	if not is_instance_valid(player.camera) or not is_instance_valid(player.get_world_3d()):
		return
	var space: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
	if space == null:
		return
	var cam_pos: Vector3 = player.camera.global_position
	var cam_fwd: Vector3 = -player.camera.global_basis.z
	if cam_fwd.length_squared() < 0.001:
		return
	cam_fwd = cam_fwd.normalized()
	for bot in mm.bots:
		if not is_instance_valid(bot) or not bot.is_alive() or bot.team == player.team:
			continue
		var tgt_pos: Vector3 = bot.global_position + Vector3.UP * 1.15
		var to_bot: Vector3 = tgt_pos - cam_pos
		var dist: float = to_bot.length()
		if dist > 55.0 or dist < 0.1:
			continue
		if cam_fwd.dot(to_bot / dist) < 0.38:
			continue
		if _segment_hits_smoke(cam_pos, tgt_pos):
			continue
		var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(cam_pos, tgt_pos)
		q.collision_mask = 1 | 2
		q.exclude = [player.get_rid()]
		var hit: Dictionary = space.intersect_ray(q)
		if hit.is_empty():
			bot.mark_spotted(2.4)
		else:
			var col_obj: Variant = hit.get("collider", null)
			if col_obj == bot:
				bot.mark_spotted(2.4)

func _build_radar_static_cache() -> void:
	_radar_static_texture = null
	if _radar_data.is_empty() or not _radar_data.has("bounds"):
		return
	var bounds: Rect2 = _radar_data["bounds"]
	if bounds.size.x <= 0.001 or bounds.size.y <= 0.001:
		return
	var walls: Array = _radar_data.get("walls", [])
	var fit_rect: Rect2 = bounds
	# Polygon has a large open lane without walls; tighten static overview around active structures/spawns.
	if is_instance_valid(mm) and is_instance_valid(mm.map_node) and mm.map_node.map_id == "polygon" and not walls.is_empty():
		var min_x: float = INF
		var max_x: float = -INF
		var min_z: float = INF
		var max_z: float = -INF
		for wv in walls:
			if wv is Rect2:
				var wr: Rect2 = wv
				min_x = minf(min_x, wr.position.x)
				max_x = maxf(max_x, wr.position.x + wr.size.x)
				min_z = minf(min_z, wr.position.y)
				max_z = maxf(max_z, wr.position.y + wr.size.y)
		for t_idx in [0, 1]:
			for sp in mm.map_node.get_spawns(t_idx, 6):
				min_x = minf(min_x, sp.x)
				max_x = maxf(max_x, sp.x)
				min_z = minf(min_z, sp.z)
				max_z = maxf(max_z, sp.z)
		if max_x > min_x and max_z > min_z:
			fit_rect = Rect2(min_x - 4.0, min_z - 4.0, (max_x - min_x) + 8.0, (max_z - min_z) + 8.0)

	var span: float = maxf(fit_rect.size.x, fit_rect.size.y)
	_radar_tex_span = maxf(span, 1.0)
	_radar_tex_origin = fit_rect.get_center() - Vector2(_radar_tex_span * 0.5, _radar_tex_span * 0.5)

	var sz_i: int = RADAR_STATIC_SIZE
	var image: Image = Image.create(sz_i, sz_i, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))

	# Paint playable walkable floor region + crisp perimeter
	var fx0: int = clampi(int(floorf((fit_rect.position.x - _radar_tex_origin.x) / _radar_tex_span * float(sz_i))), 0, sz_i - 1)
	var fy0: int = clampi(int(floorf((fit_rect.position.y - _radar_tex_origin.y) / _radar_tex_span * float(sz_i))), 0, sz_i - 1)
	var fx1: int = clampi(int(ceilf((fit_rect.position.x + fit_rect.size.x - _radar_tex_origin.x) / _radar_tex_span * float(sz_i))), fx0 + 1, sz_i)
	var fy1: int = clampi(int(ceilf((fit_rect.position.y + fit_rect.size.y - _radar_tex_origin.y) / _radar_tex_span * float(sz_i))), fy0 + 1, sz_i)
	var floor_col := Color(0.11, 0.16, 0.23, 0.94)
	var rim_col := Color(0.24, 0.36, 0.50, 0.85)
	image.fill_rect(Rect2i(fx0, fy0, fx1 - fx0, fy1 - fy0), floor_col)
	image.fill_rect(Rect2i(fx0, fy0, fx1 - fx0, 1), rim_col)
	image.fill_rect(Rect2i(fx0, fy1 - 1, fx1 - fx0, 1), rim_col)
	image.fill_rect(Rect2i(fx0, fy0, 1, fy1 - fy0), rim_col)
	image.fill_rect(Rect2i(fx1 - 1, fy0, 1, fy1 - fy0), rim_col)

	# Rasterize walls into a mask, then shade crisp interior + 4-neighbor blueprint outlines.
	var wall_mask := PackedByteArray()
	wall_mask.resize(sz_i * sz_i)
	wall_mask.fill(0)
	for wall_value in walls:
		if not (wall_value is Rect2):
			continue
		var wall: Rect2 = wall_value
		var px: float = (wall.position.x - _radar_tex_origin.x) / _radar_tex_span * float(sz_i)
		var py: float = (wall.position.y - _radar_tex_origin.y) / _radar_tex_span * float(sz_i)
		var pw: float = wall.size.x / _radar_tex_span * float(sz_i)
		var ph: float = wall.size.y / _radar_tex_span * float(sz_i)
		var left: int = clampi(int(floorf(px)), 0, sz_i)
		var top: int = clampi(int(floorf(py)), 0, sz_i)
		var right: int = clampi(int(ceilf(px + pw)), 0, sz_i)
		var bottom: int = clampi(int(ceilf(py + ph)), 0, sz_i)
		for y in range(top, bottom):
			var row_off: int = y * sz_i
			for x in range(left, right):
				wall_mask[row_off + x] = 1

	var wall_fill := Color(0.42, 0.54, 0.68, 0.96)
	var wall_edge := Color(0.76, 0.88, 0.98, 1.0)
	for y in range(sz_i):
		var row_off: int = y * sz_i
		for x in range(sz_i):
			if wall_mask[row_off + x] == 0:
				continue
			var is_edge: bool = (x == 0 or x == sz_i - 1 or y == 0 or y == sz_i - 1)
			if not is_edge:
				is_edge = (
					wall_mask[row_off + x - 1] == 0
					or wall_mask[row_off + x + 1] == 0
					or wall_mask[row_off - sz_i + x] == 0
					or wall_mask[row_off + sz_i + x] == 0
				)
			image.set_pixel(x, y, wall_edge if is_edge else wall_fill)

	_radar_static_texture = ImageTexture.create_from_image(image)

func _draw_radar_canvas(canvas: Control) -> void:
	if _radar_data.is_empty():
		return
	var sz: Vector2 = canvas.size
	if sz.x < 16.0 or sz.y < 16.0:
		return
	var center: Vector2 = sz * 0.5
	var font: Font = UITheme.get_font_bold() if UITheme.get_font_bold() != null else ThemeDB.fallback_font

	# Subtle tactical blueprint grid behind map layer
	var grid_col := Color(0.28, 0.42, 0.56, 0.16)
	canvas.draw_line(Vector2(center.x, 0.0), Vector2(center.x, sz.y), grid_col, 1.0)
	canvas.draw_line(Vector2(0.0, center.y), Vector2(sz.x, center.y), grid_col, 1.0)

	var viewer: Node3D = null
	var spectating_view: bool = false
	if is_instance_valid(player) and player.is_alive():
		viewer = player
	elif is_instance_valid(player) and player._spectating:
		var stgt: Node3D = player.get_spectator_target()
		if is_instance_valid(stgt):
			viewer = stgt
			spectating_view = true

	var rot_pref: bool = GameSettings.radar_rotate if is_instance_valid(GameSettings) else true
	var use_rotate: bool = rot_pref and not _radar_overview and is_instance_valid(viewer)
	var is_poly_map: bool = is_instance_valid(mm) and is_instance_valid(mm.map_node) and mm.map_node.map_id == "polygon"
	var r_zoom: float = clampf(GameSettings.radar_zoom, 0.70, 1.35) if is_instance_valid(GameSettings) else 1.0
	var view_r: float = (18.0 if is_poly_map else RADAR_VIEW_RADIUS) / r_zoom
	var v_pos: Vector3 = viewer.global_position if is_instance_valid(viewer) else Vector3(_radar_tex_origin.x + _radar_tex_span * 0.5, 0.0, _radar_tex_origin.y + _radar_tex_span * 0.5)
	var v_basis: Basis = viewer.global_basis if is_instance_valid(viewer) else Basis.IDENTITY
	var s_px: float = (minf(sz.x, sz.y) * 0.5) / view_r if use_rotate else minf(sz.x, sz.y) / maxf(_radar_tex_span, 0.01)

	# 1. Baked high-contrast map blueprint texture (single draw call)
	if _radar_static_texture != null:
		if use_rotate:
			var right_v := Vector2(v_basis.x.x, v_basis.x.z)
			if right_v.length_squared() < 0.0001:
				right_v = Vector2(1.0, 0.0)
			else:
				right_v = right_v.normalized()
			var rot_theta: float = atan2(-right_v.y, right_v.x)
			canvas.draw_set_transform(center, rot_theta, Vector2.ONE)
			var top_left: Vector2 = (_radar_tex_origin - Vector2(v_pos.x, v_pos.z)) * s_px
			canvas.draw_texture_rect(_radar_static_texture, Rect2(top_left, Vector2(_radar_tex_span, _radar_tex_span) * s_px), false)
			canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			var side: float = minf(sz.x, sz.y)
			var off: Vector2 = (sz - Vector2(side, side)) * 0.5
			canvas.draw_texture_rect(_radar_static_texture, Rect2(off, Vector2(side, side)), false)

	var proj := func(wp: Vector3, margin: float = 8.0) -> Dictionary:
		return project_world_to_radar(wp, v_pos, v_basis, sz, _radar_tex_origin, _radar_tex_span, use_rotate, view_r, margin)

	# Optional non-JSON floor/angled polygons if present on a map
	var floors: Array = _radar_data.get("floors", [])
	for fl in floors:
		var fdict: Dictionary = fl
		var fpoly: PackedVector2Array = fdict["poly"]
		if fpoly.size() >= 3:
			var ui_pts := PackedVector2Array()
			for pt in fpoly:
				var fp_res: Dictionary = proj.call(Vector3(pt.x, 0.0, pt.y), 0.0)
				ui_pts.append(fp_res["pos"] as Vector2)
			canvas.draw_colored_polygon(ui_pts, fdict["color"])
	var polys: Array = _radar_data.get("polys", [])
	for pl in polys:
		var poly: PackedVector2Array = pl
		if poly.size() >= 3:
			var ui_poly := PackedVector2Array()
			for pt in poly:
				var pp_res: Dictionary = proj.call(Vector3(pt.x, 0.0, pt.y), 0.0)
				ui_poly.append(pp_res["pos"] as Vector2)
			canvas.draw_colored_polygon(ui_poly, Color(0.55, 0.68, 0.84, 0.90))

	if use_rotate:
		canvas.draw_arc(center, minf(sz.x, sz.y) * 0.34, 0.0, TAU, 36, Color(0.45, 0.66, 0.86, 0.16), 1.0)

	# 2. Active smoke clouds & Molotov fire zones
	if is_inside_tree():
		for sc in get_tree().get_nodes_in_group("smoke_clouds"):
			if is_instance_valid(sc) and sc is Node3D:
				var s_op: float = clampf(float(sc.get_meta("opacity", 1.0)), 0.0, 1.0)
				if s_op <= 0.05:
					continue
				var sr_res: Dictionary = proj.call((sc as Node3D).global_position, 4.0)
				if not bool(sr_res["clamped"]):
					var sp_c: Vector2 = sr_res["pos"] as Vector2
					var s_rad: float = float(sc.get_meta("radius", 4.6))
					var smoke_r: float = clampf(s_rad * s_px, 6.5, 22.0)
					canvas.draw_circle(sp_c, smoke_r, Color(0.72, 0.78, 0.84, 0.68 * s_op))
					canvas.draw_arc(sp_c, smoke_r, 0.0, TAU, 16, Color(0.90, 0.94, 0.98, 0.76 * s_op), 1.1)
		for fz in get_tree().get_nodes_in_group("fire_zones"):
			if is_instance_valid(fz) and fz is Node3D:
				var fr_res: Dictionary = proj.call((fz as Node3D).global_position, 4.0)
				if not bool(fr_res["clamped"]):
					var fp_c: Vector2 = fr_res["pos"] as Vector2
					var fire_r: float = clampf(3.2 * s_px, 5.2, 14.0)
					var fpulse: float = 0.70 + 0.30 * sin(Time.get_ticks_msec() * 0.012)
					canvas.draw_circle(fp_c, fire_r, Color(1.0, 0.42, 0.12, 0.52 * fpulse))
					canvas.draw_arc(fp_c, fire_r, 0.0, TAU, 14, Color(1.0, 0.76, 0.24, 0.85), 1.1)

	# 3. A / B bombsite badges (clamped to rim when off-radar)
	var sites: Dictionary = _radar_data.get("sites", {}) as Dictionary
	for sk in sites:
		var s_res: Dictionary = proj.call(sites[sk] as Vector3, 10.0)
		var sp: Vector2 = s_res["pos"] as Vector2
		var sc: Color = UITheme.SO2_GOLD if str(sk) == "A" else ALPHA_COL
		var bg_a: float = 0.86 if not bool(s_res["clamped"]) else 0.72
		canvas.draw_circle(sp, 7.6, Color(0.04, 0.06, 0.10, bg_a))
		canvas.draw_arc(sp, 7.6, 0.0, TAU, 16, Color(sc, 0.92), 1.3)
		canvas.draw_string(font, sp + Vector2(-4.0, 4.0), str(sk), HORIZONTAL_ALIGNMENT_CENTER, -1, 11, sc)

	# 4. Teammates, C4, and spotted/last-known enemies
	if is_instance_valid(mm):
		var p_team: int = player.team if is_instance_valid(player) else 0
		var now_ms: int = Time.get_ticks_msec()
		for bot in mm.bots:
			if not is_instance_valid(bot) or not bot.is_alive():
				continue
			if bot == viewer and spectating_view:
				continue
			if bot.team == p_team:
				var a_res: Dictionary = proj.call(bot.global_position, 7.0)
				var ap: Vector2 = a_res["pos"] as Vector2
				var acol: Color = ALPHA_COL if bot.team == 0 else UITheme.SO2_GOLD
				if bool(a_res["clamped"]):
					var adir: Vector2 = a_res["dir"] as Vector2
					var aperp := Vector2(-adir.y, adir.x)
					var tri := PackedVector2Array([ap + adir * 4.2, ap - adir * 3.0 + aperp * 3.4, ap - adir * 3.0 - aperp * 3.4])
					canvas.draw_colored_polygon(tri, Color(acol, 0.92))
				else:
					var b_fwd: Vector3 = -bot.global_basis.z
					var tick_end_res: Dictionary = proj.call(bot.global_position + b_fwd * 3.5, 2.0)
					var tdir: Vector2 = ((tick_end_res["pos"] as Vector2) - ap)
					if tdir.length_squared() > 0.01:
						canvas.draw_line(ap, ap + tdir.normalized() * 6.8, Color(acol, 0.82), 1.6)
					if mm.bomb_carrier == bot and not mm.bomb_planted:
						canvas.draw_arc(ap, 6.2, 0.0, TAU, 16, UITheme.SO2_GOLD, 1.4)
					canvas.draw_circle(ap, 4.6, Color(0.03, 0.05, 0.08, 0.90))
					canvas.draw_circle(ap, 3.5, acol)
			elif mm.mode == "training" or bot.is_spotted():
				var e_res: Dictionary = proj.call(bot.global_position, 7.0)
				var ep: Vector2 = e_res["pos"] as Vector2
				var fping: float = bot.get_fire_ping_alpha()
				if fping > 0.01:
					var ring_r: float = 5.0 + (1.0 - fping) * 10.0
					canvas.draw_arc(ep, ring_r, 0.0, TAU, 16, Color(1.0, 0.28, 0.20, fping * 0.92), 1.6)
				canvas.draw_circle(ep, 4.9, Color(0.98, 0.98, 0.98, 0.92))
				canvas.draw_circle(ep, 3.6, Color("#ff3b30"))
			elif bot.has_last_spotted_marker():
				var l_res: Dictionary = proj.call(bot.get_last_spotted_pos(), 8.0)
				var lp: Vector2 = l_res["pos"] as Vector2
				var la: float = bot.get_last_spotted_alpha() * 0.78
				canvas.draw_arc(lp, 4.8, 0.0, TAU, 14, Color(1.0, 0.30, 0.24, la), 1.4)
				canvas.draw_string(font, lp + Vector2(-3.0, 3.5), "?", HORIZONTAL_ALIGNMENT_CENTER, -1, 9, Color(1.0, 0.56, 0.50, la))

		if mm.bomb_planted:
			var b_res: Dictionary = proj.call(mm.bomb_pos, 8.0)
			var bp: Vector2 = b_res["pos"] as Vector2
			var pulse_t: float = fmod(now_ms * 0.0022, 1.0)
			canvas.draw_arc(bp, 4.5 + pulse_t * 9.5, 0.0, TAU, 16, Color(1.0, 0.25, 0.20, 1.0 - pulse_t), 1.8)
			canvas.draw_circle(bp, 4.6, Color("#ff3b30"))
			canvas.draw_arc(bp, 4.6, 0.0, TAU, 12, Color.WHITE, 1.0)
		elif mm.bomb_dropped:
			var d_res: Dictionary = proj.call(mm.dropped_bomb_pos, 8.0)
			var dp: Vector2 = d_res["pos"] as Vector2
			var dp_t: float = 0.55 + 0.45 * sin(now_ms * 0.01)
			canvas.draw_rect(Rect2(dp - Vector2(4.4, 4.4), Vector2(8.8, 8.8)), Color(UITheme.SO2_GOLD, dp_t), true)
			canvas.draw_rect(Rect2(dp - Vector2(4.8, 4.8), Vector2(9.6, 9.6)), Color.WHITE, false, 1.1)

	# 5. Player / Spectator FOV cone + crisp directional chevron
	if is_instance_valid(viewer):
		var vp_res: Dictionary = proj.call(viewer.global_position, 7.0)
		var vp: Vector2 = center if use_rotate else (vp_res["pos"] as Vector2)
		var vdir: Vector2 = Vector2(0.0, -1.0)
		if not use_rotate:
			var vfwd3: Vector3 = -viewer.global_basis.z
			var vf2 := Vector2(vfwd3.x, vfwd3.z)
			if vf2.length_squared() > 0.0001:
				vdir = vf2.normalized()
		var cone_ang: float = vdir.angle()
		var half_fov: float = deg_to_rad(32.0)
		var cone_len: float = 28.0 if use_rotate else 22.0
		var cone_pts := PackedVector2Array([vp])
		for ci in range(9):
			var a: float = lerpf(cone_ang - half_fov, cone_ang + half_fov, float(ci) / 8.0)
			cone_pts.append(vp + Vector2(cos(a), sin(a)) * cone_len)
		var cone_col: Color = Color(0.92, 0.96, 1.0, 0.14) if spectating_view else Color(0.24, 0.92, 0.62, 0.16)
		canvas.draw_colored_polygon(cone_pts, cone_col)
		var vperp := Vector2(-vdir.y, vdir.x)
		var tip: Vector2 = vp + vdir * 7.2
		var bl: Vector2 = vp - vdir * 4.8 - vperp * 5.2
		var br: Vector2 = vp - vdir * 4.8 + vperp * 5.2
		var notch: Vector2 = vp - vdir * 2.2
		var chev := PackedVector2Array([tip, br, notch, bl])
		var chev_col: Color = Color.WHITE if spectating_view else UITheme.GREEN
		canvas.draw_colored_polygon(chev, chev_col)
		canvas.draw_polyline(PackedVector2Array([tip, br, notch, bl, tip]), Color(0.03, 0.05, 0.08, 0.92), 1.3)
		if spectating_view:
			canvas.draw_arc(vp, 8.2, 0.0, TAU, 16, Color(1.0, 1.0, 1.0, 0.85), 1.3)

	# 6. Rotating-mode North indicator ("N") & overview mode tag ("TÜM")
	if use_rotate:
		var n_res: Dictionary = proj.call(v_pos + Vector3(0.0, 0.0, -900.0), 9.0)
		var np: Vector2 = n_res["pos"] as Vector2
		canvas.draw_circle(np, 6.2, Color(0.04, 0.06, 0.10, 0.86))
		canvas.draw_string(font, np + Vector2(-3.5, 3.5), "N", HORIZONTAL_ALIGNMENT_CENTER, -1, 9, Color(0.86, 0.94, 1.0, 0.90))
	if _radar_overview:
		canvas.draw_rect(Rect2(sz.x - 32.0, sz.y - 16.0, 30.0, 14.0), Color(0.04, 0.06, 0.10, 0.86), true)
		canvas.draw_string(font, Vector2(sz.x - 28.0, sz.y - 5.5), "TÜM", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, UITheme.SO2_ACCENT)

func _draw_vignette(vs: Vector2) -> void:
	var low_hp_a: float = 0.0
	if is_instance_valid(player) and player.is_alive() and player.health <= 32:
		var pulse: float = 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.008)
		low_hp_a = clampf((32.0 - float(player.health)) / 32.0, 0.15, 1.0) * 0.34 * pulse
	var a: float = maxf(_dmg_vignette_alpha, low_hp_a)
	if a <= 0.01:
		return
	var edge: float = 54.0
	var c_edge := Color(0.92, 0.08, 0.06, a * 0.55)
	var c_clear := Color(0.92, 0.08, 0.06, 0.0)
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(vs.x, 0), Vector2(vs.x, edge), Vector2(0, edge)]), PackedColorArray([c_edge, c_edge, c_clear, c_clear]))
	draw_polygon(PackedVector2Array([Vector2(0, vs.y - edge), Vector2(vs.x, vs.y - edge), Vector2(vs.x, vs.y), Vector2(0, vs.y)]), PackedColorArray([c_clear, c_clear, c_edge, c_edge]))
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(edge, 0), Vector2(edge, vs.y), Vector2(0, vs.y)]), PackedColorArray([c_edge, c_clear, c_clear, c_edge]))
	draw_polygon(PackedVector2Array([Vector2(vs.x - edge, 0), Vector2(vs.x, 0), Vector2(vs.x, vs.y), Vector2(vs.x - edge, vs.y)]), PackedColorArray([c_clear, c_edge, c_edge, c_clear]))

func _project_marker(cam: Camera3D, wp: Vector3, vs: Vector2) -> Dictionary:
	var behind: bool = cam.is_position_behind(wp)
	var sp: Vector2 = cam.unproject_position(wp)
	if behind:
		sp = vs - sp
	var margin: float = 58.0
	var on_screen: bool = (not behind and sp.x > margin and sp.x < vs.x - margin and sp.y > margin and sp.y < vs.y - margin)
	sp.x = clampf(sp.x, margin, vs.x - margin)
	sp.y = clampf(sp.y, margin, vs.y - margin)
	return {"pos": sp, "on_screen": on_screen}

func _draw_world_markers(vs: Vector2) -> void:
	if _scope_level > 0 or not is_instance_valid(player) or not is_instance_valid(player.camera) or not is_instance_valid(mm):
		return
	var cam: Camera3D = player.camera
	var font: Font = UITheme.get_font_bold() if UITheme.get_font_bold() != null else ThemeDB.fallback_font
	var cam_p: Vector3 = cam.global_position

	if (mm.mode == "5v5" or mm.mode == "2v2") and not mm.bomb_planted and is_instance_valid(mm.map_node):
		var sites: Dictionary = mm.map_node.get_bombsite_positions()
		for sk in sites:
			var sp_world: Vector3 = (sites[sk] as Vector3) + Vector3.UP * 2.2
			var dist: float = cam_p.distance_to(sp_world)
			if dist < 6.5:
				continue
			var pr: Dictionary = _project_marker(cam, sp_world, vs)
			var pt: Vector2 = pr["pos"]
			var col: Color = UITheme.SO2_GOLD if str(sk) == "A" else ALPHA_COL
			var diam := PackedVector2Array([pt + Vector2(0, -13), pt + Vector2(13, 0), pt + Vector2(0, 13), pt + Vector2(-13, 0)])
			draw_colored_polygon(diam, Color(UITheme.SO2_DARK_OPT, 0.80))
			draw_polyline(PackedVector2Array([diam[0], diam[1], diam[2], diam[3], diam[0]]), Color(col, 0.88), 1.6)
			draw_string(font, pt + Vector2(-4, 4), str(sk), HORIZONTAL_ALIGNMENT_CENTER, -1, 12, col)

	if mm.bomb_planted:
		var bp_w: Vector3 = mm.bomb_pos + Vector3.UP * 1.15
		var pr_b: Dictionary = _project_marker(cam, bp_w, vs)
		var pt_b: Vector2 = pr_b["pos"]
		var pulse: float = 0.60 + 0.40 * sin(Time.get_ticks_msec() * 0.012)
		var bcol := Color(1.0, 0.25, 0.22, pulse)
		draw_circle(pt_b, 15.0, Color(0.24, 0.04, 0.04, 0.82))
		draw_arc(pt_b, 15.0, 0.0, TAU, 18, bcol, 2.2)
		draw_string(font, pt_b + Vector2(-9, 4), "C4", HORIZONTAL_ALIGNMENT_CENTER, -1, 11, Color("#ffd4cf"))
	elif mm.bomb_dropped:
		var dp_w: Vector3 = mm.dropped_bomb_pos + Vector3.UP * 0.85
		var pr_d: Dictionary = _project_marker(cam, dp_w, vs)
		var pt_d: Vector2 = pr_d["pos"]
		draw_circle(pt_d, 13.0, Color(0.18, 0.12, 0.02, 0.82))
		draw_arc(pt_d, 13.0, 0.0, TAU, 16, UITheme.SO2_GOLD, 2.0)
		draw_string(font, pt_d + Vector2(-8, 4), "C4", HORIZONTAL_ALIGNMENT_CENTER, -1, 11, UITheme.SO2_GOLD)

	for b in mm.bots:
		if not is_instance_valid(b) or not b.is_alive() or b.team != player.team:
			continue
		var tp: Vector3 = b.global_position + Vector3.UP * 2.05
		if cam.is_position_behind(tp):
			continue
		var dist_t: float = cam_p.distance_to(tp)
		if dist_t > 48.0:
			continue
		var spt: Vector2 = cam.unproject_position(tp)
		if spt.x < 24.0 or spt.x > vs.x - 24.0 or spt.y < 24.0 or spt.y > vs.y - 24.0:
			continue
		var al: float = clampf(1.0 - (dist_t - 18.0) / 30.0, 0.35, 0.92)
		var ally_col: Color = ALPHA_COL if b.team == 0 else UITheme.SO2_GOLD
		draw_string(font, spt + Vector2(-20, -6), b.bot_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(ally_col, al))
		var hpr: float = clampf(float(b.health) / 100.0, 0.0, 1.0)
		draw_rect(Rect2(spt.x - 18, spt.y - 3, 36, 4), Color(0, 0, 0, 0.55 * al), true)
		draw_rect(Rect2(spt.x - 17, spt.y - 2, 34.0 * hpr, 2), Color(0.24, 0.91, 0.60, al), true)

func _draw_dmg_popups() -> void:
	if _dmg_popups.is_empty() or not is_instance_valid(player) or not is_instance_valid(player.camera):
		return
	if is_instance_valid(GameSettings) and not GameSettings.show_damage_numbers:
		return
	var cam: Camera3D = player.camera
	var font: Font = UITheme.get_font_bold() if UITheme.get_font_bold() != null else ThemeDB.fallback_font
	for p in _dmg_popups:
		var pop: Dictionary = p
		var wp: Vector3 = pop["pos"]
		if cam.is_position_behind(wp):
			continue
		var sp: Vector2 = cam.unproject_position(wp)
		var a: float = clampf(float(pop["life"]) / 0.35, 0.0, 1.0)
		var col: Color = pop["col"]
		col.a = a
		draw_string(font, sp + Vector2(-12, 1), str(pop["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0, 0, 0, a * 0.72))
		draw_string(font, sp + Vector2(-13, 0), str(pop["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, col)
