extends RefCounted
class_name UITheme
## Unified CS2 Panorama / Standoff 2 frosted-glass dark tactical design system.

const BG_GLASS := Color(0.048, 0.072, 0.105, 0.52)
const BG_PANEL := Color(0.045, 0.068, 0.098, 0.72)
const BG_CARD := Color(0.095, 0.135, 0.185, 0.58)
const BORDER_GLASS := Color(0.84, 0.93, 1.0, 0.22)
const CYAN := Color("#3cd3e6")
const AMBER := Color("#ffab38")
const GREEN := Color("#3de89a")
const RED := Color("#ff4d3d")
const TEXT_HI := Color("#f3f8fc")
const TEXT_MID := Color("#a8bccd")
const TEXT_DIM := Color("#6a8093")

# Standoff 2-inspired slate-indigo frosted glass palette (original branding)
const SO2_SIDEBAR := Color(0.086, 0.098, 0.165, 0.68)
const SO2_PANEL := Color(0.114, 0.129, 0.212, 0.72)
const SO2_CARD := Color(0.157, 0.173, 0.268, 0.74)
const SO2_ACCENT := Color("#8da4d0")
const SO2_DARK_OPT := Color(0.068, 0.078, 0.128, 0.88)
const SO2_GREEN_CTA := Color("#299e44")
const SO2_GOLD := Color("#e9be56")
const SO2_SILVER := Color("#c6d1e0")
const SO2_LINE := Color(0.76, 0.84, 1.0, 0.14)

const BLUR_SHADER_PATH := "res://assets/shaders/frosted_glass.gdshader"
const FONT_BOLD_PATH := "res://assets/fonts/condensed_bold.ttf"
const FONT_REG_PATH := "res://assets/fonts/condensed_regular.ttf"
const GRAIN_TEX_PATH := "res://assets/ui/panel_grain.png"
static var _blur_shader: Shader = null
static var _font_bold: Font = null
static var _font_reg: Font = null
static var _grain_tex: Texture2D = null

static func _get_blur_shader() -> Shader:
	if _blur_shader == null and ResourceLoader.exists(BLUR_SHADER_PATH):
		_blur_shader = ResourceLoader.load(BLUR_SHADER_PATH) as Shader
	return _blur_shader

static func get_font_bold() -> Font:
	if _font_bold == null and ResourceLoader.exists(FONT_BOLD_PATH):
		_font_bold = ResourceLoader.load(FONT_BOLD_PATH) as Font
	return _font_bold

static func get_font_regular() -> Font:
	if _font_reg == null and ResourceLoader.exists(FONT_REG_PATH):
		_font_reg = ResourceLoader.load(FONT_REG_PATH) as Font
	return _font_reg

static func get_grain_texture() -> Texture2D:
	if _grain_tex == null and ResourceLoader.exists(GRAIN_TEX_PATH):
		_grain_tex = ResourceLoader.load(GRAIN_TEX_PATH) as Texture2D
	return _grain_tex

static func make_blur_material(tint: Color = BG_GLASS, border: Color = BORDER_GLASS, blur_lod: float = 1.5, radius: float = 12.0, bw: float = 1.2, sheen: float = 0.06, sz: Vector2 = Vector2(256.0, 128.0)) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _get_blur_shader()
	mat.set_shader_parameter("tint_color", tint)
	mat.set_shader_parameter("border_color", border)
	mat.set_shader_parameter("blur_lod", blur_lod)
	mat.set_shader_parameter("corner_radius", radius)
	mat.set_shader_parameter("border_width", bw)
	mat.set_shader_parameter("sheen_strength", sheen)
	mat.set_shader_parameter("panel_size", sz)
	return mat

static func apply_lite_glass(target: PanelContainer, tint: Color = BG_GLASS, border: Color = BORDER_GLASS, radius: int = 12, bw: int = 1, pad: int = 10) -> void:
	# Zero-shader-cost crisp translucent glass for small/repeating HUD elements on mobile
	var sb := panel(tint, border, radius, bw, pad)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.22)
	sb.shadow_size = 4
	target.add_theme_stylebox_override("panel", sb)

static func apply_glass_panel(target: PanelContainer, tint: Color = BG_GLASS, border: Color = BORDER_GLASS, radius: int = 12, bw: int = 1, pad: int = 12, blur_lod: float = 1.5, sheen: float = 0.06) -> void:
	# Clear solid background stylebox so the frosted shader behind it renders cleanly
	var pad_box := StyleBoxEmpty.new()
	pad_box.content_margin_left = float(pad)
	pad_box.content_margin_right = float(pad)
	pad_box.content_margin_top = float(pad)
	pad_box.content_margin_bottom = float(pad)
	target.add_theme_stylebox_override("panel", pad_box)

	var old_bg := target.get_node_or_null("GlassBlurBG")
	if is_instance_valid(old_bg):
		old_bg.queue_free()

	var blur_rect := ColorRect.new()
	blur_rect.name = "GlassBlurBG"
	blur_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	blur_rect.show_behind_parent = true
	blur_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var mat := make_blur_material(tint, border, blur_lod, float(radius), float(bw), sheen, target.size if target.size.x > 4.0 else Vector2(256.0, 128.0))
	blur_rect.material = mat
	target.add_child(blur_rect)
	target.move_child(blur_rect, 0)

	# Keep SDF corner dimensions synced when panel resizes
	if not target.resized.is_connected(_sync_glass_size.bind(target, blur_rect)):
		target.resized.connect(_sync_glass_size.bind(target, blur_rect))

static func update_glass_border(target: PanelContainer, tint: Color, border: Color) -> void:
	var bg := target.get_node_or_null("GlassBlurBG") as ColorRect
	if is_instance_valid(bg) and bg.material is ShaderMaterial:
		var sm := bg.material as ShaderMaterial
		sm.set_shader_parameter("tint_color", tint)
		sm.set_shader_parameter("border_color", border)

static func _sync_glass_size(target: Control, blur_rect: ColorRect) -> void:
	if is_instance_valid(target) and is_instance_valid(blur_rect) and blur_rect.material is ShaderMaterial:
		var sm := blur_rect.material as ShaderMaterial
		sm.set_shader_parameter("panel_size", target.size)

static func make_fullscreen_blur(tint: Color = Color(0.025, 0.04, 0.065, 0.56), blur_lod: float = 1.9) -> ColorRect:
	var rect := ColorRect.new()
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_STOP
	rect.material = make_blur_material(tint, Color(0, 0, 0, 0), blur_lod, 0.0, 0.0, 0.02, Vector2(1280.0, 720.0))
	return rect

static func panel(bg: Color = BG_GLASS, border: Color = BORDER_GLASS, radius: int = 10, bw: int = 1, pad: int = 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.content_margin_left = float(pad)
	s.content_margin_right = float(pad)
	s.content_margin_top = float(pad)
	s.content_margin_bottom = float(pad)
	return s

static func style_button(btn: Button, bg: Color = BG_CARD, border: Color = BORDER_GLASS, hover_bg: Color = Color(0.16, 0.24, 0.32, 0.78), radius: int = 10, font_size: int = 15, font_color: Color = TEXT_HI) -> void:
	var norm := panel(bg, border, radius, 1, 10)
	var hov := panel(hover_bg, CYAN, radius, 2, 10)
	var prs := panel(hover_bg.darkened(0.22), AMBER, radius, 2, 10)
	var dis := panel(Color(0.05, 0.07, 0.09, 0.42), Color(1, 1, 1, 0.06), radius, 1, 10)
	btn.add_theme_stylebox_override("normal", norm)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", prs)
	btn.add_theme_stylebox_override("disabled", dis)
	var fb: Font = get_font_bold()
	if fb != null:
		btn.add_theme_font_override("font", fb)
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", font_color)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_disabled_color", TEXT_DIM)
	btn.focus_mode = Control.FOCUS_NONE

static func make_label(text: String, size: int = 16, color: Color = TEXT_HI, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, bold: bool = true) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var fnt: Font = get_font_bold() if bold else get_font_regular()
	if fnt != null:
		l.add_theme_font_override("font", fnt)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.65))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 1)
	return l

static func style_so2_tab(btn: Button, active: bool, font_size: int = 15) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	sb.border_width_bottom = 3 if active else 0
	sb.border_color = Color.WHITE if active else Color(0, 0, 0, 0)
	sb.content_margin_left = 14.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	var hov := sb.duplicate() as StyleBoxFlat
	hov.bg_color = Color(1.0, 1.0, 1.0, 0.06)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", hov)
	btn.add_theme_stylebox_override("disabled", sb)
	var fb: Font = get_font_bold()
	if fb != null:
		btn.add_theme_font_override("font", fb)
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", Color.WHITE if active else Color("#a7b3cc"))
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.focus_mode = Control.FOCUS_NONE

static func style_so2_segment(btn: Button, active: bool, font_size: int = 13) -> void:
	var bg: Color = SO2_ACCENT if active else SO2_DARK_OPT
	var bcol: Color = Color(0.86, 0.92, 1.0, 0.55) if active else SO2_LINE
	var norm := panel(bg, bcol, 2, 1, 8)
	var hov := panel(bg.lightened(0.10), Color.WHITE, 2, 1, 8)
	btn.add_theme_stylebox_override("normal", norm)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", hov)
	var fb: Font = get_font_bold()
	if fb != null:
		btn.add_theme_font_override("font", fb)
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", Color("#111524") if active else TEXT_HI)
	btn.add_theme_color_override("font_hover_color", Color("#0b0e18") if active else Color.WHITE)
	btn.focus_mode = Control.FOCUS_NONE

static func add_panel_grain(target: Control, alpha: float = 0.08) -> void:
	var tex: Texture2D = get_grain_texture()
	if tex == null:
		return
	var tr := TextureRect.new()
	tr.name = "PanelGrain"
	tr.texture = tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_TILE
	tr.modulate = Color(1.0, 1.0, 1.0, alpha)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	target.add_child(tr)
	if target.get_child_count() > 1:
		var idx: int = 1 if target.get_node_or_null("GlassBlurBG") != null else 0
		target.move_child(tr, idx)

static func load_icon(name: String) -> Texture2D:
	var p := "res://assets/icons/%s.svg" % name
	return ResourceLoader.load(p) if ResourceLoader.exists(p) else null
