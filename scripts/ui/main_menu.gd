extends Control

const GAME_SCENE := "res://scenes/game.tscn"
const MAP_PREVIEW_SCRIPT := preload("res://scripts/ui/map_preview.gd")
const BG := Color("#0b1017")
const PANEL := Color("#151e29")
const PANEL_HOVER := Color("#202d3a")
const ACCENT := Color("#e8a43b")
const MUTED := Color("#9aa9b8")
const WHITE := Color("#edf2f6")

var selected_mode := "5v5 Rekabetçi"
var selected_map := "Dust II"
var mode_buttons: Dictionary = {}
var map_buttons: Dictionary = {}
var nav_buttons: Dictionary = {}
var status_label: Label
var page_host: VBoxContainer
var map_preview: Control
var current_page := "ANA SAYFA"
var is_portrait := false
var _slider_change_in_progress := false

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
	var logo_mark := TextureRect.new()
	logo_mark.name = "StrikeFlameMark"
	logo_mark.custom_minimum_size = Vector2(44.0, 44.0)
	logo_mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo_mark.texture = load("res://assets/ui/strike_flame_mark.svg") as Texture2D
	top.add_child(logo_mark)
	if logo_mark.texture == null:
		var fallback_logo := Label.new()
		fallback_logo.text = "SF"
		fallback_logo.add_theme_font_size_override("font_size", 34 if is_portrait else 38)
		fallback_logo.add_theme_color_override("font_color", ACCENT)
		top.add_child(fallback_logo)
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
	var maps := _choice_row(["Dust II", "Inferno", "Sandyard", "Vertigo"], map_buttons, false)
	page_host.add_child(maps)
	var preview_panel := PanelContainer.new()
	preview_panel.add_theme_stylebox_override("panel", _panel_style(Color("#101923"), Color("#40525e")))
	page_host.add_child(preview_panel)
	map_preview = MAP_PREVIEW_SCRIPT.new() as Control
	map_preview.name = "MapPreview"
	map_preview.call("set_map", selected_map)
	map_preview.call("set_mode", selected_mode)
	preview_panel.add_child(map_preview)
	var map_details := _label("DUST II  •  INFERNO  •  SANDYARD  •  VERTIGO", 13, MUTED)
	map_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page_host.add_child(map_details)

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

func _game_settings() -> Node:
	return get_node_or_null("/root/GameSettings")

func _setting_value(setting_name: String, fallback: Variant) -> Variant:
	var settings := _game_settings()
	return settings.get(setting_name) if is_instance_valid(settings) else fallback

func _set_setting(setting_name: String, value: Variant) -> void:
	var settings := _game_settings()
	if not is_instance_valid(settings):
		return
	settings.set(setting_name, value)
	if not _slider_change_in_progress:
		settings.call("save_settings")
	else:
		# Keep the resolution scale and FOV responsive while the user drags sliders.
		if setting_name == "render_scale" or setting_name == "camera_fov":
			settings.call("apply_graphics")

func _show_settings() -> void:
	_clear_page()
	page_host.add_child(_label("AYARLAR", 30 if is_portrait else 34, WHITE))
	page_host.add_child(_label("GÖRÜNTÜ KALİTESİ", 18, ACCENT))
	var graphics_panel := _settings_panel()
	page_host.add_child(graphics_panel)
	var graphics_column := VBoxContainer.new()
	graphics_column.add_theme_constant_override("separation", 10)
	graphics_panel.add_child(graphics_column)
	_add_setting_picker(graphics_column, "Grafik profili", ["Düşük", "Orta", "Yüksek"], str(_setting_value("graphics_quality", "Orta")), _on_graphics_quality_changed)
	_add_setting_picker(graphics_column, "FPS sınırı", ["30", "60", "90", "120"], str(int(_setting_value("target_fps", 60))), _on_target_fps_changed)
	_add_setting_slider(graphics_column, "3D çözünürlük ölçeği", 0.65, 1.0, 0.05, float(_setting_value("render_scale", 0.88)), _on_render_scale_changed)
	var filter_options := ["2x", "4x", "8x", "16x"]
	var filter_index := clampi(int(_setting_value("anisotropic_filtering_level", 2)) - 1, 0, 3)
	_add_setting_picker(graphics_column, "Anizotropik doku filtresi", filter_options, filter_options[filter_index], _on_anisotropic_filter_changed)
	_add_setting_slider(graphics_column, "Görüş açısı (FOV)", 70.0, 110.0, 1.0, float(_setting_value("camera_fov", 85.0)), _on_camera_fov_changed)
	graphics_column.add_child(_label("Düşük: daha yüksek performans  •  Yüksek: daha net görüntü ve gölgeler", 13, MUTED))

	page_host.add_child(_label("NİŞAN VE KONTROLLER", 18, ACCENT))
	var control_panel := _settings_panel()
	page_host.add_child(control_panel)
	var control_column := VBoxContainer.new()
	control_column.add_theme_constant_override("separation", 9)
	control_panel.add_child(control_column)
	_add_setting_slider(control_column, "Yatay nişan hassasiyeti", 0.5, 2.5, 0.05, float(_setting_value("look_sensitivity", 1.0)), _on_look_sensitivity_changed)
	_add_setting_slider(control_column, "Dikey nişan hassasiyeti", 0.5, 2.5, 0.05, float(_setting_value("look_vertical_sensitivity", 1.0)), _on_look_vertical_sensitivity_changed)
	_add_setting_slider(control_column, "Joystick boyutu", 0.75, 1.35, 0.05, float(_setting_value("joystick_scale", 1.0)), _on_joystick_scale_changed)
	_add_setting_picker(control_column, "Joystick tipi", ["Sabit", "Dinamik"], str(_setting_value("joystick_mode", "Sabit")), _on_joystick_mode_changed)
	_add_setting_picker(control_column, "Koşu düğmesi", ["Basılı tut", "Dokunarak aç/kapat"], str(_setting_value("sprint_mode", "Basılı tut")), _on_sprint_mode_changed)
	_add_setting_slider(control_column, "Nişan alırken hassasiyet", 0.35, 1.0, 0.05, float(_setting_value("aim_sensitivity", 0.72)), _on_aim_sensitivity_changed)
	_add_setting_slider(control_column, "Joystick ölü bölgesi", 0.05, 0.30, 0.01, float(_setting_value("joystick_deadzone", 0.12)), _on_joystick_deadzone_changed)
	_add_setting_slider(control_column, "Aksiyon tuşu boyutu", 0.75, 1.35, 0.05, float(_setting_value("button_scale", 1.0)), _on_button_scale_changed)
	_add_setting_picker(control_column, "Kontrol yerleşimi", ["Sağ el", "Sol el"], str(_setting_value("control_handedness", "Sağ el")), _on_control_handedness_changed)
	control_column.add_child(_label("Sol el düzeni hareket joystick'ini sağa, ateş ve aksiyon tuşlarını sola taşır.", 13, MUTED))
	var invert_touch := CheckButton.new()
	invert_touch.text = "Dokunmatik dikey ekseni ters çevir"
	invert_touch.button_pressed = bool(_setting_value("invert_look_y", false))
	invert_touch.toggled.connect(_on_invert_look_toggled)
	control_column.add_child(invert_touch)

	page_host.add_child(_label("JİROSKOP", 18, ACCENT))
	var gyro_panel := _settings_panel()
	page_host.add_child(gyro_panel)
	var gyro_column := VBoxContainer.new()
	gyro_column.add_theme_constant_override("separation", 9)
	gyro_panel.add_child(gyro_column)
	var gyro_toggle := CheckButton.new()
	gyro_toggle.text = "Jiroskopla nişan alma"
	gyro_toggle.button_pressed = bool(_setting_value("gyro_enabled", false))
	gyro_toggle.add_theme_font_size_override("font_size", 17)
	gyro_toggle.toggled.connect(_on_gyro_toggled)
	gyro_column.add_child(gyro_toggle)
	_add_setting_slider(gyro_column, "Yatay jiroskop hassasiyeti", 0.5, 4.0, 0.1, float(_setting_value("gyro_sensitivity", 1.6)), _on_gyro_sensitivity_changed)
	_add_setting_slider(gyro_column, "Dikey jiroskop hassasiyeti", 0.5, 4.0, 0.1, float(_setting_value("gyro_vertical_sensitivity", 1.6)), _on_gyro_vertical_sensitivity_changed)
	_add_setting_slider(gyro_column, "Jiroskop hareket eşiği", 0.0, 0.10, 0.005, float(_setting_value("gyro_deadzone", 0.02)), _on_gyro_deadzone_changed)
	var invert_gyro := CheckButton.new()
	invert_gyro.text = "Jiroskop dikey eksenini ters çevir"
	invert_gyro.button_pressed = bool(_setting_value("gyro_invert_y", false))
	invert_gyro.toggled.connect(_on_gyro_invert_toggled)
	gyro_column.add_child(invert_gyro)
	_add_setting_picker(gyro_column, "Jiroskop çalışma şekli", ["Sürekli", "Sağ alanda dokunurken"], str(_setting_value("gyro_mode", "Sürekli")), _on_gyro_mode_changed)
	gyro_column.add_child(_label("Not: Jiroskop seçeneği sensörü destekleyen telefonlarda çalışır.", 13, MUTED))

	var reset := Button.new()
	reset.text = "VARSAYILAN AYARLARA DÖN"
	reset.custom_minimum_size.y = 50
	reset.pressed.connect(_reset_settings)
	control_column.add_child(reset)
	_add_back_button()

func _settings_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel_style(PANEL, Color("#304050")))
	return panel

func _add_setting_picker(parent: VBoxContainer, caption: String, options: Array, selected: String, callback: Callable) -> void:
	parent.add_child(_label(caption, 15, WHITE))
	var picker := OptionButton.new()
	picker.custom_minimum_size.y = 46
	picker.add_theme_font_size_override("font_size", 17)
	for option in options:
		picker.add_item(str(option))
	var selected_index := options.find(selected)
	picker.select(maxi(0, selected_index))
	picker.item_selected.connect(func(index: int) -> void: callback.call(str(options[index])))
	parent.add_child(picker)

func _add_setting_slider(parent: VBoxContainer, caption: String, minimum: float, maximum: float, step: float, initial: float, callback: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_child(_label(caption, 14, WHITE))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	var value_label := _label("%.2f" % initial, 14, ACCENT)
	row.add_child(value_label)
	parent.add_child(row)
	var slider := HSlider.new()
	slider.min_value = minimum
	slider.max_value = maximum
	slider.step = step
	slider.value = initial
	slider.custom_minimum_size.y = 30
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value_changed.connect(func(value: float) -> void:
		value_label.text = "%.2f" % value
		_slider_change_in_progress = true
		callback.call(value)
		_slider_change_in_progress = false
	)
	slider.drag_ended.connect(func(value_changed: bool) -> void:
		if value_changed:
			var settings := _game_settings()
			if is_instance_valid(settings):
				settings.call("save_settings")
	)
	parent.add_child(slider)

func _on_graphics_quality_changed(value: String) -> void:
	_set_setting("graphics_quality", value)

func _on_render_scale_changed(value: float) -> void:
	_set_setting("render_scale", value)

func _on_anisotropic_filter_changed(value: String) -> void:
	var level := 2
	match value:
		"2x": level = 1
		"4x": level = 2
		"8x": level = 3
		"16x": level = 4
	_set_setting("anisotropic_filtering_level", level)

func _on_aim_sensitivity_changed(value: float) -> void:
	_set_setting("aim_sensitivity", value)

func _on_joystick_mode_changed(value: String) -> void:
	_set_setting("joystick_mode", value)

func _on_sprint_mode_changed(value: String) -> void:
	_set_setting("sprint_mode", value)

func _on_camera_fov_changed(value: float) -> void:
	_set_setting("camera_fov", value)

func _on_target_fps_changed(value: String) -> void:
	_set_setting("target_fps", int(value))

func _on_look_sensitivity_changed(value: float) -> void:
	_set_setting("look_sensitivity", value)

func _on_look_vertical_sensitivity_changed(value: float) -> void:
	_set_setting("look_vertical_sensitivity", value)

func _on_invert_look_toggled(enabled: bool) -> void:
	_set_setting("invert_look_y", enabled)

func _on_joystick_deadzone_changed(value: float) -> void:
	_set_setting("joystick_deadzone", value)

func _on_joystick_scale_changed(value: float) -> void:
	_set_setting("joystick_scale", value)

func _on_button_scale_changed(value: float) -> void:
	_set_setting("button_scale", value)

func _on_control_handedness_changed(value: String) -> void:
	_set_setting("control_handedness", value)

func _on_gyro_toggled(enabled: bool) -> void:
	_set_setting("gyro_enabled", enabled)

func _on_gyro_sensitivity_changed(value: float) -> void:
	_set_setting("gyro_sensitivity", value)

func _on_gyro_vertical_sensitivity_changed(value: float) -> void:
	_set_setting("gyro_vertical_sensitivity", value)

func _on_gyro_invert_toggled(enabled: bool) -> void:
	_set_setting("gyro_invert_y", enabled)

func _on_gyro_deadzone_changed(value: float) -> void:
	_set_setting("gyro_deadzone", value)

func _on_gyro_mode_changed(value: String) -> void:
	_set_setting("gyro_mode", value)

func _reset_settings() -> void:
	_slider_change_in_progress = true
	_set_setting("graphics_quality", "Orta")
	_set_setting("render_scale", 0.88)
	_set_setting("anisotropic_filtering_level", 2)
	_set_setting("target_fps", 60)
	_set_setting("look_sensitivity", 1.0)
	_set_setting("look_vertical_sensitivity", 1.0)
	_set_setting("aim_sensitivity", 0.72)
	_set_setting("invert_look_y", false)
	_set_setting("gyro_enabled", false)
	_set_setting("gyro_sensitivity", 1.6)
	_set_setting("gyro_vertical_sensitivity", 1.6)
	_set_setting("gyro_invert_y", false)
	_set_setting("gyro_deadzone", 0.02)
	_set_setting("gyro_mode", "Sürekli")
	_set_setting("joystick_scale", 1.0)
	_set_setting("joystick_deadzone", 0.12)
	_set_setting("joystick_mode", "Sabit")
	_set_setting("sprint_mode", "Basılı tut")
	_set_setting("control_handedness", "Sağ el")
	_set_setting("button_scale", 1.0)
	_set_setting("camera_fov", 85.0)
	_slider_change_in_progress = false
	var settings := _game_settings()
	if is_instance_valid(settings):
		settings.call("save_settings")
	_show_settings()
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
	map_preview = null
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
	if is_instance_valid(map_preview):
		map_preview.call("set_mode", selected_mode)
	for key in mode_buttons:
		var button: Button = mode_buttons[key]
		button.add_theme_stylebox_override("normal", _panel_style(Color("#253444") if key == selected_mode else PANEL, ACCENT if key == selected_mode else Color("#304050")))
	_update_status()

func _select_map(value: String) -> void:
	selected_map = value
	if is_instance_valid(map_preview):
		map_preview.call("set_map", selected_map)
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
