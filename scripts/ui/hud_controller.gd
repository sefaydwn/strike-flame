extends Control
class_name HUDController

@export var show_debug_crosshair := true

func _draw() -> void:
	if not show_debug_crosshair:
		return
	var center := size * 0.5
	draw_line(center + Vector2(-7, 0), center + Vector2(-3, 0), Color(0.8, 0.92, 0.88), 2.0)
	draw_line(center + Vector2(3, 0), center + Vector2(7, 0), Color(0.8, 0.92, 0.88), 2.0)
	draw_line(center + Vector2(0, -7), center + Vector2(0, -3), Color(0.8, 0.92, 0.88), 2.0)
	draw_line(center + Vector2(0, 3), center + Vector2(0, 7), Color(0.8, 0.92, 0.88), 2.0)
