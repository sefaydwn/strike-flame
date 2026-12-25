extends Control
class_name HUDController
## Modern CS2 Panorama / Standoff 2 mobile combat HUD (1280x720, zero double-blur):
## - Explicit anchor/offset layout for every phone aspect ratio
## - Live radar minimap, top scorebar w/ pulsing C4 border, killfeed pills (touch pass-through)
## - Dynamic crosshair, hitmarker X, headshot/kill flare, reload progress bar, damage arc, AWP scope
## - Bottom-center weapon slot strip + clickable grenade cycler pill
## - Single-pass blurred Buy Market (with HIZLI SET + SAHİP ✓ badges), Scoreboard (with KAPAT ✕), End screen

var mm: MatchManager
var player: PlayerController
var touch_controls: TouchControls

var _radar_data: Dictionary = {}
var _top_bar: PanelContainer
var _score_a_lbl: Label
var _score_b_lbl: Label
var _timer_lbl: Label
var _hp_lbl: Label
var _armor_lbl: Label
var _hp_bar: ProgressBar
var _armor_bar: ProgressBar
var _money_lbl: Label
var _ammo_mag_lbl: Label
var _ammo_res_lbl: Label
var _wpn_name_lbl: Label
var _slot_btns: Dictionary = {}
var _nade_btn: Button
var _killfeed_box: VBoxContainer
var _banner_panel: PanelContainer
var _banner_title: Label
var _banner_sub: Label
var _banner_timer: float = 0.0
var _banner_tween: Tween
var _hit_timer: float = 0.0
var _hit_is_hs: bool = false
var _hit_is_kill: bool = false
var _kill_icon_timer: float = 0.0
var _kill_icon_hs: bool = false
var _hs_icon: Texture2D
var _skull_icon: Texture2D
var _dmg_arc_timer: float = 0.0
var _dmg_angle: float = 0.0
var _bloom: float = 0.0
var _scope_level: int = 0
var _buy_btn: Button
var _buy_overlay: Control
var _buy_panel: PanelContainer
var _buy_money_lbl: Label
var _buy_grid: GridContainer
var _buy_tab_btns: Dictionary = {}
var _buy_cat: String = "TÜFEK"
var _score_overlay: Control
var _score_panel: PanelContainer
var _score_text: RichTextLabel
var _defuse_panel: PanelContainer
var _defuse_bar: ProgressBar
var _defuse_lbl: Label
var _flash_rect: ColorRect
var _end_overlay: Control
var _end_panel: PanelContainer
var _end_title: Label
var _end_score: Label
var _end_summary_lbl: Label
var _radio_btn: Button
var _radio_panel: PanelContainer
var _spec_bar: PanelContainer
var _spec_name_lbl: Label
var _slot_strip: HBoxContainer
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
var _callout_lbl: Label
var _radar_bg_panel: PanelContainer
var _callout_panel: PanelContainer
var _killer_card: PanelContainer
var _killer_lbl: Label
var _dmg_popups: Array = [] # {pos: Vector3, text: String, col: Color, life: float}
var _dmg_vignette_alpha: float = 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_hs_icon = UITheme.load_icon("headshot")
	_skull_icon = UITheme.load_icon("skull")

	touch_controls = TouchControls.new()
	add_child(touch_controls)

	_build_radar_bg()
	_build_top_bar()
	_build_bottom_left()
	_build_bottom_right()
	_build_killfeed()
	_build_radio_ui()
	_build_spectator_bar()
	_build_banner()
	_build_defuse_ui()
	_build_buy_panel()
	_build_scoreboard()
	_build_end_panel()
	_build_flash()

	# Quick top-right action buttons (Market, Score, Pause)
	var pause_btn: Button = _make_top_icon_btn("pause", -60.0, -14.0, 12.0, 56.0, func(): _toggle_pause())
	add_child(pause_btn)
	var sb_btn: Button = _make_top_icon_btn("scoreboard", -114.0, -68.0, 12.0, 56.0, func(): _toggle_scoreboard())
	add_child(sb_btn)
	_buy_btn = Button.new()
	_buy_btn.text = "MARKET"
	_buy_btn.icon = UITheme.load_icon("buy")
	_buy_btn.expand_icon = true
	UITheme.style_button(_buy_btn, Color(0.18, 0.14, 0.06, 0.84), UITheme.AMBER, Color(0.28, 0.21, 0.09, 0.96), 11, 13, UITheme.AMBER)
	_buy_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_buy_btn.offset_left = -252.0
	_buy_btn.offset_right = -122.0
	_buy_btn.offset_top = 12.0
	_buy_btn.offset_bottom = 56.0
	_buy_btn.pressed.connect(_toggle_buy)
	add_child(_buy_btn)

func _build_radar_bg() -> void:
	var rbg := PanelContainer.new()
	_radar_bg_panel = rbg
	rbg.set_anchors_preset(Control.PRESET_TOP_LEFT)
	rbg.offset_left = 14.0
	rbg.offset_top = 12.0
	rbg.offset_right = 156.0
	rbg.offset_bottom = 154.0
	rbg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.apply_lite_glass(rbg, Color(0.032, 0.056, 0.088, 0.70), Color(0.24, 0.83, 0.90, 0.50), 12, 1, 0)
	add_child(rbg)

	# CS2 Callout location pill right below radar
	var cp := PanelContainer.new()
	_callout_panel = cp
	cp.set_anchors_preset(Control.PRESET_TOP_LEFT)
	cp.offset_left = 14.0
	cp.offset_top = 158.0
	cp.offset_right = 156.0
	cp.offset_bottom = 184.0
	cp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.apply_lite_glass(cp, Color(0.035, 0.062, 0.096, 0.72), Color(0.24, 0.83, 0.90, 0.34), 8, 1, 2)
	add_child(cp)
	_callout_lbl = UITheme.make_label("ORTA (MID)", 11, UITheme.CYAN, HORIZONTAL_ALIGNMENT_CENTER)
	cp.add_child(_callout_lbl)

func _make_top_icon_btn(icon_key: String, l: float, r: float, t: float, bt: float, cb: Callable) -> Button:
	var b := Button.new()
	b.icon = UITheme.load_icon(icon_key)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.expand_icon = true
	UITheme.style_button(b, Color(0.055, 0.085, 0.125, 0.70), UITheme.BORDER_GLASS, Color(0.14, 0.24, 0.34, 0.92), 11, 12)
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
	mm.hud_updated.connect(_on_hud_updated)
	mm.killfeed_event.connect(_on_killfeed)
	mm.round_banner.connect(_on_banner)
	mm.match_over.connect(_on_match_over)
	p.health_changed.connect(_on_health)
	p.weapon_state_changed.connect(_on_weapon_state)
	p.hit_event.connect(_on_hit)
	p.damaged_event.connect(_on_damaged)
	p.crosshair_bloom_changed.connect(func(bl: float): _bloom = bl)
	if is_instance_valid(mm.map_node):
		_radar_data = mm.map_node.get_radar_data()
	_rebuild_buy_grid()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("buy_menu"):
		_toggle_buy()
	elif event.is_action_pressed("scoreboard"):
		_toggle_scoreboard()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		if _buy_overlay.visible:
			_buy_overlay.visible = false
			_sync_modal_block()
			if not OS.has_feature("mobile"):
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif _score_overlay.visible:
			_score_overlay.visible = false
			_sync_modal_block()
		else:
			_toggle_pause()

func _sync_modal_block() -> void:
	if is_instance_valid(touch_controls):
		var paused_open: bool = is_instance_valid(_pause_menu) and _pause_menu.visible
		var radio_open: bool = is_instance_valid(_radio_panel) and _radio_panel.visible
		touch_controls.input_blocked = _buy_overlay.visible or _score_overlay.visible or _end_overlay.visible or paused_open or radio_open

func _build_top_bar() -> void:
	_top_bar = PanelContainer.new()
	_top_bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_top_bar.offset_left = -138.0
	_top_bar.offset_right = 138.0
	_top_bar.offset_top = 10.0
	_top_bar.offset_bottom = 64.0
	_top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.apply_lite_glass(_top_bar, Color(0.045, 0.072, 0.11, 0.72), UITheme.BORDER_GLASS, 14, 1, 8)
	add_child(_top_bar)

	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 14)
	_top_bar.add_child(h)

	_score_a_lbl = UITheme.make_label("0", 25, UITheme.CYAN, HORIZONTAL_ALIGNMENT_CENTER)
	_score_a_lbl.custom_minimum_size = Vector2(46, 36)
	h.add_child(_score_a_lbl)

	var mid := VBoxContainer.new()
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	_timer_lbl = UITheme.make_label("1:55", 19, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_timer_lbl.custom_minimum_size = Vector2(92, 28)
	mid.add_child(_timer_lbl)
	h.add_child(mid)

	_score_b_lbl = UITheme.make_label("0", 25, UITheme.AMBER, HORIZONTAL_ALIGNMENT_CENTER)
	_score_b_lbl.custom_minimum_size = Vector2(46, 36)
	h.add_child(_score_b_lbl)

func _build_bottom_left() -> void:
	var box := PanelContainer.new()
	box.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	box.offset_left = 18.0
	box.offset_right = 282.0
	box.offset_top = -94.0
	box.offset_bottom = -14.0
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.apply_lite_glass(box, Color(0.045, 0.072, 0.11, 0.68), UITheme.BORDER_GLASS, 14, 1, 12)
	add_child(box)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	box.add_child(v)

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 10)
	v.add_child(row1)
	_hp_lbl = UITheme.make_label("100", 24, UITheme.GREEN)
	_hp_lbl.custom_minimum_size = Vector2(46, 26)
	row1.add_child(_hp_lbl)
	_hp_bar = _make_bar(UITheme.GREEN, 100.0)
	row1.add_child(_hp_bar)

	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 8)
	v.add_child(row2)
	_armor_lbl = UITheme.make_label("0", 12, UITheme.CYAN)
	_armor_lbl.custom_minimum_size = Vector2(102, 16)
	row2.add_child(_armor_lbl)
	_armor_bar = _make_bar(UITheme.CYAN, 100.0)
	_armor_bar.custom_minimum_size = Vector2(88, 6)
	row2.add_child(_armor_bar)

	# Glass money pill beside radar
	var mp := PanelContainer.new()
	mp.set_anchors_preset(Control.PRESET_TOP_LEFT)
	mp.offset_left = 168.0
	mp.offset_right = 278.0
	mp.offset_top = 12.0
	mp.offset_bottom = 50.0
	mp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.apply_lite_glass(mp, Color(0.08, 0.10, 0.12, 0.72), Color(1.0, 0.67, 0.22, 0.48), 11, 1, 6)
	add_child(mp)
	_money_lbl = UITheme.make_label("$800", 16, UITheme.AMBER, HORIZONTAL_ALIGNMENT_CENTER)
	mp.add_child(_money_lbl)

func _make_bar(col: Color, max_v: float) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.max_value = max_v
	pb.value = max_v
	pb.show_percentage = false
	pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pb.custom_minimum_size = Vector2(110, 8)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.0, 0.0, 0.0, 0.45)
	bg.set_corner_radius_all(4)
	var fg := StyleBoxFlat.new()
	fg.bg_color = col
	fg.set_corner_radius_all(4)
	pb.add_theme_stylebox_override("background", bg)
	pb.add_theme_stylebox_override("fill", fg)
	return pb

func _build_bottom_right() -> void:
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	panel.offset_left = -252.0
	panel.offset_right = -18.0
	panel.offset_top = -94.0
	panel.offset_bottom = -14.0
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.apply_lite_glass(panel, Color(0.045, 0.072, 0.11, 0.68), UITheme.BORDER_GLASS, 14, 1, 12)
	add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	panel.add_child(v)
	_wpn_name_lbl = UITheme.make_label("USP-S", 12, UITheme.CYAN, HORIZONTAL_ALIGNMENT_RIGHT)
	v.add_child(_wpn_name_lbl)
	var ammo_row := HBoxContainer.new()
	ammo_row.alignment = BoxContainer.ALIGNMENT_END
	ammo_row.add_theme_constant_override("separation", 6)
	v.add_child(ammo_row)
	_ammo_mag_lbl = UITheme.make_label("12", 28, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	_ammo_res_lbl = UITheme.make_label("/ 36", 15, UITheme.TEXT_MID, HORIZONTAL_ALIGNMENT_RIGHT)
	ammo_row.add_child(_ammo_mag_lbl)
	ammo_row.add_child(_ammo_res_lbl)

	# Bottom-center glass weapon slot pills + grenade cycler pill (explicit anchor offsets!)
	_slot_strip = HBoxContainer.new()
	_slot_strip.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_slot_strip.offset_left = -228.0
	_slot_strip.offset_right = 228.0
	_slot_strip.offset_top = -64.0
	_slot_strip.offset_bottom = -14.0
	_slot_strip.alignment = BoxContainer.ALIGNMENT_CENTER
	_slot_strip.add_theme_constant_override("separation", 8)
	add_child(_slot_strip)

	for slot in ["primary", "secondary", "knife"]:
		var s_key: String = str(slot)
		var b := Button.new()
		b.custom_minimum_size = Vector2(106, 48)
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UITheme.style_button(b, Color(0.055, 0.085, 0.125, 0.56), UITheme.BORDER_GLASS, Color(0.14, 0.28, 0.36, 0.88), 11, 12)
		b.pressed.connect(func():
			if is_instance_valid(player):
				player.switch_to_slot(s_key)
		)
		_slot_strip.add_child(b)
		_slot_btns[s_key] = b

	_nade_btn = Button.new()
	_nade_btn.custom_minimum_size = Vector2(78, 48)
	_nade_btn.expand_icon = true
	_nade_btn.text = "1"
	_nade_btn.visible = false
	UITheme.style_button(_nade_btn, Color(0.06, 0.16, 0.14, 0.72), UITheme.GREEN, Color(0.10, 0.26, 0.22, 0.92), 11, 13, UITheme.GREEN)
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
	var sig: String = "%d|%s" % [total, player.selected_grenade]
	if sig == _last_nade_sig:
		return
	_last_nade_sig = sig
	_nade_btn.visible = total > 0
	if total > 0:
		var ico_map: Dictionary = {"he_grenade": "w_he", "flashbang": "w_flash", "smoke_grenade": "w_smoke", "molotov": "w_molotov"}
		var ik: String = str(ico_map.get(player.selected_grenade, "w_he"))
		_nade_btn.icon = UITheme.load_icon(ik)
		_nade_btn.text = str(total)

func _build_killfeed() -> void:
	_killfeed_box = VBoxContainer.new()
	_killfeed_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_killfeed_box.offset_left = -336.0
	_killfeed_box.offset_right = -14.0
	_killfeed_box.offset_top = 66.0
	_killfeed_box.offset_bottom = 248.0
	_killfeed_box.add_theme_constant_override("separation", 6)
	_killfeed_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_killfeed_box)

func _build_radio_ui() -> void:
	_radio_btn = Button.new()
	_radio_btn.text = "TELSİZ"
	_radio_btn.icon = UITheme.load_icon("radio")
	_radio_btn.expand_icon = true
	UITheme.style_button(_radio_btn, Color(0.055, 0.095, 0.145, 0.72), Color(0.24, 0.83, 0.90, 0.45), Color(0.10, 0.24, 0.34, 0.92), 10, 12, UITheme.CYAN)
	_radio_btn.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_radio_btn.offset_left = 168.0
	_radio_btn.offset_right = 278.0
	_radio_btn.offset_top = 58.0
	_radio_btn.offset_bottom = 94.0
	_radio_btn.pressed.connect(func():
		if is_instance_valid(_radio_panel):
			_radio_panel.visible = not _radio_panel.visible
			AudioManager.play_ui("ui_click")
			_sync_modal_block()
	)
	add_child(_radio_btn)

	_radio_panel = PanelContainer.new()
	_radio_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_radio_panel.offset_left = 168.0
	_radio_panel.offset_right = 314.0
	_radio_panel.offset_top = 100.0
	_radio_panel.offset_bottom = 228.0
	_radio_panel.visible = false
	_radio_panel.z_index = 25
	UITheme.apply_lite_glass(_radio_panel, Color(0.04, 0.072, 0.112, 0.86), UITheme.CYAN, 12, 1, 8)
	add_child(_radio_panel)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 6)
	_radio_panel.add_child(rv)
	for entry in [["A'YA GİT", "A", UITheme.AMBER], ["B'YE GİT", "B", UITheme.CYAN], ["DESTEK!", "HELP", UITheme.GREEN]]:
		var lbl: String = str(entry[0])
		var cmd: String = str(entry[1])
		var col: Color = entry[2]
		var rb := Button.new()
		rb.text = lbl
		rb.custom_minimum_size = Vector2(126, 32)
		UITheme.style_button(rb, Color(0.08, 0.13, 0.19, 0.82), Color(col, 0.55), Color(0.14, 0.25, 0.34, 0.94), 8, 12, col)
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
	_spec_bar.offset_left = -168.0
	_spec_bar.offset_right = 168.0
	_spec_bar.offset_top = -114.0
	_spec_bar.offset_bottom = -64.0
	_spec_bar.visible = false
	UITheme.apply_lite_glass(_spec_bar, Color(0.04, 0.068, 0.105, 0.82), UITheme.CYAN, 14, 1, 8)
	add_child(_spec_bar)

	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 10)
	_spec_bar.add_child(h)

	var prev_b := Button.new()
	prev_b.text = "◀"
	prev_b.custom_minimum_size = Vector2(44, 34)
	UITheme.style_button(prev_b, Color(0.09, 0.15, 0.22, 0.86), UITheme.BORDER_GLASS, Color(0.15, 0.28, 0.38, 0.96), 9, 14, UITheme.CYAN)
	prev_b.pressed.connect(func():
		if is_instance_valid(player):
			player.cycle_spectator(-1)
			AudioManager.play_ui("ui_click")
	)
	h.add_child(prev_b)

	_spec_name_lbl = UITheme.make_label("İZLENİYOR", 14, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_spec_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(_spec_name_lbl)

	var next_b := Button.new()
	next_b.text = "▶"
	next_b.custom_minimum_size = Vector2(44, 34)
	UITheme.style_button(next_b, Color(0.09, 0.15, 0.22, 0.86), UITheme.BORDER_GLASS, Color(0.15, 0.28, 0.38, 0.96), 9, 14, UITheme.CYAN)
	next_b.pressed.connect(func():
		if is_instance_valid(player):
			player.cycle_spectator(1)
			AudioManager.play_ui("ui_click")
	)
	h.add_child(next_b)

	_killer_card = PanelContainer.new()
	_killer_card.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_killer_card.offset_left = -238.0
	_killer_card.offset_right = 238.0
	_killer_card.offset_top = -158.0
	_killer_card.offset_bottom = -120.0
	_killer_card.visible = false
	_killer_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.apply_lite_glass(_killer_card, Color(0.18, 0.04, 0.05, 0.82), Color(1.0, 0.34, 0.28, 0.72), 11, 1, 6)
	add_child(_killer_card)
	_killer_lbl = UITheme.make_label("", 13, Color("#ffdcd8"), HORIZONTAL_ALIGNMENT_CENTER)
	_killer_card.add_child(_killer_lbl)

func _build_banner() -> void:
	_banner_panel = PanelContainer.new()
	_banner_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_banner_panel.offset_left = -220.0
	_banner_panel.offset_right = 220.0
	_banner_panel.offset_top = 74.0
	_banner_panel.offset_bottom = 148.0
	_banner_panel.visible = false
	_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.apply_lite_glass(_banner_panel, Color(0.035, 0.06, 0.095, 0.80), UITheme.CYAN, 14, 2, 12)
	add_child(_banner_panel)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	_banner_title = UITheme.make_label("", 22, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_banner_sub = UITheme.make_label("", 13, UITheme.TEXT_MID, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(_banner_title)
	v.add_child(_banner_sub)
	_banner_panel.add_child(v)

func _build_defuse_ui() -> void:
	_defuse_panel = PanelContainer.new()
	_defuse_panel.set_anchors_preset(Control.PRESET_CENTER)
	_defuse_panel.offset_left = -145.0
	_defuse_panel.offset_right = 145.0
	_defuse_panel.offset_top = 56.0
	_defuse_panel.offset_bottom = 114.0
	_defuse_panel.visible = false
	_defuse_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.apply_lite_glass(_defuse_panel, Color(0.04, 0.075, 0.115, 0.78), UITheme.CYAN, 12, 1, 10)
	add_child(_defuse_panel)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 5)
	_defuse_panel.add_child(v)
	_defuse_lbl = UITheme.make_label("BOMBA İMHA EDİLİYOR...", 13, UITheme.CYAN, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(_defuse_lbl)
	_defuse_bar = _make_bar(UITheme.CYAN, 1.0)
	_defuse_bar.custom_minimum_size = Vector2(240, 10)
	v.add_child(_defuse_bar)

func _build_buy_panel() -> void:
	_buy_overlay = Control.new()
	_buy_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_buy_overlay.visible = false
	_buy_overlay.z_index = 40
	add_child(_buy_overlay)

	var blur_bg: ColorRect = UITheme.make_fullscreen_blur(Color(0.02, 0.036, 0.06, 0.60), 1.7)
	_buy_overlay.add_child(blur_bg)

	_buy_panel = PanelContainer.new()
	_buy_panel.set_anchors_preset(Control.PRESET_CENTER)
	_buy_panel.offset_left = -420.0
	_buy_panel.offset_right = 420.0
	_buy_panel.offset_top = -256.0
	_buy_panel.offset_bottom = 256.0
	UITheme.apply_lite_glass(_buy_panel, Color(0.048, 0.078, 0.118, 0.86), Color(0.24, 0.83, 0.90, 0.45), 18, 2, 18)
	_buy_overlay.add_child(_buy_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	_buy_panel.add_child(v)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	v.add_child(hdr)
	var title: Label = UITheme.make_label("SİLAH & EKİPMAN PAZARI", 21, UITheme.CYAN)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)
	_buy_money_lbl = UITheme.make_label("$800", 20, UITheme.AMBER)
	hdr.add_child(_buy_money_lbl)

	var quick := Button.new()
	quick.text = "HIZLI SET"
	quick.custom_minimum_size = Vector2(118, 38)
	UITheme.style_button(quick, Color(0.14, 0.34, 0.16, 0.86), UITheme.GREEN, Color(0.18, 0.46, 0.22, 0.96), 10, 13, Color.WHITE)
	quick.pressed.connect(_buy_quick_loadout)
	hdr.add_child(quick)

	var close := Button.new()
	close.text = "KAPAT ✕"
	close.custom_minimum_size = Vector2(106, 38)
	UITheme.style_button(close, Color(0.24, 0.08, 0.09, 0.78), Color(1.0, 0.35, 0.28, 0.50), Color(0.38, 0.12, 0.12, 0.94), 10, 13, Color("#ffd4cf"))
	close.pressed.connect(_toggle_buy)
	hdr.add_child(close)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	v.add_child(tabs)
	for cat in WeaponDB.CATEGORIES:
		var c_str: String = str(cat)
		var tb := Button.new()
		tb.text = c_str
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 38)
		tb.pressed.connect(func():
			AudioManager.play_ui("ui_select")
			_buy_cat = c_str
			_refresh_buy_tabs()
			_rebuild_buy_grid()
		)
		tabs.add_child(tb)
		_buy_tab_btns[c_str] = tb
	_refresh_buy_tabs()

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(scroll)
	_buy_grid = GridContainer.new()
	_buy_grid.columns = 3
	_buy_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_buy_grid.add_theme_constant_override("h_separation", 12)
	_buy_grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(_buy_grid)

func _buy_quick_loadout() -> void:
	if not is_instance_valid(mm) or not mm.can_buy_now() or not is_instance_valid(player):
		return
	mm.buy_gear("vesthelm")
	if str(player.owned_slots.get("primary", "")).is_empty():
		if mm.money >= 2900 and mm.attacking_team != player.team:
			mm.buy_weapon("m4a1_s")
		elif mm.money >= 2700:
			mm.buy_weapon("ak47")
		elif mm.money >= 1250:
			mm.buy_weapon("mp9")
	mm.buy_gear("smoke_grenade")
	mm.buy_gear("he_grenade")
	_refresh_nade_pill()
	_rebuild_buy_grid()

func _refresh_buy_tabs() -> void:
	for k in _buy_tab_btns:
		var sel: bool = (str(k) == _buy_cat)
		UITheme.style_button(
			_buy_tab_btns[k],
			Color(0.10, 0.32, 0.42, 0.88) if sel else Color(0.08, 0.12, 0.17, 0.54),
			UITheme.CYAN if sel else UITheme.BORDER_GLASS,
			Color(0.15, 0.40, 0.50, 0.94),
			10, 13, Color.WHITE if sel else UITheme.TEXT_MID
		)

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
	for c in _buy_grid.get_children():
		c.queue_free()
	var items: Array = []
	if _buy_cat == "EKİPMAN":
		for gid in WeaponDB.GEAR:
			var g: Dictionary = WeaponDB.get_gear(str(gid))
			items.append({"id": str(gid), "gear": true, "name": str(g["name"]), "price": int(g["price"]), "icon": str(g["icon"]), "dmg": 0})
	else:
		for wid in WeaponDB.BUY_ORDER:
			var w: Dictionary = WeaponDB.get_weapon(str(wid))
			if str(w.get("category", "")) == _buy_cat:
				items.append({"id": str(wid), "gear": false, "name": str(w["name"]), "price": int(w["price"]), "icon": str(w["icon"]), "dmg": int(w["damage"])})
	for it in items:
		var captured: Dictionary = it
		var item_id: String = str(captured["id"])
		var is_gear: bool = bool(captured["gear"])
		var price: int = int(captured["price"])
		var owned: bool = _is_item_owned(item_id, is_gear)
		var afford: bool = _cur_money >= price
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(252, 126)
		var bg_c: Color = Color(0.06, 0.20, 0.14, 0.72) if owned else (Color(0.09, 0.14, 0.20, 0.68) if afford else Color(0.06, 0.08, 0.11, 0.44))
		var bd_c: Color = UITheme.GREEN if owned else (Color(0.84, 0.93, 1.0, 0.26) if afford else Color(1.0, 0.32, 0.28, 0.30))
		UITheme.style_button(btn, bg_c, bd_c, Color(0.14, 0.29, 0.38, 0.90), 12, 14)
		var lay := VBoxContainer.new()
		lay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		lay.offset_left = 10.0
		lay.offset_right = -10.0
		lay.offset_top = 8.0
		lay.offset_bottom = -8.0
		lay.add_theme_constant_override("separation", 4)
		lay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(lay)
		var ico := TextureRect.new()
		var ico_path: String = str(captured["icon"])
		ico.texture = ResourceLoader.load(ico_path) if ResourceLoader.exists(ico_path) else null
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.custom_minimum_size = Vector2(124, 48)
		ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ico.modulate = Color.WHITE if (owned or afford) else Color(0.65, 0.65, 0.65, 0.65)
		lay.add_child(ico)
		var nm: Label = UITheme.make_label(str(captured["name"]), 15, Color.WHITE if (owned or afford) else UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lay.add_child(nm)
		var price_txt: String = "SAHİP ✓" if owned else ("$%d" % price)
		var price_col: Color = UITheme.GREEN if owned else (UITheme.AMBER if afford else UITheme.RED)
		var pr: Label = UITheme.make_label(price_txt, 14, price_col, HORIZONTAL_ALIGNMENT_CENTER)
		pr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lay.add_child(pr)
		var dmg: int = int(captured["dmg"])
		if dmg > 0:
			var dbar: ProgressBar = _make_bar(UITheme.CYAN if (owned or afford) else UITheme.TEXT_DIM, 115.0)
			dbar.value = minf(float(dmg), 115.0)
			dbar.custom_minimum_size = Vector2(0, 4)
			dbar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			lay.add_child(dbar)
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

	var blur_bg: ColorRect = UITheme.make_fullscreen_blur(Color(0.02, 0.036, 0.06, 0.56), 1.7)
	_score_overlay.add_child(blur_bg)

	_score_panel = PanelContainer.new()
	_score_panel.set_anchors_preset(Control.PRESET_CENTER)
	_score_panel.offset_left = -300.0
	_score_panel.offset_right = 300.0
	_score_panel.offset_top = -220.0
	_score_panel.offset_bottom = 220.0
	UITheme.apply_lite_glass(_score_panel, Color(0.048, 0.078, 0.118, 0.86), Color(0.84, 0.93, 1.0, 0.34), 18, 2, 20)
	_score_overlay.add_child(_score_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_score_panel.add_child(v)

	var hdr := HBoxContainer.new()
	v.add_child(hdr)
	var title: Label = UITheme.make_label("SKOR TABLOSU", 20, UITheme.CYAN)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)
	var close := Button.new()
	close.text = "KAPAT ✕"
	close.custom_minimum_size = Vector2(106, 36)
	UITheme.style_button(close, Color(0.24, 0.08, 0.09, 0.78), Color(1.0, 0.35, 0.28, 0.50), Color(0.38, 0.12, 0.12, 0.94), 10, 13, Color("#ffd4cf"))
	close.pressed.connect(_toggle_scoreboard)
	hdr.add_child(close)

	_score_text = RichTextLabel.new()
	_score_text.bbcode_enabled = true
	_score_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_score_text)

func _build_end_panel() -> void:
	_end_overlay = Control.new()
	_end_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_end_overlay.visible = false
	_end_overlay.z_index = 60
	add_child(_end_overlay)

	var blur_bg: ColorRect = UITheme.make_fullscreen_blur(Color(0.02, 0.032, 0.055, 0.66), 1.8)
	_end_overlay.add_child(blur_bg)

	_end_panel = PanelContainer.new()
	_end_panel.set_anchors_preset(Control.PRESET_CENTER)
	_end_panel.offset_left = -268.0
	_end_panel.offset_right = 268.0
	_end_panel.offset_top = -182.0
	_end_panel.offset_bottom = 182.0
	UITheme.apply_lite_glass(_end_panel, Color(0.048, 0.078, 0.118, 0.88), UITheme.AMBER, 20, 2, 24)
	_end_overlay.add_child(_end_panel)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 14)
	_end_panel.add_child(v)
	_end_title = UITheme.make_label("ZAFER!", 40, UITheme.CYAN, HORIZONTAL_ALIGNMENT_CENTER)
	_end_score = UITheme.make_label("7 : 3", 30, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_end_summary_lbl = UITheme.make_label("", 14, UITheme.TEXT_MID, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(_end_title)
	v.add_child(_end_score)
	v.add_child(_end_summary_lbl)
	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 12)
	v.add_child(btn_row)
	var again := Button.new()
	again.text = "TEKRAR OYNA"
	again.custom_minimum_size = Vector2(186, 50)
	UITheme.style_button(again, Color(0.10, 0.42, 0.52, 0.90), UITheme.CYAN, Color(0.14, 0.54, 0.66, 0.98), 12, 16, Color.WHITE)
	again.pressed.connect(func():
		AudioManager.stop_all_3d()
		AudioManager.play_ui("ui_confirm")
		get_tree().reload_current_scene()
	)
	btn_row.add_child(again)
	var menu := Button.new()
	menu.text = "ANA MENÜ"
	menu.custom_minimum_size = Vector2(166, 50)
	UITheme.style_button(menu, Color(0.10, 0.14, 0.20, 0.72), UITheme.BORDER_GLASS, Color(0.16, 0.24, 0.34, 0.90), 12, 16)
	menu.pressed.connect(func():
		AudioManager.stop_all_3d()
		AudioManager.play_ui("ui_back")
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	btn_row.add_child(menu)

func _build_flash() -> void:
	_flash_rect = ColorRect.new()
	_flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash_rect.color = Color(1, 1, 1, 0)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_rect.z_index = 90
	add_child(_flash_rect)

func _toggle_buy() -> void:
	if not is_instance_valid(mm) or not mm.can_buy_now():
		return
	_buy_overlay.visible = not _buy_overlay.visible
	_sync_modal_block()
	AudioManager.play_ui("ui_click")
	if not OS.has_feature("mobile"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if _buy_overlay.visible else Input.MOUSE_MODE_CAPTURED
	if _buy_overlay.visible:
		_refresh_buy_tabs()
		_rebuild_buy_grid()

func _toggle_scoreboard() -> void:
	_score_overlay.visible = not _score_overlay.visible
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
	_score_a_lbl.text = str(st["score_a"])
	_score_b_lbl.text = str(st["score_b"])
	_bomb_planted = bool(st["bomb_planted"])
	var t: int = int(ceil(maxf(float(st["timer"]), 0.0)))
	_timer_lbl.text = "%d:%02d" % [t / 60, t % 60]
	var state_str: String = str(st["state"])
	_timer_lbl.add_theme_color_override("font_color", UITheme.RED if _bomb_planted else (UITheme.AMBER if state_str == "BUY" else Color.WHITE))
	_cur_money = int(st["money"])
	_money_lbl.text = "$%d" % _cur_money
	if is_instance_valid(_buy_money_lbl):
		_buy_money_lbl.text = "$%d" % _cur_money
	_buy_btn.visible = bool(st["can_buy"])
	_alive_a = st["a_alive"]
	_alive_b = st["b_alive"]
	var defusing: bool = bool(st["defusing"])
	_defuse_panel.visible = defusing
	_defuse_bar.value = float(st["defuse_progress"])

	# Refresh weapon slot strip icons + grenade pill (cached to skip redundant StyleBox allocations)
	_refresh_slot_strip()

	if _score_overlay.visible:
		var lines: String = "[b][color=#3cd3e6]ALPHA (%d)[/color]    vs    [color=#ffab38]BRAVO (%d)[/color][/b]\n\n" % [int(st["score_a"]), int(st["score_b"])]
		var stats_dict: Dictionary = st["stats"]
		lines += "[b][color=#3cd3e6]— ALPHA TAKIMI —[/color][/b]\n"
		lines += "[color=#9fb3c4]OYUNCU             K   D   HS[/color]\n"
		for nm in stats_dict:
			var r: Dictionary = stats_dict[nm]
			if int(r["team"]) == 0:
				var is_me: bool = (str(nm) == "SEN")
				var c: String = "#3de89a" if is_me else "#d8eef8"
				lines += "[color=%s]%s%-16s%s[/color]  %2d  %2d  %2d\n" % [c, ("[b]" if is_me else ""), str(nm), ("[/b]" if is_me else ""), int(r["kills"]), int(r["deaths"]), int(r["hs"])]
		lines += "\n[b][color=#ffab38]— BRAVO TAKIMI —[/color][/b]\n"
		lines += "[color=#9fb3c4]OYUNCU             K   D   HS[/color]\n"
		for nm in stats_dict:
			var r: Dictionary = stats_dict[nm]
			if int(r["team"]) == 1:
				lines += "[color=#ffe0b0]%-16s[/color]  %2d  %2d  %2d\n" % [str(nm), int(r["kills"]), int(r["deaths"]), int(r["hs"])]
		_score_text.text = lines

func _refresh_slot_strip() -> void:
	if not is_instance_valid(player):
		return
	var p_id: String = str(player.owned_slots.get("primary", ""))
	var s_id: String = str(player.owned_slots.get("secondary", ""))
	var k_id: String = str(player.owned_slots.get("knife", ""))
	var sig: String = "%s|%s|%s|%s" % [p_id, s_id, k_id, player.active_slot]
	if sig != _last_slot_sig:
		_last_slot_sig = sig
		for slot in ["primary", "secondary", "knife"]:
			var s_key: String = str(slot)
			var b: Button = _slot_btns[s_key]
			var wid: String = str(player.owned_slots.get(s_key, ""))
			b.visible = not wid.is_empty()
			if not wid.is_empty():
				var w: Dictionary = WeaponDB.get_weapon(wid)
				var ico_path: String = str(w["icon"])
				b.icon = ResourceLoader.load(ico_path) if ResourceLoader.exists(ico_path) else null
				var active: bool = (player.active_slot == s_key)
				UITheme.style_button(
					b,
					Color(0.10, 0.28, 0.38, 0.84) if active else Color(0.055, 0.085, 0.125, 0.52),
					UITheme.CYAN if active else UITheme.BORDER_GLASS,
					Color(0.16, 0.34, 0.44, 0.92),
					11, 11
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
	var hc: Color = UITheme.GREEN if hp > 55 else (UITheme.AMBER if hp > 28 else UITheme.RED)
	_hp_lbl.add_theme_color_override("font_color", hc)
	_last_armor_val = arm
	_last_helm_val = helm
	_refresh_armor_label()
	_armor_bar.value = arm

func _on_weapon_state(w_id: String, mag: int, res: int, scope_lv: int, reloading: bool) -> void:
	_cur_weapon_id = w_id
	_scope_level = scope_lv
	var w: Dictionary = WeaponDB.get_weapon(w_id)
	var max_mag: int = maxi(int(w.get("mag", 1)), 1)
	_wpn_name_lbl.text = str(w.get("name", w_id.to_upper())) + ("  [DOLDUR]" if reloading else "")
	_ammo_mag_lbl.text = "∞" if w_id == "knife" else str(mag)
	var low_ammo: bool = (w_id != "knife" and float(mag) <= float(max_mag) * 0.25)
	_ammo_mag_lbl.add_theme_color_override("font_color", UITheme.RED if low_ammo else Color.WHITE)
	_ammo_res_lbl.text = "" if w_id == "knife" else "/ %d" % res
	_refresh_slot_strip()
	touch_controls.visible = true

func _on_hit(is_hs: bool, is_kill: bool, dmg: int, hit_pos: Vector3) -> void:
	_hit_timer = 0.24 if is_kill else 0.16
	_hit_is_hs = is_hs
	_hit_is_kill = is_kill
	if is_kill:
		_kill_icon_timer = 0.72
		_kill_icon_hs = is_hs
	if dmg > 0:
		var p_txt: String = ("-%d HS" % dmg) if is_hs else ("-%d" % dmg)
		var p_col: Color = Color("#ffcf56") if is_hs else (Color("#ff5442") if is_kill else Color.WHITE)
		_dmg_popups.append({"pos": hit_pos + Vector3.UP * 0.22, "text": p_txt, "col": p_col, "life": 0.65})
		if _dmg_popups.size() > 8:
			_dmg_popups.pop_front()

func _on_damaged(attacker_pos: Vector3, amt: int) -> void:
	if not is_instance_valid(player):
		return
	var to_a: Vector3 = attacker_pos - player.global_position
	to_a.y = 0.0
	var local_dir: Vector3 = player.global_basis.inverse() * to_a
	_dmg_angle = atan2(local_dir.x, -local_dir.z)
	_dmg_arc_timer = 0.65
	_dmg_vignette_alpha = minf(_dmg_vignette_alpha + clampf(float(amt) / 55.0, 0.22, 0.55), 0.72)

func _on_killfeed(k_name: String, k_team: int, v_name: String, v_team: int, w_id: String, is_hs: bool) -> void:
	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var border: Color = UITheme.AMBER if is_hs else UITheme.BORDER_GLASS
	UITheme.apply_lite_glass(pill, Color(0.035, 0.06, 0.095, 0.72), border, 9, 1, 6)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_END
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 6)
	pill.add_child(h)
	h.add_child(UITheme.make_label(k_name, 12, UITheme.CYAN if k_team == 0 else UITheme.AMBER))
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
		tr.texture = ResourceLoader.load(ico_path)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.custom_minimum_size = Vector2(36, 16)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(tr)
	if is_hs:
		var hs_tr := TextureRect.new()
		hs_tr.texture = _hs_icon
		hs_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		hs_tr.custom_minimum_size = Vector2(16, 16)
		hs_tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(hs_tr)
	h.add_child(UITheme.make_label(v_name, 12, UITheme.CYAN if v_team == 0 else UITheme.AMBER))
	_killfeed_box.add_child(pill)
	while _killfeed_box.get_child_count() > 4:
		_killfeed_box.get_child(0).queue_free()
	get_tree().create_timer(5.5).timeout.connect(func():
		if is_instance_valid(pill):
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

func _on_match_over(won: bool, sa: int, sb: int) -> void:
	_end_title.text = "ZAFER!" if won else "MAĞLUBİYET"
	var col: Color = UITheme.CYAN if won else UITheme.RED
	_end_title.add_theme_color_override("font_color", col)
	var style: StyleBoxFlat = _end_panel.get_theme_stylebox("panel") as StyleBoxFlat
	if style != null:
		style.border_color = col
	_end_score.text = "%d  :  %d" % [sa, sb]
	if is_instance_valid(_end_summary_lbl) and is_instance_valid(mm):
		var sum: Dictionary = mm.get_match_summary()
		_end_summary_lbl.text = "MVP: %s  •  Skorun: %d/%d (%d HS)  •  +%d CR" % [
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
	if _banner_timer > 0.0:
		_banner_timer -= delta
		if _banner_timer <= 0.0:
			_banner_panel.visible = false
	_hit_timer = maxf(_hit_timer - delta, 0.0)
	_kill_icon_timer = maxf(_kill_icon_timer - delta, 0.0)
	_dmg_arc_timer = maxf(_dmg_arc_timer - delta, 0.0)
	_dmg_vignette_alpha = maxf(_dmg_vignette_alpha - delta * 1.15, 0.0)
	for i in range(_dmg_popups.size() - 1, -1, -1):
		var pop: Dictionary = _dmg_popups[i]
		pop["life"] = float(pop["life"]) - delta
		pop["pos"] = (pop["pos"] as Vector3) + Vector3.UP * (0.95 * delta)
		if float(pop["life"]) <= 0.0:
			_dmg_popups.remove_at(i)
	if is_instance_valid(player):
		if is_instance_valid(_callout_lbl) and is_instance_valid(mm) and is_instance_valid(mm.map_node):
			_callout_lbl.text = mm.map_node.get_callout_name(player.global_position)
		var spectating: bool = player._spectating
		if is_instance_valid(_spec_bar):
			_spec_bar.visible = spectating and not _end_overlay.visible
			if _spec_bar.visible and is_instance_valid(_spec_name_lbl):
				_spec_name_lbl.text = "İZLENİYOR: %s" % player.get_spectator_name()
		if is_instance_valid(_killer_card) and is_instance_valid(mm):
			var ki: Dictionary = mm.last_killer_info
			var show_k: bool = spectating and not _end_overlay.visible and not ki.is_empty()
			_killer_card.visible = show_k
			if show_k and is_instance_valid(_killer_lbl):
				var kw_id: String = str(ki.get("weapon", ""))
				var kw_name: String = str(WeaponDB.get_weapon(kw_id).get("name", ""))
				if kw_name.is_empty():
					kw_name = "C4 PATLAMASI" if kw_id == "c4" else ("Molotov" if kw_id == "molotov" else ("El Bombası" if kw_id == "he_grenade" else kw_id.to_upper()))
				var hs_tag: String = " [HS]" if bool(ki.get("is_hs", false)) else ""
				_killer_lbl.text = "SENİ VURAN: %s  •  %s%s  •  Kalan Can: %d HP" % [str(ki.get("name", "RAKİP")), kw_name, hs_tag, int(ki.get("hp_left", 0))]
		if is_instance_valid(_slot_strip):
			_slot_strip.visible = not spectating
		if is_instance_valid(_radio_btn):
			_radio_btn.visible = not spectating and not _end_overlay.visible
		if spectating and is_instance_valid(_radio_panel) and _radio_panel.visible:
			_radio_panel.visible = false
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
				tb_sb.bg_color = Color(0.18, 0.04, 0.04, 0.74)
				tb_sb.border_color = Color(1.0, 0.25, 0.22, pulse)
				tb_sb.set_border_width_all(2)
			else:
				tb_sb.bg_color = Color(0.045, 0.072, 0.11, 0.72)
				tb_sb.border_color = UITheme.BORDER_GLASS
				tb_sb.set_border_width_all(1)
	if is_instance_valid(_flash_rect) and is_instance_valid(player):
		_flash_rect.color = Color(1, 1, 1, clampf(player._flash_alpha, 0.0, 1.0))
	queue_redraw()

func _draw() -> void:
	var vs: Vector2 = get_viewport_rect().size
	var center: Vector2 = vs * 0.5

	# 1. AWP Full-Screen Sniper Scope Overlay
	if _scope_level > 0:
		var r: float = minf(vs.x, vs.y) * 0.44
		draw_rect(Rect2(0, 0, vs.x, center.y - r), Color.BLACK)
		draw_rect(Rect2(0, center.y + r, vs.x, vs.y - (center.y + r)), Color.BLACK)
		draw_rect(Rect2(0, 0, center.x - r, vs.y), Color.BLACK)
		draw_rect(Rect2(center.x + r, 0, vs.x - (center.x + r), vs.y), Color.BLACK)
		draw_arc(center, r, 0, TAU, 72, Color.BLACK, 24.0)
		draw_arc(center, r, 0, TAU, 72, Color(0.2, 0.9, 1.0, 0.35), 2.0)
		draw_line(Vector2(center.x - r, center.y), Vector2(center.x + r, center.y), Color(0, 0, 0, 0.9), 2.0)
		draw_line(Vector2(center.x, center.y - r), Vector2(center.x, center.y + r), Color(0, 0, 0, 0.9), 2.0)
		for i in range(-4, 5):
			if i == 0:
				continue
			var off: float = float(i) * (r * 0.16)
			draw_line(Vector2(center.x + off, center.y - 6), Vector2(center.x + off, center.y + 6), Color(0, 0, 0, 0.85), 1.5)
			draw_line(Vector2(center.x - 6, center.y + off), Vector2(center.x + 6, center.y + off), Color(0, 0, 0, 0.85), 1.5)
		draw_circle(center, 3.0, Color("#ff3b30"))
	else:
		# 2. Crisp Customizable Dynamic Crosshair
		var c_col: Color = GameSettings.crosshair_color if is_instance_valid(GameSettings) else Color("#3de89a")
		var c_sz: float = GameSettings.crosshair_size if is_instance_valid(GameSettings) else 7.0
		var c_gap: float = (GameSettings.crosshair_gap if is_instance_valid(GameSettings) else 4.5) + (_bloom * 7.5 if GameSettings.crosshair_dynamic else 0.0)
		var c_th: float = GameSettings.crosshair_thickness if is_instance_valid(GameSettings) else 2.0
		for d in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
			draw_line(center + d * c_gap, center + d * (c_gap + c_sz), Color(0, 0, 0, 0.7), c_th + 1.8)
			draw_line(center + d * c_gap, center + d * (c_gap + c_sz), c_col, c_th)
		if GameSettings.crosshair_dot:
			draw_circle(center, 2.2, Color(0, 0, 0, 0.75))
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
			draw_rect(Rect2(bx, by, 84.0 * rp, 5.0), UITheme.CYAN, true)

	# 4. Directional Damage Arc
	if _dmg_arc_timer > 0.0:
		var da: float = clampf(_dmg_arc_timer / 0.65, 0.0, 1.0)
		var ang: float = _dmg_angle - PI * 0.5
		draw_arc(center, 78.0, ang - 0.42, ang + 0.42, 18, Color(1.0, 0.24, 0.18, da * 0.85), 5.0)

	var hud_vis: int = GameSettings.hud_visibility if is_instance_valid(GameSettings) else 2
	# 4b. Low-HP / Damage red vignette + 3D Objective/Teammate markers + floating damage popups
	_draw_vignette(vs)
	if hud_vis >= 2:
		_draw_world_markers(vs)
		_draw_dmg_popups()

	# 5. Live Top-Left Tactical Radar Minimap (drawn inside lite-glass frame)
	if hud_vis >= 1:
		_draw_radar(Rect2(16, 14, 138, 138))

	# 6. Alive team pips flanking top scorebar
	if hud_vis >= 1:
		for i in range(_alive_a.size()):
			var px: float = center.x - 160.0 - float(i) * 15.0
			draw_rect(Rect2(px, 29, 10, 14), UITheme.CYAN if bool(_alive_a[i]) else Color(0.25, 0.32, 0.38, 0.40))
		for i in range(_alive_b.size()):
			var px: float = center.x + 150.0 + float(i) * 15.0
			draw_rect(Rect2(px, 29, 10, 14), UITheme.AMBER if bool(_alive_b[i]) else Color(0.32, 0.28, 0.25, 0.40))

func _draw_radar(rect: Rect2) -> void:
	if _radar_data.is_empty():
		return
	var b: Rect2 = _radar_data["bounds"]
	var map_to_ui := func(wp: Vector3) -> Vector2:
		var nx: float = (wp.x - b.position.x) / b.size.x
		var nz: float = (wp.z - b.position.y) / b.size.y
		return rect.position + Vector2(clampf(nx, 0.0, 1.0), clampf(nz, 0.0, 1.0)) * rect.size

	var map_xz := func(wp: Vector2) -> Vector2:
		var nx: float = (wp.x - b.position.x) / b.size.x
		var nz: float = (wp.y - b.position.y) / b.size.y
		return rect.position + Vector2(clampf(nx, 0.0, 1.0), clampf(nz, 0.0, 1.0)) * rect.size

	# Elevated floor decks, ramps & stairs blueprint layer
	var floors: Array = _radar_data.get("floors", [])
	for fl in floors:
		var fdict: Dictionary = fl
		var fpoly: PackedVector2Array = fdict["poly"]
		if fpoly.size() >= 3:
			var ui_pts := PackedVector2Array()
			for pt in fpoly:
				ui_pts.append(map_xz.call(pt))
			draw_colored_polygon(ui_pts, fdict["color"])

	# Axis-aligned walls
	var walls: Array = _radar_data["walls"]
	for wr in walls:
		var r: Rect2 = wr
		var p1: Vector2 = rect.position + Vector2((r.position.x - b.position.x) / b.size.x, (r.position.y - b.position.y) / b.size.y) * rect.size
		var sz: Vector2 = Vector2(r.size.x / b.size.x, r.size.y / b.size.y) * rect.size
		var clipped: Rect2 = Rect2(p1, sz).intersection(rect)
		if clipped.size.x > 0.2 and clipped.size.y > 0.2:
			draw_rect(clipped, Color(0.68, 0.80, 0.90, 0.58), true)

	# Angled walls & buildings (Banana, Long corner, diagonal cover)
	var polys: Array = _radar_data.get("polys", [])
	for pl in polys:
		var poly: PackedVector2Array = pl
		if poly.size() >= 3:
			var ui_poly := PackedVector2Array()
			for pt in poly:
				ui_poly.append(map_xz.call(pt))
			draw_colored_polygon(ui_poly, Color(0.68, 0.80, 0.90, 0.60))

	# A / B site badges
	var sites: Dictionary = _radar_data["sites"]
	for sk in sites:
		var sp: Vector2 = map_to_ui.call(sites[sk])
		var sc: Color = UITheme.AMBER if str(sk) == "A" else UITheme.CYAN
		draw_circle(sp, 6.5, Color(sc, 0.35))
		draw_string(ThemeDB.fallback_font, sp + Vector2(-4, 4), str(sk), HORIZONTAL_ALIGNMENT_CENTER, -1, 11, sc)

	# Teammates & spotted enemies
	if is_instance_valid(mm):
		for bot in mm.bots:
			if not is_instance_valid(bot) or not bot.is_alive():
				continue
			if bot.team == 0:
				draw_circle(map_to_ui.call(bot.global_position), 3.6, UITheme.CYAN)
			elif bot.is_spotted():
				draw_circle(map_to_ui.call(bot.global_position), 3.8, UITheme.RED)
		if mm.bomb_planted:
			var bp: Vector2 = map_to_ui.call(mm.bomb_pos)
			var pulse_t: float = fmod(Time.get_ticks_msec() * 0.0022, 1.0)
			draw_arc(bp, 4.0 + pulse_t * 9.0, 0.0, TAU, 16, Color(1.0, 0.25, 0.20, 1.0 - pulse_t), 1.6)
			draw_circle(bp, 4.4, Color("#ff3b30"))
		elif mm.bomb_dropped:
			var dp: Vector2 = map_to_ui.call(mm.dropped_bomb_pos)
			var dp_t: float = 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.01)
			draw_rect(Rect2(dp - Vector2(4.2, 4.2), Vector2(8.4, 8.4)), Color(1.0, 0.67, 0.22, dp_t), true)
			draw_rect(Rect2(dp - Vector2(4.5, 4.5), Vector2(9.0, 9.0)), Color.WHITE, false, 1.0)

	# Active Molotov fire pools on tactical radar
	for fz in get_tree().get_nodes_in_group("fire_zones"):
		if is_instance_valid(fz) and fz is Node3D:
			var fp: Vector2 = map_to_ui.call((fz as Node3D).global_position)
			draw_circle(fp, 5.2, Color(1.0, 0.42, 0.12, 0.52))
			draw_arc(fp, 5.2, 0.0, TAU, 12, Color(1.0, 0.72, 0.22, 0.80), 1.0)

	# Player position + facing cone
	if is_instance_valid(player) and player.is_alive():
		var pp: Vector2 = map_to_ui.call(player.global_position)
		var fwd: Vector3 = -player.global_basis.z
		var f2: Vector2 = Vector2(fwd.x, fwd.z).normalized()
		draw_line(pp, pp + f2 * 13.0, Color(0.24, 0.91, 0.60, 0.90), 2.0)
		draw_circle(pp, 4.2, UITheme.GREEN)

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
	var font: Font = ThemeDB.fallback_font
	var cam_p: Vector3 = cam.global_position

	# Bombsite A / B 3D markers (in 5v5 / 2v2 when bomb not planted)
	if (mm.mode == "5v5" or mm.mode == "2v2") and not mm.bomb_planted and is_instance_valid(mm.map_node):
		var sites: Dictionary = mm.map_node.get_bombsite_positions()
		for sk in sites:
			var sp_world: Vector3 = (sites[sk] as Vector3) + Vector3.UP * 2.2
			var dist: float = cam_p.distance_to(sp_world)
			if dist < 6.5:
				continue
			var pr: Dictionary = _project_marker(cam, sp_world, vs)
			var pt: Vector2 = pr["pos"]
			var col: Color = UITheme.AMBER if str(sk) == "A" else UITheme.CYAN
			var diam := PackedVector2Array([pt + Vector2(0, -13), pt + Vector2(13, 0), pt + Vector2(0, 13), pt + Vector2(-13, 0)])
			draw_colored_polygon(diam, Color(0.03, 0.06, 0.10, 0.72))
			draw_polyline(PackedVector2Array([diam[0], diam[1], diam[2], diam[3], diam[0]]), Color(col, 0.85), 1.6)
			draw_string(font, pt + Vector2(-4, 4), str(sk), HORIZONTAL_ALIGNMENT_CENTER, -1, 12, col)

	# Planted C4 / Dropped C4 3D beacon
	if mm.bomb_planted:
		var bp_w: Vector3 = mm.bomb_pos + Vector3.UP * 1.15
		var pr_b: Dictionary = _project_marker(cam, bp_w, vs)
		var pt_b: Vector2 = pr_b["pos"]
		var pulse: float = 0.60 + 0.40 * sin(Time.get_ticks_msec() * 0.012)
		var bcol := Color(1.0, 0.25, 0.22, pulse)
		draw_circle(pt_b, 15.0, Color(0.24, 0.04, 0.04, 0.80))
		draw_arc(pt_b, 15.0, 0.0, TAU, 18, bcol, 2.2)
		draw_string(font, pt_b + Vector2(-9, 4), "C4", HORIZONTAL_ALIGNMENT_CENTER, -1, 11, Color("#ffd4cf"))
	elif mm.bomb_dropped:
		var dp_w: Vector3 = mm.dropped_bomb_pos + Vector3.UP * 0.85
		var pr_d: Dictionary = _project_marker(cam, dp_w, vs)
		var pt_d: Vector2 = pr_d["pos"]
		draw_circle(pt_d, 13.0, Color(0.18, 0.12, 0.02, 0.82))
		draw_arc(pt_d, 13.0, 0.0, TAU, 16, UITheme.AMBER, 2.0)
		draw_string(font, pt_d + Vector2(-8, 4), "C4", HORIZONTAL_ALIGNMENT_CENTER, -1, 11, UITheme.AMBER)

	# Allied teammates floating chevron + name + mini HP bar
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
		draw_string(font, spt + Vector2(-20, -6), b.bot_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.24, 0.83, 0.90, al))
		var hpr: float = clampf(float(b.health) / 100.0, 0.0, 1.0)
		draw_rect(Rect2(spt.x - 18, spt.y - 3, 36, 4), Color(0, 0, 0, 0.55 * al), true)
		draw_rect(Rect2(spt.x - 17, spt.y - 2, 34.0 * hpr, 2), Color(0.24, 0.91, 0.60, al), true)

func _draw_dmg_popups() -> void:
	if _dmg_popups.is_empty() or not is_instance_valid(player) or not is_instance_valid(player.camera):
		return
	var cam: Camera3D = player.camera
	var font: Font = ThemeDB.fallback_font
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

