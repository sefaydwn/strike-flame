extends Control
class_name HudEditorOverlay
## Fullscreen drag-and-drop mobile touch HUD layout editor with 2/3/4-finger claw presets,
## "+ TUŞ EKLE" button catalog (15 total controls), and per-button hide/show toggle.
## Works cleanly while get_tree().paused == true (PROCESS_MODE_ALWAYS).

const SAFE := preload("res://scripts/ui/safe_area.gd")

signal editor_closed(saved: bool)

var _canvas: Control
var _toolbar: PanelContainer
var _toolbar_bottom: bool = false
var _sel_lbl: Label
var _add_btn: Button
var _hide_sel_btn: Button
var _snap_btn: Button
var _scale_slider: HSlider
var _scale_val_lbl: Label
var _alpha_slider: HSlider
var _alpha_val_lbl: Label
var _palette_panel: PanelContainer
var _palette_grid: GridContainer

var _icons: Dictionary = {}
var _draft: Dictionary = {} # key -> {x, y, scale, alpha, visible}
var _draft_is_custom: bool = false
var _selected_key: String = "fire"
var _snap_grid: bool = true

var _drag_idx: int = -1
var _dragging_mouse: bool = false
var _grab_offset: Vector2 = Vector2.ZERO

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	z_index = 85
	mouse_filter = Control.MOUSE_FILTER_STOP

	for raw_key in TouchControls.BTN_DEFS:
		var key: String = str(raw_key)
		var def: Dictionary = TouchControls.BTN_DEFS[key] as Dictionary
		_icons[key] = UITheme.load_icon(str(def["icon"]))

	var dim: ColorRect = UITheme.make_fullscreen_blur(Color(0.04, 0.055, 0.105, 0.80), 1.6)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	_canvas = Control.new()
	_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas.draw.connect(_on_canvas_draw)
	_canvas.gui_input.connect(_on_canvas_input)
	add_child(_canvas)

	_build_toolbar()
	_build_palette_panel()

func _build_toolbar() -> void:
	_toolbar = PanelContainer.new()
	_toolbar.custom_minimum_size = Vector2(920.0, 0.0)
	UITheme.apply_lite_glass(_toolbar, UITheme.SO2_PANEL, UITheme.SO2_ACCENT, 4, 1, 10)
	UITheme.add_panel_grain(_toolbar, 0.05)
	add_child(_toolbar)
	_position_toolbar(false)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 8)
	_toolbar.add_child(root_v)

	# Row 1: Selected label, +TUŞ EKLE, presets, grid snap, reset, cancel, save
	var r1 := HBoxContainer.new()
	r1.add_theme_constant_override("separation", 6)
	root_v.add_child(r1)

	_sel_lbl = UITheme.make_label("SEÇİLİ: SAĞ ATEŞ", 12, Color("#3cd3e6"), HORIZONTAL_ALIGNMENT_LEFT)
	_sel_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r1.add_child(_sel_lbl)

	_add_btn = Button.new()
	_add_btn.text = "+ TUŞ EKLE"
	_add_btn.custom_minimum_size = Vector2(94, 30)
	UITheme.style_button(_add_btn, Color(0.10, 0.24, 0.34, 0.94), UITheme.SO2_ACCENT, UITheme.SO2_CARD, 2, 11, Color("#d8f4ff"))
	_add_btn.pressed.connect(func():
		AudioManager.play_ui("ui_click")
		toggle_button_palette()
	)
	r1.add_child(_add_btn)

	for pd in [["default", "2 PARMAK"], ["claw_3", "3 PARMAK"], ["claw_4", "4 PARMAK"]]:
		var pid: String = str(pd[0])
		var pb := Button.new()
		pb.text = str(pd[1])
		pb.custom_minimum_size = Vector2(78, 30)
		UITheme.style_button(pb, UITheme.SO2_DARK_OPT, UITheme.SO2_LINE, UITheme.SO2_CARD, 2, 10, UITheme.TEXT_HI)
		pb.pressed.connect(func():
			AudioManager.play_ui("ui_click")
			apply_preset_draft(pid)
		)
		r1.add_child(pb)

	_snap_btn = Button.new()
	_snap_btn.custom_minimum_size = Vector2(98, 30)
	_snap_btn.pressed.connect(func():
		AudioManager.play_ui("ui_click")
		_snap_grid = not _snap_grid
		_refresh_snap_btn()
	)
	r1.add_child(_snap_btn)
	_refresh_snap_btn()

	var reset_all_b := Button.new()
	reset_all_b.text = "SIFIRLA"
	reset_all_b.custom_minimum_size = Vector2(68, 30)
	UITheme.style_button(reset_all_b, UITheme.SO2_DARK_OPT, UITheme.SO2_LINE, UITheme.SO2_CARD, 2, 10, UITheme.TEXT_MID)
	reset_all_b.pressed.connect(func():
		AudioManager.play_ui("ui_switch")
		apply_preset_draft("default")
	)
	r1.add_child(reset_all_b)

	var cancel_b := Button.new()
	cancel_b.text = "İPTAL"
	cancel_b.custom_minimum_size = Vector2(62, 30)
	UITheme.style_button(cancel_b, Color(0.24, 0.09, 0.12, 0.85), Color(0.95, 0.34, 0.30, 0.55), Color(0.36, 0.13, 0.16, 0.95), 2, 10, Color("#ffd9d4"))
	cancel_b.pressed.connect(func():
		AudioManager.play_ui("ui_back")
		close_editor(false)
	)
	r1.add_child(cancel_b)

	var save_b := Button.new()
	save_b.text = "KAYDET"
	save_b.custom_minimum_size = Vector2(78, 30)
	UITheme.style_button(save_b, UITheme.SO2_GREEN_CTA, Color(0.5, 0.95, 0.6, 0.65), UITheme.SO2_GREEN_CTA.lightened(0.12), 2, 11, Color.WHITE)
	save_b.pressed.connect(func():
		AudioManager.play_ui("ui_confirm")
		close_editor(true)
	)
	r1.add_child(save_b)

	# Row 2: Scale, opacity, hide selected, reset selected
	var r2 := HBoxContainer.new()
	r2.add_theme_constant_override("separation", 10)
	root_v.add_child(r2)

	var sc_l: Label = UITheme.make_label("Boyut", 12, UITheme.TEXT_MID)
	sc_l.custom_minimum_size = Vector2(44, 22)
	r2.add_child(sc_l)

	_scale_slider = HSlider.new()
	_scale_slider.min_value = 0.65
	_scale_slider.max_value = 1.50
	_scale_slider.step = 0.05
	_scale_slider.value = 1.0
	_scale_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scale_slider.value_changed.connect(_on_scale_changed)
	r2.add_child(_scale_slider)

	_scale_val_lbl = UITheme.make_label("100%", 12, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	_scale_val_lbl.custom_minimum_size = Vector2(44, 22)
	r2.add_child(_scale_val_lbl)

	var al_l: Label = UITheme.make_label("Şeffaflık", 12, UITheme.TEXT_MID)
	al_l.custom_minimum_size = Vector2(58, 22)
	r2.add_child(al_l)

	_alpha_slider = HSlider.new()
	_alpha_slider.min_value = 0.25
	_alpha_slider.max_value = 1.0
	_alpha_slider.step = 0.05
	_alpha_slider.value = 1.0
	_alpha_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_alpha_slider.value_changed.connect(_on_alpha_changed)
	r2.add_child(_alpha_slider)

	_alpha_val_lbl = UITheme.make_label("100%", 12, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	_alpha_val_lbl.custom_minimum_size = Vector2(44, 22)
	r2.add_child(_alpha_val_lbl)

	_hide_sel_btn = Button.new()
	_hide_sel_btn.text = "GİZLE"
	_hide_sel_btn.custom_minimum_size = Vector2(68, 28)
	UITheme.style_button(_hide_sel_btn, Color(0.24, 0.09, 0.12, 0.85), Color(0.95, 0.34, 0.30, 0.55), Color(0.36, 0.13, 0.16, 0.95), 2, 10, Color("#ffd9d4"))
	_hide_sel_btn.pressed.connect(func():
		AudioManager.play_ui("ui_click")
		set_draft_button_visible(_selected_key, false)
	)
	r2.add_child(_hide_sel_btn)

	var reset_sel_b := Button.new()
	reset_sel_b.text = "SEÇİLİYİ SIFIRLA"
	reset_sel_b.custom_minimum_size = Vector2(126, 28)
	UITheme.style_button(reset_sel_b, UITheme.SO2_DARK_OPT, UITheme.SO2_LINE, UITheme.SO2_CARD, 2, 10, UITheme.TEXT_HI)
	reset_sel_b.pressed.connect(func():
		AudioManager.play_ui("ui_click")
		var dp: Vector2 = _effective_default_pos(_selected_key)
		_draft[_selected_key] = {"x": dp.x, "y": dp.y, "scale": 1.0, "alpha": 1.0, "visible": GameSettings.is_hud_button_default_visible(_selected_key) or GameSettings.is_hud_button_required(_selected_key)}
		_draft_is_custom = true
		_sync_selected_ui()
		_rebuild_palette()
		_canvas.queue_redraw()
	)
	r2.add_child(reset_sel_b)

func _build_palette_panel() -> void:
	_palette_panel = PanelContainer.new()
	_palette_panel.set_anchors_preset(Control.PRESET_CENTER)
	_palette_panel.offset_left = -290.0
	_palette_panel.offset_right = 290.0
	_palette_panel.offset_top = -145.0
	_palette_panel.offset_bottom = 145.0
	_palette_panel.visible = false
	UITheme.apply_lite_glass(_palette_panel, UITheme.SO2_PANEL, UITheme.SO2_ACCENT, 4, 1, 14)
	UITheme.add_panel_grain(_palette_panel, 0.05)
	add_child(_palette_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_palette_panel.add_child(v)

	var hdr := HBoxContainer.new()
	var t_lbl: Label = UITheme.make_label("TUŞ EKLE / GİZLE (DOKUNARAK AÇ-KAPAT)", 13, Color("#3cd3e6"))
	t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(t_lbl)
	var cls_b := Button.new()
	cls_b.text = "✕"
	cls_b.custom_minimum_size = Vector2(32, 28)
	UITheme.style_button(cls_b, UITheme.SO2_DARK_OPT, UITheme.SO2_LINE, UITheme.SO2_CARD, 2, 12)
	cls_b.pressed.connect(func():
		AudioManager.play_ui("ui_click")
		_palette_panel.visible = false
	)
	hdr.add_child(cls_b)
	v.add_child(hdr)

	_palette_grid = GridContainer.new()
	_palette_grid.columns = 3
	_palette_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_palette_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_palette_grid.add_theme_constant_override("h_separation", 8)
	_palette_grid.add_theme_constant_override("v_separation", 8)
	v.add_child(_palette_grid)

	var note_l: Label = UITheme.make_label("★ Zorunlu tuşlar gizlenemez • Yeni tuşlar sürüklenerek yerleştirilir", 10, UITheme.TEXT_MID, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(note_l)

func _rebuild_palette() -> void:
	if not is_instance_valid(_palette_grid):
		return
	for ch in _palette_grid.get_children():
		ch.queue_free()
	for key in GameSettings.HUD_BUTTON_KEYS:
		var e: Dictionary = _draft.get(key, {}) as Dictionary
		var is_vis: bool = bool(e.get("visible", GameSettings.is_hud_button_default_visible(key)))
		var is_req: bool = GameSettings.is_hud_button_required(key)
		var lbl: String = TouchControls.get_button_label(key)
		var chip := Button.new()
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.custom_minimum_size = Vector2(0, 34)
		chip.text = ("★ " + lbl) if is_req else (("✓ " + lbl) if is_vis else ("+ " + lbl))
		chip.disabled = is_req
		if is_req:
			UITheme.style_button(chip, Color(0.14, 0.17, 0.24, 0.72), UITheme.SO2_GOLD, UITheme.SO2_CARD, 2, 10, UITheme.SO2_GOLD)
		elif is_vis:
			UITheme.style_button(chip, Color(0.09, 0.24, 0.19, 0.92), Color("#3de89a"), UITheme.SO2_CARD, 2, 10, Color("#d8ffec"))
		else:
			UITheme.style_button(chip, UITheme.SO2_DARK_OPT, UITheme.SO2_ACCENT, UITheme.SO2_CARD, 2, 10, Color("#cfe8ff"))
		var k_copy: String = key
		var vis_copy: bool = is_vis
		chip.pressed.connect(func():
			AudioManager.play_ui("ui_click")
			if not vis_copy:
				set_draft_button_visible(k_copy, true)
				select_button(k_copy)
				_palette_panel.visible = false
			else:
				set_draft_button_visible(k_copy, false)
		)
		_palette_grid.add_child(chip)

func toggle_button_palette() -> void:
	if not is_instance_valid(_palette_panel):
		return
	_palette_panel.visible = not _palette_panel.visible
	if _palette_panel.visible:
		_rebuild_palette()

func set_draft_button_visible(key: String, vis: bool) -> bool:
	if not (key in GameSettings.HUD_BUTTON_KEYS):
		return false
	if not vis and GameSettings.is_hud_button_required(key):
		return false
	if not _draft.has(key):
		var dp: Vector2 = _effective_default_pos(key)
		_draft[key] = {"x": dp.x, "y": dp.y, "scale": 1.0, "alpha": 1.0, "visible": vis}
	else:
		(_draft[key] as Dictionary)["visible"] = vis
	_draft_is_custom = true
	if not vis and _selected_key == key:
		_selected_key = "fire"
	_sync_selected_ui()
	_rebuild_palette()
	if is_instance_valid(_canvas):
		_canvas.queue_redraw()
	return true

func _position_toolbar(at_bottom: bool) -> void:
	_toolbar_bottom = at_bottom
	if at_bottom:
		_toolbar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		_toolbar.offset_left = -460.0
		_toolbar.offset_right = 460.0
		_toolbar.offset_top = -114.0
		_toolbar.offset_bottom = -12.0
	else:
		_toolbar.set_anchors_preset(Control.PRESET_CENTER_TOP)
		_toolbar.offset_left = -460.0
		_toolbar.offset_right = 460.0
		_toolbar.offset_top = 12.0
		_toolbar.offset_bottom = 114.0

func _refresh_snap_btn() -> void:
	if not is_instance_valid(_snap_btn):
		return
	_snap_btn.text = "IZGARA: AÇIK" if _snap_grid else "IZGARA: KAPALI"
	var bc: Color = Color(0.11, 0.22, 0.30, 0.90) if _snap_grid else UITheme.SO2_DARK_OPT
	var lc: Color = UITheme.SO2_ACCENT if _snap_grid else UITheme.SO2_LINE
	UITheme.style_button(_snap_btn, bc, lc, UITheme.SO2_CARD, 2, 10, Color("#d8f4ff") if _snap_grid else UITheme.TEXT_MID)

func _effective_default_pos(key: String) -> Vector2:
	var p: Vector2 = TouchControls.get_default_norm_pos(key)
	if is_instance_valid(GameSettings) and GameSettings.left_handed:
		p.x = 1.0 - p.x
	return p

func open_editor() -> void:
	_draft.clear()
	_draft_is_custom = is_instance_valid(GameSettings) and not GameSettings.custom_hud_layout.is_empty()
	for key in GameSettings.HUD_BUTTON_KEYS:
		var ov: Dictionary = GameSettings.get_hud_button_override(key) if is_instance_valid(GameSettings) else {}
		var vis: bool = GameSettings.is_hud_button_visible(key) if is_instance_valid(GameSettings) else true
		if not ov.is_empty():
			_draft[key] = {
				"x": float(ov["x"]),
				"y": float(ov["y"]),
				"scale": float(ov["scale"]),
				"alpha": float(ov["alpha"]),
				"visible": vis,
			}
		else:
			var dp: Vector2 = _effective_default_pos(key)
			_draft[key] = {"x": dp.x, "y": dp.y, "scale": 1.0, "alpha": 1.0, "visible": vis}
	_drag_idx = -1
	_dragging_mouse = false
	if is_instance_valid(_palette_panel):
		_palette_panel.visible = false
	_position_toolbar(false)
	visible = true
	select_button("fire")
	if is_instance_valid(_canvas):
		_canvas.queue_redraw()

func close_editor(save_changes: bool) -> void:
	if save_changes and is_instance_valid(GameSettings):
		if _draft_is_custom:
			GameSettings.custom_hud_layout.clear()
			for key in GameSettings.HUD_BUTTON_KEYS:
				if _draft.has(key):
					var e: Dictionary = _draft[key] as Dictionary
					GameSettings.set_hud_button_override(
						key,
						Vector2(float(e["x"]), float(e["y"])),
						float(e["scale"]),
						float(e["alpha"]),
						bool(e.get("visible", GameSettings.is_hud_button_default_visible(key)))
					)
			GameSettings.save_settings()
		else:
			GameSettings.reset_hud_layout(true)
	_drag_idx = -1
	_dragging_mouse = false
	if is_instance_valid(_palette_panel):
		_palette_panel.visible = false
	visible = false
	editor_closed.emit(save_changes)

func apply_preset_draft(preset_id: String) -> void:
	_draft.clear()
	for key in GameSettings.HUD_BUTTON_KEYS:
		var dp: Vector2 = _effective_default_pos(key)
		_draft[key] = {"x": dp.x, "y": dp.y, "scale": 1.0, "alpha": 1.0, "visible": GameSettings.is_hud_button_default_visible(key)}
	if preset_id != "default" and GameSettings.HUD_PRESETS.has(preset_id):
		var preset: Dictionary = GameSettings.HUD_PRESETS[preset_id] as Dictionary
		for raw_k in preset:
			var k: String = str(raw_k)
			if _draft.has(k) and preset[raw_k] is Dictionary:
				var pv: Dictionary = preset[raw_k] as Dictionary
				var def_v: bool = GameSettings.is_hud_button_default_visible(k)
				_draft[k] = {
					"x": clampf(float(pv.get("x", 0.5)), 0.06, 0.94),
					"y": clampf(float(pv.get("y", 0.5)), 0.12, 0.90),
					"scale": clampf(float(pv.get("scale", 1.0)), 0.65, 1.50),
					"alpha": clampf(float(pv.get("alpha", 1.0)), 0.25, 1.0),
					"visible": true if GameSettings.is_hud_button_required(k) else bool(pv.get("visible", def_v)),
				}
		_draft_is_custom = true
	else:
		_draft_is_custom = false
	_sync_selected_ui()
	_rebuild_palette()
	if is_instance_valid(_canvas):
		_canvas.queue_redraw()

func select_button(key: String) -> void:
	if not (key in GameSettings.HUD_BUTTON_KEYS):
		return
	_selected_key = key
	_sync_selected_ui()
	if is_instance_valid(_canvas):
		_canvas.queue_redraw()

func get_draft_entry(key: String) -> Dictionary:
	if _draft.has(key) and _draft[key] is Dictionary:
		return (_draft[key] as Dictionary).duplicate()
	return {}

func _sync_selected_ui() -> void:
	if is_instance_valid(_sel_lbl):
		_sel_lbl.text = "SEÇİLİ: %s" % TouchControls.get_button_label(_selected_key)
	if is_instance_valid(_hide_sel_btn):
		_hide_sel_btn.disabled = GameSettings.is_hud_button_required(_selected_key)
	var e: Dictionary = _draft.get(_selected_key, {}) as Dictionary
	var sc: float = float(e.get("scale", 1.0))
	var al: float = float(e.get("alpha", 1.0))
	var ny: float = float(e.get("y", 0.5))
	if is_instance_valid(_scale_slider):
		_scale_slider.set_value_no_signal(sc)
	if is_instance_valid(_scale_val_lbl):
		_scale_val_lbl.text = "%d%%" % int(round(sc * 100.0))
	if is_instance_valid(_alpha_slider):
		_alpha_slider.set_value_no_signal(al)
	if is_instance_valid(_alpha_val_lbl):
		_alpha_val_lbl.text = "%d%%" % int(round(al * 100.0))
	var want_bottom: bool = ny < 0.28
	if want_bottom != _toolbar_bottom and is_instance_valid(_toolbar):
		_position_toolbar(want_bottom)

func _on_scale_changed(val: float) -> void:
	if not _draft.has(_selected_key):
		return
	var e: Dictionary = _draft[_selected_key] as Dictionary
	e["scale"] = clampf(val, 0.65, 1.50)
	_draft_is_custom = true
	if is_instance_valid(_scale_val_lbl):
		_scale_val_lbl.text = "%d%%" % int(round(float(e["scale"]) * 100.0))
	if is_instance_valid(_canvas):
		_canvas.queue_redraw()

func _on_alpha_changed(val: float) -> void:
	if not _draft.has(_selected_key):
		return
	var e: Dictionary = _draft[_selected_key] as Dictionary
	e["alpha"] = clampf(val, 0.25, 1.0)
	_draft_is_custom = true
	if is_instance_valid(_alpha_val_lbl):
		_alpha_val_lbl.text = "%d%%" % int(round(float(e["alpha"]) * 100.0))
	if is_instance_valid(_canvas):
		_canvas.queue_redraw()

func _entry_center(key: String, sr: Rect2) -> Vector2:
	var e: Dictionary = _draft.get(key, {}) as Dictionary
	var p: Vector2 = Vector2(float(e.get("x", 0.5)), float(e.get("y", 0.5)))
	return sr.position + p * sr.size

func _entry_rad(key: String, sr: Rect2) -> float:
	var r_frac: float = TouchControls.get_default_radius_frac(key)
	var g_sc: float = GameSettings.btn_scale if is_instance_valid(GameSettings) else 1.0
	if key == "joy":
		g_sc = clampf(g_sc, 0.85, 1.25)
	var e: Dictionary = _draft.get(key, {}) as Dictionary
	var b_sc: float = float(e.get("scale", 1.0))
	return r_frac * minf(sr.size.x, sr.size.y) * g_sc * b_sc

func _hit_test(pos: Vector2, sr: Rect2) -> String:
	var best_key: String = ""
	var best_d: float = INF
	for key in GameSettings.HUD_BUTTON_KEYS:
		var e: Dictionary = _draft.get(key, {}) as Dictionary
		if not bool(e.get("visible", true)):
			continue
		var c: Vector2 = _entry_center(key, sr)
		var hit_r: float = maxf(_entry_rad(key, sr), 34.0)
		var d: float = pos.distance_to(c)
		if d <= hit_r and d < best_d:
			best_d = d
			best_key = key
	return best_key

func _drag_selected_to(pos: Vector2, sr: Rect2) -> void:
	if sr.size.x <= 1.0 or sr.size.y <= 1.0 or not _draft.has(_selected_key):
		return
	var target: Vector2 = pos + _grab_offset
	var nx: float = (target.x - sr.position.x) / sr.size.x
	var ny: float = (target.y - sr.position.y) / sr.size.y
	if _snap_grid:
		nx = snappedf(nx, 0.02)
		ny = snappedf(ny, 0.02)
	nx = clampf(nx, 0.06, 0.94)
	ny = clampf(ny, 0.12, 0.90)
	var e: Dictionary = _draft[_selected_key] as Dictionary
	e["x"] = nx
	e["y"] = ny
	_draft_is_custom = true
	var want_bottom: bool = ny < 0.28
	if want_bottom != _toolbar_bottom:
		_position_toolbar(want_bottom)
	_canvas.queue_redraw()

func _on_canvas_input(event: InputEvent) -> void:
	var sr: Rect2 = SAFE.get_rect(get_viewport_rect().size)
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed and _drag_idx == -1:
			var hit: String = _hit_test(st.position, sr)
			if not hit.is_empty():
				_drag_idx = st.index
				select_button(hit)
				_grab_offset = _entry_center(hit, sr) - st.position
		elif not st.pressed and st.index == _drag_idx:
			_drag_idx = -1
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == _drag_idx:
			_drag_selected_to(sd.position, sr)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				var hit_m: String = _hit_test(mb.position, sr)
				if not hit_m.is_empty():
					_dragging_mouse = true
					select_button(hit_m)
					_grab_offset = _entry_center(hit_m, sr) - mb.position
			else:
				_dragging_mouse = false
	elif event is InputEventMouseMotion and _dragging_mouse:
		var mm_ev := event as InputEventMouseMotion
		_drag_selected_to(mm_ev.position, sr)

func _draw_ghost_box(rect: Rect2, label: String, font: Font) -> void:
	_canvas.draw_rect(rect, Color(0.08, 0.11, 0.18, 0.36), true)
	_canvas.draw_rect(rect, Color(0.55, 0.68, 0.85, 0.25), false, 1.2)
	var text_pos: Vector2 = rect.position + Vector2(0.0, rect.size.y * 0.5 + 4.0)
	_canvas.draw_string(font, text_pos, label, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 10, Color(0.75, 0.84, 0.96, 0.48))

func _on_canvas_draw() -> void:
	var vp: Vector2 = get_viewport_rect().size
	var sr: Rect2 = SAFE.get_rect(vp)
	if sr.size.x <= 1.0 or sr.size.y <= 1.0:
		return
	var font: Font = UITheme.get_font_bold() if UITheme.get_font_bold() != null else ThemeDB.fallback_font

	# 1. Blueprint 10% grid + safe area frame
	var grid_col := Color(0.42, 0.62, 0.88, 0.10)
	for i in range(1, 10):
		var fx: float = sr.position.x + sr.size.x * (float(i) * 0.1)
		var fy: float = sr.position.y + sr.size.y * (float(i) * 0.1)
		_canvas.draw_line(Vector2(fx, sr.position.y), Vector2(fx, sr.end.y), grid_col, 1.0)
		_canvas.draw_line(Vector2(sr.position.x, fy), Vector2(sr.end.x, fy), grid_col, 1.0)
	var mid: Vector2 = sr.position + sr.size * 0.5
	_canvas.draw_line(Vector2(mid.x, sr.position.y), Vector2(mid.x, sr.end.y), Color(0.24, 0.83, 0.90, 0.18), 1.4)
	_canvas.draw_line(Vector2(sr.position.x, mid.y), Vector2(sr.end.x, mid.y), Color(0.24, 0.83, 0.90, 0.18), 1.4)
	_canvas.draw_rect(sr, Color(0.24, 0.83, 0.90, 0.28), false, 1.6)

	# 2. Non-editable ghost HUD landmarks for safe placement
	_draw_ghost_box(Rect2(14.0, 10.0, 142.0, 142.0), "RADAR", font)
	_draw_ghost_box(Rect2(vp.x * 0.5 - 152.0, 10.0, 304.0, 56.0), "SKOR", font)
	_draw_ghost_box(Rect2(18.0, vp.y - 92.0, 260.0, 78.0), "CAN / ZIRH", font)
	_draw_ghost_box(Rect2(vp.x * 0.5 - 245.0, vp.y - 64.0, 490.0, 50.0), "SİLAH SLOTLARI", font)
	_draw_ghost_box(Rect2(vp.x - 246.0, vp.y - 92.0, 228.0, 78.0), "MERMİ", font)

	# 3. Draggable visible touch controls preview
	var g_op: float = GameSettings.btn_opacity if is_instance_valid(GameSettings) else 0.90
	for key in GameSettings.HUD_BUTTON_KEYS:
		var e: Dictionary = _draft.get(key, {}) as Dictionary
		if not bool(e.get("visible", true)):
			continue
		var c: Vector2 = _entry_center(key, sr)
		var r: float = _entry_rad(key, sr)
		var op: float = clampf(g_op * float(e.get("alpha", 1.0)), 0.15, 1.0)
		var is_sel: bool = (key == _selected_key)

		if key == "joy":
			_canvas.draw_circle(c, r, Color(0.065, 0.078, 0.138, 0.38 * op))
			_canvas.draw_arc(c, r, 0.0, TAU, 44, Color(UITheme.SO2_ACCENT, 0.55 * op), 2.2)
			_canvas.draw_circle(c, r * 0.38, Color(0.86, 0.90, 0.98, 0.34 * op))
			_canvas.draw_arc(c, r * 0.38, 0.0, TAU, 28, Color(1.0, 1.0, 1.0, 0.78 * op), 2.0)
			_canvas.draw_string(font, c + Vector2(-46.0, r + 14.0), "JOYSTICK", HORIZONTAL_ALIGNMENT_CENTER, 92.0, 10, Color(0.85, 0.93, 1.0, 0.85))
		else:
			var def: Dictionary = TouchControls.BTN_DEFS[key] as Dictionary
			var accent: Color = def["accent"] as Color
			_canvas.draw_circle(c, r, Color(0.075, 0.088, 0.152, 0.44 * op))
			_canvas.draw_arc(c, r, 0.0, TAU, 36, Color(accent, 0.78 * op), 2.2)
			var tex: Texture2D = _icons.get(key) as Texture2D
			if tex != null:
				var isz: float = r * (0.94 if key == "use" else 1.12)
				var iy_off: float = -r * 0.16 if key == "use" else 0.0
				_canvas.draw_texture_rect(tex, Rect2(c + Vector2(-isz * 0.5, -isz * 0.5 + iy_off), Vector2(isz, isz)), false, Color(accent if key == "use" else Color.WHITE, 0.92 * op))
			if key == "walk":
				_canvas.draw_string(font, c + Vector2(-18.0, 4.0), "YÜRÜ", HORIZONTAL_ALIGNMENT_CENTER, 36.0, 10, Color(accent, op))
			elif key == "use":
				_canvas.draw_string(font, c + Vector2(-34.0, r * 0.62), "KUR/İMHA", HORIZONTAL_ALIGNMENT_CENTER, 68.0, 10, Color(accent, op))
			elif key == "quick_switch":
				_canvas.draw_string(font, c + Vector2(-18.0, r * 0.68), "Q", HORIZONTAL_ALIGNMENT_CENTER, 36.0, 11, Color(accent, op))
			elif key == "knife":
				_canvas.draw_string(font, c + Vector2(-24.0, r * 0.68), "BIÇAK", HORIZONTAL_ALIGNMENT_CENTER, 48.0, 9, Color(accent, op))
			elif key == "drop":
				_canvas.draw_string(font, c + Vector2(-24.0, r * 0.68), "BIRAK", HORIZONTAL_ALIGNMENT_CENTER, 48.0, 9, Color(accent, op))
			elif key == "nade_next":
				_canvas.draw_string(font, c + Vector2(-24.0, r * 0.68), "DEĞİŞ", HORIZONTAL_ALIGNMENT_CENTER, 48.0, 9, Color(accent, op))
			elif key == "grenade":
				var bc: Vector2 = c + Vector2(r * 0.66, r * 0.66)
				_canvas.draw_circle(bc, 9.5, Color(UITheme.SO2_DARK_OPT.r, UITheme.SO2_DARK_OPT.g, UITheme.SO2_DARK_OPT.b, 0.92 * op))
				_canvas.draw_string(font, bc + Vector2(-6.0, 4.0), "2", HORIZONTAL_ALIGNMENT_CENTER, 12.0, 10, Color(1.0, 1.0, 1.0, op))

		if is_sel:
			_canvas.draw_arc(c, r + 6.0, 0.0, TAU, 44, Color("#3cd3e6"), 2.8)
			_canvas.draw_arc(c, r + 10.0, 0.0, TAU, 44, Color(0.24, 0.83, 0.90, 0.38), 1.6)
			_canvas.draw_line(c + Vector2(-8.0, 0.0), c + Vector2(8.0, 0.0), Color("#3cd3e6"), 1.6)
			_canvas.draw_line(c + Vector2(0.0, -8.0), c + Vector2(0.0, 8.0), Color("#3cd3e6"), 1.6)
			var coord_txt: String = "X: %d%%  Y: %d%%" % [int(round(float(e.get("x", 0.5)) * 100.0)), int(round(float(e.get("y", 0.5)) * 100.0))]
			var pill_y: float = (c.y - r - 30.0) if c.y > 140.0 else (c.y + r + 16.0)
			var pill_r := Rect2(c.x - 52.0, pill_y, 104.0, 20.0)
			_canvas.draw_rect(pill_r, Color(0.06, 0.10, 0.18, 0.90), true)
			_canvas.draw_rect(pill_r, Color("#3cd3e6"), false, 1.2)
			_canvas.draw_string(font, Vector2(pill_r.position.x, pill_r.position.y + 14.0), coord_txt, HORIZONTAL_ALIGNMENT_CENTER, pill_r.size.x, 10, Color("#e4faff"))
