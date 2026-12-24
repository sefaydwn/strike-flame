extends RefCounted
class_name SafeAreaLayout

## Maps Android/iOS display insets into the current Godot viewport coordinates.
static func get_viewport_rect(viewport_size: Vector2) -> Rect2:
	var full_rect := Rect2(Vector2.ZERO, viewport_size)
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return Rect2()
	if not OS.has_feature("mobile"):
		return full_rect
	var display_size := DisplayServer.screen_get_size()
	var safe_area := DisplayServer.get_display_safe_area()
	return map_display_safe_area(viewport_size, display_size, safe_area)

## Kept pure so cutout and status/navigation-bar layouts can be regression-tested
## without requiring a physical Android device in CI.
static func map_display_safe_area(viewport_size: Vector2, display_size: Vector2i, safe_area: Rect2i) -> Rect2:
	var full_rect := Rect2(Vector2.ZERO, viewport_size)
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return Rect2()
	if display_size.x <= 0 or display_size.y <= 0 or safe_area.size.x <= 0 or safe_area.size.y <= 0:
		return full_rect
	var display_scale := viewport_size / Vector2(display_size)
	var safe_position := Vector2(safe_area.position) * display_scale
	var safe_end := Vector2(safe_area.position + safe_area.size) * display_scale
	var mapped := Rect2(safe_position, safe_end - safe_position).intersection(full_rect)
	# A malformed platform rectangle must never collapse the playable viewport.
	if mapped.size.x < viewport_size.x * 0.5 or mapped.size.y < viewport_size.y * 0.5:
		return full_rect
	return mapped
