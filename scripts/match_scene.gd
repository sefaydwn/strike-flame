extends Node3D
## Bootstrap scene for an active match. Connects MatchManager, HUDController, and PauseMenu.

func _ready() -> void:
	var mm := MatchManager.new()
	mm.name = "MatchManager"
	add_child(mm)

	var canvas := CanvasLayer.new()
	canvas.name = "UILayer"
	add_child(canvas)

	var hud := HUDController.new()
	hud.name = "HUD"
	canvas.add_child(hud)

	var pause := PauseMenu.new()
	pause.name = "PauseMenu"
	canvas.add_child(pause)

	var loading_overlay: Control = _build_loading_overlay()
	canvas.add_child(loading_overlay)
	mm.loading_progress_changed.connect(_on_match_loading_progress.bind(loading_overlay))
	if not OS.has_feature("mobile"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	# Give the loading screen one rendered frame before map construction begins.
	await get_tree().process_frame
	await mm.start_match(ProfileData.selected_mode, ProfileData.selected_map)
	hud.bind_match(mm, mm.player, pause)
	loading_overlay.queue_free()

func _build_loading_overlay() -> Control:
	var overlay := Control.new()
	overlay.name = "MatchLoadingOverlay"
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.z_index = 100

	var background := ColorRect.new()
	background.color = Color("#080e16")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(background)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(center)

	var content := VBoxContainer.new()
	content.custom_minimum_size = Vector2(360.0, 0.0)
	content.add_theme_constant_override("separation", 12)
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(content)

	var mark := TextureRect.new()
	mark.texture = load("res://assets/icons/brand_mark.svg") as Texture2D
	mark.custom_minimum_size = Vector2(76.0, 76.0)
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	content.add_child(mark)

	var title := Label.new()
	title.text = "STRIKE FLAME"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color("#f4f7fb"))
	content.add_child(title)

	var subtitle := Label.new()
	subtitle.name = "LoadingStatus"
	subtitle.text = "HARİTA VE MODEL KAYNAKLARI HAZIRLANIYOR"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 13)
	subtitle.add_theme_color_override("font_color", Color("#8fa6b8"))
	content.add_child(subtitle)

	var map_label := Label.new()
	map_label.text = str(ProfileData.selected_map).to_upper()
	map_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	map_label.add_theme_font_size_override("font_size", 16)
	map_label.add_theme_color_override("font_color", Color("#3cd3e6"))
	content.add_child(map_label)

	var progress := ProgressBar.new()
	progress.name = "LoadingProgress"
	progress.custom_minimum_size = Vector2(320.0, 8.0)
	progress.show_percentage = false
	progress.value = 0.0
	progress.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	content.add_child(progress)
	return overlay

func _on_match_loading_progress(progress_value: float, status_text: String, overlay: Control) -> void:
	if not is_instance_valid(overlay):
		return
	var status_label: Label = overlay.find_child("LoadingStatus", true, false) as Label
	var progress_bar: ProgressBar = overlay.find_child("LoadingProgress", true, false) as ProgressBar
	if is_instance_valid(status_label):
		status_label.text = status_text
	if is_instance_valid(progress_bar):
		progress_bar.value = clampf(progress_value, 0.0, 100.0)
