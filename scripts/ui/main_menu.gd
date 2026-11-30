extends Control

const GAME_SCENE := "res://scenes/game.tscn"
const BG := Color("#0b1017")
const PANEL := Color("#151e29")
const PANEL_HOVER := Color("#202d3a")
const ACCENT := Color("#e8a43b")
const MUTED := Color("#8795a4")
const WHITE := Color("#edf2f6")

var selected_mode := "1v1 Düello"
var selected_map := "Dust II"
var mode_buttons: Dictionary = {}
var map_buttons: Dictionary = {}
var status_label: Label

func _ready() -> void:
	_build_menu()

func _build_menu() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background := ColorRect.new()
	background.color = BG
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)

	var top := HBoxContainer.new()
	top.custom_minimum_size.y = 48
	top.add_theme_constant_override("separation", 22)
	root.add_child(top)
	_pad(top, 18, 0)
	var logo := Label.new()
	logo.text = "SF"
	logo.add_theme_font_size_override("font_size", 27)
	logo.add_theme_color_override("font_color", ACCENT)
	top.add_child(logo)
	var brand := Label.new()
	brand.text = "STRIKE FLAME"
	brand.add_theme_font_size_override("font_size", 20)
	brand.add_theme_color_override("font_color", WHITE)
	top.add_child(brand)
	var top_spacer := Control.new()
	top_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(top_spacer)
	var credits := Label.new()
	credits.text = "●  800"
	credits.add_theme_font_size_override("font_size", 16)
	credits.add_theme_color_override("font_color", Color("#e9c477"))
	credits.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(credits)
	_pad(top, 26, 0)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 0)
	root.add_child(body)

	var sidebar := VBoxContainer.new()
	sidebar.custom_minimum_size.x = 150
	sidebar.add_theme_constant_override("separation", 8)
	body.add_child(sidebar)
	_pad(sidebar, 20, 12)
	_add_nav(sidebar, "⌂", "ANA SAYFA", true)
	_add_nav(sidebar, "◈", "ENVANTER", false)
	_add_nav(sidebar, "▣", "MAĞAZA", false)
	_add_nav(sidebar, "◇", "KASALAR", false)
	_add_nav(sidebar, "⚙", "AYARLAR", false)
	var side_spacer := Control.new()
	side_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sidebar.add_child(side_spacer)
	var profile := Label.new()
	profile.text = "OYUNCU\nSEVİYE 01"
	profile.add_theme_font_size_override("font_size", 12)
	profile.add_theme_color_override("font_color", MUTED)
	sidebar.add_child(profile)
	_pad(sidebar, 20, 12)

	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 8)
	body.add_child(content)
	_pad(content, 18, 5)

	var heading := HBoxContainer.new()
	content.add_child(heading)
	var heading_text := VBoxContainer.new()
	heading_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(heading_text)
	var eyebrow := _label("MULTIPLAYER  /  OFFLINE", 11, ACCENT)
	heading_text.add_child(eyebrow)
	var title := _label("OYNA", 26, WHITE)
	heading_text.add_child(title)
	var subtitle := _label("Modunu seç, haritanı belirle ve çatışmaya katıl.", 14, MUTED)
	heading_text.add_child(subtitle)
	var online := _label("SUNUCU: ÇEVRİMDIŞI", 11, Color("#d7a75a"))
	online.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	heading.add_child(online)

	var hero := PanelContainer.new()
	hero.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hero.custom_minimum_size.y = 82
	hero.add_theme_stylebox_override("panel", _panel_style(Color("#182635"), Color("#33485b")))
	content.add_child(hero)
	var hero_row := HBoxContainer.new()
	hero_row.add_theme_constant_override("separation", 20)
	hero.add_child(hero_row)
	var hero_copy := VBoxContainer.new()
	hero_copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_copy.alignment = BoxContainer.ALIGNMENT_CENTER
	hero_row.add_child(hero_copy)
	hero_copy.add_child(_label("STRIKE FLAME  /  TACTICAL OPERATIONS", 11, ACCENT))
	hero_copy.add_child(_label("HER ROUND\nKENDİ HİKÂYESİNİ YAZAR.", 19, WHITE))
	hero_copy.add_child(_label("Hassas nişan al. Takımını koru. Hedefi tamamla.", 13, MUTED))
	var hero_art := PanelContainer.new()
	hero_art.custom_minimum_size.x = 145
	hero_art.add_theme_stylebox_override("panel", _panel_style(Color("#223344"), Color("#435b70")))
	hero_row.add_child(hero_art)
	var art_label := _label("OPERATÖR\nÖNİZLEMESİ", 13, Color("#b6c4d0"))
	art_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	art_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hero_art.add_child(art_label)

	content.add_child(_label("OYUN MODU", 13, WHITE))
	var modes := HBoxContainer.new()
	modes.add_theme_constant_override("separation", 10)
	content.add_child(modes)
	for mode in ["1v1 Düello", "2v2 Yoldaş", "5v5 Rekabetçi"]:
		var button := _choice_button(mode, selected_mode == mode)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_select_mode.bind(mode))
		modes.add_child(button)
		mode_buttons[mode] = button

	content.add_child(_label("HARİTA", 13, WHITE))
	var maps := HBoxContainer.new()
	maps.add_theme_constant_override("separation", 10)
	content.add_child(maps)
	for map_name in ["Dust II", "Inferno", "Sandyard", "Vertigo"]:
		var button := _choice_button(map_name, selected_map == map_name)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_select_map.bind(map_name))
		maps.add_child(button)
		map_buttons[map_name] = button

	var play_row := HBoxContainer.new()
	play_row.add_theme_constant_override("separation", 14)
	content.add_child(play_row)
	var play := Button.new()
	play.text = "MAÇA GİR     ▶"
	play.custom_minimum_size = Vector2(0, 48)
	play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	play.add_theme_font_size_override("font_size", 20)
	play.add_theme_color_override("font_color", Color("#101820"))
	play.add_theme_stylebox_override("normal", _panel_style(ACCENT, ACCENT))
	play.add_theme_stylebox_override("hover", _panel_style(Color("#f5bd62"), Color("#f5bd62")))
	play.pressed.connect(_start_match)
	play_row.add_child(play)
	status_label = _label("1v1 DÜELLO  •  DUST II", 12, MUTED)
	status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	play_row.add_child(status_label)
	_pad(content, 18, 2)

	var footer := HBoxContainer.new()
	footer.custom_minimum_size.y = 22
	root.add_child(footer)
	_pad(footer, 18, 0)
	footer.add_child(_label("STRIKE FLAME  ©  2026", 10, MUTED))
	var foot_spacer := Control.new()
	foot_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(foot_spacer)
	footer.add_child(_label("BUILD 0.1  •  ANDROID", 10, MUTED))
	_pad(footer, 28, 0)

func _pad(parent: Control, horizontal: float, vertical: float) -> void:
	parent.add_theme_constant_override("margin_left", int(horizontal))
	parent.add_theme_constant_override("margin_right", int(horizontal))
	parent.add_theme_constant_override("margin_top", int(vertical))
	parent.add_theme_constant_override("margin_bottom", int(vertical))

func _label(value: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label

func _add_nav(parent: VBoxContainer, glyph: String, caption: String, active: bool) -> void:
	var label := _label(glyph + "   " + caption, 13, ACCENT if active else MUTED)
	label.custom_minimum_size.y = 42
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	parent.add_child(label)

func _choice_button(caption: String, active: bool) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 34
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color", WHITE)
	button.add_theme_stylebox_override("normal", _panel_style(Color("#253444") if active else PANEL, ACCENT if active else Color("#304050")))
	button.add_theme_stylebox_override("hover", _panel_style(PANEL_HOVER, ACCENT))
	return button

func _panel_style(fill: Color, outline: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = outline
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	return style

func _select_mode(value: String) -> void:
	selected_mode = value
	for key in mode_buttons:
		var button: Button = mode_buttons[key]
		button.add_theme_stylebox_override("normal", _panel_style(Color("#253444") if key == selected_mode else PANEL, ACCENT if key == selected_mode else Color("#304050")))
	_update_status()

func _select_map(value: String) -> void:
	selected_map = value
	for key in map_buttons:
		var button: Button = map_buttons[key]
		button.add_theme_stylebox_override("normal", _panel_style(Color("#253444") if key == selected_map else PANEL, ACCENT if key == selected_map else Color("#304050")))
	_update_status()

func _update_status() -> void:
	if is_instance_valid(status_label):
		status_label.text = selected_mode.to_upper() + "  •  " + selected_map.to_upper()

func _start_match() -> void:
	get_tree().set_meta("selected_game_mode", selected_mode)
	get_tree().set_meta("selected_map", selected_map)
	status_label.text = "MAÇ YÜKLENİYOR..."
	var packed_scene := ResourceLoader.load(GAME_SCENE, "PackedScene") as PackedScene
	if packed_scene == null:
		status_label.text = "OYUN SAHNESİ YÜKLENEMEDİ"
		push_error("MainMenu: Could not load " + GAME_SCENE + ". Check scene and attached scripts in the Godot debugger.")
		return
	# Instantiate once before changing scenes: a PackedScene resource can load even
	# when one of its node declarations is invalid (e.g. a missing parent path).
	var preview := packed_scene.instantiate()
	if preview == null:
		status_label.text = "OYUN SAHNESİ HATALI"
		push_error("MainMenu: " + GAME_SCENE + " loaded as PackedScene but could not instantiate. Inspect scene node parent paths and scripts.")
		return
	preview.free()
	var error := get_tree().change_scene_to_packed(packed_scene)
	if error != OK:
		status_label.text = "SAHNE AÇILAMADI  •  " + error_string(error)
		push_error("MainMenu: change_scene_to_packed failed: " + error_string(error))
