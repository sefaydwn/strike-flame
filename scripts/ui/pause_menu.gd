extends CanvasLayer
## In-game pause overlay. Handles Android's system Back request and Escape.

const MAIN_MENU_SCENE := "res://scenes/ui/main_menu.tscn"

var _overlay: ColorRect
var _pause_button: Button
var _status_label: Label
var _returning_to_menu := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 30
	_build_interface()

func _build_interface() -> void:
	_pause_button = Button.new()
	_pause_button.text = "Ⅱ"
	_pause_button.tooltip_text = "Oyunu duraklat"
	_pause_button.custom_minimum_size = Vector2(58.0, 52.0)
	_pause_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_pause_button.position = Vector2(-76.0, 18.0)
	_pause_button.add_theme_font_size_override("font_size", 23)
	_pause_button.add_theme_color_override("font_color", Color("#f4f6f8"))
	_pause_button.add_theme_stylebox_override("normal", _button_style(Color("#182635"), Color("#506579")))
	_pause_button.add_theme_stylebox_override("hover", _button_style(Color("#26394b"), Color("#e8a43b")))
	_pause_button.pressed.connect(_handle_back_request)
	add_child(_pause_button)

	_overlay = ColorRect.new()
	_overlay.name = "PauseOverlay"
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.color = Color(0.025, 0.04, 0.06, 0.88)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.visible = false
	add_child(_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(430.0, 0.0)
	panel.add_theme_stylebox_override("panel", _panel_style())
	center.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 26)
	margin.add_theme_constant_override("margin_bottom", 26)
	panel.add_child(margin)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	margin.add_child(column)

	var brand := Label.new()
	brand.text = "STRIKE FLAME"
	brand.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	brand.add_theme_font_size_override("font_size", 15)
	brand.add_theme_color_override("font_color", Color("#e8a43b"))
	column.add_child(brand)

	var heading := Label.new()
	heading.text = "OYUN DURAKLATILDI"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 27)
	heading.add_theme_color_override("font_color", Color("#f2f5f7"))
	column.add_child(heading)

	var separator := HSeparator.new()
	column.add_child(separator)

	var hint := Label.new()
	hint.text = "Maç, süre ve bot hareketleri durduruldu."
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", Color("#9eafbd"))
	column.add_child(hint)

	_status_label = Label.new()
	_status_label.text = ""
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_font_size_override("font_size", 13)
	_status_label.add_theme_color_override("font_color", Color("#e8a43b"))
	column.add_child(_status_label)

	var resume := _make_action_button("MAÇA DEVAM ET", true)
	resume.pressed.connect(_resume_game)
	column.add_child(resume)

	var menu := _make_action_button("ANA MENÜYE DÖN", false)
	menu.pressed.connect(_return_to_menu)
	column.add_child(menu)

	var footer := Label.new()
	footer.text = "Geri tuşu / ESC  •  Devam etmek için"
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_font_size_override("font_size", 12)
	footer.add_theme_color_override("font_color", Color("#718394"))
	column.add_child(footer)

func _make_action_button(caption: String, primary: bool) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(0.0, 56.0)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", Color("#101820") if primary else Color("#edf2f6"))
	var fill := Color("#e8a43b") if primary else Color("#202d3a")
	var outline := Color("#f5bd62") if primary else Color("#506579")
	button.add_theme_stylebox_override("normal", _button_style(fill, outline))
	button.add_theme_stylebox_override("hover", _button_style(Color("#f5bd62") if primary else Color("#2c4052"), Color("#f5bd62")))
	return button

func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#111a24")
	style.border_color = Color("#53697d")
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	style.shadow_size = 18
	return style

func _button_style(fill: Color, outline: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = outline
	style.set_border_width_all(1)
	style.set_corner_radius_all(7)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_handle_back_request()
		get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_handle_back_request()

func _handle_back_request() -> void:
	if _returning_to_menu:
		return
	if _overlay.visible:
		_resume_game()
		return
	if _close_buy_panel_first():
		return
	_pause_game()

func _close_buy_panel_first() -> bool:
	var hud := get_tree().get_first_node_in_group("game_hud")
	if is_instance_valid(hud) and hud.has_method("handle_back_button"):
		return bool(hud.call("handle_back_button"))
	return false

func _pause_game() -> void:
	_overlay.visible = true
	_pause_button.visible = false
	_status_label.text = ""
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _resume_game() -> void:
	get_tree().paused = false
	_overlay.visible = false
	_pause_button.visible = true
	_status_label.text = ""

func _return_to_menu() -> void:
	_returning_to_menu = true
	get_tree().paused = false
	var error := get_tree().change_scene_to_file(MAIN_MENU_SCENE)
	if error != OK:
		_returning_to_menu = false
		_pause_button.visible = false
		_overlay.visible = true
		_status_label.text = "Ana menü açılamadı: " + error_string(error)
