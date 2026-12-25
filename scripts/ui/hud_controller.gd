extends Control
class_name HUDController
## Full CS2 / Standoff 2 Mobile combat HUD:
## - Live top-left radar minimap (walls, A/B sites, player cone, allies, spotted enemies, C4)
## - Top-center match scorebar with alive team pips + pulsing bomb timer
## - Top-right fading killfeed with weapon icons & headshot badges
## - Dynamic customizable crosshair + hitmarker X + headshot skull banner + directional damage arc
## - Full-screen AWP dual-stage sniper scope overlay
## - Bottom-left HP/Armor/Helmet segmented bars + money badge
## - Bottom-right weapon slot strip + ammo readout
## - CS2-style tabbed Buy Market overlay + Scoreboard + Round/Match End banners

var mm: MatchManager
var player: PlayerController
var touch_controls: TouchControls

var _radar_data: Dictionary = {}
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
var _banner_timer := 0.0
var _hit_timer := 0.0
var _hit_is_hs := false
var _hit_is_kill := false
var _dmg_arc_timer := 0.0
var _dmg_angle := 0.0
var _bloom := 0.0
var _scope_level := 0
var _buy_btn: Button
var _buy_panel: PanelContainer
var _buy_grid: GridContainer
var _buy_cat := "TÜFEK"
var _score_panel: PanelContainer
var _score_text: RichTextLabel
var _defuse_bar: ProgressBar
var _defuse_lbl: Label
var _flash_rect: ColorRect
var _end_panel: PanelContainer
var _end_title: Label
var _end_score: Label
var _alive_a: Array = []
var _alive_b: Array = []
var _bomb_planted := false
var _pause_menu: Control
var _cur_weapon_id := "usp_s"

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	touch_controls = TouchControls.new()
	add_child(touch_controls)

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

	# Quick top-right action buttons (Buy, Score, Pause)
	var pause_btn := _make_top_icon_btn("pause", Vector2(-60, 14), func(): _toggle_pause())
	add_child(pause_btn)
	var sb_btn := _make_top_icon_btn("scoreboard", Vector2(-114, 14), func(): _toggle_scoreboard())
	add_child(sb_btn)
	_buy_btn = Button.new()
	_buy_btn.text = "MARKET"
	_buy_btn.icon = UITheme.load_icon("buy")
	_buy_btn.expand_icon = true
	UITheme.style_button(_buy_btn, Color(0.08, 0.14, 0.18, 0.88), UITheme.AMBER, Color(0.18, 0.22, 0.14, 0.96), 8, 13, UITheme.AMBER)
	_buy_btn.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_buy_btn.position = Vector2(-248, 14)
	_buy_btn.size = Vector2(124, 42)
	_buy_btn.pressed.connect(_toggle_buy)
	add_child(_buy_btn)

func _make_top_icon_btn(icon_key: String, off: Vector2, cb: Callable) -> Button:
	var b := Button.new()
	b.icon = UITheme.load_icon(icon_key)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.expand_icon = true
	UITheme.style_button(b, UITheme.BG_GLASS, Color(1, 1, 1, 0.16), Color(0.14, 0.22, 0.3, 0.9), 8, 12)
	b.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	b.position = off
	b.size = Vector2(44, 42)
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
		if _buy_panel.visible:
			_buy_panel.visible = false
			if not OS.has_feature("mobile"): Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		else:
			_toggle_pause()

func _build_top_bar() -> void:
	var bar := PanelContainer.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	bar.position = Vector2(-132, 10)
	bar.size = Vector2(264, 52)
	bar.add_theme_stylebox_override("panel", UITheme.panel(UITheme.BG_GLASS, Color(1, 1, 1, 0.16), 10, 1, 6))
	add_child(bar)

	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 12)
	bar.add_child(h)

	_score_a_lbl = UITheme.make_label("0", 24, UITheme.CYAN, HORIZONTAL_ALIGNMENT_CENTER)
	_score_a_lbl.custom_minimum_size = Vector2(44, 34)
	h.add_child(_score_a_lbl)

	var mid := VBoxContainer.new()
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	_timer_lbl = UITheme.make_label("1:55", 18, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_timer_lbl.custom_minimum_size = Vector2(88, 26)
	mid.add_child(_timer_lbl)
	h.add_child(mid)

	_score_b_lbl = UITheme.make_label("0", 24, UITheme.AMBER, HORIZONTAL_ALIGNMENT_CENTER)
	_score_b_lbl.custom_minimum_size = Vector2(44, 34)
	h.add_child(_score_b_lbl)

func _build_bottom_left() -> void:
	var box := PanelContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	box.position = Vector2(18, -94)
	box.size = Vector2(236, 78)
	box.add_theme_stylebox_override("panel", UITheme.panel(UITheme.BG_GLASS, Color(1, 1, 1, 0.15), 10, 1, 10))
	add_child(box)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	box.add_child(v)

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 10)
	v.add_child(row1)
	_hp_lbl = UITheme.make_label("100", 22, UITheme.GREEN)
	row1.add_child(_hp_lbl)
	_hp_bar = _make_bar(UITheme.GREEN, 100)
	row1.add_child(_hp_bar)

	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 10)
	v.add_child(row2)
	_armor_lbl = UITheme.make_label("0", 14, UITheme.CYAN)
	_armor_lbl.custom_minimum_size = Vector2(36, 16)
	row2.add_child(_armor_lbl)
	_armor_bar = _make_bar(UITheme.CYAN, 100)
	_armor_bar.custom_minimum_size = Vector2(100, 6)
	row2.add_child(_armor_bar)

	_money_lbl = UITheme.make_label("$800", 16, UITheme.AMBER)
	_money_lbl.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_money_lbl.position = Vector2(174, 14)
	_money_lbl.size = Vector2(120, 28)
	add_child(_money_lbl)

func _make_bar(col: Color, max_v: float) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.max_value = max_v
	pb.value = max_v
	pb.show_percentage = false
	pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pb.custom_minimum_size = Vector2(110, 8)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.0, 0.0, 0.0, 0.5)
	bg.set_corner_radius_all(4)
	var fg := StyleBoxFlat.new()
	fg.bg_color = col
	fg.set_corner_radius_all(4)
	pb.add_theme_stylebox_override("background", bg)
	pb.add_theme_stylebox_override("fill", fg)
	return pb

func _build_bottom_right() -> void:
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	panel.position = Vector2(-248, -94)
	panel.size = Vector2(230, 78)
	panel.add_theme_stylebox_override("panel", UITheme.panel(UITheme.BG_GLASS, Color(1, 1, 1, 0.15), 10, 1, 8))
	add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	panel.add_child(v)
	_wpn_name_lbl = UITheme.make_label("USP-S", 13, UITheme.CYAN, HORIZONTAL_ALIGNMENT_RIGHT)
	v.add_child(_wpn_name_lbl)
	var ammo_row := HBoxContainer.new()
	ammo_row.alignment = BoxContainer.ALIGNMENT_END
	ammo_row.add_theme_constant_override("separation", 6)
	v.add_child(ammo_row)
	_ammo_mag_lbl = UITheme.make_label("12", 26, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	_ammo_res_lbl = UITheme.make_label("/ 36", 15, UITheme.TEXT_MID, HORIZONTAL_ALIGNMENT_RIGHT)
	ammo_row.add_child(_ammo_mag_lbl)
	ammo_row.add_child(_ammo_res_lbl)

	# Bottom-center Standoff 2 quick weapon slot pills (tap to switch!)
	var strip := HBoxContainer.new()
	strip.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	strip.position = Vector2(-180, -68)
	strip.size = Vector2(360, 52)
	strip.alignment = BoxContainer.ALIGNMENT_CENTER
	strip.add_theme_constant_override("separation", 8)
	add_child(strip)

	for slot in ["primary", "secondary", "knife"]:
		var b := Button.new()
		b.custom_minimum_size = Vector2(110, 48)
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UITheme.style_button(b, UITheme.BG_GLASS, Color(1, 1, 1, 0.14), Color(0.14, 0.24, 0.3, 0.9), 8, 12)
		b.pressed.connect(func():
			if is_instance_valid(player):
				player.switch_to_slot(slot)
		)
		strip.add_child(b)
		_slot_btns[slot] = b

func _build_killfeed() -> void:
	_killfeed_box = VBoxContainer.new()
	_killfeed_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_killfeed_box.position = Vector2(-330, 70)
	_killfeed_box.size = Vector2(314, 170)
	_killfeed_box.add_theme_constant_override("separation", 5)
	_killfeed_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_killfeed_box)

func _build_banner() -> void:
	_banner_panel = PanelContainer.new()
	_banner_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_banner_panel.position = Vector2(-210, 96)
	_banner_panel.size = Vector2(420, 72)
	_banner_panel.visible = false
	_banner_panel.add_theme_stylebox_override("panel", UITheme.panel(Color(0.03, 0.05, 0.08, 0.86), UITheme.CYAN, 10, 2, 10))
	add_child(_banner_panel)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	_banner_title = UITheme.make_label("", 22, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_banner_sub = UITheme.make_label("", 13, UITheme.TEXT_MID, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(_banner_title)
	v.add_child(_banner_sub)
	_banner_panel.add_child(v)

func _build_defuse_ui() -> void:
	_defuse_lbl = UITheme.make_label("BOMBA İMHA EDİLİYOR...", 15, UITheme.CYAN, HORIZONTAL_ALIGNMENT_CENTER)
	_defuse_lbl.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_defuse_lbl.position = Vector2(-130, 62)
	_defuse_lbl.size = Vector2(260, 24)
	_defuse_lbl.visible = false
	add_child(_defuse_lbl)
	_defuse_bar = _make_bar(UITheme.CYAN, 1.0)
	_defuse_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_defuse_bar.position = Vector2(-120, 90)
	_defuse_bar.size = Vector2(240, 12)
	_defuse_bar.visible = false
	add_child(_defuse_bar)

func _build_buy_panel() -> void:
	_buy_panel = PanelContainer.new()
	_buy_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_buy_panel.position = Vector2(-410, -240)
	_buy_panel.size = Vector2(820, 480)
	_buy_panel.visible = false
	_buy_panel.z_index = 40
	_buy_panel.add_theme_stylebox_override("panel", UITheme.panel(UITheme.BG_PANEL, UITheme.CYAN, 14, 2, 16))
	add_child(_buy_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_buy_panel.add_child(v)

	var hdr := HBoxContainer.new()
	v.add_child(hdr)
	var title := UITheme.make_label("SİLAH & EKİPMAN PAZARI", 22, UITheme.CYAN)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)
	var close := Button.new()
	close.text = "KAPAT ✕"
	UITheme.style_button(close, UITheme.BG_CARD, Color(1, 1, 1, 0.2), Color(0.35, 0.12, 0.12, 0.9), 8, 14)
	close.pressed.connect(_toggle_buy)
	hdr.add_child(close)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	v.add_child(tabs)
	for cat in WeaponDB.CATEGORIES:
		var tb := Button.new()
		tb.text = cat
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UITheme.style_button(tb, UITheme.BG_CARD, Color(1, 1, 1, 0.14), Color(0.12, 0.26, 0.34, 0.95), 7, 13)
		tb.pressed.connect(func():
			AudioManager.play_ui("ui_select")
			_buy_cat = cat
			_rebuild_buy_grid()
		)
		tabs.add_child(tb)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(scroll)
	_buy_grid = GridContainer.new()
	_buy_grid.columns = 3
	_buy_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_buy_grid.add_theme_constant_override("h_separation", 10)
	_buy_grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(_buy_grid)

func _rebuild_buy_grid() -> void:
	for c in _buy_grid.get_children():
		c.queue_free()
	var items: Array = []
	if _buy_cat == "EKİPMAN":
		for gid in WeaponDB.GEAR:
			var g := WeaponDB.get_gear(gid)
			items.append({"id": gid, "gear": true, "name": g["name"], "price": g["price"], "icon": g["icon"], "dmg": 0})
	else:
		for wid in WeaponDB.BUY_ORDER:
			var w := WeaponDB.get_weapon(wid)
			if str(w.get("category", "")) == _buy_cat:
				items.append({"id": wid, "gear": false, "name": w["name"], "price": w["price"], "icon": w["icon"], "dmg": w["damage"]})
	for it in items:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(236, 114)
		UITheme.style_button(btn, UITheme.BG_CARD, Color(1, 1, 1, 0.14), Color(0.11, 0.23, 0.3, 0.96), 10, 14)
		var lay := VBoxContainer.new()
		lay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		lay.add_theme_constant_override("separation", 4)
		lay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(lay)
		var ico := TextureRect.new()
		ico.texture = ResourceLoader.load(str(it["icon"])) if ResourceLoader.exists(str(it["icon"])) else null
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.custom_minimum_size = Vector2(120, 48)
		ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lay.add_child(ico)
		var nm := UITheme.make_label(str(it["name"]), 16, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lay.add_child(nm)
		var pr := UITheme.make_label("$%d" % int(it["price"]), 15, UITheme.AMBER, HORIZONTAL_ALIGNMENT_CENTER)
		pr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lay.add_child(pr)
		var captured: Dictionary = it
		btn.pressed.connect(func():
			if not is_instance_valid(mm): return
			if captured["gear"]:
				mm.buy_gear(str(captured["id"]))
			else:
				mm.buy_weapon(str(captured["id"]))
		)
		_buy_grid.add_child(btn)

func _build_scoreboard() -> void:
	_score_panel = PanelContainer.new()
	_score_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_score_panel.position = Vector2(-260, -210)
	_score_panel.size = Vector2(520, 420)
	_score_panel.visible = false
	_score_panel.z_index = 45
	_score_panel.add_theme_stylebox_override("panel", UITheme.panel(UITheme.BG_PANEL, Color(1, 1, 1, 0.2), 12, 2, 16))
	add_child(_score_panel)
	_score_text = RichTextLabel.new()
	_score_text.bbcode_enabled = true
	_score_panel.add_child(_score_text)

func _build_end_panel() -> void:
	_end_panel = PanelContainer.new()
	_end_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_end_panel.position = Vector2(-230, -150)
	_end_panel.size = Vector2(460, 300)
	_end_panel.visible = false
	_end_panel.z_index = 60
	_end_panel.add_theme_stylebox_override("panel", UITheme.panel(UITheme.BG_PANEL, UITheme.AMBER, 16, 2, 22))
	add_child(_end_panel)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 14)
	_end_panel.add_child(v)
	_end_title = UITheme.make_label("ZAFER!", 38, UITheme.CYAN, HORIZONTAL_ALIGNMENT_CENTER)
	_end_score = UITheme.make_label("7 : 3", 28, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(_end_title)
	v.add_child(_end_score)
	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 12)
	v.add_child(btn_row)
	var again := Button.new()
	again.text = "TEKRAR OYNA"
	again.custom_minimum_size = Vector2(180, 48)
	UITheme.style_button(again, Color("#153a45"), UITheme.CYAN, Color("#1f5463"), 10, 16)
	again.pressed.connect(func(): get_tree().reload_current_scene())
	btn_row.add_child(again)
	var menu := Button.new()
	menu.text = "ANA MENÜ"
	menu.custom_minimum_size = Vector2(160, 48)
	UITheme.style_button(menu, UITheme.BG_CARD, Color(1, 1, 1, 0.2), Color("#253445"), 10, 16)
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
	_buy_panel.visible = not _buy_panel.visible
	AudioManager.play_ui("ui_click")
	if not OS.has_feature("mobile"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if _buy_panel.visible else Input.MOUSE_MODE_CAPTURED
	if _buy_panel.visible:
		_rebuild_buy_grid()

func _toggle_scoreboard() -> void:
	_score_panel.visible = not _score_panel.visible
	AudioManager.play_ui("ui_click")

func _toggle_pause() -> void:
	if is_instance_valid(_pause_menu):
		var show := not _pause_menu.visible
		_pause_menu.visible = show
		get_tree().paused = show
		if not OS.has_feature("mobile"):
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if show else Input.MOUSE_MODE_CAPTURED

func _on_hud_updated(st: Dictionary) -> void:
	_score_a_lbl.text = str(st["score_a"])
	_score_b_lbl.text = str(st["score_b"])
	_bomb_planted = bool(st["bomb_planted"])
	var t := int(ceil(maxf(float(st["timer"]), 0.0)))
	_timer_lbl.text = "%d:%02d" % [t / 60, t % 60]
	_timer_lbl.add_theme_color_override("font_color", UITheme.RED if _bomb_planted else (UITheme.AMBER if st["state"] == "BUY" else Color.WHITE))
	_money_lbl.text = "$%d" % int(st["money"])
	_buy_btn.visible = bool(st["can_buy"])
	_alive_a = st["a_alive"]
	_alive_b = st["b_alive"]
	_defuse_bar.visible = bool(st["defusing"])
	_defuse_lbl.visible = bool(st["defusing"])
	_defuse_bar.value = float(st["defuse_progress"])

	# Refresh weapon slot strip icons
	if is_instance_valid(player):
		for slot in ["primary", "secondary", "knife"]:
			var b: Button = _slot_btns[slot]
			var wid := str(player.owned_slots.get(slot, ""))
			b.visible = not wid.is_empty()
			if not wid.is_empty():
				var w := WeaponDB.get_weapon(wid)
				b.icon = ResourceLoader.load(str(w["icon"])) if ResourceLoader.exists(str(w["icon"])) else null
				var active: bool = (player.active_slot == slot)
				UITheme.style_button(b, Color(0.10, 0.22, 0.28, 0.9) if active else UITheme.BG_GLASS, UITheme.CYAN if active else Color(1, 1, 1, 0.14), Color(0.16, 0.3, 0.36, 0.95), 8, 11)

	if _score_panel.visible:
		var lines := "[b][color=#3cd3e6]ALPHA (%d)[/color]  vs  [color=#ffab38]BRAVO (%d)[/color][/b]\n\n" % [st["score_a"], st["score_b"]]
		lines += "[color=#9fb3c4]OYUNCU             K   D   HS[/color]\n"
		for nm in st["stats"]:
			var r: Dictionary = st["stats"][nm]
			var c := "#3cd3e6" if int(r["team"]) == 0 else "#ffab38"
			lines += "[color=%s]%-16s[/color]  %2d  %2d  %2d\n" % [c, nm, int(r["kills"]), int(r["deaths"]), int(r["hs"])]
		_score_text.text = lines

func _on_health(hp: int, arm: int, helm: bool) -> void:
	_hp_lbl.text = str(hp)
	_hp_bar.value = hp
	var hc := UITheme.GREEN if hp > 55 else (UITheme.AMBER if hp > 28 else UITheme.RED)
	_hp_lbl.add_theme_color_override("font_color", hc)
	_armor_lbl.text = ("%d%s" % [arm, "H" if helm else ""]) if arm > 0 else "0"
	_armor_bar.value = arm

func _on_weapon_state(w_id: String, mag: int, res: int, scope_lv: int, reloading: bool) -> void:
	_cur_weapon_id = w_id
	_scope_level = scope_lv
	var w := WeaponDB.get_weapon(w_id)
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
	var to_a := attacker_pos - player.global_position
	to_a.y = 0.0
	var local_dir := player.global_basis.inverse() * to_a
	_dmg_angle = atan2(local_dir.x, -local_dir.z)
	_dmg_arc_timer = 0.65

func _on_killfeed(k_name: String, k_team: int, v_name: String, v_team: int, w_id: String, is_hs: bool) -> void:
	var pill := PanelContainer.new()
	var border := UITheme.AMBER if is_hs else Color(1, 1, 1, 0.16)
	pill.add_theme_stylebox_override("panel", UITheme.panel(Color(0.03, 0.05, 0.08, 0.82), border, 6, 1, 5))
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_END
	h.add_theme_constant_override("separation", 6)
	pill.add_child(h)
	h.add_child(UITheme.make_label(k_name, 13, UITheme.CYAN if k_team == 0 else UITheme.AMBER))
	var w := WeaponDB.get_weapon(w_id)
	var ico_path := str(w.get("icon", "res://assets/icons/w_he.svg"))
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
	h.add_child(UITheme.make_label(v_name, 13, UITheme.CYAN if v_team == 0 else UITheme.AMBER))
	_killfeed_box.add_child(pill)
	while _killfeed_box.get_child_count() > 4:
		_killfeed_box.get_child(0).queue_free()
	get_tree().create_timer(5.5).timeout.connect(func():
		if is_instance_valid(pill): pill.queue_free()
	)

func _on_banner(title: String, sub: String, col: Color) -> void:
	_banner_title.text = title
	_banner_title.add_theme_color_override("font_color", col)
	_banner_sub.text = sub
	_banner_panel.add_theme_stylebox_override("panel", UITheme.panel(Color(0.03, 0.05, 0.08, 0.88), col, 10, 2, 10))
	_banner_panel.visible = true
	_banner_timer = 2.6

func _on_match_over(won: bool, sa: int, sb: int) -> void:
	_end_title.text = "ZAFER!" if won else "MAĞLUBİYET"
	_end_title.add_theme_color_override("font_color", UITheme.CYAN if won else UITheme.RED)
	_end_score.text = "%d  :  %d" % [sa, sb]
	_end_panel.visible = true
	if not OS.has_feature("mobile"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _process(delta: float) -> void:
	if _banner_timer > 0.0:
		_banner_timer -= delta
		if _banner_timer <= 0.0:
			_banner_panel.visible = false
	_hit_timer = maxf(_hit_timer - delta, 0.0)
	_dmg_arc_timer = maxf(_dmg_arc_timer - delta, 0.0)
	if is_instance_valid(player):
		_flash_rect.color = Color(1, 1, 1, clampf(player._flash_alpha, 0.0, 1.0))
	queue_redraw()

func _draw() -> void:
	var vs := get_viewport_rect().size
	var center := vs * 0.5

	# 1. AWP Full-Screen Sniper Scope Overlay
	if _scope_level > 0:
		var r := minf(vs.x, vs.y) * 0.44
		# Thick outer black vignette mask
		draw_rect(Rect2(0, 0, vs.x, center.y - r), Color.BLACK)
		draw_rect(Rect2(0, center.y + r, vs.x, vs.y - (center.y + r)), Color.BLACK)
		draw_rect(Rect2(0, 0, center.x - r, vs.y), Color.BLACK)
		draw_rect(Rect2(center.x + r, 0, vs.x - (center.x + r), vs.y), Color.BLACK)
		draw_arc(center, r, 0, TAU, 72, Color.BLACK, 24.0)
		draw_arc(center, r, 0, TAU, 72, Color(0.2, 0.9, 1.0, 0.35), 2.0)
		draw_line(Vector2(center.x - r, center.y), Vector2(center.x + r, center.y), Color(0, 0, 0, 0.9), 2.0)
		draw_line(Vector2(center.x, center.y - r), Vector2(center.x, center.y + r), Color(0, 0, 0, 0.9), 2.0)
		for i in range(-4, 5):
			if i == 0: continue
			var off := float(i) * (r * 0.16)
			draw_line(Vector2(center.x + off, center.y - 6), Vector2(center.x + off, center.y + 6), Color(0, 0, 0, 0.85), 1.5)
			draw_line(Vector2(center.x - 6, center.y + off), Vector2(center.x + 6, center.y + off), Color(0, 0, 0, 0.85), 1.5)
		draw_circle(center, 3.0, Color("#ff3b30"))
	else:
		# 2. Crisp Customizable Dynamic Crosshair
		var c_col := GameSettings.crosshair_color if is_instance_valid(GameSettings) else Color("#3de89a")
		var c_sz := GameSettings.crosshair_size if is_instance_valid(GameSettings) else 7.0
		var c_gap := (GameSettings.crosshair_gap if is_instance_valid(GameSettings) else 4.5) + (_bloom * 7.5 if GameSettings.crosshair_dynamic else 0.0)
		var c_th := GameSettings.crosshair_thickness if is_instance_valid(GameSettings) else 2.0
		for d in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
			draw_line(center + d * c_gap, center + d * (c_gap + c_sz), Color(0, 0, 0, 0.7), c_th + 1.8)
			draw_line(center + d * c_gap, center + d * (c_gap + c_sz), c_col, c_th)
		if GameSettings.crosshair_dot:
			draw_circle(center, 2.2, Color(0, 0, 0, 0.75))
			draw_circle(center, 1.3, c_col)

	# 3. Crisp Hitmarker X (red/gold on headshot or kill!)
	if _hit_timer > 0.0:
		var ha := clampf(_hit_timer / 0.16, 0.0, 1.0)
		var hcol := Color("#ffcf56", ha) if _hit_is_hs else (Color("#ff4d3d", ha) if _hit_is_kill else Color(1, 1, 1, ha))
		var g := 6.0
		var l := 13.0 if (_hit_is_hs or _hit_is_kill) else 9.0
		for sx in [-1.0, 1.0]:
			for sy in [-1.0, 1.0]:
				var dir := Vector2(sx, sy).normalized()
				draw_line(center + dir * g, center + dir * (g + l), hcol, 2.6)

	# 4. Directional Damage Arc
	if _dmg_arc_timer > 0.0:
		var da := clampf(_dmg_arc_timer / 0.65, 0.0, 1.0)
		var ang := _dmg_angle - PI * 0.5
		draw_arc(center, 78.0, ang - 0.42, ang + 0.42, 18, Color(1.0, 0.24, 0.18, da * 0.85), 5.0)

	# 5. Live Top-Left Tactical Radar Minimap
	_draw_radar(Rect2(16, 12, 146, 146))

	# 6. Alive team pips flanking top scorebar
	for i in range(_alive_a.size()):
		var px := center.x - 154 - i * 16
		draw_rect(Rect2(px, 28, 10, 14), UITheme.CYAN if _alive_a[i] else Color(0.25, 0.32, 0.38, 0.45))
	for i in range(_alive_b.size()):
		var px := center.x + 144 + i * 16
		draw_rect(Rect2(px, 28, 10, 14), UITheme.AMBER if _alive_b[i] else Color(0.32, 0.28, 0.25, 0.45))

func _draw_radar(rect: Rect2) -> void:
	draw_rect(rect, Color(0.03, 0.055, 0.08, 0.78), true)
	draw_rect(rect, Color(0.24, 0.82, 0.90, 0.42), false, 1.6)
	if _radar_data.is_empty():
		return
	var b: Rect2 = _radar_data["bounds"]
	var map_to_ui := func(wp: Vector3) -> Vector2:
		var nx := (wp.x - b.position.x) / b.size.x
		var nz := (wp.z - b.position.y) / b.size.y
		return rect.position + Vector2(clampf(nx, 0.0, 1.0), clampf(nz, 0.0, 1.0)) * rect.size

	# Walls
	for wr in _radar_data["walls"]:
		var r: Rect2 = wr
		var p1 := rect.position + Vector2((r.position.x - b.position.x) / b.size.x, (r.position.y - b.position.y) / b.size.y) * rect.size
		var sz := Vector2(r.size.x / b.size.x, r.size.y / b.size.y) * rect.size
		draw_rect(Rect2(p1, sz).intersection(rect), Color(0.55, 0.65, 0.74, 0.55), true)

	# A / B site badges
	var sites: Dictionary = _radar_data["sites"]
	for sk in sites:
		var sp: Vector2 = map_to_ui.call(sites[sk])
		var sc := UITheme.AMBER if sk == "A" else UITheme.CYAN
		draw_circle(sp, 6.5, Color(sc, 0.35))
		draw_string(ThemeDB.fallback_font, sp + Vector2(-4, 4), sk, HORIZONTAL_ALIGNMENT_CENTER, -1, 11, sc)

	# Teammates & spotted enemies
	if is_instance_valid(mm):
		for bot in mm.bots:
			if not is_instance_valid(bot) or not bot.is_alive(): continue
			if bot.team == 0:
				draw_circle(map_to_ui.call(bot.global_position), 3.6, UITheme.CYAN)
			elif bot.is_spotted():
				draw_circle(map_to_ui.call(bot.global_position), 3.8, UITheme.RED)
		if mm.bomb_planted:
			draw_circle(map_to_ui.call(mm.bomb_pos), 4.5, Color("#ff3b30"))

	# Player position + facing cone
	if is_instance_valid(player) and player.is_alive():
		var pp: Vector2 = map_to_ui.call(player.global_position)
		var fwd := -player.global_basis.z
		var f2 := Vector2(fwd.x, fwd.z).normalized()
		draw_line(pp, pp + f2 * 12.0, Color(0.24, 0.91, 0.60, 0.85), 2.0)
		draw_circle(pp, 4.2, UITheme.GREEN)
