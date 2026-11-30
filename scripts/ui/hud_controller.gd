extends Control
class_name HUDController

@export var show_crosshair := true

var _ammo_label: Label
var _health_label: Label
var _score_label: Label
var _phase_label: Label
var _context_label: Label
var _hit_marker_timer := 0.0
var _hit_marker_visible := false
var _match_director: MatchDirector
var _player: FPSController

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
	_ammo_label = _make_label(22, HORIZONTAL_ALIGNMENT_RIGHT)
	_ammo_label.text = "30 / 90"
	_ammo_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_ammo_label.position = Vector2(-260.0, -78.0)
	_ammo_label.size = Vector2(232.0, 48.0)
	queue_redraw()

func _make_label(font_size: int, alignment: int) -> Label:
	var label := Label.new()
	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color(0.93, 0.96, 0.98, 1.0))
	add_child(label)
	return label

func _process(delta: float) -> void:
	if not is_instance_valid(_match_director):
		_match_director = get_tree().get_first_node_in_group("match_director") as MatchDirector
		if is_instance_valid(_match_director):
			_match_director.score_changed.connect(_on_score_changed)
			_match_director.buy_phase_started.connect(_on_buy_phase_started)
			_match_director.live_phase_started.connect(_on_live_phase_started)
			_match_director.match_ended.connect(_on_match_ended)
			_on_score_changed(_match_director.alpha_score, _match_director.bravo_score)
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("local_player") as FPSController
	if is_instance_valid(_player):
		_health_label.text = "%03d HP" % _player.health
	if is_instance_valid(_match_director):
		var seconds := int(ceil(_match_director.time_left))
		var timer_text := "%02d:%02d" % [seconds / 60, seconds % 60]
		if _match_director.state == MatchDirector.MatchState.BUY_PHASE:
			_phase_label.text = "BUY PHASE  •  " + timer_text
		elif _match_director.state == MatchDirector.MatchState.LIVE:
			_phase_label.text = "ROUND LIVE  •  " + timer_text
	if _hit_marker_visible:
		_hit_marker_timer -= delta
		if _hit_marker_timer <= 0.0:
			_hit_marker_visible = false
			queue_redraw()

func set_ammo(current: int, reserve: int) -> void:
	if is_instance_valid(_ammo_label):
		_ammo_label.text = "%02d / %02d" % [current, reserve]

func set_weapon_info(weapon_name: String, current: int, reserve: int) -> void:
	if is_instance_valid(_ammo_label):
		_ammo_label.text = "%s   %02d / %02d" % [weapon_name, current, reserve]

func show_hit_marker() -> void:
	_hit_marker_visible = true
	_hit_marker_timer = 0.12
	queue_redraw()

func _on_score_changed(alpha: int, bravo: int) -> void:
	_score_label.text = "ALPHA   %d : %d   BRAVO" % [alpha, bravo]

func _on_buy_phase_started(_round: int, _duration: float, pistol_round: bool) -> void:
	_phase_label.text = "PISTOL ROUND" if pistol_round else "BUY PHASE"

func _on_live_phase_started(_round: int, _duration: float) -> void:
	_phase_label.text = "ROUND LIVE"

func _on_match_ended(winning_team: String) -> void:
	_phase_label.text = "MATCH WON  •  " + winning_team.to_upper()

func _draw() -> void:
	if show_crosshair:
		var center := size * 0.5
		var color := Color(0.88, 0.94, 0.92, 0.92)
		draw_line(center + Vector2(-7, 0), center + Vector2(-3, 0), color, 2.0)
		draw_line(center + Vector2(3, 0), center + Vector2(7, 0), color, 2.0)
		draw_line(center + Vector2(0, -7), center + Vector2(0, -3), color, 2.0)
		draw_line(center + Vector2(0, 3), center + Vector2(0, 7), color, 2.0)
	if _hit_marker_visible:
		var center := size * 0.5
		var hit_color := Color(1.0, 0.78, 0.24, 1.0)
		draw_line(center + Vector2(-10, -10), center + Vector2(-4, -4), hit_color, 2.5)
		draw_line(center + Vector2(10, -10), center + Vector2(4, -4), hit_color, 2.5)
		draw_line(center + Vector2(-10, 10), center + Vector2(-4, 4), hit_color, 2.5)
		draw_line(center + Vector2(10, 10), center + Vector2(4, 4), hit_color, 2.5)
