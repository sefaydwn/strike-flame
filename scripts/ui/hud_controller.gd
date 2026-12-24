extends Control
class_name HUDController

@export var show_crosshair := true

const SAFE_AREA_LAYOUT := preload("res://scripts/ui/safe_area_layout.gd")

var _ammo_label: Label
var _health_label: Label
var _equipment_label: Label
var _score_label: Label
var _phase_label: Label
var _context_label: Label
var _money_label: Label
var _utility_label: Label
var _interaction_label: Label
var _buy_button: Button
var _buy_panel: PanelContainer
var _buy_list: VBoxContainer
var _buy_market_scale := 1.0
var _scoreboard_button: Button
var _scoreboard_panel: PanelContainer
var _scoreboard_label: RichTextLabel
var _hit_marker_timer := 0.0
var _hit_marker_visible := false
var _headshot_timer := 0.0
var _kill_feed_timer := 0.0
var _headshot_label: Label
var _kill_feed_label: Label
var _match_director: MatchDirector
var _player: FPSController
var _player_signals_connected := false
var _spectator_label: Label
var _spectator_button: Button
var _flash_overlay: ColorRect
var _flash_tween: Tween
var _crosshair_gap := 7.0
var _damage_indicators: Array[Dictionary] = []
const DAMAGE_INDICATOR_LIFETIME := 0.92
const MAX_DAMAGE_INDICATORS := 5

func _ready() -> void:
	add_to_group("game_hud")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_score_label = _make_label(22, HORIZONTAL_ALIGNMENT_CENTER)
	_score_label.text = "ALPHA   0 : 0   BRAVO"
	_score_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_score_label.position = Vector2(-190.0, 14.0)
	_score_label.size = Vector2(380.0, 42.0)
	_phase_label = _make_label(15, HORIZONTAL_ALIGNMENT_CENTER)
	_phase_label.text = "BUY PHASE"
	_phase_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_phase_label.position = Vector2(-150.0, 56.0)
	_phase_label.size = Vector2(300.0, 28.0)
	_context_label = _make_label(13, HORIZONTAL_ALIGNMENT_LEFT)
	_context_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_context_label.position = Vector2(24.0, 18.0)
	_context_label.size = Vector2(280.0, 28.0)
	var selected_mode := str(get_tree().get_meta("selected_game_mode", "5v5 Rekabetçi"))
	var selected_map := str(get_tree().get_meta("selected_map", "Dust II"))
	_context_label.text = "%s  /  %s" % [selected_mode.to_upper(), selected_map.to_upper()]
	_context_label.add_theme_color_override("font_color", Color("#69d9e5"))
	_health_label = _make_label(22, HORIZONTAL_ALIGNMENT_LEFT)
	_health_label.text = "100 HP"
	_health_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_health_label.position = Vector2(28.0, -78.0)
	_health_label.size = Vector2(150.0, 48.0)
	_equipment_label = _make_label(13, HORIZONTAL_ALIGNMENT_LEFT)
	_equipment_label.text = "NO ARMOR"
	_equipment_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_equipment_label.position = Vector2(28.0, -34.0)
	_equipment_label.size = Vector2(270.0, 24.0)
	_equipment_label.add_theme_color_override("font_color", Color("#a8bac7"))
	_ammo_label = _make_label(20, HORIZONTAL_ALIGNMENT_RIGHT)
	_ammo_label.text = "GLOCK-18   20 / 120"
	_ammo_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_ammo_label.position = Vector2(-310.0, -78.0)
	_ammo_label.size = Vector2(285.0, 48.0)
	_money_label = _make_label(18, HORIZONTAL_ALIGNMENT_LEFT)
	_money_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_money_label.position = Vector2(24.0, 48.0)
	_money_label.size = Vector2(180.0, 32.0)
	_utility_label = _make_label(13, HORIZONTAL_ALIGNMENT_LEFT)
	_utility_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_utility_label.position = Vector2(24.0, 82.0)
	_utility_label.size = Vector2(520.0, 24.0)
	_utility_label.add_theme_color_override("font_color", Color("#a8bac7"))
	_interaction_label = _make_label(15, HORIZONTAL_ALIGNMENT_CENTER)
	_interaction_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_interaction_label.position = Vector2(-210.0, -205.0)
	_interaction_label.size = Vector2(420.0, 30.0)
	_interaction_label.visible = false
	_interaction_label.add_theme_color_override("font_color", Color("#f4c76b"))

	_headshot_label = _make_label(20, HORIZONTAL_ALIGNMENT_CENTER)
	_headshot_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_headshot_label.position = Vector2(-170.0, 108.0)
	_headshot_label.size = Vector2(340.0, 34.0)
	_headshot_label.text = "KAFA VURUŞU"
	_headshot_label.add_theme_color_override("font_color", Color("#ffd166"))
	_headshot_label.visible = false
	_kill_feed_label = _make_label(17, HORIZONTAL_ALIGNMENT_RIGHT)
	_kill_feed_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_kill_feed_label.position = Vector2(-330.0, 24.0)
	_kill_feed_label.size = Vector2(300.0, 34.0)
	_kill_feed_label.visible = false
	_create_buy_ui()
	_create_scoreboard_ui()
	_create_spectator_ui()
	get_viewport().size_changed.connect(_on_viewport_size_changed)
	_flash_overlay = ColorRect.new()
	_flash_overlay.name = "FlashOverlay"
	_flash_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash_overlay.color = Color(1.0, 1.0, 1.0, 0.0)
	_flash_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_overlay.z_index = 100
	add_child(_flash_overlay)
	_layout_hud()
	queue_redraw()
	call_deferred("_bind_local_player")

func _bind_local_player() -> void:
	var candidate := get_tree().get_first_node_in_group("local_player") as FPSController
	if candidate == _player and _player_signals_connected:
		return
	if is_instance_valid(_player):
		if _player.player_died.is_connected(_on_local_player_died):
			_player.player_died.disconnect(_on_local_player_died)
		if _player.damage_feedback.is_connected(_on_player_damage_feedback):
			_player.damage_feedback.disconnect(_on_player_damage_feedback)
	_player = candidate
	_player_signals_connected = false
	if not is_instance_valid(_player):
		return
	if not _player.player_died.is_connected(_on_local_player_died):
		_player.player_died.connect(_on_local_player_died)
	if not _player.damage_feedback.is_connected(_on_player_damage_feedback):
		_player.damage_feedback.connect(_on_player_damage_feedback)
	_player_signals_connected = true

func _on_viewport_size_changed() -> void:
	_layout_hud()

func _set_control_rect(control: Control, rect: Rect2) -> void:
	if not is_instance_valid(control):
		return
	control.set_anchors_preset(Control.PRESET_TOP_LEFT)
	control.position = rect.position
	control.size = rect.size

func _layout_hud(safe_area_override: Rect2 = Rect2()) -> void:
	var viewport_size := get_viewport_rect().size
	var safe_rect := safe_area_override
	if safe_rect.size.x <= 0.0 or safe_rect.size.y <= 0.0:
		safe_rect = SAFE_AREA_LAYOUT.get_viewport_rect(viewport_size)
	if safe_rect.size.x <= 0.0 or safe_rect.size.y <= 0.0:
		return

	var scale := clampf(minf(safe_rect.size.x / 1280.0, safe_rect.size.y / 720.0), 0.65, 1.2)
	var left := safe_rect.position.x + 18.0 * scale
	var top := safe_rect.position.y + 12.0 * scale
	var right := safe_rect.position.x + safe_rect.size.x - 18.0 * scale
	var bottom := safe_rect.position.y + safe_rect.size.y

	_set_control_rect(_score_label, Rect2(Vector2(safe_rect.position.x + (safe_rect.size.x - 420.0 * scale) * 0.5, top), Vector2(420.0, 38.0) * scale))
	_set_control_rect(_phase_label, Rect2(Vector2(safe_rect.position.x + (safe_rect.size.x - 340.0 * scale) * 0.5, top + 40.0 * scale), Vector2(340.0, 27.0) * scale))
	_set_control_rect(_context_label, Rect2(Vector2(left, top), Vector2(minf(340.0 * scale, safe_rect.size.x * 0.34), 28.0 * scale)))
	_set_control_rect(_money_label, Rect2(Vector2(left, top + 31.0 * scale), Vector2(180.0 * scale, 30.0 * scale)))
	_set_control_rect(_utility_label, Rect2(Vector2(left, top + 62.0 * scale), Vector2(minf(520.0 * scale, safe_rect.size.x * 0.46), 24.0 * scale)))
	_set_control_rect(_health_label, Rect2(Vector2(left, bottom - 60.0 * scale), Vector2(150.0 * scale, 42.0 * scale)))
	_set_control_rect(_equipment_label, Rect2(Vector2(left, bottom - 27.0 * scale), Vector2(280.0 * scale, 20.0 * scale)))
	_set_control_rect(_ammo_label, Rect2(Vector2(right - 300.0 * scale, bottom - 60.0 * scale), Vector2(282.0 * scale, 42.0 * scale)))
	_set_control_rect(_interaction_label, Rect2(Vector2(safe_rect.position.x + (safe_rect.size.x - 420.0 * scale) * 0.5, bottom - 190.0 * scale), Vector2(420.0, 28.0) * scale))
	_set_control_rect(_headshot_label, Rect2(Vector2(safe_rect.position.x + (safe_rect.size.x - 360.0 * scale) * 0.5, top + 94.0 * scale), Vector2(360.0, 32.0) * scale))
	_set_control_rect(_kill_feed_label, Rect2(Vector2(right - 310.0 * scale, top + 16.0 * scale), Vector2(292.0, 32.0) * scale))
	_set_control_rect(_buy_button, Rect2(Vector2(safe_rect.position.x + (safe_rect.size.x - 194.0 * scale) * 0.5, bottom - 126.0 * scale), Vector2(194.0, 54.0) * scale))
	_set_control_rect(_scoreboard_button, Rect2(Vector2(right - 146.0 * scale, top + 58.0 * scale), Vector2(128.0, 38.0) * scale))
	_set_control_rect(_spectator_label, Rect2(Vector2(safe_rect.position.x + (safe_rect.size.x - 560.0 * scale) * 0.5, top + 104.0 * scale), Vector2(560.0, 38.0) * scale))
	_set_control_rect(_spectator_button, Rect2(Vector2(safe_rect.position.x + (safe_rect.size.x - 300.0 * scale) * 0.5, bottom - 112.0 * scale), Vector2(300.0, 52.0) * scale))

	if is_instance_valid(_scoreboard_panel):
		var scoreboard_size := Vector2(minf(470.0 * scale, safe_rect.size.x - 24.0 * scale), minf(410.0 * scale, safe_rect.size.y - 24.0 * scale))
		_set_control_rect(_scoreboard_panel, Rect2(safe_rect.position + (safe_rect.size - scoreboard_size) * 0.5, scoreboard_size))
	_layout_buy_panel(safe_rect)

func _create_spectator_ui() -> void:
	_spectator_label = _make_label(21, HORIZONTAL_ALIGNMENT_CENTER)
	_spectator_label.text = "ELENDİN  •  TAKIMINI İZLİYORSUN"
	_spectator_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_spectator_label.position = Vector2(-280.0, 112.0)
	_spectator_label.size = Vector2(560.0, 42.0)
	_spectator_label.add_theme_color_override("font_color", Color("#ffd166"))
	_spectator_label.visible = false
	_spectator_label.z_index = 30

	_spectator_button = Button.new()
	_spectator_button.name = "SpectatorNextButton"
	_spectator_button.text = "SONRAKİ OYUNCU"
	_spectator_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_spectator_button.position = Vector2(-160.0, -142.0)
	_spectator_button.size = Vector2(320.0, 56.0)
	_spectator_button.custom_minimum_size = Vector2(280.0, 54.0)
	_spectator_button.add_theme_font_size_override("font_size", 17)
	_spectator_button.add_theme_color_override("font_color", Color("#f4f7fa"))
	_spectator_button.pressed.connect(_cycle_spectator_target)
	_spectator_button.visible = false
	_spectator_button.z_index = 31
	add_child(_spectator_button)

func _make_label(font_size: int, alignment: int) -> Label:
	var label := Label.new()
	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color(0.93, 0.96, 0.98, 1.0))
	add_child(label)
	return label

func _create_buy_ui() -> void:
	_buy_button = Button.new()
	_buy_button.text = "SATIN AL  [B]"
	_buy_button.custom_minimum_size = Vector2(190, 54)
	_buy_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_buy_button.position = Vector2(-95, -145)
	_buy_button.add_theme_font_size_override("font_size", 19)
	_buy_button.pressed.connect(_toggle_buy_menu)
	add_child(_buy_button)

	_buy_panel = PanelContainer.new()
	_buy_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_buy_panel.visible = false
	_buy_panel.z_index = 40
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#101923", 0.97)
	style.border_color = Color("#69d9e5")
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	_buy_panel.add_theme_stylebox_override("panel", style)
	add_child(_buy_panel)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	_buy_panel.add_child(layout)
	var header := HBoxContainer.new()
	layout.add_child(header)
	var title := Label.new()
	title.text = "SİLAH PAZARI"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color("#69d9e5"))
	header.add_child(title)
	var close := Button.new()
	close.text = "KAPAT  ✕"
	close.pressed.connect(func(): _buy_panel.visible = false)
	header.add_child(close)
	var info := Label.new()
	info.text = "Yalnızca doğma alanında ve satın alma süresince kullanılabilir."
	info.add_theme_font_size_override("font_size", 16)
	info.add_theme_color_override("font_color", Color("#aab8c4"))
	layout.add_child(info)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(scroll)
	_buy_list = VBoxContainer.new()
	_buy_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_buy_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_buy_list)
	_build_weapon_buttons()
	_layout_buy_panel()

func _create_scoreboard_ui() -> void:
	_scoreboard_button = Button.new()
	_scoreboard_button.text = "SKOR  [TAB]"
	_scoreboard_button.custom_minimum_size = Vector2(126.0, 38.0)
	_scoreboard_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_scoreboard_button.position = Vector2(-150.0, 70.0)
	_scoreboard_button.pressed.connect(_toggle_scoreboard)
	add_child(_scoreboard_button)

	_scoreboard_panel = PanelContainer.new()
	_scoreboard_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_scoreboard_panel.position = Vector2(-235.0, -205.0)
	_scoreboard_panel.size = Vector2(470.0, 410.0)
	_scoreboard_panel.visible = false
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#101923", 0.97)
	panel_style.border_color = Color("#69d9e5")
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(10)
	panel_style.content_margin_left = 18
	panel_style.content_margin_right = 18
	panel_style.content_margin_top = 16
	panel_style.content_margin_bottom = 16
	_scoreboard_panel.add_theme_stylebox_override("panel", panel_style)
	add_child(_scoreboard_panel)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	_scoreboard_panel.add_child(content)
	var header := HBoxContainer.new()
	content.add_child(header)
	var title := Label.new()
	title.text = "MAÇ SKOR TABLOSU"
	title.add_theme_font_size_override("font_size", 21)
	title.add_theme_color_override("font_color", Color("#69d9e5"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close := Button.new()
	close.text = "KAPAT  ✕"
	close.pressed.connect(func(): _scoreboard_panel.visible = false)
	header.add_child(close)
	_scoreboard_label = RichTextLabel.new()
	_scoreboard_label.fit_content = false
	_scoreboard_label.scroll_active = true
	_scoreboard_label.custom_minimum_size = Vector2(0.0, 120.0)
	_scoreboard_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scoreboard_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scoreboard_label.add_theme_font_size_override("normal_font_size", 14)
	_scoreboard_label.add_theme_color_override("default_color", Color("#edf3f7"))
	_scoreboard_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_scoreboard_label)


func _toggle_scoreboard() -> void:
	if is_instance_valid(_buy_panel) and _buy_panel.visible:
		_buy_panel.visible = false
	_scoreboard_panel.visible = not _scoreboard_panel.visible
	_update_scoreboard()


func _update_scoreboard() -> void:
	if not is_instance_valid(_scoreboard_label) or not is_instance_valid(_match_director):
		return
	var state_name := "SATIN ALMA" if _match_director.state == MatchDirector.MatchState.BUY_PHASE else ("CANLI" if _match_director.state == MatchDirector.MatchState.LIVE else "RAUND ARASI")
	var overtime_text := "UZATMA %d" % _match_director.overtime_set if _match_director.overtime else "MR12"
	var scoreboard_text := "%s  ·  %s\nALPHA %d : %d BRAVO\n\nOYUNCU                         TAKIM     ÖLD/ÖL\n" % [overtime_text, _context_label.text, _match_director.alpha_score, _match_director.bravo_score]
	var rows := _match_director.get_player_scoreboard_rows()
	for row in rows:
		var team_name := "ALPHA" if int(row.get("team", 0)) == MatchDirector.Team.ALPHA else "BRAVO"
		var player_name := str(row.get("name", "OYUNCU")).left(18)
		scoreboard_text += "%-18s   %-5s    %2d / %-2d\n" % [player_name, team_name, int(row.get("kills", 0)), int(row.get("deaths", 0))]
	scoreboard_text += "\nTAKIM CANLI: A %d  /  B %d\nPARA: A $%d  /  B $%d\nRAUND %d  ·  %s  ·  %s" % [_match_director.alpha_alive, _match_director.bravo_alive, _match_director.alpha_money, _match_director.bravo_money, _match_director.round_number, overtime_text, state_name]
	_scoreboard_label.text = scoreboard_text


func _buy_ui_scale(safe_rect: Rect2) -> float:
	# Scale the market against the usable landscape viewport, not desktop pixels.
	return clampf(minf(safe_rect.size.x / 1280.0, safe_rect.size.y / 720.0), 0.78, 1.18)

func _layout_buy_panel(safe_area_override: Rect2 = Rect2()) -> void:
	if not is_instance_valid(_buy_panel):
		return
	var safe_rect := safe_area_override
	if safe_rect.size.x <= 0.0 or safe_rect.size.y <= 0.0:
		safe_rect = SAFE_AREA_LAYOUT.get_viewport_rect(get_viewport_rect().size)
	if safe_rect.size.x <= 0.0 or safe_rect.size.y <= 0.0:
		return
	_buy_market_scale = _buy_ui_scale(safe_rect)
	# The buy market should occupy most of the usable landscape screen and stay centered.
	var panel_width := maxf(minf(safe_rect.size.x * 0.94, 1560.0), 1.0)
	var panel_height := maxf(minf(safe_rect.size.y * 0.92, 980.0), 1.0)
	var panel_size := Vector2(panel_width, panel_height)
	_buy_panel.custom_minimum_size = panel_size
	_set_control_rect(_buy_panel, Rect2(safe_rect.position + (safe_rect.size - panel_size) * 0.5, panel_size))
	var panel_style := _buy_panel.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	if is_instance_valid(panel_style):
		var margin := 14.0 * _buy_market_scale
		panel_style.content_margin_left = margin
		panel_style.content_margin_right = margin
		panel_style.content_margin_top = margin
		panel_style.content_margin_bottom = margin
		_buy_panel.add_theme_stylebox_override("panel", panel_style)

func _build_weapon_buttons() -> void:
	for child in _buy_list.get_children():
		child.queue_free()
	for category in WeaponCatalog.get_categories():
		var heading := Label.new()
		heading.text = "— " + category + " —"
		heading.add_theme_font_size_override("font_size", maxi(15, roundi(19.0 * _buy_market_scale)))
		heading.add_theme_color_override("font_color", Color("#69d9e5"))
		_buy_list.add_child(heading)
		var grid := GridContainer.new()
		var safe_rect := SAFE_AREA_LAYOUT.get_viewport_rect(get_viewport_rect().size)
		grid.columns = 3 if safe_rect.size.x >= 1400.0 else 2
		grid.add_theme_constant_override("h_separation", maxi(5, roundi(8.0 * _buy_market_scale)))
		grid.add_theme_constant_override("v_separation", maxi(4, roundi(6.0 * _buy_market_scale)))
		_buy_list.add_child(grid)
		for weapon_id in WeaponCatalog.WEAPONS:
			var data: Dictionary = WeaponCatalog.WEAPONS[weapon_id]
			if str(data.category) != category:
				continue
			var button := Button.new()
			button.text = "%s   $%d" % [data.name, int(data.price)]
			button.custom_minimum_size = Vector2(0, maxf(44.0, 54.0 * _buy_market_scale))
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button.add_theme_font_size_override("font_size", maxi(13, roundi(17.0 * _buy_market_scale)))
			button.pressed.connect(_purchase_weapon.bind(str(weapon_id)))
			grid.add_child(button)

func handle_back_button() -> bool:
	if is_instance_valid(_scoreboard_panel) and _scoreboard_panel.visible:
		_scoreboard_panel.visible = false
		return true
	if is_instance_valid(_buy_panel) and _buy_panel.visible:
		_buy_panel.visible = false
		return true
	return false

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_TAB:
			_toggle_scoreboard()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE:
			if handle_back_button():
				get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if not is_instance_valid(_match_director):
		_match_director = get_tree().get_first_node_in_group("match_director") as MatchDirector
		if is_instance_valid(_match_director):
			_match_director.score_changed.connect(_on_score_changed)
			_match_director.buy_phase_started.connect(_on_buy_phase_started)
			_match_director.live_phase_started.connect(_on_live_phase_started)
			_match_director.match_ended.connect(_on_match_ended)
			_match_director.kill_awarded.connect(_on_kill_awarded)
			if not _match_director.round_started.is_connected(_on_round_started):
				_match_director.round_started.connect(_on_round_started)
			_on_score_changed(_match_director.alpha_score, _match_director.bravo_score)
	if not is_instance_valid(_player) or not _player_signals_connected:
		_bind_local_player()
	if is_instance_valid(_player):
		var target_crosshair_gap := 7.0 + clampf(_player.get_current_weapon_spread_degrees() * 4.2, 0.0, 12.0)
		if Input.is_action_pressed("aim"):
			target_crosshair_gap *= 0.92
		var previous_crosshair_gap := _crosshair_gap
		_crosshair_gap = lerpf(_crosshair_gap, target_crosshair_gap, 1.0 - exp(-14.0 * delta))
		if absf(_crosshair_gap - previous_crosshair_gap) > 0.08:
			queue_redraw()
		if not _player_signals_connected:
			if not _player.player_died.is_connected(_on_local_player_died):
				_player.player_died.connect(_on_local_player_died)
			if not _player.damage_feedback.is_connected(_on_player_damage_feedback):
				_player.damage_feedback.connect(_on_player_damage_feedback)
			_player_signals_connected = true
		_refresh_spectator_ui()
		_health_label.text = "%03d HP" % _player.health
		var equipment_parts := PackedStringArray()
		if _player.armor_points > 0:
			equipment_parts.append("AP %03d" % _player.armor_points)
		else:
			equipment_parts.append("NO ARMOR")
		if _player.has_helmet:
			equipment_parts.append("HELMET")
		if _player.has_defuse_kit:
			equipment_parts.append("DEFUSE KIT")
		_equipment_label.text = "  •  ".join(equipment_parts)
		_equipment_label.add_theme_color_override("font_color", Color("#7ce6dd") if _player.armor_points > 0 else Color("#8e9ba5"))
		var utility_status: Dictionary = _player.get_utility_status()
		set_utility_info(str(utility_status.get("selected", "")), utility_status.get("inventory", {}))
		var in_buy_zone := _player.can_buy_at_spawn()
		_buy_button.visible = in_buy_zone
		if not in_buy_zone:
			_buy_panel.visible = false
	if is_instance_valid(_match_director):
		_update_scoreboard()
		var seconds := int(ceil(_match_director.time_left))
		var timer_text := "%02d:%02d" % [seconds / 60, seconds % 60]
		_money_label.text = "$%d" % _match_director.alpha_money
		if _match_director.state == MatchDirector.MatchState.BUY_PHASE:
			_phase_label.text = "BUY PHASE  •  " + timer_text
		elif _match_director.state == MatchDirector.MatchState.LIVE:
			_phase_label.text = "ROUND LIVE  •  " + timer_text
		if _match_director.bomb_planted:
			_phase_label.text = "BOMB PLANTED  •  %02d" % int(ceil(_match_director.bomb_time_left))
	var damage_indicators_changed := false
	for indicator_index in range(_damage_indicators.size() - 1, -1, -1):
		var indicator: Dictionary = _damage_indicators[indicator_index]
		var remaining := maxf(float(indicator.get("timer", 0.0)) - delta, 0.0)
		indicator["timer"] = remaining
		if remaining <= 0.0:
			_damage_indicators.remove_at(indicator_index)
		else:
			_damage_indicators[indicator_index] = indicator
		damage_indicators_changed = true
	if damage_indicators_changed:
		queue_redraw()
	if _hit_marker_visible:
		_hit_marker_timer -= delta
		if _hit_marker_timer <= 0.0:
			_hit_marker_visible = false
			queue_redraw()
	if _headshot_timer > 0.0:
		_headshot_timer = maxf(_headshot_timer - delta, 0.0)
		_headshot_label.visible = _headshot_timer > 0.0
	if _kill_feed_timer > 0.0:
		_kill_feed_timer = maxf(_kill_feed_timer - delta, 0.0)
		_kill_feed_label.visible = _kill_feed_timer > 0.0

func _on_player_damage_feedback(world_direction: Vector3, damage_amount: int, headshot: bool) -> void:
	if damage_amount <= 0:
		return
	var angle := 0.0
	if world_direction.length_squared() > 0.0001 and is_instance_valid(_player):
		var local_direction := _player.global_transform.basis.inverse() * world_direction.normalized()
		angle = atan2(local_direction.x, -local_direction.z)
	_damage_indicators.append({
		"angle": angle,
		"strength": clampf(float(damage_amount) / 80.0, 0.18, 1.0),
		"timer": DAMAGE_INDICATOR_LIFETIME,
		"duration": DAMAGE_INDICATOR_LIFETIME,
		"headshot": headshot
	})
	while _damage_indicators.size() > MAX_DAMAGE_INDICATORS:
		_damage_indicators.pop_front()
	queue_redraw()


func get_damage_indicator_count() -> int:
	return _damage_indicators.size()


func _on_local_player_died() -> void:
	_buy_button.visible = false
	_buy_panel.visible = false
	_refresh_spectator_ui()

func _on_round_started(_round_number: int) -> void:
	_refresh_spectator_ui()

func _refresh_spectator_ui() -> void:
	if not is_instance_valid(_player) or not _player.is_spectating():
		_spectator_label.visible = false
		_spectator_button.visible = false
		return
	_spectator_label.visible = true
	_spectator_label.text = "ELENDİN  •  İZLENİYOR: " + _player.get_spectator_target_name()
	_spectator_button.visible = _player.can_cycle_spectator_target()
	_spectator_button.text = "SONRAKİ OYUNCU  ›"

func _cycle_spectator_target() -> void:
	if not is_instance_valid(_player):
		return
	_player.cycle_spectator_target()
	_refresh_spectator_ui()

func _toggle_buy_menu() -> void:
	if not is_instance_valid(_player) or not _player.can_buy_at_spawn():
		return
	_build_weapon_buttons()
	_buy_panel.visible = not _buy_panel.visible

func _purchase_weapon(weapon_id: String) -> void:
	if not is_instance_valid(_player):
		return
	if _player.purchase_weapon(weapon_id):
		_money_label.text = "$%d" % _match_director.alpha_money
		_buy_panel.visible = false
	else:
		_phase_label.text = "YETERSİZ BAKİYE / SATIN ALMA KAPALI"

func flash_screen(strength: float) -> void:
	if not is_instance_valid(_flash_overlay):
		return
	if is_instance_valid(_flash_tween) and _flash_tween.is_running():
		_flash_tween.kill()
	_flash_overlay.visible = true
	_flash_overlay.color = Color(1.0, 1.0, 1.0, 0.0)
	_flash_tween = create_tween()
	var peak := clampf(strength, 0.0, 1.0) * 0.92
	_flash_tween.tween_property(_flash_overlay, "color:a", peak, 0.07)
	_flash_tween.tween_property(_flash_overlay, "color:a", 0.0, 0.65 + peak * 1.45)
	_flash_tween.tween_callback(func(): _flash_overlay.visible = false)

func set_interaction_hint(message: String) -> void:
	if is_instance_valid(_interaction_label):
		_interaction_label.text = message
		_interaction_label.visible = true

func set_ammo(current: int, reserve: int) -> void:
	if is_instance_valid(_ammo_label):
		_ammo_label.text = "%02d / %02d" % [current, reserve]

func set_weapon_info(weapon_name: String, current: int, reserve: int) -> void:
	if is_instance_valid(_ammo_label):
		_ammo_label.text = "%s   %02d / %02d" % [weapon_name, current, reserve]

func set_utility_info(selected: String, inventory: Dictionary) -> void:
	if not is_instance_valid(_utility_label):
		return
	var grenade_names := {
		"he_grenade": "HE",
		"flashbang": "FLASH",
		"smoke_grenade": "SMOKE",
		"molotov": "MOLOTOV",
		"decoy": "DECOY"
	}
	var parts := PackedStringArray()
	for grenade_id in ["he_grenade", "flashbang", "smoke_grenade", "molotov", "decoy"]:
		var amount := int(inventory.get(grenade_id, 0))
		if amount <= 0:
			continue
		var marker := "▶" if grenade_id == selected else ""
		parts.append("%s%s %d" % [marker, grenade_names[grenade_id], amount])
	_utility_label.text = "UTILITY  —" if parts.is_empty() else "UTILITY  " + "   ".join(parts)

func show_hit_marker() -> void:
	_hit_marker_visible = true
	_hit_marker_timer = 0.12
	queue_redraw()

func show_headshot_marker(dealt_damage: int) -> void:
	show_hit_marker()
	_headshot_label.text = "KAFA VURUŞU  ·  %d HASAR" % dealt_damage
	_headshot_label.visible = true
	_headshot_timer = 0.85


func _on_kill_awarded(team: int, reward: int) -> void:
	var team_name := "ALPHA" if team == MatchDirector.Team.ALPHA else "BRAVO"
	_kill_feed_label.text = "%s  ·  ELİMİNASYON  +$%d" % [team_name, reward]
	_kill_feed_label.add_theme_color_override("font_color", Color("#69d9e5") if team == MatchDirector.Team.ALPHA else Color("#ff8a80"))
	_kill_feed_label.visible = true
	_kill_feed_timer = 2.4


func _on_score_changed(alpha: int, bravo: int) -> void:
	_score_label.text = "ALPHA   %d : %d   BRAVO" % [alpha, bravo]

func _on_buy_phase_started(_round: int, _duration: float, pistol_round: bool) -> void:
	_phase_label.text = "PISTOL ROUND" if pistol_round else "BUY PHASE"
	if is_instance_valid(_buy_panel):
		_buy_panel.visible = false

func _on_live_phase_started(_round: int, _duration: float) -> void:
	_phase_label.text = "ROUND LIVE"
	_buy_panel.visible = false

func _on_match_ended(winning_team: String) -> void:
	_phase_label.text = "MATCH WON  •  " + winning_team.to_upper()
	_buy_button.visible = false
	_buy_panel.visible = false

func _draw_damage_indicators() -> void:
	if _damage_indicators.is_empty():
		return
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.385
	for indicator in _damage_indicators:
		var duration := maxf(float(indicator.get("duration", DAMAGE_INDICATOR_LIFETIME)), 0.001)
		var remaining := clampf(float(indicator.get("timer", 0.0)) / duration, 0.0, 1.0)
		var strength := clampf(float(indicator.get("strength", 0.5)), 0.0, 1.0)
		var angle := float(indicator.get("angle", 0.0))
		var direction := Vector2(sin(angle), -cos(angle))
		var tangent := Vector2(-direction.y, direction.x)
		var tip := center + direction * radius
		var width := 7.0 + strength * 7.0
		var depth := 18.0 + strength * 10.0
		var alpha := (0.22 + strength * 0.58) * remaining
		var headshot := bool(indicator.get("headshot", false))
		var tint := Color(1.0, 0.24, 0.18, alpha)
		if headshot:
			tint = Color(1.0, 0.72, 0.24, alpha)
		var arrow := PackedVector2Array([
			tip + tangent * width,
			tip - direction * depth,
			tip - tangent * width
		])
		draw_colored_polygon(arrow, tint)
		draw_line(tip + tangent * (width + 3.0), tip - direction * (depth + 4.0), tint, 2.0)


func _draw() -> void:
	_draw_damage_indicators()
	if show_crosshair:
		var center := size * 0.5
		var color := Color(0.88, 0.94, 0.92, 0.92)
		var gap := _crosshair_gap
		draw_line(center + Vector2(-gap - 4.0, 0), center + Vector2(-gap, 0), color, 2.0)
		draw_line(center + Vector2(gap, 0), center + Vector2(gap + 4.0, 0), color, 2.0)
		draw_line(center + Vector2(0, -gap - 4.0), center + Vector2(0, -gap), color, 2.0)
		draw_line(center + Vector2(0, gap), center + Vector2(0, gap + 4.0), color, 2.0)
	if _hit_marker_visible:
		var center := size * 0.5
		var hit_color := Color(1.0, 0.78, 0.24, 1.0)
		draw_line(center + Vector2(-10, -10), center + Vector2(-4, -4), hit_color, 2.5)
		draw_line(center + Vector2(10, -10), center + Vector2(4, -4), hit_color, 2.5)
		draw_line(center + Vector2(-10, 10), center + Vector2(-4, 4), hit_color, 2.5)
		draw_line(center + Vector2(10, 10), center + Vector2(4, 4), hit_color, 2.5)
