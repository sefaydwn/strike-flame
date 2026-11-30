extends Control

const GAME_SCENE := "res://scenes/game.tscn"

var mode_select: OptionButton
var map_select: OptionButton
var status_label: Label

func _ready() -> void:
	_build_menu()

func _build_menu() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var background := ColorRect.new()
	background.color = Color("#090f18")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var glow := ColorRect.new()
	glow.color = Color(0.10, 0.19, 0.25, 0.28)
	glow.position = Vector2(0, 0)
	glow.size = Vector2(520, 900)
	glow.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	background.add_child(glow)

	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)

	var header := HBoxContainer.new()
	header.custom_minimum_size.y = 78
	header.add_theme_constant_override("separation", 18)
	root.add_child(header)
	var header_pad := Control.new()
	header_pad.custom_minimum_size.x = 38
	header.add_child(header_pad)
	var brand := Label.new()
	brand.text = "STRIKE  /  FLAME"
	brand.add_theme_font_size_override("font_size", 23)
	brand.add_theme_color_override("font_color", Color("#e9f0f5"))
	header.add_child(brand)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	var build_tag := Label.new()
	build_tag.text = "TACTICAL FPS     •     OFFLINE"
	build_tag.add_theme_font_size_override("font_size", 12)
	build_tag.add_theme_color_override("font_color", Color("#8293a4"))
	build_tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(build_tag)
	var right_pad := Control.new()
	right_pad.custom_minimum_size.x = 38
	header.add_child(right_pad)

	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(590, 470)
	panel.add_theme_stylebox_override("panel", _panel_style())
	center.add_child(panel)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 14)
	panel.add_child(content)

	var top_space := Control.new()
	top_space.custom_minimum_size.y = 18
	content.add_child(top_space)

	var eyebrow := Label.new()
	eyebrow.text = "SEASON  ZERO     /     COMBAT READY"
	eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	eyebrow.add_theme_font_size_override("font_size", 12)
	eyebrow.add_theme_color_override("font_color", Color("#e5a84b"))
	content.add_child(eyebrow)

	var title := Label.new()
	title.text = "STRIKE FLAME"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", Color("#f3f6f8"))
	content.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "TAKTİKSEL ÇATIŞMA  •  HER RAUNT YENİ BİR MÜCADELE"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 11)
	subtitle.add_theme_color_override("font_color", Color("#91a0ae"))
	content.add_child(subtitle)

	var gap := Control.new()
	gap.custom_minimum_size.y = 14
	content.add_child(gap)

	var selectors := HBoxContainer.new()
	selectors.add_theme_constant_override("separation", 12)
	content.add_child(selectors)
	mode_select = _add_selector(selectors, "OYUN MODU", ["5v5 Rekabetçi", "2v2 Yoldaş"])
	map_select = _add_selector(selectors, "HARİTA", ["Dust II", "Inferno", "Sandyard", "Vertigo"])

	var play := Button.new()
	play.text = "MAÇA GİR   〉"
	play.custom_minimum_size = Vector2(0, 58)
	play.add_theme_font_size_override("font_size", 18)
	play.add_theme_color_override("font_color", Color("#101820"))
	play.add_theme_stylebox_override("normal", _button_style(Color("#e5a84b")))
	play.add_theme_stylebox_override("hover", _button_style(Color("#f2bd68")))
	play.add_theme_stylebox_override("pressed", _button_style(Color("#c88a35")))
	play.pressed.connect(_start_match)
	content.add_child(play)

	status_label = Label.new()
	status_label.text = "ÇEVRİMDIŞI ANTRENMAN  •  YAKINDA DAHA FAZLA İÇERİK"
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_font_size_override("font_size", 10)
	status_label.add_theme_color_override("font_color", Color("#718191"))
	content.add_child(status_label)

	var bottom_space := Control.new()
	bottom_space.custom_minimum_size.y = 10
	content.add_child(bottom_space)

	var footer := Label.new()
	footer.text = "STRIKE FLAME  /  ANDROID"
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_font_size_override("font_size", 10)
	footer.add_theme_color_override("font_color", Color("#526170"))
	root.add_child(footer)

func _add_selector(parent: HBoxContainer, caption: String, options: Array) -> OptionButton:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 7)
	parent.add_child(column)
	var label := Label.new()
	label.text = caption
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", Color("#9aa9b7"))
	column.add_child(label)
	var selector := OptionButton.new()
	selector.custom_minimum_size.y = 46
	selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	selector.add_theme_stylebox_override("normal", _button_style(Color("#1b2835")))
	selector.add_theme_stylebox_override("hover", _button_style(Color("#263747")))
	selector.add_theme_color_override("font_color", Color("#edf2f5"))
	for option in options:
		selector.add_item(str(option))
	column.add_child(selector)
	return selector

func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#111c27")
	style.border_color = Color("#293b4b")
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = 34
	style.content_margin_right = 34
	style.content_margin_top = 24
	style.content_margin_bottom = 24
	return style

func _button_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(5)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 9
	style.content_margin_bottom = 9
	return style

func _start_match() -> void:
	if mode_select == null or map_select == null:
		return
	get_tree().set_meta("selected_game_mode", mode_select.get_item_text(mode_select.selected))
	get_tree().set_meta("selected_map", map_select.get_item_text(map_select.selected))
	status_label.text = "MAÇ HAZIRLANIYOR..."
	var error := get_tree().change_scene_to_file(GAME_SCENE)
	if error != OK:
		status_label.text = "OYUN SAHNESİ AÇILAMADI  •  " + str(error)
