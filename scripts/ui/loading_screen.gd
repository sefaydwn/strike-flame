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
	background.color = Color("#080e16")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var content := VBoxContainer.new()
	content.custom_minimum_size = Vector2(380.0, 0.0)
	content.add_theme_constant_override("separation", 13)
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(content)

	var mark := TextureRect.new()
	mark.texture = load("res://assets/icons/brand_mark.svg") as Texture2D
	mark.custom_minimum_size = Vector2(92.0, 92.0)
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	content.add_child(mark)

	var title := Label.new()
	title.text = "STRIKE FLAME"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color("#f4f7fb"))
	content.add_child(title)

	var tagline := Label.new()
	tagline.text = "TAKTİKSEL FPS"
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tagline.add_theme_font_size_override("font_size", 12)
	tagline.add_theme_color_override("font_color", Color("#3cd3e6"))
	content.add_child(tagline)

	var map_label := Label.new()
	map_label.text = str(ProfileData.selected_map).to_upper()
	map_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	map_label.add_theme_font_size_override("font_size", 17)
	map_label.add_theme_color_override("font_color", Color("#c7d3df"))
	content.add_child(map_label)

	_status_label = Label.new()
	_status_label.text = "HARİTA DOSYALARI YÜKLENİYOR..."
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_font_size_override("font_size", 13)
	_status_label.add_theme_color_override("font_color", Color("#8fa6b8"))
	content.add_child(_status_label)

	_progress_bar = ProgressBar.new()
	_progress_bar.custom_minimum_size = Vector2(340.0, 10.0)
	_progress_bar.show_percentage = false
	_progress_bar.value = 0.0
	_progress_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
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
