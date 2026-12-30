extends Control
class_name PauseMenu
## Lightweight frosted-glass Standoff 2 / CS2 pause menu with single-pass backdrop blur.

signal hud_editor_requested

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	z_index = 80

	# Single lightweight fullscreen frosted blur backdrop (zero double-blur GPU overhead)
	var dim: ColorRect = UITheme.make_fullscreen_blur(Color(0.05, 0.06, 0.12, 0.72), 1.6)
	add_child(dim)

	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -228.0
	card.offset_right = 228.0
	card.offset_top = -296.0
	card.offset_bottom = 296.0
	UITheme.apply_lite_glass(card, UITheme.SO2_PANEL, UITheme.SO2_ACCENT, 3, 1, 24)
	UITheme.add_panel_grain(card, 0.06)
	add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 9)
	card.add_child(v)

	var header: Label = UITheme.make_label("DURAKLATILDI", 28, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(header)
	var sub: Label = UITheme.make_label("STRIKE FLAME  •  AYARLAR", 11, UITheme.SO2_ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(sub)

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = UITheme.SO2_LINE
	v.add_child(sep)

	v.add_child(_slider_row("Hassasiyet", 0.3, 2.5, GameSettings.look_sensitivity, func(val: float):
		GameSettings.look_sensitivity = val
		GameSettings.save_settings()
	))
	v.add_child(_slider_row("Buton Boyutu", 0.75, 1.35, GameSettings.btn_scale, func(val: float):
		GameSettings.btn_scale = val
		GameSettings.save_settings()
	))
	v.add_child(_slider_row("Şeffaflık", 0.35, 1.0, GameSettings.btn_opacity, func(val: float):
		GameSettings.btn_opacity = val
		GameSettings.save_settings()
	))
	v.add_child(_slider_row("Ses Seviyesi", 0.0, 1.0, GameSettings.master_volume, func(val: float):
		GameSettings.master_volume = val
		GameSettings.save_settings()
	))

	var aa := CheckButton.new()
	aa.text = "Dokunmatik Nişan Yardımı"
	aa.button_pressed = GameSettings.aim_assist
	aa.add_theme_font_size_override("font_size", 15)
	aa.add_theme_color_override("font_color", UITheme.TEXT_HI)
	aa.toggled.connect(func(on: bool):
		GameSettings.aim_assist = on
		GameSettings.save_settings()
	)
	v.add_child(aa)

	var edit_hud := Button.new()
	edit_hud.text = "HUD DÜZENLE"
	edit_hud.custom_minimum_size = Vector2(0, 40)
	UITheme.style_button(edit_hud, UITheme.SO2_DARK_OPT, UITheme.SO2_ACCENT, UITheme.SO2_CARD, 2, 14, Color("#d8f4ff"))
	edit_hud.pressed.connect(func():
		AudioManager.play_ui("ui_click")
		hud_editor_requested.emit()
	)
	v.add_child(edit_hud)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(spacer)

	var resume := Button.new()
	resume.text = "DEVAM ET"
	resume.custom_minimum_size = Vector2(0, 52)
	UITheme.style_button(resume, UITheme.SO2_GREEN_CTA, Color(0.5, 0.95, 0.6, 0.62), UITheme.SO2_GREEN_CTA.lightened(0.12), 2, 17, Color.WHITE)
	resume.pressed.connect(func():
		AudioManager.play_ui("ui_click")
		visible = false
		get_tree().paused = false
		if not OS.has_feature("mobile"):
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	)
	v.add_child(resume)

	var switch_team := Button.new()
	switch_team.text = "TAKIM DEĞİŞTİR"
	switch_team.custom_minimum_size = Vector2(0, 42)
	UITheme.style_button(switch_team, Color(0.11, 0.16, 0.25, 0.88), UITheme.SO2_ACCENT, UITheme.SO2_CARD, 2, 14, Color("#dceaff"))
	switch_team.pressed.connect(func():
		AudioManager.play_ui("ui_click")
		visible = false
		get_tree().paused = false
		var mm_node: Node = get_tree().get_first_node_in_group("match_manager")
		if mm_node is MatchManager:
			(mm_node as MatchManager).request_team_select()
	)
	v.add_child(switch_team)
	visibility_changed.connect(func():
		var mm_node: Node = get_tree().get_first_node_in_group("match_manager")
		switch_team.visible = (mm_node is MatchManager and (mm_node as MatchManager).mode != "training")
	)

	var restart := Button.new()
	restart.text = "MAÇI YENİDEN BAŞLAT"
	restart.custom_minimum_size = Vector2(0, 44)
	UITheme.style_button(restart, UITheme.SO2_DARK_OPT, UITheme.SO2_LINE, UITheme.SO2_CARD, 2, 14)
	restart.pressed.connect(func():
		AudioManager.stop_all_3d()
		AudioManager.play_ui("ui_confirm")
		get_tree().paused = false
		get_tree().reload_current_scene()
	)
	v.add_child(restart)

	var lobby := Button.new()
	lobby.text = "ANA MENÜYE DÖN"
	lobby.custom_minimum_size = Vector2(0, 44)
	UITheme.style_button(lobby, Color(0.24, 0.09, 0.12, 0.78), Color(0.95, 0.34, 0.30, 0.48), Color(0.36, 0.13, 0.16, 0.94), 2, 14, Color("#ffd9d4"))
	lobby.pressed.connect(func():
		AudioManager.stop_all_3d()
		AudioManager.play_ui("ui_back")
		get_tree().paused = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	v.add_child(lobby)

func _slider_row(label: String, min_v: float, max_v: float, cur: float, cb: Callable) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	var l: Label = UITheme.make_label(label, 14, UITheme.TEXT_MID)
	l.custom_minimum_size = Vector2(124, 24)
	h.add_child(l)
	var s := HSlider.new()
	s.min_value = min_v
	s.max_value = max_v
	s.step = 0.05
	s.value = cur
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.value_changed.connect(cb)
	h.add_child(s)
	return h
