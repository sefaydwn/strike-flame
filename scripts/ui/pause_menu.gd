extends Control
class_name PauseMenu
## Frosted-glass Standoff 2 / CS2 pause menu with live sensitivity/audio sliders.

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	z_index = 80

	# Full-screen lightweight frosted blur backdrop
	var dim := UITheme.make_fullscreen_blur(Color(0.02, 0.035, 0.058, 0.60), 1.9)
	add_child(dim)

	var card := PanelContainer.new()
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	card.position = Vector2(-220, -218)
	card.size = Vector2(440, 436)
	UITheme.apply_glass_panel(card, Color(0.055, 0.085, 0.125, 0.72), Color(0.24, 0.83, 0.90, 0.42), 16, 2, 24, 1.5, 0.06)
	add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 13)
	card.add_child(v)

	var header := UITheme.make_label("DURAKLATILDI", 28, UITheme.CYAN, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(header)
	var sub := UITheme.make_label("STRIKE FLAME  •  AYARLAR", 11, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(sub)

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = Color(1, 1, 1, 0.12)
	v.add_child(sep)

	v.add_child(_slider_row("Hassasiyet", 0.3, 2.5, GameSettings.look_sensitivity, func(val: float):
		GameSettings.look_sensitivity = val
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

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(spacer)

	var resume := Button.new()
	resume.text = "DEVAM ET"
	resume.custom_minimum_size = Vector2(0, 50)
	UITheme.style_button(resume, Color(0.10, 0.42, 0.52, 0.85), UITheme.CYAN, Color(0.14, 0.54, 0.66, 0.96), 10, 17, Color.WHITE)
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
	UITheme.style_button(restart, Color(0.12, 0.16, 0.22, 0.66), UITheme.BORDER_GLASS, Color(0.18, 0.25, 0.34, 0.86), 10, 14)
	restart.pressed.connect(func():
		get_tree().paused = false
		get_tree().reload_current_scene()
	)
	v.add_child(restart)

	var lobby := Button.new()
	lobby.text = "ANA MENÜYE DÖN"
	lobby.custom_minimum_size = Vector2(0, 44)
	UITheme.style_button(lobby, Color(0.24, 0.08, 0.09, 0.68), Color(1.0, 0.3, 0.24, 0.55), Color(0.38, 0.12, 0.12, 0.88), 10, 14, Color("#ffd4cf"))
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
