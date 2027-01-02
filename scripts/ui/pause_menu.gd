extends Control
class_name PauseMenu
## Full 4-tab frosted-glass Pause & Settings menu (MENÜ / KONTROLLER / NİŞANGAH / GÖRÜNTÜ-SES).
## Single-pass backdrop blur; hides itself before opening HudEditorOverlay so shaders never stack.

signal hud_editor_requested

var _active_tab: String = "menu"
var _tab_btns: Dictionary = {}
var _content_box: VBoxContainer
var _footer_resume: Button
var _exit_dialog: ConfirmationDialog


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	z_index = 80

	_exit_dialog = ConfirmationDialog.new()
	_exit_dialog.title = "OYUNDAN ÇIK"
	_exit_dialog.dialog_text = "Ana menüye dönmek veya oyunu kapatmak istiyor musun?"
	_exit_dialog.ok_button_text = "OYUNU KAPAT"
	_exit_dialog.cancel_button_text = "VAZGEÇ"
	_exit_dialog.process_mode = Node.PROCESS_MODE_ALWAYS
	_exit_dialog.confirmed.connect(func():
		AudioManager.stop_all_3d()
		get_tree().paused = false
		get_tree().quit()
	)
	add_child(_exit_dialog)

	var dim: ColorRect = UITheme.make_fullscreen_blur(Color(0.025, 0.038, 0.066, 0.54), 2.2)
	add_child(dim)

	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -340.0
	card.offset_right = 340.0
	card.offset_top = -290.0
	card.offset_bottom = 290.0
	UITheme.apply_frosted_card(card, Color(0.050, 0.066, 0.098, 0.64), UITheme.SO2_GLASS_BORDER, 6, 20, UITheme.SO2_ACCENT)
	UITheme.add_panel_grain(card, 0.04)
	add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	v.add_child(hdr)
	var header: Label = UITheme.make_label("DURAKLATILDI & AYARLAR", 20, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(header)
	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.custom_minimum_size = Vector2(38, 34)
	UITheme.style_button(close_btn, Color(0.06, 0.08, 0.12, 0.72), UITheme.SO2_GLASS_BORDER, Color(0.28, 0.12, 0.15, 0.88), 3, 15, Color("#e8f0fa"))
	close_btn.pressed.connect(_resume_match)
	hdr.add_child(close_btn)

	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 4)
	v.add_child(tab_row)
	for td in [["menu", "MENÜ"], ["controls", "KONTROLLER"], ["crosshair", "NİŞANGAH"], ["av", "GÖRÜNTÜ / SES"]]:
		var tid: String = str(td[0])
		var tb := Button.new()
		tb.text = str(td[1])
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 34)
		tb.pressed.connect(func():
			AudioManager.play_ui("ui_click")
			_switch_tab(tid)
		)
		tab_row.add_child(tb)
		_tab_btns[tid] = tb

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = UITheme.SO2_LINE
	v.add_child(sep)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)

	_content_box = VBoxContainer.new()
	_content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_box.add_theme_constant_override("separation", 9)
	scroll.add_child(_content_box)

	_footer_resume = Button.new()
	_footer_resume.text = "DEVAM ET"
	_footer_resume.custom_minimum_size = Vector2(0, 44)
	UITheme.style_tactical_cta(_footer_resume, UITheme.SO2_GREEN_CTA, Color("#6ef094"), 15, Color.WHITE)
	_footer_resume.pressed.connect(_resume_match)
	v.add_child(_footer_resume)

	visibility_changed.connect(func():
		if visible:
			_switch_tab(_active_tab)
	)
	_switch_tab("menu")

func _resume_match() -> void:
	AudioManager.play_ui("ui_click")
	visible = false
	get_tree().paused = false
	if not OS.has_feature("mobile"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func request_exit_confirmation() -> void:
	if is_instance_valid(_exit_dialog):
		_exit_dialog.popup_centered(Vector2i(440, 190))

func _switch_tab(tab_id: String) -> void:
	_active_tab = tab_id
	for raw_k in _tab_btns:
		var k: String = str(raw_k)
		var b: Button = _tab_btns[raw_k] as Button
		UITheme.style_so2_tab(b, k == tab_id, 12)
	if is_instance_valid(_footer_resume):
		_footer_resume.visible = (tab_id != "menu")
	if not is_instance_valid(_content_box):
		return
	for ch in _content_box.get_children():
		ch.queue_free()

	match tab_id:
		"menu":
			_build_menu_tab()
		"controls":
			_build_controls_tab()
		"crosshair":
			_build_crosshair_tab()
		"av":
			_build_av_tab()

func _make_editor_cta() -> Button:
	var b := Button.new()
	b.text = "TUŞLARI DÜZENLE / TUŞ EKLE"
	b.custom_minimum_size = Vector2(0, 42)
	UITheme.style_button(b, Color(0.10, 0.22, 0.34, 0.94), UITheme.SO2_ACCENT, UITheme.SO2_CARD, 2, 14, Color("#d8f4ff"))
	b.pressed.connect(func():
		AudioManager.play_ui("ui_click")
		hud_editor_requested.emit()
	)
	return b

func _build_menu_tab() -> void:
	_content_box.add_child(_slider_row("Hassasiyet", 0.3, 2.5, 0.05, GameSettings.look_sensitivity, "%.2f", func(val: float):
		GameSettings.look_sensitivity = val
		GameSettings.save_settings()
	))
	_content_box.add_child(_slider_row("Ses Seviyesi", 0.0, 1.0, 0.05, GameSettings.master_volume, "%.2f", func(val: float):
		GameSettings.master_volume = val
		GameSettings.save_settings()
	))
	_content_box.add_child(_make_editor_cta())

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	_content_box.add_child(gap)

	var resume := Button.new()
	resume.text = "DEVAM ET"
	resume.custom_minimum_size = Vector2(0, 50)
	UITheme.style_button(resume, UITheme.SO2_GREEN_CTA, Color(0.5, 0.95, 0.6, 0.62), UITheme.SO2_GREEN_CTA.lightened(0.12), 2, 17, Color.WHITE)
	resume.pressed.connect(_resume_match)
	_content_box.add_child(resume)

	var mm_node: Node = get_tree().get_first_node_in_group("match_manager") if is_inside_tree() else null
	if mm_node is MatchManager and (mm_node as MatchManager).mode != "training":
		var switch_team := Button.new()
		switch_team.text = "TAKIM DEĞİŞTİR"
		switch_team.custom_minimum_size = Vector2(0, 42)
		UITheme.style_button(switch_team, Color(0.11, 0.16, 0.25, 0.88), UITheme.SO2_ACCENT, UITheme.SO2_CARD, 2, 14, Color("#dceaff"))
		switch_team.pressed.connect(func():
			AudioManager.play_ui("ui_click")
			visible = false
			get_tree().paused = false
			var m2: Node = get_tree().get_first_node_in_group("match_manager")
			if m2 is MatchManager:
				(m2 as MatchManager).request_team_select()
		)
		_content_box.add_child(switch_team)

	var restart := Button.new()
	restart.text = "MAÇI YENİDEN BAŞLAT"
	restart.custom_minimum_size = Vector2(0, 42)
	UITheme.style_button(restart, UITheme.SO2_DARK_OPT, UITheme.SO2_LINE, UITheme.SO2_CARD, 2, 14)
	restart.pressed.connect(func():
		AudioManager.stop_all_3d()
		AudioManager.play_ui("ui_confirm")
		get_tree().paused = false
		get_tree().reload_current_scene()
	)
	_content_box.add_child(restart)

	var lobby := Button.new()
	lobby.text = "ANA MENÜYE DÖN"
	lobby.custom_minimum_size = Vector2(0, 42)
	UITheme.style_button(lobby, Color(0.24, 0.09, 0.12, 0.78), Color(0.95, 0.34, 0.30, 0.48), Color(0.36, 0.13, 0.16, 0.94), 2, 14, Color("#ffd9d4"))
	lobby.pressed.connect(func():
		AudioManager.stop_all_3d()
		AudioManager.play_ui("ui_back")
		get_tree().paused = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	_content_box.add_child(lobby)

func _build_controls_tab() -> void:
	_content_box.add_child(_make_editor_cta())
	_content_box.add_child(_slider_row("Hassasiyet", 0.3, 2.5, 0.05, GameSettings.look_sensitivity, "%.2f", func(val: float):
		GameSettings.look_sensitivity = val
		GameSettings.save_settings()
	))
	_content_box.add_child(_slider_row("Dürbün Hassas.", 0.2, 1.6, 0.05, GameSettings.scope_sensitivity, "%.2f", func(val: float):
		GameSettings.scope_sensitivity = val
		GameSettings.save_settings()
	))
	_content_box.add_child(_slider_row("Nişan Yumuşatma", 0.0, 1.0, 0.05, GameSettings.aim_smoothing, "%.2f", func(val: float):
		GameSettings.aim_smoothing = val
		GameSettings.save_settings()
	))
	_content_box.add_child(_slider_row("Buton Boyutu", 0.75, 1.35, 0.05, GameSettings.btn_scale, "%.2f", func(val: float):
		GameSettings.btn_scale = val
		GameSettings.save_settings()
	))
	_content_box.add_child(_slider_row("Buton Şeffaflığı", 0.35, 1.0, 0.05, GameSettings.btn_opacity, "%.2f", func(val: float):
		GameSettings.btn_opacity = val
		GameSettings.save_settings()
	))
	_content_box.add_child(_toggle_row("Jiroskop", GameSettings.gyro_enabled, func(on: bool):
		GameSettings.gyro_enabled = on
		GameSettings.save_settings()
	))
	_content_box.add_child(_slider_row("Jiroskop Hassas.", 0.3, 3.0, 0.05, GameSettings.gyro_sensitivity, "%.2f", func(val: float):
		GameSettings.gyro_sensitivity = val
		GameSettings.save_settings()
	))
	_content_box.add_child(_toggle_row("Dokunmatik Nişan Yardımı", GameSettings.aim_assist, func(on: bool):
		GameSettings.aim_assist = on
		GameSettings.save_settings()
	))
	_content_box.add_child(_toggle_row("Ateş + Sürükle Nişan", GameSettings.fire_drag_aim, func(on: bool):
		GameSettings.fire_drag_aim = on
		GameSettings.save_settings()
	))
	_content_box.add_child(_toggle_row("Dinamik Joystick", GameSettings.dynamic_joystick, func(on: bool):
		GameSettings.dynamic_joystick = on
		GameSettings.save_settings()
	))
	_content_box.add_child(_toggle_row("Sol El Düzeni", GameSettings.left_handed, func(on: bool):
		GameSettings.left_handed = on
		GameSettings.save_settings()
	))
	_content_box.add_child(_toggle_row("Y-Ekseni Ters", GameSettings.invert_y, func(on: bool):
		GameSettings.invert_y = on
		GameSettings.save_settings()
	))
	_content_box.add_child(_toggle_row("Dokunsal Titreşim", GameSettings.haptics_enabled, func(on: bool):
		GameSettings.haptics_enabled = on
		GameSettings.save_settings()
	))

func _build_crosshair_tab() -> void:
	var cr_hdr := HBoxContainer.new()
	cr_hdr.add_theme_constant_override("separation", 8)
	cr_hdr.add_child(UITheme.make_label("Renk", 13, UITheme.TEXT_MID))
	for hx in ["#3de89a", "#3cd3e6", "#ffab38", "#ff4d3d", "#f3f8fc", "#e0ff4f"]:
		var col := Color(str(hx))
		var b := Button.new()
		b.custom_minimum_size = Vector2(46, 32)
		UITheme.style_button(b, col, Color.WHITE if GameSettings.crosshair_color.is_equal_approx(col) else UITheme.SO2_LINE, col.lightened(0.15), 2, 10)
		b.pressed.connect(func():
			GameSettings.crosshair_color = col
			GameSettings.save_settings()
			_switch_tab("crosshair")
		)
		cr_hdr.add_child(b)
	_content_box.add_child(cr_hdr)
	_content_box.add_child(_slider_row("Çizgi Uzunluğu", 3.0, 16.0, 0.5, GameSettings.crosshair_size, "%.1f", func(val: float):
		GameSettings.crosshair_size = val
		GameSettings.save_settings()
	))
	_content_box.add_child(_slider_row("Orta Boşluk", 0.0, 12.0, 0.5, GameSettings.crosshair_gap, "%.1f", func(val: float):
		GameSettings.crosshair_gap = val
		GameSettings.save_settings()
	))
	_content_box.add_child(_slider_row("Kalınlık", 1.0, 4.5, 0.25, GameSettings.crosshair_thickness, "%.2f", func(val: float):
		GameSettings.crosshair_thickness = val
		GameSettings.save_settings()
	))
	_content_box.add_child(_toggle_row("Orta Nokta", GameSettings.crosshair_dot, func(on: bool):
		GameSettings.crosshair_dot = on
		GameSettings.save_settings()
	))
	_content_box.add_child(_toggle_row("Dinamik Nişangah", GameSettings.crosshair_dynamic, func(on: bool):
		GameSettings.crosshair_dynamic = on
		GameSettings.save_settings()
	))

func _build_av_tab() -> void:
	_content_box.add_child(_slider_row("Ana Ses", 0.0, 1.0, 0.05, GameSettings.master_volume, "%.2f", func(val: float):
		GameSettings.master_volume = val
		GameSettings.save_settings()
	))
	_content_box.add_child(_slider_row("Efekt (SFX)", 0.0, 1.0, 0.05, GameSettings.sfx_volume, "%.2f", func(val: float):
		GameSettings.sfx_volume = val
		GameSettings.save_settings()
	))
	_content_box.add_child(_slider_row("Müzik", 0.0, 1.0, 0.05, GameSettings.music_volume, "%.2f", func(val: float):
		GameSettings.music_volume = val
		GameSettings.save_settings()
	))
	_content_box.add_child(_slider_row("Görüş Açısı (FOV)", 68.0, 105.0, 1.0, GameSettings.fov, "%.0f°", func(val: float):
		GameSettings.fov = val
		GameSettings.save_settings()
	))
	_content_box.add_child(_segment_row("FPS Hedefi", ["30", "60", "90", "120"], [30, 60, 90, 120].find(GameSettings.fps_target), func(i: int):
		var vals: Array[int] = [30, 60, 90, 120]
		GameSettings.fps_target = vals[clampi(i, 0, vals.size() - 1)]
		GameSettings.save_settings()
	))
	_content_box.add_child(_toggle_row("FPS / ms göstergesi", GameSettings.show_perf_overlay, func(on: bool):
		GameSettings.show_perf_overlay = on
		GameSettings.save_settings()
	))
	_content_box.add_child(_segment_row("HUD Görünümü", ["MİNİMAL", "DENGELİ", "TAM"], GameSettings.hud_visibility, func(i: int):
		GameSettings.hud_visibility = i
		GameSettings.save_settings()
	))
	_content_box.add_child(_segment_row("Grafik Kalitesi", ["DÜŞÜK", "ORTA", "YÜKSEK"], GameSettings.graphics_quality, func(i: int):
		GameSettings.graphics_quality = i
		GameSettings.save_settings()
	))

func _slider_row(label: String, min_v: float, max_v: float, step_v: float, cur: float, fmt: String, cb: Callable) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var l: Label = UITheme.make_label(label, 13, UITheme.TEXT_MID)
	l.custom_minimum_size = Vector2(132, 24)
	h.add_child(l)
	var val_lbl: Label = UITheme.make_label(fmt % cur, 12, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	val_lbl.custom_minimum_size = Vector2(46, 24)
	var s := HSlider.new()
	s.min_value = min_v
	s.max_value = max_v
	s.step = step_v
	s.value = cur
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UITheme.style_slider(s)
	s.value_changed.connect(func(v: float):
		val_lbl.text = fmt % v
		cb.call(v)
	)
	h.add_child(s)
	h.add_child(val_lbl)
	return h

func _toggle_row(label: String, cur: bool, cb: Callable) -> Control:
	var cb_btn := CheckButton.new()
	cb_btn.text = label
	cb_btn.button_pressed = cur
	cb_btn.add_theme_font_size_override("font_size", 13)
	cb_btn.add_theme_color_override("font_color", UITheme.TEXT_HI)
	cb_btn.toggled.connect(cb)
	return cb_btn

func _segment_row(label: String, options: Array, selected: int, cb: Callable) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	var l: Label = UITheme.make_label(label, 13, UITheme.TEXT_MID)
	l.custom_minimum_size = Vector2(132, 28)
	h.add_child(l)
	var seg_btns: Array[Button] = []
	for idx in range(options.size()):
		var b := Button.new()
		b.text = str(options[idx])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 28)
		UITheme.style_so2_segment(b, idx == selected, 11)
		var ci: int = idx
		b.pressed.connect(func():
			AudioManager.play_ui("ui_click")
			for j in range(seg_btns.size()):
				UITheme.style_so2_segment(seg_btns[j], j == ci, 11)
			cb.call(ci)
		)
		h.add_child(b)
		seg_btns.append(b)
	return h
