extends RefCounted
class_name UITheme
## Unified CS2 Panorama / Standoff 2 frosted-glass dark tactical design system.

const BG_GLASS := Color(0.043, 0.055, 0.078, 0.72)
const BG_PANEL := Color(0.051, 0.067, 0.094, 0.88)
const BG_CARD := Color(0.094, 0.118, 0.161, 0.84)
const BORDER_GLASS := Color(0.84, 0.90, 0.98, 0.14)
const CYAN := Color("#3cd3e6")
const AMBER := Color("#ffab38")
const GREEN := Color("#3de89a")
const RED := Color("#ff4d3d")
const TEXT_HI := Color("#f3f8fc")
const TEXT_MID := Color("#a8bccd")
const TEXT_DIM := Color("#6a8093")

# Obsidian-Graphite Tactical palette (CS2 Panorama × Standoff 2 2025 feel)
const SO2_SIDEBAR := Color(0.038, 0.050, 0.074, 0.76)
const SO2_PANEL := Color(0.056, 0.072, 0.104, 0.62)
const SO2_CARD := Color(0.095, 0.120, 0.168, 0.68)
const SO2_ACCENT := Color("#5ec8e5")
const SO2_DARK_OPT := Color(0.042, 0.054, 0.078, 0.78)
const SO2_HUD_BG := Color(0.043, 0.056, 0.082, 0.82)
const SO2_GLASS_BORDER := Color(0.86, 0.93, 1.0, 0.17)
const SO2_GLASS_TOP := Color(0.92, 0.97, 1.0, 0.28)
const SO2_GREEN_CTA := Color("#23a84c")
const SO2_GOLD := Color("#f0b849")
const SO2_SILVER := Color("#d4dde9")
const SO2_LINE := Color(0.80, 0.88, 0.98, 0.11)
const TACTICAL_ORANGE := Color("#f07828")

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

static func get_effective_blur_lod(base_lod: float) -> float:
	var ml := Engine.get_main_loop() as SceneTree
	if ml != null and ml.root != null:
		var gs := ml.root.get_node_or_null("GameSettings")
		if gs != null:
			var q: int = int(gs.get("blur_quality"))
			if q <= 0:
				return 0.0
			elif q == 1:
				return base_lod * 0.55
	return base_lod

static func make_blur_material(tint: Color = BG_GLASS, border: Color = BORDER_GLASS, blur_lod: float = 1.5, radius: float = 12.0, bw: float = 1.2, sheen: float = 0.06, sz: Vector2 = Vector2(256.0, 128.0)) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _get_blur_shader()
	mat.set_meta("_base_blur_lod", blur_lod)
	mat.set_shader_parameter("tint_color", tint)
	mat.set_shader_parameter("border_color", border)
	mat.set_shader_parameter("blur_lod", get_effective_blur_lod(blur_lod))
	mat.set_shader_parameter("corner_radius", radius)
	mat.set_shader_parameter("border_width", bw)
	mat.set_shader_parameter("sheen_strength", sheen)
	mat.set_shader_parameter("panel_size", sz)
	return mat

static func refresh_blur_tree(node: Node) -> void:
	if not is_instance_valid(node):
		return
	if node is CanvasItem:
		var ci := node as CanvasItem
		if ci.material is ShaderMaterial:
			var sm := ci.material as ShaderMaterial
			if sm.has_meta("_base_blur_lod"):
				sm.set_shader_parameter("blur_lod", get_effective_blur_lod(float(sm.get_meta("_base_blur_lod"))))
	for ch in node.get_children():
		refresh_blur_tree(ch)

static func apply_lite_glass(target: PanelContainer, tint: Color = BG_GLASS, border: Color = BORDER_GLASS, radius: int = 12, bw: int = 1, pad: int = 10) -> void:
	# Zero-shader-cost crisp translucent glass for small/repeating HUD elements on mobile
	var sb := panel(tint, border, radius, bw, pad)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.22)
	sb.shadow_size = 4
	target.add_theme_stylebox_override("panel", sb)

static func _draw_top_accent(target: PanelContainer) -> void:
	if not is_instance_valid(target):
		return
	var col: Color = target.get_meta("_top_accent_col", Color(0, 0, 0, 0))
	if col.a <= 0.01:
		return
	var w: float = maxf(target.size.x - 2.0, 0.0)
	target.draw_rect(Rect2(1.0, 0.0, w, 2.0), col, true)

static func apply_frosted_card(target: PanelContainer, tint: Color = SO2_PANEL, border: Color = SO2_GLASS_BORDER, radius: int = 4, pad: int = 12, top_accent: Color = Color(0, 0, 0, 0)) -> void:
	# Zero-shader layered acrylic card with subtle top specular rim and soft drop shadow
	var sb := panel(tint, border, radius, 1, pad)
	sb.border_width_top = 2
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.28)
	sb.shadow_size = 6
	target.add_theme_stylebox_override("panel", sb)
	target.set_meta("_top_accent_col", top_accent)
	if not target.has_meta("_top_accent_wired"):
		target.set_meta("_top_accent_wired", true)
		target.draw.connect(_draw_top_accent.bind(target))
	target.queue_redraw()

static func style_rail_btn(btn: Button, active: bool, accent: Color = SO2_ACCENT, font_size: int = 13) -> void:
	# Zero-shader frosted vertical category rail button with left accent indicator
	var norm_bg: Color = Color(accent.r, accent.g, accent.b, 0.18) if active else Color(0.040, 0.055, 0.082, 0.42)
	var norm_bd: Color = accent if active else SO2_LINE
	var norm := panel(norm_bg, norm_bd, 3, 1, 8)
	norm.border_width_left = 3 if active else 1
	norm.border_width_top = 1
	norm.border_width_right = 1
	norm.border_width_bottom = 1
	var hov := panel(Color(accent.r, accent.g, accent.b, 0.24) if active else Color(0.085, 0.115, 0.165, 0.62), accent if active else SO2_GLASS_BORDER, 3, 1, 8)
	hov.border_width_left = 3 if active else 2
	var prs := panel(norm_bg.lightened(0.08), accent, 3, 1, 8)
	prs.border_width_left = 3
	btn.add_theme_stylebox_override("normal", norm)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", prs)
	btn.add_theme_stylebox_override("disabled", norm)
	var fb: Font = get_font_bold()
	if fb != null:
		btn.add_theme_font_override("font", fb)
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", Color.WHITE if active else Color("#98a9be"))
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.focus_mode = Control.FOCUS_NONE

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
	sb.border_width_bottom = 2 if active else 0
	sb.border_color = SO2_ACCENT if active else Color(0, 0, 0, 0)
	sb.content_margin_left = 14.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	var hov := sb.duplicate() as StyleBoxFlat
	hov.bg_color = Color(1.0, 1.0, 1.0, 0.05)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", hov)
	btn.add_theme_stylebox_override("disabled", sb)
	var fb: Font = get_font_bold()
	if fb != null:
		btn.add_theme_font_override("font", fb)
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", Color.WHITE if active else Color("#8a9bb0"))
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.focus_mode = Control.FOCUS_NONE

static func style_so2_segment(btn: Button, active: bool, font_size: int = 13) -> void:
	var bg: Color = SO2_ACCENT if active else SO2_DARK_OPT
	var bcol: Color = SO2_ACCENT.lightened(0.28) if active else SO2_LINE
	var norm := panel(bg, bcol, 2, 1, 7)
	var hov := panel(bg.lightened(0.10), Color(0.88, 0.96, 1.0, 0.85), 2, 1, 7)
	btn.add_theme_stylebox_override("normal", norm)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", hov)
	var fb: Font = get_font_bold()
	if fb != null:
		btn.add_theme_font_override("font", fb)
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", Color("#090d14") if active else Color("#98a9be"))
	btn.add_theme_color_override("font_hover_color", Color("#05080d") if active else Color.WHITE)
	btn.focus_mode = Control.FOCUS_NONE

static var _slider_grabber: Texture2D = null
static var _slider_grabber_hl: Texture2D = null
static var _slider_track_bg: StyleBoxFlat = null
static var _slider_track_fill: StyleBoxFlat = null

static func get_slider_grabber(highlight: bool = false) -> Texture2D:
	if highlight and _slider_grabber_hl != null:
		return _slider_grabber_hl
	if not highlight and _slider_grabber != null:
		return _slider_grabber
	var sz: int = 18
	var img: Image = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var center: Vector2 = Vector2(float(sz - 1) * 0.5, float(sz - 1) * 0.5)
	var ring_col: Color = SO2_ACCENT if highlight else Color(0.70, 0.82, 0.94, 0.92)
	var rim_col: Color = Color(0.03, 0.05, 0.08, 0.95)
	var core_col: Color = Color.WHITE if highlight else Color(0.95, 0.98, 1.0, 0.98)
	for y in range(sz):
		for x in range(sz):
			var d: float = Vector2(float(x), float(y)).distance_to(center)
			var col: Color = Color(0.0, 0.0, 0.0, 0.0)
			if d <= 8.5:
				var outer_a: float = clampf(8.5 - d, 0.0, 1.0)
				if d <= 4.3:
					col = core_col
				elif d <= 6.8:
					var t: float = clampf((d - 4.3) / 0.8, 0.0, 1.0)
					col = core_col.lerp(ring_col, t)
				else:
					var t2: float = clampf((d - 6.8) / 0.8, 0.0, 1.0)
					col = ring_col.lerp(rim_col, t2)
				col.a *= outer_a
			img.set_pixel(x, y, col)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	if highlight:
		_slider_grabber_hl = tex
	else:
		_slider_grabber = tex
	return tex

static func style_slider(slider: HSlider) -> void:
	if _slider_track_bg == null:
		_slider_track_bg = StyleBoxFlat.new()
		_slider_track_bg.bg_color = Color(0.14, 0.18, 0.25, 0.95)
		_slider_track_bg.set_corner_radius_all(3)
		_slider_track_bg.content_margin_top = 3.0
		_slider_track_bg.content_margin_bottom = 3.0
	if _slider_track_fill == null:
		_slider_track_fill = StyleBoxFlat.new()
		_slider_track_fill.bg_color = SO2_ACCENT
		_slider_track_fill.set_corner_radius_all(3)
		_slider_track_fill.content_margin_top = 3.0
		_slider_track_fill.content_margin_bottom = 3.0
	slider.add_theme_stylebox_override("slider", _slider_track_bg)
	slider.add_theme_stylebox_override("grabber_area", _slider_track_fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", _slider_track_fill)
	slider.add_theme_icon_override("grabber", get_slider_grabber(false))
	slider.add_theme_icon_override("grabber_highlight", get_slider_grabber(true))
	slider.focus_mode = Control.FOCUS_NONE

static func make_gradient_scrim(top_col: Color, bot_col: Color, horizontal: bool = false) -> TextureRect:
	var grad := Gradient.new()
	grad.colors = PackedColorArray([top_col, bot_col])
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.width = 64
	gtex.height = 64
	gtex.fill_from = Vector2(0.0, 0.0)
	gtex.fill_to = Vector2(1.0, 0.0) if horizontal else Vector2(0.0, 1.0)
	var tr := TextureRect.new()
	tr.texture = gtex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr

static func style_tactical_cta(btn: Button, bg: Color, border_col: Color, font_size: int = 24, font_color: Color = Color.WHITE) -> void:
	var norm := panel(bg, border_col, 2, 1, 10)
	norm.border_width_top = 2
	norm.shadow_color = Color(0.0, 0.0, 0.0, 0.34)
	norm.shadow_size = 6
	var hov := panel(bg.lightened(0.10), border_col.lightened(0.22), 2, 1, 10)
	hov.border_width_top = 2
	hov.shadow_color = Color(border_col.r, border_col.g, border_col.b, 0.28)
	hov.shadow_size = 8
	var prs := panel(bg.darkened(0.16), border_col.lightened(0.32), 2, 1, 10)
	prs.border_width_top = 2
	var dis := panel(Color(0.05, 0.07, 0.09, 0.48), Color(1, 1, 1, 0.08), 2, 1, 10)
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

static func make_section_header(title: String, accent: Color = SO2_ACCENT) -> Control:
	var h := HBoxContainer.new()
	h.custom_minimum_size = Vector2(0, 22)
	h.add_theme_constant_override("separation", 8)
	var bar := ColorRect.new()
	bar.color = accent
	bar.custom_minimum_size = Vector2(3, 14)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(bar)
	var lbl: Label = make_label(title.to_upper(), 12, SO2_SILVER, HORIZONTAL_ALIGNMENT_LEFT, true)
	h.add_child(lbl)
	var line := ColorRect.new()
	line.color = SO2_LINE
	line.custom_minimum_size = Vector2(0, 1)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(line)
	return h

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

static func animate_fade_slide(node: Control, from_offset_x: float = 14.0, duration: float = 0.16) -> void:
	if not is_instance_valid(node) or not node.is_inside_tree():
		return
	if node.has_meta("_ui_tween"):
		var old_tw := node.get_meta("_ui_tween") as Tween
		if old_tw != null and old_tw.is_valid():
			old_tw.kill()
	var base_l: float = float(node.get_meta("_ui_base_left", node.offset_left))
	var base_r: float = float(node.get_meta("_ui_base_right", node.offset_right))
	node.set_meta("_ui_base_left", base_l)
	node.set_meta("_ui_base_right", base_r)
	node.modulate.a = 0.0
	node.offset_left = base_l + from_offset_x
	node.offset_right = base_r + from_offset_x
	var tw: Tween = node.create_tween()
	tw.set_parallel(true)
	tw.set_trans(Tween.TRANS_CUBIC)
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "modulate:a", 1.0, duration)
	tw.tween_property(node, "offset_left", base_l, duration)
	tw.tween_property(node, "offset_right", base_r, duration)
	node.set_meta("_ui_tween", tw)

static func animate_modal_pop(overlay: Control, card: Control, duration: float = 0.18) -> void:
	if not is_instance_valid(overlay) or not overlay.is_inside_tree():
		return
	if overlay.has_meta("_ui_tween"):
		var old_tw := overlay.get_meta("_ui_tween") as Tween
		if old_tw != null and old_tw.is_valid():
			old_tw.kill()
	overlay.modulate.a = 0.0
	var tw: Tween = overlay.create_tween()
	tw.set_parallel(true)
	tw.set_trans(Tween.TRANS_CUBIC)
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_property(overlay, "modulate:a", 1.0, duration * 0.85)
	if is_instance_valid(card):
		card.pivot_offset = card.size * 0.5
		card.scale = Vector2(0.96, 0.96)
		tw.tween_property(card, "scale", Vector2.ONE, duration)
	overlay.set_meta("_ui_tween", tw)
