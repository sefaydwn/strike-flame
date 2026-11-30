extends Control

const GAME_SCENE := "res://scenes/game.tscn"
const BG := Color("#0b1017")
const PANEL := Color("#151e29")
const PANEL_HOVER := Color("#202d3a")
const ACCENT := Color("#e8a43b")
const MUTED := Color("#9aa9b8")
const WHITE := Color("#edf2f6")

var selected_mode := "1v1 Düello"
var selected_map := "Dust II"
var mode_buttons: Dictionary = {}
var map_buttons: Dictionary = {}
var nav_buttons: Dictionary = {}
var status_label: Label
var page_host: VBoxContainer
var current_page := "ANA SAYFA"
var is_portrait := false

func _ready() -> void:
	_build_menu()

func _build_menu() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var viewport := get_viewport_rect().size
	is_portrait = viewport.x < viewport.y or viewport.x < 900.0
	var background := ColorRect.new()
	background.color = BG
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var safe_root := MarginContainer.new()
	safe_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	safe_root.add_theme_constant_override("margin_left", 14 if is_portrait else 28)
	safe_root.add_theme_constant_override("margin_right", 14 if is_portrait else 28)
	safe_root.add_theme_constant_override("margin_top", 10 if is_portrait else 18)
	safe_root.add_theme_constant_override("margin_bottom", 10 if is_portrait else 18)
	add_child(safe_root)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	safe_root.add_child(root)
	_build_header(root)

	var navigation := HBoxContainer.new()
	navigation.add_theme_constant_override("separation", 6)
	root.add_child(navigation)
	for item in ["ANA SAYFA", "ENVANTER", "MAĞAZA", "KASALAR", "AYARLAR"]:
		var nav := Button.new()
		nav.text = _nav_caption(item)
		nav.custom_minimum_size = Vector2(0, 56 if is_portrait else 60)
		nav.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nav.add_theme_font_size_override("font_size", 14 if is_portrait else 18)
		nav.add_theme_color_override("font_color", WHITE)
		nav.add_theme_stylebox_override("normal", _panel_style(Color("#253444") if item == current_page else PANEL, ACCENT if item == current_page else Color("#304050")))
		nav.add_theme_stylebox_override("hover", _panel_style(PANEL_HOVER, ACCENT))
		nav.pressed.connect(_open_page.bind(item))
		navigation.add_child(nav)
		nav_buttons[item] = nav

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	page_host = VBoxContainer.new()
	page_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page_host.add_theme_constant_override("separation", 12)
	scroll.add_child(page_host)
	_show_home()

	var footer := HBoxContainer.new()
	footer.custom_minimum_size.y = 22
	root.add_child(footer)
	footer.add_child(_label("STRIKE FLAME  ©  2026", 12, MUTED))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer)
	footer.add_child(_label("ANDROID  •  BUILD 0.1", 12, MUTED))

func _build_header(parent: VBoxContainer) -> void:
	var top := HBoxContainer.new()
	top.custom_minimum_size.y = 48
	top.add_theme_constant_override("separation", 10)
	parent.add_child(top)
	var logo := Label.new()
	logo.text = "SF"
	logo.add_theme_font_size_override("font_size", 34 if is_portrait else 38)
	logo.add_theme_color_override("font_color", ACCENT)
	top.add_child(logo)
	var brand := Label.new()
	brand.text = "STRIKE FLAME"
	brand.add_theme_font_size_override("font_size", 24 if is_portrait else 28)
	brand.add_theme_color_override("font_color", WHITE)
	brand.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(brand)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)
	var credits := Label.new()
	credits.text = "●  800"
	credits.add_theme_font_size_override("font_size", 16)
	credits.add_theme_color_override("font_color", Color("#e9c477"))
	credits.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(credits)

func _show_home() -> void:
	_clear_page()
	page_host.add_child(_label("MULTIPLAYER  /  OFFLINE", 13, ACCENT))
	page_host.add_child(_label("OYNA", 34 if is_portrait else 38, WHITE))
	page_host.add_child(_label("Modunu seç, haritanı belirle ve çatışmaya katıl.", 18, MUTED))

	var hero := PanelContainer.new()
	hero.add_theme_stylebox_override("panel", _panel_style(Color("#182635"), Color("#435b70")))
	page_host.add_child(hero)
	var hero_copy := VBoxContainer.new()
	hero.add_child(hero_copy)
	hero_copy.add_child(_label("STRIKE FLAME  /  TACTICAL OPERATIONS", 13, ACCENT))
	hero_copy.add_child(_label("HER ROUND KENDİ HİKÂYESİNİ YAZAR.", 24 if is_portrait else 27, WHITE))
	hero_copy.add_child(_label("Hassas nişan al. Takımını koru. Hedefi tamamla.", 17, MUTED))

	page_host.add_child(_label("OYUN MODU", 18, WHITE))
	var modes := _choice_row(["1v1 Düello", "2v2 Yoldaş", "5v5 Rekabetçi"], mode_buttons, true)
	page_host.add_child(modes)
	page_host.add_child(_label("HARİTA", 18, WHITE))
	var map_card := PanelContainer.new()
	map_card.add_theme_stylebox_override("panel", _panel_style(Color("#253444"), ACCENT))
	page_host.add_child(map_card)
	var map_copy := VBoxContainer.new()
	map_copy.add_theme_constant_override("separation", 3)
	map_card.add_child(map_copy)
	map_copy.add_child(_label("DUST II", 22, WHITE))
	map_copy.add_child(_label("A Long • Mid • Catwalk • B Tunnels • A/B bombalama alanları", 13, MUTED))

	var play := Button.new()
	play.text = "MAÇA GİR     ▶"
	play.custom_minimum_size.y = 68
	play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	play.add_theme_font_size_override("font_size", 24)
	play.add_theme_color_override("font_color", Color("#101820"))
	play.add_theme_stylebox_override("normal", _panel_style(ACCENT, ACCENT))
	play.add_theme_stylebox_override("hover", _panel_style(Color("#f5bd62"), Color("#f5bd62")))
	play.pressed.connect(_start_match)
	page_host.add_child(play)
	status_label = _label(selected_mode.to_upper() + "  •  " + selected_map.to_upper(), 14, MUTED)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page_host.add_child(status_label)

func _choice_row(items: Array, target: Dictionary, is_mode: bool) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	for item in items:
		var button := _choice_button(item, (selected_mode == item) if is_mode else (selected_map == item))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = 54 if is_portrait else 52
		if is_mode:
			button.pressed.connect(_select_mode.bind(item))
		else:
			button.pressed.connect(_select_map.bind(item))
		row.add_child(button)
		target[item] = button
	return row

func _open_page(page: String) -> void:
	current_page = page
	for key in nav_buttons:
		var button: Button = nav_buttons[key]
		button.add_theme_stylebox_override("normal", _panel_style(Color("#253444") if key == current_page else PANEL, ACCENT if key == current_page else Color("#304050")))
	match page:
		"ANA SAYFA":
			_show_home()
		"ENVANTER":
			_show_info_page("ENVANTER", "SİLAH KOLEKSİYONU", "Sahip olduğun ekipmanlar burada listelenecek. Şu an temel envanter altyapısı hazırlanıyor.", "AKTİF EKİPMAN\nAK-47  •  STANDART\nTABANCA  •  STANDART")
		"MAĞAZA":
			_show_info_page("MAĞAZA", "SİLAH MAĞAZASI", "Mağaza arayüzü hazırlandığında silah ve kozmetik içerikleri burada görüntülenecek.", "MAĞAZA DURUMU\nÇEVRİMDIŞI MOD\nSATIN ALMA KAPALI")
		"KASALAR":
			_show_info_page("KASALAR", "KASA MERKEZİ", "Kasa ve kozmetik açma sistemi henüz aktif değil.", "KASA MERKEZİ\nİÇERİKLER DAHA SONRA EKLENECEK")
		"AYARLAR":
			_show_settings()

func _show_info_page(title_text: String, heading: String, description: String, detail: String) -> void:
	_clear_page()
	page_host.add_child(_label(title_text, 30 if is_portrait else 34, WHITE))
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel_style(Color("#182635"), Color("#435b70")))
	page_host.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)
	column.add_child(_label(heading, 19, ACCENT))
	var desc := _label(description, 16, MUTED)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(desc)
	var details := _label(detail, 16, WHITE)
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(details)
	_add_back_button()

func _show_settings() -> void:
	_clear_page()
	page_host.add_child(_label("AYARLAR", 30 if is_portrait else 34, WHITE))
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel_style(PANEL, Color("#304050")))
	page_host.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	panel.add_child(column)
	column.add_child(_label("GÖRÜNTÜ", 18, ACCENT))
	_add_setting_option(column, "Grafik kalitesi", ["Düşük", "Orta", "Yüksek"], "Orta")
	_add_setting_option(column, "Hedef FPS", ["30", "60", "90"], "60")
	column.add_child(_label("SES", 18, ACCENT))
	_add_setting_option(column, "Genel ses", ["Kapalı", "50%", "100%"], "100%")
	column.add_child(_label("Kontroller ve hassasiyet seçenekleri sonraki güncellemede eklenecek.", 14, MUTED))
	_add_back_button()

func _add_setting_option(parent: VBoxContainer, caption: String, options: Array, initial: String) -> void:
	parent.add_child(_label(caption, 16, WHITE))
	var picker := OptionButton.new()
	picker.custom_minimum_size.y = 48
	picker.add_theme_font_size_override("font_size", 18)
	for option in options:
		picker.add_item(option)
	picker.select(options.find(initial))
	parent.add_child(picker)

func _add_back_button() -> void:
	var back := Button.new()
	back.text = "‹  ANA SAYFAYA DÖN"
	back.custom_minimum_size.y = 52
	back.add_theme_font_size_override("font_size", 19)
	back.pressed.connect(_open_page.bind("ANA SAYFA"))
	page_host.add_child(back)

func _clear_page() -> void:
	for child in page_host.get_children():
		child.queue_free()
	mode_buttons.clear()
	map_buttons.clear()

func _nav_caption(page: String) -> String:
	match page:
		"ANA SAYFA": return "⌂  OYNA"
		"ENVANTER": return "◈  ENV."
		"MAĞAZA": return "▣  MAĞ."
		"KASALAR": return "◇  KASA"
		"AYARLAR": return "⚙  AYAR"
	return page

func _label(value: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", size + (2 if is_portrait else 1))
	label.add_theme_color_override("font_color", color)
	return label

func _choice_button(caption: String, active: bool) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 52
	button.add_theme_font_size_override("font_size", 17 if is_portrait else 18)
	button.add_theme_color_override("font_color", WHITE)
	button.add_theme_stylebox_override("normal", _panel_style(Color("#253444") if active else PANEL, ACCENT if active else Color("#304050")))
	button.add_theme_stylebox_override("hover", _panel_style(PANEL_HOVER, ACCENT))
	return button

func _panel_style(fill: Color, outline: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = outline
	style.set_border_width_all(1)
	style.set_corner_radius_all(7)
	style.content_margin_left = 14
	style.content_margin_right = 14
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
	get_tree().set_meta("selected_map", "Dust II")
	if is_instance_valid(status_label):
		status_label.text = "MAÇ YÜKLENİYOR..."
	var packed_scene := ResourceLoader.load(GAME_SCENE, "PackedScene") as PackedScene
	if packed_scene == null:
		if is_instance_valid(status_label):
			status_label.text = "OYUN SAHNESİ YÜKLENEMEDİ"
		push_error("MainMenu: Could not load " + GAME_SCENE)
		return
	var preview := packed_scene.instantiate()
	if preview == null:
		if is_instance_valid(status_label):
			status_label.text = "OYUN SAHNESİ HATALI"
		push_error("MainMenu: " + GAME_SCENE + " could not instantiate.")
		return
	preview.free()
	var error := get_tree().change_scene_to_packed(packed_scene)
	if error != OK:
		if is_instance_valid(status_label):
			status_label.text = "SAHNE AÇILAMADI  •  " + error_string(error)
		push_error("MainMenu: change_scene_to_packed failed: " + error_string(error))
