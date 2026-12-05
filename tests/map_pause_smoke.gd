extends SceneTree

func _initialize() -> void:
	var watchdog := create_timer(90.0)
	watchdog.timeout.connect(_on_timeout)
	call_deferred("_run")

func _on_timeout() -> void:
	push_error("Map and pause regression tests timed out.")
	quit(124)

func _check(condition: bool, message: String) -> bool:
	if condition:
		return true
	push_error(message)
	quit(1)
	return false

func _run() -> void:
	var map_scene := load("res://scenes/maps/tactical_map.tscn") as PackedScene
	if not _check(map_scene != null, "Tactical map scene could not be loaded."):
		return

	for map_name in ["Dust II", "Office"]:
		set_meta("selected_map", map_name)
		var map := map_scene.instantiate() as TacticalMap
		if not _check(map != null, "%s map could not be instantiated." % map_name):
			return
		root.add_child(map)
		await process_frame

		if map_name == "Dust II":
			var production := map.get_node_or_null("Dust_II_Production")
			if not _check(production != null, "Dust II production wrapper was not instantiated."):
				return
			if not _check(production.get_meta("model_loaded", false), "Dust II GLB did not produce a visible, collision-ready model."):
				return
			if not _check(int(production.get_meta("visible_mesh_count", 0)) > 0, "Dust II production model has no visible meshes."):
				return
			if not _check(int(production.get_meta("textured_surface_count", 0)) > 0, "Dust II source materials contain no albedo textures."):
				return
			if not _check(map.get_meta("using_production_map", false), "Dust II did not select the production map path."):
				return
			if not _check(not map.has_node("Ground") and not map.has_node("A Long west facade"), "Dust II greybox is still covering the production map."):
				return
			print("Dust II authentic-map test passed: %d visible meshes, %d textured surfaces, no greybox overlay." % [int(production.get_meta("visible_mesh_count", 0)), int(production.get_meta("textured_surface_count", 0))])
		else:
			if not _check(map.get_meta("fallback_layout_built", false), "Office is missing its procedural fallback ground."):
				return
			if not _check(map.has_node("Bomb Site A") and map.has_node("Bomb Site B"), "Office is missing bomb-site markers."):
				return
			print("Office map smoke test passed: procedural fallback ground and sites are present.")

		map.queue_free()
		await process_frame

	var menu_scene := load("res://scenes/ui/main_menu.tscn") as PackedScene
	if not _check(menu_scene != null, "Main menu scene could not be loaded."):
		return
	var menu := menu_scene.instantiate()
	root.add_child(menu)
	await process_frame
	menu.call("_open_page", "AYARLAR")
	await process_frame
	if not _check(menu.find_children("*", "HSlider", true, false).size() >= 8, "Advanced settings sliders were not created."):
		return
	if not _check(menu.find_children("*", "CheckButton", true, false).size() >= 3, "Touch and gyroscope toggles were not created."):
		return
	if not _check(menu.find_children("*", "OptionButton", true, false).size() >= 4, "Handedness, graphics and gyro mode pickers were not created."):
		return
	var layout_option_found := false
	for candidate in menu.find_children("*", "Label", true, false):
		if (candidate as Label).text == "Kontrol yerleşimi":
			layout_option_found = true
			break
	if not _check(layout_option_found, "Left/right handed control layout selector is missing."):
		return
	menu.queue_free()
	await process_frame
	print("Settings UI smoke test passed: graphics, touch and gyro controls initialized.")

	var pause_scene := load("res://scenes/ui/pause_menu.tscn") as PackedScene
	if not _check(pause_scene != null, "Pause menu scene could not be loaded."):
		return
	var pause_menu := pause_scene.instantiate()
	root.add_child(pause_menu)
	await process_frame
	pause_menu.call("_handle_back_request")
	if not _check(paused, "Back request did not pause the game."):
		return
	pause_menu.call("_handle_back_request")
	if not _check(not paused, "Second back request did not resume the game."):
		return
	pause_menu.queue_free()
	print("Pause menu smoke test passed: pause and resume are both functional.")
	quit(0)
