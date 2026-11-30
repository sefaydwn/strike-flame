extends Control
class_name HUDController

@export var show_crosshair := true

var _ammo_label: Label
var _hit_marker_timer := 0.0
var _hit_marker_visible := false

func _ready() -> void:
	add_to_group("game_hud")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ammo_label = Label.new()
	_ammo_label.name = "AmmoReadout"
	_ammo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_ammo_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ammo_label.add_theme_font_size_override("font_size", 26)
	_ammo_label.add_theme_color_override("font_color", Color(0.93, 0.96, 0.98, 1.0))
	_ammo_label.text = "30 / 90"
	add_child(_ammo_label)
	_ammo_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_ammo_label.position = Vector2(-190.0, -82.0)
	_ammo_label.size = Vector2(160.0, 48.0)
	queue_redraw()

func _process(delta: float) -> void:
	if _hit_marker_visible:
		_hit_marker_timer -= delta
		if _hit_marker_timer <= 0.0:
			_hit_marker_visible = false
			queue_redraw()

func set_ammo(current: int, reserve: int) -> void:
	if is_instance_valid(_ammo_label):
		_ammo_label.text = "%02d / %02d" % [current, reserve]

func show_hit_marker() -> void:
	_hit_marker_visible = true
	_hit_marker_timer = 0.12
	queue_redraw()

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
