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
var page_scroll: ScrollContainer
var map_preview: Control
var mode_display_button: Button
var current_page := "ANA SAYFA"
var is_portrait := false
var _slider_change_in_progress := false
var _rail_scroll: ScrollContainer
var _rail_column: VBoxContainer

func _ready() -> void:
	resized.connect(_refresh_navigation_layout)
	_build_menu()
	call_deferred("_refresh_navigation_layout")

func _build_menu() -> void:
	# Landscape hub layout follows the supplied reference composition:
	# narrow left rail, profile/friends column, central operator, right promos,
	# currency in the top-right and a large green Play action at bottom-right.
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var viewport := get_viewport_rect().size
	is_portrait = viewport.x < viewport.y
	var backdrop := ColorRect.new()
	backdrop.color = Color("#222b3a")
	var backdrop_shader := load("res://assets/ui/lobby_backdrop.gdshader") as Shader
	if backdrop_shader != null:
		var backdrop_material := ShaderMaterial.new()
		backdrop_material.shader = backdrop_shader
		backdrop.material = backdrop_material
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)

	var left_rail := Panel.new()
	left_rail.anchor_right = 0.068
	left_rail.anchor_bottom = 1.0
	left_rail.add_theme_stylebox_override("panel", _panel_style(Color("#11151d"), Color("#11151d")))
	add_child(left_rail)
	_rail_scroll = ScrollContainer.new()
	_rail_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rail_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	left_rail.add_child(_rail_scroll)
	_rail_column = VBoxContainer.new()
	_rail_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rail_column.add_theme_constant_override("separation", 4)
	_rail_scroll.add_child(_rail_column)
	for item in ["OYNA", "ENVANTER", "MAĞAZA", "KASALAR", "ETKİNLİK", "AYARLAR", "SOHBET"]:
		var nav := Button.new()
		nav.text = _nav_icon(item) + "\n" + _nav_short_label(item)
		nav.tooltip_text = item
		nav.custom_minimum_size = Vector2(0, 56)
		nav.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nav.add_theme_font_size_override("font_size", 13)
		nav.add_theme_color_override("font_color", Color("#e4e7eb"))
		nav.add_theme_stylebox_override("normal", _panel_style(Color("#171c25"), Color("#171c25")))
		nav.add_theme_stylebox_override("hover", _panel_style(Color("#303b4c"), Color("#6c7e91")))
		nav.pressed.connect(_open_page.bind(_nav_page(item)))
		_rail_column.add_child(nav)
		nav_buttons[item] = nav

	var profile := PanelContainer.new()
	profile.anchor_left = 0.078
	profile.anchor_top = 0.012
	profile.anchor_right = 0.245
	profile.anchor_bottom = 0.132
	profile.add_theme_stylebox_override("panel", _panel_style(Color("#202a39"), Color("#202a39")))
	add_child(profile)
	var profile_row := HBoxContainer.new()
	profile_row.add_theme_constant_override("separation", 10)
	profile.add_child(profile_row)
	var avatar := Button.new()
	avatar.text = "SF"
	avatar.custom_minimum_size = Vector2(48, 48)
	avatar.add_theme_font_size_override("font_size", 23)
	avatar.add_theme_color_override("font_color", Color("#f3c6ed"))
	avatar.add_theme_stylebox_override("normal", _panel_style(Color("#66527b"), Color("#a58ac1")))
	avatar.add_theme_stylebox_override("hover", _panel_style(Color("#80699a"), Color("#e2b8f2")))
	avatar.pressed.connect(_open_page.bind("PROFIL"))
	profile_row.add_child(avatar)
	var profile_info := VBoxContainer.new()
	profile_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	profile_row.add_child(profile_info)
	var player_name := Button.new()
	player_name.name = "LobbyPlayerName"
	player_name.text = str(_profile_value("player_name", "FRAG")) + "  ●"
	player_name.alignment = HORIZONTAL_ALIGNMENT_LEFT
	player_name.add_theme_font_size_override("font_size", 16)
	player_name.add_theme_color_override("font_color", WHITE)
	player_name.add_theme_stylebox_override("normal", _panel_style(Color(0, 0, 0, 0), Color(0, 0, 0, 0)))
	player_name.pressed.connect(_open_page.bind("PROFIL"))
	profile_info.add_child(player_name)
	profile_info.add_child(_label("◉  %02d     XP %d / 1000" % [int(_profile_value("level", 1)), int(_profile_value("experience", 0)) % 1000], 12, Color("#d5b34d")))

	var friends := PanelContainer.new()
	friends.anchor_left = 0.078
	friends.anchor_top = 0.15
	friends.anchor_right = 0.245
	friends.anchor_bottom = 0.84
	friends.add_theme_stylebox_override("panel", _panel_style(Color("#252d3a"), Color("#3a4658")))
	add_child(friends)
	var friend_column := VBoxContainer.new()
	friend_column.add_theme_constant_override("separation", 3)
	friends.add_child(friend_column)
	var friend_header := HBoxContainer.new()
	friend_header.add_child(_label("♟  Friends", 15, WHITE))
	var friend_count := _label("• 0 / 8", 13, Color("#9aa9b8"))
	friend_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	friend_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	friend_header.add_child(friend_count)
	friend_column.add_child(friend_header)
	for friend in ["[LqaTM] apich 〝alph", "[PKH] Aura East", "[POTUS] CuckKooo", "[sxema] CuckKooo xd", "[axel] D4RKS1DE", "Deshuz", "[GHOUL] ExeKostya", "[NCORE] ExeKostya"]:
		var friend_row := Button.new()
		friend_row.text = "◉  " + friend + "\n     Offline recently"
		friend_row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		friend_row.custom_minimum_size.y = 48
		friend_row.add_theme_font_size_override("font_size", 12)
		friend_row.add_theme_color_override("font_color", Color("#e0e5eb"))
		friend_row.add_theme_stylebox_override("normal", _panel_style(Color("#252d3a"), Color("#252d3a")))
		friend_row.add_theme_stylebox_override("hover", _panel_style(Color("#344354"), Color("#60778d")))
		friend_row.pressed.connect(_show_friend_detail.bind(friend))
		friend_column.add_child(friend_row)
	var find_friends := Button.new()
	find_friends.text = "＋  Find friends"
	find_friends.custom_minimum_size.y = 34
	find_friends.add_theme_color_override("font_color", WHITE)
	find_friends.add_theme_stylebox_override("normal", _panel_style(Color("#3a4657"), Color("#56677b")))
	find_friends.pressed.connect(_open_page.bind("ARKADAŞLAR"))
	friend_column.add_child(find_friends)

	var currency := HBoxContainer.new()
	currency.anchor_left = 0.79
	currency.anchor_top = 0.012
	currency.anchor_right = 0.985
	currency.anchor_bottom = 0.065
	currency.alignment = BoxContainer.ALIGNMENT_END
	add_child(currency)
	var credits_button := Button.new()
	credits_button.text = "C  %d  ＋" % int(_profile_value("credits", 102))
	credits_button.pressed.connect(_open_page.bind("MAĞAZA"))
	currency.add_child(credits_button)
	var gold_button := Button.new()
	gold_button.text = "G  %.2f  ＋" % float(_profile_value("gold", 121.88))
	gold_button.pressed.connect(_open_page.bind("MAĞAZA"))
	currency.add_child(gold_button)

	# Character presentation remains a 3D scene behind the UI, not a flat image.
	var operator_view := SubViewportContainer.new()
	operator_view.anchor_left = 0.30
	operator_view.anchor_top = 0.055
	operator_view.anchor_right = 0.78
	operator_view.anchor_bottom = 1.0
	operator_view.stretch = true
	operator_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(operator_view)
	var sub_viewport := SubViewport.new()
	sub_viewport.size = Vector2i(900, 900)
	sub_viewport.transparent_bg = true
	sub_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	operator_view.add_child(sub_viewport)
	var operator_scene := load("res://scenes/ui/menu_operator.tscn") as PackedScene
	if operator_scene != null:
		sub_viewport.add_child(operator_scene.instantiate())

	var promo_column := VBoxContainer.new()
	promo_column.anchor_left = 0.795
	promo_column.anchor_top = 0.145
	promo_column.anchor_right = 0.99
	promo_column.anchor_bottom = 0.55
	promo_column.add_theme_constant_override("separation", 10)
	add_child(promo_column)
	var event_card := _promo_card("BREAKOUT", "FREE PASS   ✦", Color("#254d78"), Color("#dbe7f4"))
	event_card.pressed.connect(_open_page.bind("ETKİNLİK"))
	promo_column.add_child(event_card)
	var events_row := HBoxContainer.new()
	var events_button := Button.new()
	events_button.text = "🎁\nEVENTS"
	events_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	events_button.custom_minimum_size.y = 70
	events_button.pressed.connect(_open_page.bind("ETKİNLİK"))
	events_row.add_child(events_button)
	var pass_button := Button.new()
	pass_button.text = "◈\nCOMMANDER PASS"
	pass_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pass_button.custom_minimum_size.y = 70
	pass_button.pressed.connect(_open_page.bind("KOMUTAN"))
	events_row.add_child(pass_button)
	promo_column.add_child(events_row)
	var shop_card := _promo_card("VISIT SHOP", "✦  FEATURED OFFER", Color("#7d365d"), Color("#f4d7e7"))
	shop_card.pressed.connect(_open_page.bind("MAĞAZA"))
	promo_column.add_child(shop_card)

	var mode_panel := PanelContainer.new()
	mode_panel.anchor_left = 0.795
	mode_panel.anchor_top = 0.80
	mode_panel.anchor_right = 0.99
	mode_panel.anchor_bottom = 0.885
	mode_panel.add_theme_stylebox_override("panel", _panel_style(Color("#151b24"), Color("#151b24")))
	add_child(mode_panel)
	var mode_button := Button.new()
	mode_button.text = "SELECT GAME MODE  •  " + selected_mode.to_upper()
	mode_display_button = mode_button
	mode_button.custom_minimum_size.y = 46
	mode_button.add_theme_font_size_override("font_size", 16)
	mode_button.add_theme_color_override("font_color", Color("#77c69a"))
	mode_button.add_theme_stylebox_override("normal", _panel_style(Color("#151b24"), Color("#151b24")))
	mode_button.pressed.connect(_open_mode_picker)
	mode_panel.add_child(mode_button)
	var play := Button.new()
	play.text = "PLAY"
	play.anchor_left = 0.795
	play.anchor_top = 0.895
	play.anchor_right = 0.99
	play.anchor_bottom = 0.985
	play.add_theme_font_size_override("font_size", 30)
	play.add_theme_color_override("font_color", Color("#f3fff5"))
	play.add_theme_stylebox_override("normal", _panel_style(Color("#159b42"), Color("#2dc35e")))
	play.add_theme_stylebox_override("hover", _panel_style(Color("#20b950"), Color("#58e47d")))
	play.pressed.connect(_start_match)
	add_child(play)
	page_scroll = ScrollContainer.new()
	page_scroll.anchor_left = 0.27
	page_scroll.anchor_top = 0.13
	page_scroll.anchor_right = 0.76
	page_scroll.anchor_bottom = 0.88
	page_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	page_scroll.visible = false
	add_child(page_scroll)
	page_host = VBoxContainer.new()
	page_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page_host.add_theme_constant_override("separation", 12)
	page_scroll.add_child(page_host)
	_show_home()

func _refresh_navigation_layout(viewport_override: Vector2 = Vector2.ZERO) -> void:
	if nav_buttons.is_empty():
		return
	var viewport_size := viewport_override
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		viewport_size = size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		viewport_size = get_viewport_rect().size
	var available_height := maxf(viewport_size.y - 8.0, 0.0)
	var button_height := clampf((available_height - 6.0 * 4.0) / 7.0, 44.0, 76.0)
	var compact := viewport_size.x < 1100.0
	if is_instance_valid(page_scroll):
		page_scroll.anchor_left = 0.10 if compact else 0.27
		page_scroll.anchor_top = 0.08 if compact else 0.13
		page_scroll.anchor_right = 0.96 if compact else 0.76
		page_scroll.anchor_bottom = 0.94 if compact else 0.88
	for item in nav_buttons:
		var nav := nav_buttons[item] as Button
		if not is_instance_valid(nav):
			continue
		nav.custom_minimum_size.y = button_height
		nav.text = _nav_icon(str(item)) if compact else _nav_icon(str(item)) + "\n" + _nav_short_label(str(item))
		nav.add_theme_font_size_override("font_size", 22 if compact else 13)

func _nav_short_label(item: String) -> String:
	match item:
		"OYNA": return "OYNA"
		"ENVANTER": return "ENV."
		"MAĞAZA": return "MAĞ."
		"KASALAR": return "KASA"
		"ETKİNLİK": return "ETK."
		"AYARLAR": return "AYAR"
		"SOHBET": return "CHAT"
	return item

func _nav_icon(item: String) -> String:
	match item:
		"OYNA": return "▶"
		"ENVANTER": return "⚑"
		"MAĞAZA": return "▤"
		"KASALAR": return "🛒"
		"ETKİNLİK": return "◉"
		"AYARLAR": return "⚙"
		"SOHBET": return "▣"
	return "•"

func _nav_page(item: String) -> String:
	match item:
		"OYNA": return "ANA SAYFA"
		"ENVANTER": return "ENVANTER"
		"MAĞAZA": return "MAĞAZA"
		"KASALAR": return "KASALAR"
		"AYARLAR": return "AYARLAR"
		"ETKİNLİK": return "ETKİNLİK"
		"SOHBET": return "SOHBET"
	return "ANA SAYFA"

func _promo_card(title_text: String, subtitle: String, fill: Color, accent: Color) -> Button:
	var card := Button.new()
	card.custom_minimum_size.y = 92
	card.add_theme_stylebox_override("normal", _panel_style(fill, fill.lightened(0.18)))
	card.add_theme_stylebox_override("hover", _panel_style(fill.lightened(0.12), accent))
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_label(title_text, 20, accent))
	column.add_child(_label(subtitle, 11, Color("#ffffff")))
	card.add_child(column)
	return card

func _open_mode_picker() -> void:
	var popup := PopupPanel.new()
	popup.name = "ModePicker"
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(260, 0)
	column.add_theme_constant_override("separation", 7)
	popup.add_child(column)
	column.add_child(_label("SELECT GAME MODE", 17, WHITE))
	for mode in ["5v5 Rekabetçi", "2v2 Yoldaş", "1v1 Düello"]:
		var option := Button.new()
		option.text = ("✓  " if selected_mode == mode else "") + mode
		option.custom_minimum_size.y = 42
		option.pressed.connect(func() -> void:
			_select_mode(mode)
			_update_lobby_selection_text()
			popup.hide()
			popup.queue_free()
		)
		column.add_child(option)
	column.add_child(_label("SELECT MAP", 17, WHITE))
	for map_name in ["Dust II", "Inferno", "Sandyard", "Vertigo"]:
		var map_option := Button.new()
		map_option.text = ("✓  " if selected_map == map_name else "") + map_name
		map_option.custom_minimum_size.y = 38
		map_option.pressed.connect(func() -> void:
			_select_map(map_name)
			_update_lobby_selection_text()
			popup.hide()
			popup.queue_free()
		)
		column.add_child(map_option)
	var close_button := Button.new()
	close_button.text = "CLOSE"
	close_button.custom_minimum_size.y = 38
	close_button.pressed.connect(func() -> void:
		popup.hide()
		popup.queue_free()
	)
	column.add_child(close_button)
	add_child(popup)
	popup.popup(Rect2i(Vector2i(int(size.x * 0.68), int(size.y * 0.36)), Vector2i(320, 480)))

func _update_lobby_selection_text() -> void:
	if is_instance_valid(mode_display_button):
		mode_display_button.text = "SELECT GAME MODE  •  " + selected_mode.to_upper() + "  /  " + selected_map.to_upper()
	if is_instance_valid(map_preview):
		map_preview.call("set_mode", selected_mode)
		map_preview.call("set_map", selected_map)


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
	page_scroll.visible = false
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
	page_scroll.visible = page != "ANA SAYFA"
	for key in nav_buttons:
		var button: Button = nav_buttons[key]
		var is_active := _nav_page(key) == current_page
		button.add_theme_stylebox_override("normal", _panel_style(Color("#253444") if is_active else PANEL, ACCENT if is_active else Color("#304050")))
	match page:
		"ANA SAYFA":
			_show_home()
		"ENVANTER":
			_show_inventory_page()
		"MAĞAZA":
			_show_store_page()
		"KASALAR":
			_show_cases_page()
		"AYARLAR":
			_show_settings()
		"PROFIL":
			_show_profile_page()
		"ARKADAŞLAR":
			_show_friends_page()
		"ETKİNLİK":
			_show_info_page("ETKİNLİKLER", "BREAKOUT OPERASYONU", "Etkinlik paneli yerel arayüzde açıldı. Çevrimdışı sürümde sunucu görevleri ve ödül teslimi kapalıdır.", "ETKİNLİK DURUMU\nSUNUCU BAĞLANTISI GEREKLİ")
		"KOMUTAN":
			_show_info_page("COMMANDER PASS", "SEZON İLERLEMESİ", "Komutan kartı ekranı açıldı. Sezon ilerlemesi ve premium ödüller çevrimiçi servis gerektirir.", "DURUM\nÇEVRİMDIŞI — KİLİTLİ")
		"SOHBET":
			_show_info_page("SOHBET", "ARKADAŞ SOHBETİ", "Yerel sürümde sohbet arayüzü açılır; mesaj gönderimi ve çevrimiçi arkadaş durumu henüz etkin değil.", "BAĞLANTI DURUMU\nÇEVRİMDIŞI MOD")

func _profile_value(key: String, fallback: Variant) -> Variant:
	var profile := get_node_or_null("/root/ProfileData")
	return profile.get(key) if is_instance_valid(profile) else fallback

func _item_display_name(item_id: String) -> String:
	var names := {
		"ak47_standard":"AK-47 • Standard",
		"glock_standard":"Glock-18 • Standard",
		"desert_camo":"Desert Camo",
		"carbon_mesh":"Carbon Mesh",
		"ember_stripe":"Ember Stripe",
		"urban_digital":"Urban Digital"
	}
	return str(names.get(item_id, item_id.replace("_", " ").capitalize()))


func _show_inventory_page() -> void:
	_clear_page()
	page_host.add_child(_label("ENVANTER", 32, WHITE))
	var profile := get_node_or_null("/root/ProfileData")
	if not is_instance_valid(profile):
		_add_back_button()
		return
	page_host.add_child(_label("SAHİP OLUNAN ÖĞELER  •  %d" % profile.owned_items.size(), 15, ACCENT))
	for item_id in profile.owned_items:
		var row := HBoxContainer.new()
		row.add_child(_label(_item_display_name(item_id), 17, WHITE))
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(spacer)
		var equip := Button.new()
		equip.text = "KUŞANILDI" if profile.equipped_item == item_id else "KUŞAN"
		equip.disabled = profile.equipped_item == item_id
		equip.pressed.connect(_equip_item.bind(item_id))
		row.add_child(equip)
		page_host.add_child(row)
	_add_back_button()


func _equip_item(item_id: String) -> void:
	var profile := get_node_or_null("/root/ProfileData")
	if is_instance_valid(profile) and profile.call("equip_item", item_id):
		_show_inventory_page()


func _show_store_page() -> void:
	_clear_page()
	page_host.add_child(_label("MAĞAZA", 32, WHITE))
	page_host.add_child(_label("YEREL ÇEVRİMDIŞI KOZMETİK KOLEKSİYONU", 14, ACCENT))
	var profile := get_node_or_null("/root/ProfileData")
	if not is_instance_valid(profile):
		_add_back_button()
		return
	for offer in [["desert_camo", 250], ["carbon_mesh", 400], ["ember_stripe", 550], ["urban_digital", 700]]:
		var item_id: String = offer[0]
		var price: int = offer[1]
		var row := HBoxContainer.new()
		row.add_child(_label(_item_display_name(item_id), 17, WHITE))
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(spacer)
		var buy := Button.new()
		buy.text = "SAHİP" if profile.call("owns_item", item_id) else "AL  •  %d C" % price
		buy.disabled = profile.call("owns_item", item_id)
		buy.pressed.connect(_purchase_item.bind(item_id, price))
		row.add_child(buy)
		page_host.add_child(row)
	page_host.add_child(_label("Bakiye: %d C  •  Bu mağaza yalnızca yerel oyun kredisi kullanır." % int(profile.get("credits")), 14, MUTED))
	_add_back_button()


func _purchase_item(item_id: String, price: int) -> void:
	var profile := get_node_or_null("/root/ProfileData")
	if not is_instance_valid(profile):
		return
	if not profile.call("purchase_item", item_id, price):
		_show_info_page("MAĞAZA", "YETERSİZ KREDİ", "Bu öğeyi almak için yeterli yerel kredin yok veya öğe zaten envanterinde.", "BAKİYE: %d C" % int(profile.get("credits")))
		return
	_show_store_page()


func _show_cases_page() -> void:
	_clear_page()
	page_host.add_child(_label("KASA MERKEZİ", 32, WHITE))
	page_host.add_child(_label("Sürpriz kozmetik ödülü için 250 yerel kredi kullan.", 16, MUTED))
	var open_case_button := Button.new()
	open_case_button.text = "KASA AÇ  •  250 C"
	open_case_button.custom_minimum_size.y = 58
	open_case_button.pressed.connect(_open_local_case)
	page_host.add_child(open_case_button)
	page_host.add_child(_label("Kasa ödülleri çevrimdışı envanterine kaydedilir.", 13, MUTED))
	_add_back_button()


func _open_local_case() -> void:
	var profile := get_node_or_null("/root/ProfileData")
	if not is_instance_valid(profile):
		return
	var reward := str(profile.call("open_case", 250))
	if reward.is_empty():
		_show_info_page("KASA", "KASA AÇILAMADI", "Yetersiz kredi veya koleksiyondaki tüm ödüller zaten açılmış.", "BAKİYE: %d C" % int(profile.get("credits")))
	else:
		_show_info_page("KASA ÖDÜLÜ", "YENİ ÖĞE KAZANDIN", _item_display_name(reward), "ÖĞE ENVANTERİNE EKLENDİ")


func _show_profile_page() -> void:
	_clear_page()
	page_host.add_child(_label("PLAYER PROFILE", 32, WHITE))
	var profile := get_node_or_null("/root/ProfileData")
	if not is_instance_valid(profile):
		_show_info_page("PROFIL", "PROFIL VERİSİ YÜKLENEMEDİ", "Profil servisi bulunamadı.", "")
		return
	var name_input := LineEdit.new()
	name_input.text = str(profile.get("player_name"))
	name_input.placeholder_text = "Oyuncu adı"
	name_input.custom_minimum_size.y = 48
	page_host.add_child(_label("OYUNCU ADI", 15, ACCENT))
	page_host.add_child(name_input)
	var save_name := Button.new()
	save_name.text = "PROFİLİ KAYDET"
	save_name.custom_minimum_size.y = 44
	save_name.pressed.connect(func() -> void:
		var clean_name := name_input.text.strip_edges()
		if clean_name.length() >= 3 and clean_name.length() <= 16:
			profile.set("player_name", clean_name)
			profile.call("save_profile")
			var lobby_name := find_child("LobbyPlayerName", true, false)
			if is_instance_valid(lobby_name):
				lobby_name.text = clean_name + "  ●"
			_open_page("PROFIL")
	)
	page_host.add_child(save_name)
	var stats_panel := _settings_panel()
	page_host.add_child(stats_panel)
	var stats := GridContainer.new()
	stats.columns = 2
	stats.add_theme_constant_override("h_separation", 28)
	stats.add_theme_constant_override("v_separation", 14)
	stats_panel.add_child(stats)
	for pair in [["LEVEL", str(profile.get("level"))], ["XP", str(profile.get("experience"))], ["MATCHES", str(profile.get("matches_played"))], ["WINS", str(profile.get("wins"))], ["LOSSES", str(profile.get("losses"))], ["WIN RATE", "%.1f%%" % float(profile.call("get_win_rate"))], ["KILLS", str(profile.get("kills"))], ["DEATHS", str(profile.get("deaths"))], ["K/D", "%.2f" % float(profile.call("get_kd_ratio"))]]:
		stats.add_child(_label(str(pair[0]), 14, MUTED))
		stats.add_child(_label(str(pair[1]), 19, WHITE))
	_add_back_button()

func _show_friends_page() -> void:
	_clear_page()
	page_host.add_child(_label("FRIENDS", 32, WHITE))
	page_host.add_child(_label("Bu sürümde çevrimdışı bot/yerel profil sistemi aktiftir. Gerçek arkadaş daveti çevrimiçi servis gerektirir.", 16, MUTED))
	for friend_name in ["[LqaTM] apich 〝alph", "[PKH] Aura East", "[POTUS] CuckKooo", "[sxema] CuckKooo xd", "[axel] D4RKS1DE", "Deshuz", "[GHOUL] ExeKostya", "[NCORE] ExeKostya"]:
		var friend_button := Button.new()
		friend_button.text = "◉  " + friend_name + "     · Offline recently"
		friend_button.custom_minimum_size.y = 42
		friend_button.pressed.connect(_show_friend_detail.bind(friend_name))
		page_host.add_child(friend_button)
	_add_back_button()

func _show_friend_detail(friend_name: String) -> void:
	_show_info_page("FRIEND", friend_name, "Arkadaş profili yerel örnek listededir. Davet ve mesaj gönderme çevrimiçi altyapı gerektirir.", "DURUM\nOFFLINE RECENTLY")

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
