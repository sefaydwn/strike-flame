extends RefCounted
class_name UITheme
## Unified CS2 / Standoff 2 dark-glass tactical palette and StyleBoxFlat builders.

const BG_GLASS := Color(0.045, 0.068, 0.098, 0.78)
const BG_PANEL := Color(0.055, 0.082, 0.118, 0.94)
const BG_CARD := Color(0.085, 0.122, 0.168, 0.92)
const CYAN := Color("#3cd3e6")
const AMBER := Color("#ffab38")
const GREEN := Color("#3de89a")
const RED := Color("#ff4d3d")
const TEXT_HI := Color("#f0f6fa")
const TEXT_MID := Color("#9fb3c4")
const TEXT_DIM := Color("#657b8d")

static func panel(bg: Color = BG_GLASS, border: Color = Color(1, 1, 1, 0.14), radius: int = 10, bw: int = 1, pad: int = 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad
	s.content_margin_bottom = pad
	return s

static func style_button(btn: Button, bg: Color = BG_CARD, border: Color = Color(1, 1, 1, 0.16), hover_bg: Color = Color(0.14, 0.21, 0.28, 0.96), radius: int = 8, font_size: int = 16, font_color: Color = TEXT_HI) -> void:
	btn.add_theme_stylebox_override("normal", panel(bg, border, radius, 1, 10))
	btn.add_theme_stylebox_override("hover", panel(hover_bg, CYAN, radius, 2, 10))
	btn.add_theme_stylebox_override("pressed", panel(hover_bg.darkened(0.2), AMBER, radius, 2, 10))
	btn.add_theme_stylebox_override("disabled", panel(Color(0.06, 0.08, 0.1, 0.55), Color(1, 1, 1, 0.06), radius, 1, 10))
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", font_color)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_disabled_color", TEXT_DIM)
	btn.focus_mode = Control.FOCUS_NONE

static func make_label(text: String, size: int = 16, color: Color = TEXT_HI, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.65))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 1)
	return l

static func load_icon(name: String) -> Texture2D:
	var p := "res://assets/icons/%s.svg" % name
	return ResourceLoader.load(p) if ResourceLoader.exists(p) else null
