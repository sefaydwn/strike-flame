extends Control
class_name MapPreview

var map_name := "Dust II"
var single_site_mode := false

const BACKGROUND := Color("#101923")
const FIELD := Color("#172630")
const GRID := Color("#2a3a43")
const ROUTE := Color("#70bfc1")
const ROUTE_ALT := Color("#b9a47d")
const STRUCTURE := Color("#34434a")
const STRUCTURE_EDGE := Color("#65747a")
const SITE_A := Color("#e2a64d")
const SITE_B := Color("#55c4cb")

func _ready() -> void:
	custom_minimum_size = Vector2(0.0, 132.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_map(value: String) -> void:
	map_name = value
	queue_redraw()

func set_mode(value: String) -> void:
	single_site_mode = value.begins_with("1v1") or value.begins_with("2v2")
	queue_redraw()

func _draw() -> void:
	if size.x < 80.0 or size.y < 60.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), BACKGROUND, true)
	draw_rect(Rect2(Vector2(1.0, 1.0), size - Vector2(2.0, 2.0)), Color("#40525e"), false, 1.0)
	var font := get_theme_default_font()
	draw_string(font, Vector2(13.0, 19.0), map_name.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13, Color("#eaf1f4"))
	draw_string(font, Vector2(size.x - 112.0, 19.0), "TACTICAL LAYOUT", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 9, Color("#8fa5b1"))
	var area := Rect2(Vector2(12.0, 27.0), Vector2(size.x - 24.0, size.y - 38.0))
	draw_rect(area, FIELD, true)
	for index in range(1, 6):
		var x := area.position.x + area.size.x * float(index) / 6.0
		draw_line(Vector2(x, area.position.y), Vector2(x, area.end.y), GRID, 1.0)
	var a_site := _point(area, 0.16, 0.22)
	var b_site := _point(area, 0.84, 0.78)
	match map_name:
		"Inferno":
			_draw_inferno(area)
		"Sandyard":
			_draw_sandyard(area)
		"Vertigo":
			_draw_vertigo(area)
		"Office":
			_draw_office(area)
		_:
			_draw_dust_ii(area)
	draw_circle(a_site, 7.0, SITE_A)
	draw_string(font, a_site + Vector2(10.0, 4.0), "A", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, SITE_A)
	if not single_site_mode:
		draw_circle(b_site, 7.0, SITE_B)
		draw_string(font, b_site + Vector2(-18.0, 4.0), "B", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, SITE_B)
	else:
		draw_string(font, Vector2(area.end.x - 60.0, area.end.y - 7.0), "A SITE ONLY", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 9, SITE_A)

func _draw_dust_ii(area: Rect2) -> void:
	_draw_building(area, 0.03, 0.12, 0.16, 0.68)
	_draw_building(area, 0.29, 0.08, 0.12, 0.30)
	_draw_building(area, 0.29, 0.62, 0.12, 0.28)
	_draw_building(area, 0.73, 0.10, 0.18, 0.27)
	_draw_building(area, 0.73, 0.61, 0.18, 0.28)
	_draw_route(area, PackedVector2Array([Vector2(0.12, 0.76), Vector2(0.20, 0.58), Vector2(0.22, 0.34), Vector2(0.18, 0.22)]), ROUTE_ALT, 4.0)
	_draw_route(area, PackedVector2Array([Vector2(0.50, 0.90), Vector2(0.50, 0.62), Vector2(0.48, 0.42), Vector2(0.50, 0.18)]), ROUTE, 3.0)
	_draw_route(area, PackedVector2Array([Vector2(0.86, 0.82), Vector2(0.78, 0.64), Vector2(0.80, 0.42), Vector2(0.82, 0.20)]), ROUTE, 4.0)

func _draw_inferno(area: Rect2) -> void:
	_draw_building(area, 0.03, 0.10, 0.22, 0.72)
	_draw_building(area, 0.42, 0.08, 0.12, 0.84)
	_draw_building(area, 0.73, 0.12, 0.22, 0.24)
	_draw_building(area, 0.73, 0.62, 0.22, 0.24)
	_draw_route(area, PackedVector2Array([Vector2(0.16, 0.78), Vector2(0.34, 0.68), Vector2(0.38, 0.50), Vector2(0.58, 0.48), Vector2(0.84, 0.78)]), ROUTE_ALT, 4.0)
	_draw_route(area, PackedVector2Array([Vector2(0.18, 0.22), Vector2(0.35, 0.32), Vector2(0.48, 0.46)]), ROUTE, 3.0)

func _draw_sandyard(area: Rect2) -> void:
	_draw_building(area, 0.05, 0.14, 0.18, 0.68)
	_draw_building(area, 0.77, 0.12, 0.18, 0.70)
	_draw_building(area, 0.38, 0.08, 0.22, 0.18)
	_draw_building(area, 0.38, 0.72, 0.22, 0.18)
	_draw_route(area, PackedVector2Array([Vector2(0.16, 0.78), Vector2(0.32, 0.62), Vector2(0.50, 0.50), Vector2(0.68, 0.38), Vector2(0.84, 0.20)]), ROUTE_ALT, 4.0)
	_draw_route(area, PackedVector2Array([Vector2(0.16, 0.22), Vector2(0.34, 0.38), Vector2(0.50, 0.50), Vector2(0.68, 0.62), Vector2(0.84, 0.78)]), ROUTE, 3.0)

func _draw_vertigo(area: Rect2) -> void:
	_draw_building(area, 0.03, 0.12, 0.23, 0.72)
	_draw_building(area, 0.74, 0.12, 0.23, 0.72)
	_draw_building(area, 0.40, 0.05, 0.20, 0.16)
	_draw_building(area, 0.40, 0.79, 0.20, 0.16)
	_draw_route(area, PackedVector2Array([Vector2(0.20, 0.50), Vector2(0.38, 0.50), Vector2(0.62, 0.50), Vector2(0.80, 0.50)]), ROUTE_ALT, 6.0)
	_draw_route(area, PackedVector2Array([Vector2(0.50, 0.18), Vector2(0.50, 0.38), Vector2(0.50, 0.62), Vector2(0.50, 0.82)]), ROUTE, 2.5)

func _draw_office(area: Rect2) -> void:
	_draw_building(area, 0.04, 0.12, 0.20, 0.76)
	_draw_building(area, 0.76, 0.12, 0.20, 0.76)
	_draw_building(area, 0.34, 0.08, 0.32, 0.16)
	_draw_building(area, 0.34, 0.76, 0.32, 0.16)
	_draw_route(area, PackedVector2Array([Vector2(0.50, 0.88), Vector2(0.50, 0.66), Vector2(0.50, 0.34), Vector2(0.50, 0.12)]), ROUTE, 4.0)
	_draw_route(area, PackedVector2Array([Vector2(0.14, 0.50), Vector2(0.34, 0.50), Vector2(0.66, 0.50), Vector2(0.86, 0.50)]), ROUTE_ALT, 3.0)

func _draw_building(area: Rect2, x: float, y: float, width: float, height: float) -> void:
	var rect := Rect2(_point(area, x, y), Vector2(area.size.x * width, area.size.y * height))
	draw_rect(rect, STRUCTURE, true)
	draw_rect(rect, STRUCTURE_EDGE, false, 1.0)

func _draw_route(area: Rect2, points: PackedVector2Array, color: Color, thickness: float) -> void:
	for index in range(points.size() - 1):
		draw_line(_point(area, points[index].x, points[index].y), _point(area, points[index + 1].x, points[index + 1].y), color, thickness, true)

func _point(area: Rect2, x: float, y: float) -> Vector2:
	return area.position + Vector2(area.size.x * x, area.size.y * y)
