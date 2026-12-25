extends Control
class_name PauseMenu
## Clean translucent pause menu with live sensitivity/audio sliders, restart, and lobby return.

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	z_index = 80

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.035, 0.055, 0.72)
	add_child(dim)

	var card := PanelContainer.new()
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	card.position = Vector2(-210, -210)
	card.size = Vector2(420, 420)
	card.add_theme_stylebox_override("panel", UITheme.panel(UITheme.BG_PANEL, UITheme.CYAN, 14, 2, 22))
	add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)

	v.add_child(UITheme.make_label("DURAKLATILDI", 26, UITheme.CYAN, HORIZONTAL_ALIGNMENT_CENTER))

	v.add_child(_slider_row("Hassasiyet", 0.3, 2.5, GameSettings.look_sensitivity, func(val):
		GameSettings.look_sensitivity = val
		GameSettings.save_settings()
	))
	v.add_child(_slider_row("Ses Seviyesi", 0.0, 1.0, GameSettings.master_volume, func(val):
		GameSettings.master_volume = val
		GameSettings.save_settings()
	))

	var aa := CheckButton.new()
	aa.text = "Dokunmatik Nişan Yardımı"
	aa.button_pressed = GameSettings.aim_assist
	aa.add_theme_font_size_override("font_size", 15)
	aa.toggled.connect(func(on):
		GameSettings.aim_assist = on
		GameSettings.save_settings()
	)
	v.add_child(aa)

	var resume := Button.new()
	resume.text = "DEVAM ET"
	resume.custom_minimum_size = Vector2(0, 48)
	UITheme.style_button(resume, Color("#143c4a"), UITheme.CYAN, Color("#1d5568"), 10, 17, Color.WHITE)
	resume.pressed.connect(func():
		AudioManager.play_ui("ui_click")
		visible = false
		get_tree().paused = false
		if not OS.has_feature("mobile"):
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	)
	v.add_child(resume)

	var restart := Button.new()
	restart.text = "MAÇI YENİDEN BAŞLAT"
	restart.custom_minimum_size = Vector2(0, 44)
	UITheme.style_button(restart, UITheme.BG_CARD, Color(1, 1, 1, 0.16), Color("#263544"), 10, 15)
	restart.pressed.connect(func():
		get_tree().paused = false
		get_tree().reload_current_scene()
	)
	v.add_child(restart)

	var lobby := Button.new()
	lobby.text = "ANA MENÜYE DÖN"
	lobby.custom_minimum_size = Vector2(0, 44)
	UITheme.style_button(lobby, Color("#2c1919"), UITheme.RED, Color("#4a2222"), 10, 15, Color("#ffd4cf"))
	lobby.pressed.connect(func():
		get_tree().paused = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	v.add_child(lobby)

func _slider_row(label: String, min_v: float, max_v: float, cur: float, cb: Callable) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	var l := UITheme.make_label(label, 14, UITheme.TEXT_MID)
	l.custom_minimum_size = Vector2(120, 24)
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
