extends Control
## Branded asynchronous preloader for the match scene and selected map resources.

const MATCH_SCENE_PATH: String = "res://scenes/match.tscn"

var _progress_bar: ProgressBar
var _status_label: Label
var _map_path: String = ""

func _ready() -> void:
	_build_ui()
	call_deferred("_load_match")

func _build_ui() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background := ColorRect.new()
	background.color = Color("#080c13")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var map_id_bg: String = str(ProfileData.selected_map) if is_instance_valid(ProfileData) else "sandstone"
	if map_id_bg.is_empty():
		map_id_bg = "sandstone"
	var map_img_path: String = "res://assets/ui/map_%s.jpg" % map_id_bg
	if ResourceLoader.exists(map_img_path):
		var map_bg := TextureRect.new()
		map_bg.texture = ResourceLoader.load(map_img_path) as Texture2D
		map_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		map_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		map_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		map_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		map_bg.modulate = Color(0.82, 0.88, 0.96, 0.62)
		add_child(map_bg)

	add_child(UITheme.make_gradient_scrim(Color(0.03, 0.04, 0.07, 0.56), Color(0.03, 0.04, 0.07, 0.94)))

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var content := VBoxContainer.new()
	content.custom_minimum_size = Vector2(420.0, 0.0)
	content.add_theme_constant_override("separation", 12)
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(content)

	var mark := TextureRect.new()
	mark.texture = load("res://assets/icons/brand_mark.svg") as Texture2D
	mark.custom_minimum_size = Vector2(82.0, 82.0)
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	content.add_child(mark)

	var title: Label = UITheme.make_label("STRIKE FLAME", 38, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	content.add_child(title)

	var tagline: Label = UITheme.make_label("TAKTİKSEL FPS", 12, UITheme.SO2_ACCENT, HORIZONTAL_ALIGNMENT_CENTER, true)
	content.add_child(tagline)

	var map_label: Label = UITheme.make_label(map_id_bg.replace("_", " ").to_upper(), 20, UITheme.SO2_SILVER, HORIZONTAL_ALIGNMENT_CENTER, true)
	content.add_child(map_label)

	_status_label = UITheme.make_label("HARİTA DOSYALARI YÜKLENİYOR...", 13, UITheme.TEXT_MID, HORIZONTAL_ALIGNMENT_CENTER, false)
	content.add_child(_status_label)

	_progress_bar = ProgressBar.new()
	_progress_bar.custom_minimum_size = Vector2(360.0, 8.0)
	_progress_bar.show_percentage = false
	_progress_bar.value = 0.0
	_progress_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_progress_bar.add_theme_stylebox_override("background", UITheme.panel(Color(0.08, 0.10, 0.14, 0.88), UITheme.SO2_LINE, 2, 1, 0))
	_progress_bar.add_theme_stylebox_override("fill", UITheme.panel(UITheme.SO2_ACCENT, Color(0, 0, 0, 0), 2, 0, 0))
	content.add_child(_progress_bar)

func _load_match() -> void:
	var map_id: String = str(ProfileData.selected_map)
	if map_id.is_empty():
		map_id = "sandstone"
	_map_path = "res://assets/maps/%s.glb" % map_id
	var paths: Array[String] = [MATCH_SCENE_PATH, _map_path]

	for path in paths:
		if not ResourceLoader.exists(path):
			_fallback_load()
			return
		var request_error: Error = ResourceLoader.load_threaded_request(path, "", false)
		if request_error != OK and request_error != ERR_BUSY:
			_fallback_load()
			return

	var complete: bool = false
	var elapsed: float = 0.0
	while not complete:
		complete = true
		var total_progress: float = 0.0
		for path in paths:
			var progress_values: Array = []
			var load_status: int = ResourceLoader.load_threaded_get_status(path, progress_values)
			if load_status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				complete = false
			elif load_status == ResourceLoader.THREAD_LOAD_FAILED or load_status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
				_fallback_load()
				return
			if not progress_values.is_empty():
				total_progress += float(progress_values[0])
			elif load_status == ResourceLoader.THREAD_LOAD_LOADED:
				total_progress += 1.0
		_progress_bar.value = total_progress * 50.0
		_status_label.text = "SAHNELER VE HARİTA HAZIRLANIYOR..."
		if not complete:
			elapsed += maxf(get_process_delta_time(), 0.016)
			if elapsed > 12.0:
				_fallback_load()
				return
			await get_tree().process_frame

	var map_resource: Resource = ResourceLoader.load_threaded_get(_map_path)
	var match_scene: PackedScene = ResourceLoader.load_threaded_get(MATCH_SCENE_PATH) as PackedScene
	if map_resource == null or match_scene == null:
		_fallback_load()
		return
	_progress_bar.value = 100.0
	_status_label.text = "MAÇ BAŞLATILIYOR..."
	await get_tree().process_frame
	get_tree().change_scene_to_packed(match_scene)

func _fallback_load() -> void:
	_status_label.text = "YÜKLEME HIZLANDIRILMIŞ MODDA SÜRDÜRÜLÜYOR..."
	var map_resource: Resource = load(_map_path) as Resource
	var match_scene: PackedScene = load(MATCH_SCENE_PATH) as PackedScene
	if match_scene != null:
		get_tree().change_scene_to_packed(match_scene)
