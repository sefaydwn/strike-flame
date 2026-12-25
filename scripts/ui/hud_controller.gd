extends Control
class_name HUDController
## Modern CS2 Panorama / Standoff 2 frosted-glass combat HUD:
## - Glass-framed live top-left radar minimap (walls, A/B sites, player cone, allies, spotted enemies, C4)
## - Glass top-center match scorebar with alive team pips + pulsing bomb timer
## - Glass top-right fading killfeed pills with weapon icons & headshot badges
## - Dynamic customizable crosshair + hitmarker X + directional damage arc
## - Full-screen AWP dual-stage sniper scope overlay
## - Glass bottom-left HP/Armor/Helmet segmented bars + money badge
## - Glass bottom-right ammo readout & center weapon slot strip
## - Fullscreen blurred Buy Market modal + Scoreboard + animated Round/Match End banners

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
var _killfeed_box: VBoxContainer
var _banner_panel: PanelContainer
var _banner_title: Label
var _banner_sub: Label
var _banner_timer: float = 0.0
var _banner_tween: Tween
var _hit_timer: float = 0.0
var _hit_is_hs: bool = false
var _hit_is_kill: bool = false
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
var _alive_a: Array = []
var _alive_b: Array = []
var _bomb_planted: bool = false
var _pause_menu: Control
var _cur_weapon_id: String = "usp_s"
var _cur_money: int = 800

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	touch_controls = TouchControls.new()
	add_child(touch_controls)

	_build_radar_bg()
	_build_top_bar()
	_build_bottom_left()
	_build_bottom_right()
	_build_killfeed()
	_build_banner()
	_build_defuse_ui()
	_build_buy_panel()
	_build_scoreboard()
	_build_end_panel()
	_build_flash()

	# Quick top-right frosted-glass action buttons (Market, Score, Pause)
	var pause_btn: Button = _make_top_icon_btn("pause", -60.0, -14.0, 12.0, 56.0, func(): _toggle_pause())
	add_child(pause_btn)
	var sb_btn: Button = _make_top_icon_btn("scoreboard", -114.0, -68.0, 12.0, 56.0, func(): _toggle_scoreboard())
	add_child(sb_btn)
	_buy_btn = Button.new()
	_buy_btn.text = "MARKET"
	_buy_btn.icon = UITheme.load_icon("buy")
	_buy_btn.expand_icon = true
	UITheme.style_button(_buy_btn, Color(0.18, 0.14, 0.06, 0.80), UITheme.AMBER, Color(0.28, 0.21, 0.09, 0.94), 11, 13, UITheme.AMBER)
	_buy_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_buy_btn.offset_left = -252.0
	_buy_btn.offset_right = -122.0
	_buy_btn.offset_top = 12.0
	_buy_btn.offset_bottom = 56.0
	_buy_btn.pressed.connect(_toggle_buy)
	add_child(_buy_btn)

func _build_radar_bg() -> void:
	var rbg := PanelContainer.new()
	rbg.set_anchors_preset(Control.PRESET_TOP_LEFT)
	rbg.offset_left = 14.0
	rbg.offset_top = 12.0
	rbg.offset_right = 156.0
	rbg.offset_bottom = 154.0
	rbg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.apply_lite_glass(rbg, Color(0.032, 0.056, 0.088, 0.68), Color(0.24, 0.83, 0.90, 0.50), 12, 1, 0)
	add_child(rbg)

func _make_top_icon_btn(icon_key: String, l: float, r: float, t: float, bt: float, cb: Callable) -> Button:
	var b := Button.new()
	b.icon = UITheme.load_icon(icon_key)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.expand_icon = true
	UITheme.style_button(b, Color(0.055, 0.085, 0.125, 0.68), UITheme.BORDER_GLASS, Color(0.14, 0.24, 0.34, 0.90), 11, 12)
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
			if not OS.has_feature("mobile"):
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif _score_overlay.visible:
			_score_overlay.visible = false
		else:
			_toggle_pause()

func _build_top_bar() -> void:
	_top_bar = PanelContainer.new()
	_top_bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_top_bar.offset_left = -138.0
	_top_bar.offset_right = 138.0
	_top_bar.offset_top = 10.0
	_top_bar.offset_bottom = 64.0
	_top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.apply_lite_glass(_top_bar, Color(0.045, 0.072, 0.11, 0.68), UITheme.BORDER_GLASS, 14, 1, 8)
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
	box.offset_right = 262.0
	box.offset_top = -94.0
	box.offset_bottom = -14.0
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.apply_lite_glass(box, Color(0.045, 0.072, 0.11, 0.66), UITheme.BORDER_GLASS, 14, 1, 12)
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
	row2.add_theme_constant_override("separation", 10)
	v.add_child(row2)
	_armor_lbl = UITheme.make_label("0", 13, UITheme.CYAN)
	_armor_lbl.custom_minimum_size = Vector2(46, 16)
	row2.add_child(_armor_lbl)
	_armor_bar = _make_bar(UITheme.CYAN, 100.0)
	_armor_bar.custom_minimum_size = Vector2(100, 6)
	row2.add_child(_armor_bar)

	# Glass money pill beside radar
	var mp := PanelContainer.new()
	mp.set_anchors_preset(Control.PRESET_TOP_LEFT)
	mp.offset_left = 168.0
	mp.offset_right = 278.0
	mp.offset_top = 12.0
	mp.offset_bottom = 50.0
	mp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.apply_lite_glass(mp, Color(0.08, 0.10, 0.12, 0.68), Color(1.0, 0.67, 0.22, 0.48), 11, 1, 6)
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
	UITheme.apply_lite_glass(panel, Color(0.045, 0.072, 0.11, 0.66), UITheme.BORDER_GLASS, 14, 1, 12)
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

	# Bottom-center glass weapon slot pills (tap to switch!)
	var strip := HBoxContainer.new()
	strip.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	strip.position = Vector2(-180, -68)
	strip.size = Vector2(360, 50)
	strip.alignment = BoxContainer.ALIGNMENT_CENTER
	strip.add_theme_constant_override("separation", 8)
	add_child(strip)

	for slot in ["primary", "secondary", "knife"]:
		var s_key: String = str(slot)
		var b := Button.new()
		b.custom_minimum_size = Vector2(110, 48)
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UITheme.style_button(b, Color(0.055, 0.085, 0.125, 0.50), UITheme.BORDER_GLASS, Color(0.14, 0.28, 0.36, 0.84), 11, 12)
		b.pressed.connect(func():
			if is_instance_valid(player):
				player.switch_to_slot(s_key)
		)
		strip.add_child(b)
		_slot_btns[s_key] = b

func _build_killfeed() -> void:
	_killfeed_box = VBoxContainer.new()
	_killfeed_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_killfeed_box.position = Vector2(-334, 70)
	_killfeed_box.size = Vector2(318, 178)
	_killfeed_box.add_theme_constant_override("separation", 6)
	_killfeed_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_killfeed_box)

func _build_banner() -> void:
	_banner_panel = PanelContainer.new()
	_banner_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_banner_panel.position = Vector2(-220, 92)
	_banner_panel.size = Vector2(440, 76)
	_banner_panel.visible = false
	_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.apply_glass_panel(_banner_panel, Color(0.035, 0.06, 0.095, 0.68), UITheme.CYAN, 15, 2, 12, 3.0, 0.12)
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
	_defuse_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_defuse_panel.position = Vector2(-145, 58)
	_defuse_panel.size = Vector2(290, 56)
	_defuse_panel.visible = false
	_defuse_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.apply_glass_panel(_defuse_panel, Color(0.04, 0.075, 0.115, 0.66), UITheme.CYAN, 12, 1, 10, 2.8, 0.09)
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

	var blur_bg: ColorRect = UITheme.make_fullscreen_blur(Color(0.02, 0.036, 0.06, 0.58), 1.9)
	_buy_overlay.add_child(blur_bg)

	_buy_panel = PanelContainer.new()
	_buy_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_buy_panel.position = Vector2(-430, -252)
	_buy_panel.size = Vector2(860, 504)
	UITheme.apply_glass_panel(_buy_panel, Color(0.048, 0.078, 0.118, 0.66), Color(0.24, 0.83, 0.90, 0.36), 20, 2, 20, 3.0, 0.10)
	_buy_overlay.add_child(_buy_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	_buy_panel.add_child(v)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 14)
	v.add_child(hdr)
	var title := UITheme.make_label("SİLAH & EKİPMAN PAZARI", 22, UITheme.CYAN)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)
	_buy_money_lbl = UITheme.make_label("$800", 20, UITheme.AMBER)
	hdr.add_child(_buy_money_lbl)
	var close := Button.new()
	close.text = "KAPAT ✕"
	close.custom_minimum_size = Vector2(108, 38)
	UITheme.style_button(close, Color(0.24, 0.08, 0.09, 0.66), Color(1.0, 0.35, 0.28, 0.45), Color(0.38, 0.12, 0.12, 0.88), 10, 13, Color("#ffd4cf"))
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

func _refresh_buy_tabs() -> void:
	for k in _buy_tab_btns:
		var sel: bool = (str(k) == _buy_cat)
		UITheme.style_button(
			_buy_tab_btns[k],
			Color(0.10, 0.32, 0.42, 0.80) if sel else Color(0.08, 0.12, 0.17, 0.44),
			UITheme.CYAN if sel else UITheme.BORDER_GLASS,
			Color(0.15, 0.40, 0.50, 0.90),
			10, 13, Color.WHITE if sel else UITheme.TEXT_MID
		)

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
		var price: int = int(captured["price"])
		var afford: bool = _cur_money >= price
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(252, 126)
		var bg_c: Color = Color(0.09, 0.14, 0.20, 0.58) if afford else Color(0.06, 0.08, 0.11, 0.38)
		var bd_c: Color = Color(0.84, 0.93, 1.0, 0.24) if afford else Color(1.0, 0.32, 0.28, 0.25)
		UITheme.style_button(btn, bg_c, bd_c, Color(0.14, 0.29, 0.38, 0.86), 12, 14)
		var lay := VBoxContainer.new()
		lay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		lay.offset_left = 10
		lay.offset_right = -10
		lay.offset_top = 8
		lay.offset_bottom = -8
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
		ico.modulate = Color.WHITE if afford else Color(0.65, 0.65, 0.65, 0.65)
		lay.add_child(ico)
		var nm := UITheme.make_label(str(captured["name"]), 15, Color.WHITE if afford else UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lay.add_child(nm)
		var pr := UITheme.make_label("$%d" % price, 15, UITheme.AMBER if afford else UITheme.RED, HORIZONTAL_ALIGNMENT_CENTER)
		pr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lay.add_child(pr)
		var dmg: int = int(captured["dmg"])
		if dmg > 0:
			var dbar: ProgressBar = _make_bar(UITheme.CYAN if afford else UITheme.TEXT_DIM, 115.0)
			dbar.value = minf(float(dmg), 115.0)
			dbar.custom_minimum_size = Vector2(0, 4)
			dbar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			lay.add_child(dbar)
		btn.pressed.connect(func():
			if not is_instance_valid(mm):
				return
			if bool(captured["gear"]):
				mm.buy_gear(str(captured["id"]))
			else:
				mm.buy_weapon(str(captured["id"]))
		)
		_buy_grid.add_child(btn)

func _build_scoreboard() -> void:
	_score_overlay = Control.new()
	_score_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_score_overlay.visible = false
	_score_overlay.z_index = 45
	add_child(_score_overlay)

	var blur_bg: ColorRect = UITheme.make_fullscreen_blur(Color(0.02, 0.036, 0.06, 0.50), 1.8)
	_score_overlay.add_child(blur_bg)

	_score_panel = PanelContainer.new()
	_score_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_score_panel.position = Vector2(-276, -218)
	_score_panel.size = Vector2(552, 436)
	UITheme.apply_glass_panel(_score_panel, Color(0.048, 0.078, 0.118, 0.68), Color(0.84, 0.93, 1.0, 0.28), 18, 2, 20, 3.0, 0.10)
	_score_overlay.add_child(_score_panel)
	_score_text = RichTextLabel.new()
	_score_text.bbcode_enabled = true
	_score_panel.add_child(_score_text)

func _build_end_panel() -> void:
	_end_overlay = Control.new()
	_end_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_end_overlay.visible = false
	_end_overlay.z_index = 60
	add_child(_end_overlay)

	var blur_bg: ColorRect = UITheme.make_fullscreen_blur(Color(0.02, 0.032, 0.055, 0.64), 2.0)
	_end_overlay.add_child(blur_bg)

	_end_panel = PanelContainer.new()
	_end_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_end_panel.position = Vector2(-240, -158)
	_end_panel.size = Vector2(480, 316)
	UITheme.apply_glass_panel(_end_panel, Color(0.048, 0.078, 0.118, 0.72), UITheme.AMBER, 20, 2, 24, 3.2, 0.12)
	_end_overlay.add_child(_end_panel)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 16)
	_end_panel.add_child(v)
	_end_title = UITheme.make_label("ZAFER!", 40, UITheme.CYAN, HORIZONTAL_ALIGNMENT_CENTER)
	_end_score = UITheme.make_label("7 : 3", 30, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(_end_title)
	v.add_child(_end_score)
	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 12)
	v.add_child(btn_row)
	var again := Button.new()
	again.text = "TEKRAR OYNA"
	again.custom_minimum_size = Vector2(186, 50)
	UITheme.style_button(again, Color(0.10, 0.42, 0.52, 0.85), UITheme.CYAN, Color(0.14, 0.54, 0.66, 0.96), 12, 16, Color.WHITE)
	again.pressed.connect(func(): get_tree().reload_current_scene())
	btn_row.add_child(again)
	var menu := Button.new()
	menu.text = "ANA MENÜ"
	menu.custom_minimum_size = Vector2(166, 50)
	UITheme.style_button(menu, Color(0.10, 0.14, 0.20, 0.66), UITheme.BORDER_GLASS, Color(0.16, 0.24, 0.34, 0.86), 12, 16)
	menu.pressed.connect(func():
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
	AudioManager.play_ui("ui_click")
	if not OS.has_feature("mobile"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if _buy_overlay.visible else Input.MOUSE_MODE_CAPTURED
	if _buy_overlay.visible:
		_refresh_buy_tabs()
		_rebuild_buy_grid()

func _toggle_scoreboard() -> void:
	_score_overlay.visible = not _score_overlay.visible
	AudioManager.play_ui("ui_click")

func _toggle_pause() -> void:
	if is_instance_valid(_pause_menu):
		var show_p: bool = not _pause_menu.visible
		_pause_menu.visible = show_p
		get_tree().paused = show_p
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

	# Refresh weapon slot strip icons
	if is_instance_valid(player):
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
					Color(0.10, 0.28, 0.38, 0.78) if active else Color(0.055, 0.085, 0.125, 0.46),
					UITheme.CYAN if active else UITheme.BORDER_GLASS,
					Color(0.16, 0.34, 0.44, 0.90),
					11, 11
				)

	if _score_overlay.visible:
		var lines: String = "[b][color=#3cd3e6]ALPHA (%d)[/color]  vs  [color=#ffab38]BRAVO (%d)[/color][/b]\n\n" % [int(st["score_a"]), int(st["score_b"])]
		lines += "[color=#9fb3c4]OYUNCU             K   D   HS[/color]\n"
		var stats_dict: Dictionary = st["stats"]
		for nm in stats_dict:
			var r: Dictionary = stats_dict[nm]
			var c: String = "#3cd3e6" if int(r["team"]) == 0 else "#ffab38"
			lines += "[color=%s]%-16s[/color]  %2d  %2d  %2d\n" % [c, str(nm), int(r["kills"]), int(r["deaths"]), int(r["hs"])]
		_score_text.text = lines

func _on_health(hp: int, arm: int, helm: bool) -> void:
	_hp_lbl.text = str(hp)
	_hp_bar.value = hp
	var hc: Color = UITheme.GREEN if hp > 55 else (UITheme.AMBER if hp > 28 else UITheme.RED)
	_hp_lbl.add_theme_color_override("font_color", hc)
	_armor_lbl.text = ("%d%s" % [arm, "H" if helm else ""]) if arm > 0 else "0"
	_armor_bar.value = arm

func _on_weapon_state(w_id: String, mag: int, res: int, scope_lv: int, reloading: bool) -> void:
	_cur_weapon_id = w_id
	_scope_level = scope_lv
	var w: Dictionary = WeaponDB.get_weapon(w_id)
	_wpn_name_lbl.text = str(w.get("name", w_id.to_upper())) + ("  [DOLDUR]" if reloading else "")
	_ammo_mag_lbl.text = "∞" if w_id == "knife" else str(mag)
	_ammo_res_lbl.text = "" if w_id == "knife" else "/ %d" % res
	touch_controls.visible = true

func _on_hit(is_hs: bool, is_kill: bool, _dmg: int, _pos: Vector3) -> void:
	_hit_timer = 0.24 if is_kill else 0.16
	_hit_is_hs = is_hs
	_hit_is_kill = is_kill

func _on_damaged(attacker_pos: Vector3, _amt: int) -> void:
	if not is_instance_valid(player):
		return
	var to_a: Vector3 = attacker_pos - player.global_position
	to_a.y = 0.0
	var local_dir: Vector3 = player.global_basis.inverse() * to_a
	_dmg_angle = atan2(local_dir.x, -local_dir.z)
	_dmg_arc_timer = 0.65

func _on_killfeed(k_name: String, k_team: int, v_name: String, v_team: int, w_id: String, is_hs: bool) -> void:
	var pill := PanelContainer.new()
	var border: Color = UITheme.AMBER if is_hs else UITheme.BORDER_GLASS
	UITheme.apply_lite_glass(pill, Color(0.035, 0.06, 0.095, 0.68), border, 9, 1, 6)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_END
	h.add_theme_constant_override("separation", 6)
	pill.add_child(h)
	h.add_child(UITheme.make_label(k_name, 12, UITheme.CYAN if k_team == 0 else UITheme.AMBER))
	var w: Dictionary = WeaponDB.get_weapon(w_id)
	var ico_path: String = str(w.get("icon", "res://assets/icons/w_he.svg"))
	if ResourceLoader.exists(ico_path):
		var tr := TextureRect.new()
		tr.texture = ResourceLoader.load(ico_path)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.custom_minimum_size = Vector2(36, 16)
		h.add_child(tr)
	if is_hs:
		var hs_tr := TextureRect.new()
		hs_tr.texture = UITheme.load_icon("headshot")
		hs_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		hs_tr.custom_minimum_size = Vector2(16, 16)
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
	UITheme.update_glass_border(_banner_panel, Color(0.035, 0.06, 0.095, 0.68), col)
	_banner_panel.visible = true
	_banner_timer = 2.8
	if is_instance_valid(_banner_tween):
		_banner_tween.kill()
	_banner_panel.modulate.a = 0.0
	_banner_panel.position.y = 76.0
	_banner_tween = create_tween().set_parallel(true).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_banner_tween.tween_property(_banner_panel, "modulate:a", 1.0, 0.24)
	_banner_tween.tween_property(_banner_panel, "position:y", 92.0, 0.24)

func _on_match_over(won: bool, sa: int, sb: int) -> void:
	_end_title.text = "ZAFER!" if won else "MAĞLUBİYET"
	_end_title.add_theme_color_override("font_color", UITheme.CYAN if won else UITheme.RED)
	UITheme.update_glass_border(_end_panel, Color(0.048, 0.078, 0.118, 0.72), UITheme.CYAN if won else UITheme.RED)
	_end_score.text = "%d  :  %d" % [sa, sb]
	_end_overlay.visible = true
	_end_panel.modulate.a = 0.0
	var tw: Tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(_end_panel, "modulate:a", 1.0, 0.28)
	if not OS.has_feature("mobile"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _process(delta: float) -> void:
	if _banner_timer > 0.0:
		_banner_timer -= delta
		if _banner_timer <= 0.0:
			_banner_panel.visible = false
	_hit_timer = maxf(_hit_timer - delta, 0.0)
	_dmg_arc_timer = maxf(_dmg_arc_timer - delta, 0.0)
	if is_instance_valid(_top_bar):
		var tb_sb: StyleBoxFlat = _top_bar.get_theme_stylebox("panel") as StyleBoxFlat
		if tb_sb != null:
			if _bomb_planted:
				var pulse: float = 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.012)
				tb_sb.bg_color = Color(0.18, 0.04, 0.04, 0.72)
				tb_sb.border_color = Color(1.0, 0.25, 0.22, pulse)
				tb_sb.set_border_width_all(2)
			else:
				tb_sb.bg_color = Color(0.045, 0.072, 0.11, 0.68)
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

	# 4. Directional Damage Arc
	if _dmg_arc_timer > 0.0:
		var da: float = clampf(_dmg_arc_timer / 0.65, 0.0, 1.0)
		var ang: float = _dmg_angle - PI * 0.5
		draw_arc(center, 78.0, ang - 0.42, ang + 0.42, 18, Color(1.0, 0.24, 0.18, da * 0.85), 5.0)

	# 5. Live Top-Left Tactical Radar Minimap (drawn over glass panel background)
	_draw_radar(Rect2(18, 14, 142, 142))

	# 6. Alive team pips flanking top scorebar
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

	# Walls
	var walls: Array = _radar_data["walls"]
	for wr in walls:
		var r: Rect2 = wr
		var p1: Vector2 = rect.position + Vector2((r.position.x - b.position.x) / b.size.x, (r.position.y - b.position.y) / b.size.y) * rect.size
		var sz: Vector2 = Vector2(r.size.x / b.size.x, r.size.y / b.size.y) * rect.size
		draw_rect(Rect2(p1, sz).intersection(rect), Color(0.62, 0.74, 0.84, 0.50), true)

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
			draw_circle(map_to_ui.call(mm.bomb_pos), 4.5, Color("#ff3b30"))

	# Player position + facing cone
	if is_instance_valid(player) and player.is_alive():
		var pp: Vector2 = map_to_ui.call(player.global_position)
		var fwd: Vector3 = -player.global_basis.z
		var f2: Vector2 = Vector2(fwd.x, fwd.z).normalized()
		draw_line(pp, pp + f2 * 13.0, Color(0.24, 0.91, 0.60, 0.90), 2.0)
		draw_circle(pp, 4.2, UITheme.GREEN)
