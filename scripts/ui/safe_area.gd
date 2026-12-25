extends RefCounted
class_name SafeArea
## Android cutout/notch/home-bar safe rect converted into viewport coordinates.

static func get_rect(viewport_size: Vector2) -> Rect2:
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return Rect2()
	if not OS.has_feature("mobile"):
		return Rect2(Vector2.ZERO, viewport_size)
	var win_size := Vector2(DisplayServer.window_get_size())
	var safe := Rect2(DisplayServer.get_display_safe_area())
	if win_size.x <= 0.0 or win_size.y <= 0.0 or safe.size.x <= 0.0 or safe.size.y <= 0.0:
		return Rect2(Vector2.ZERO, viewport_size)
	var sx := viewport_size.x / win_size.x
	var sy := viewport_size.y / win_size.y
	return Rect2(safe.position * Vector2(sx, sy), safe.size * Vector2(sx, sy)).intersection(Rect2(Vector2.ZERO, viewport_size))
