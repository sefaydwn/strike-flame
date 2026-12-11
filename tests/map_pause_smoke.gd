extends SceneTree

const SAFE_AREA_LAYOUT := preload("res://scripts/ui/safe_area_layout.gd")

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
	var mapped_safe := SAFE_AREA_LAYOUT.map_display_safe_area(
		Vector2(960.0, 540.0),
		Vector2i(1920, 1080),
		Rect2i(80, 40, 1760, 1000)
	)
	if not _check(mapped_safe.position.distance_to(Vector2(40.0, 20.0)) < 0.1, "Physical display insets were not scaled into viewport coordinates."):
		return
	if not _check(mapped_safe.size.distance_to(Vector2(880.0, 500.0)) < 0.1, "Safe-area size did not preserve the visible display rectangle."):
		return
	var invalid_safe := SAFE_AREA_LAYOUT.map_display_safe_area(Vector2(960.0, 540.0), Vector2i.ZERO, Rect2i())
	if not _check(invalid_safe == Rect2(Vector2.ZERO, Vector2(960.0, 540.0)), "Invalid display-safe-area data must fall back to the full viewport."):
		return

	var map_scene := load("res://scenes/maps/tactical_map.tscn") as PackedScene
	if not _check(map_scene != null, "Tactical map scene could not be loaded."):
		return

	for map_name in ["Dust II", "Inferno", "Sandyard", "Vertigo", "Office"]:
		set_meta("selected_map", map_name)
		var map := map_scene.instantiate() as TacticalMap
		if not _check(map != null, "%s map could not be instantiated." % map_name):
			return
		root.add_child(map)
		await process_frame
		var world_environment := map.get_node_or_null("MapWorldEnvironment") as WorldEnvironment
		if not _check(world_environment != null and world_environment.environment != null and world_environment.environment.sky != null, "%s sky environment was not initialized." % map_name):
			return
		var sky_material := world_environment.environment.sky.sky_material as ProceduralSkyMaterial
		if not _check(sky_material != null, "%s procedural sky material is missing." % map_name):
			return
		var expected_sky_top := {
			"Dust II": Color("#526b83"),
			"Inferno": Color("#60758a"),
			"Sandyard": Color("#6487a1"),
			"Vertigo": Color("#4b667f"),
			"Office": Color("#526b83")
		}
		if not _check(sky_material.sky_top_color == expected_sky_top[map_name], "%s did not apply its own sky profile." % map_name):
			return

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
			if not _check(production.get_meta("safety_floor_ready", false) and production.has_node("DustIISafetyFloor"), "Dust II hidden safety collision floor is missing."):
				return
			if not _check(not map.has_node("Ground") and not map.has_node("A Long west facade"), "Dust II greybox is still covering the production map."):
				return
			await physics_frame
			await physics_frame
			map.set_meta("production_spawn_surface_hits", 0)
			var alpha_lead_spawn := map.get_team_spawn_points(0, 1)
			var alpha_lead_resolved := bool(map.get_meta("last_spawn_surface_resolved", false))
			map.set_meta("production_spawn_surface_hits", 0)
			var bravo_lead_spawn := map.get_team_spawn_points(1, 1)
			var bravo_lead_resolved := bool(map.get_meta("last_spawn_surface_resolved", false))
			if not _check(alpha_lead_spawn.size() == 1 and alpha_lead_resolved, "The local Alpha spawn must snap to a real Dust II walkable surface, not the hidden catch floor."):
				return
			if not _check(bravo_lead_spawn.size() == 1 and bravo_lead_resolved, "The Bravo spawn must snap to a real Dust II walkable surface, not the hidden catch floor."):
				return
			var alpha_spawn_points := map.get_team_spawn_points(0, 5)
			var bravo_spawn_points := map.get_team_spawn_points(1, 5)
			var alpha_bot_spawn_points := map.get_team_spawn_points(0, 4, 1)
			if not _check(alpha_spawn_points.size() == 5 and bravo_spawn_points.size() == 5, "Dust II should provide complete spawn formations for both teams."):
				return
			if not _check(alpha_bot_spawn_points.size() == 4, "Alpha BotRoster should receive four slots after reserving slot zero for the local player."):
				return
			if not _check(alpha_spawn_points[0].distance_to(alpha_bot_spawn_points[0]) >= 1.7, "The first Alpha bot spawn overlaps the local player's reserved spawn slot."):
				return
			for team_points in [alpha_spawn_points, bravo_spawn_points]:
				for first_index in range(team_points.size()):
					for second_index in range(first_index + 1, team_points.size()):
						var first_point: Vector3 = team_points[first_index]
						var second_point: Vector3 = team_points[second_index]
						var separation := Vector2(first_point.x - second_point.x, first_point.z - second_point.z).length()
						if not _check(separation >= 1.7, "Dust II team formation contains overlapping or excessively close spawn points."):
							return
			var roster_script := load("res://scripts/ai/bot_roster.gd") as Script
			if not _check(roster_script != null, "BotRoster script could not be loaded for spawn-side regression."):
				return
			var test_director := MatchDirector.new()
			test_director.alpha_attacks = true
			var roster_probe := Node.new()
			roster_probe.set_script(roster_script)
			roster_probe.set("_map", map)
			roster_probe.set("_director", test_director)
			var empty_fallback: Array[Vector3] = []
			var alpha_bot_slots: Array = roster_probe.call("_get_spawn_points", MatchDirector.Team.ALPHA, 4, empty_fallback)
			var bravo_bot_slots: Array = roster_probe.call("_get_spawn_points", MatchDirector.Team.BRAVO, 5, empty_fallback)
			if not _check(alpha_bot_slots.size() == 4 and bravo_bot_slots.size() == 5, "BotRoster did not receive the correct number of team spawn slots."):
				return
			var alpha_bot_first: Vector3 = alpha_bot_slots[0]
			var bravo_bot_first: Vector3 = bravo_bot_slots[0]
			if not _check(alpha_bot_first.distance_to(alpha_spawn_points[0]) >= 1.7, "The local player and first Alpha bot are assigned overlapping spawn slots."):
				return
			if not _check(bravo_bot_first.distance_to(bravo_spawn_points[0]) < 0.05, "Bravo bots did not spawn on the opposing side of the map."):
				return
			test_director.alpha_attacks = false
			var alpha_defending_slots: Array = roster_probe.call("_get_spawn_points", MatchDirector.Team.ALPHA, 4, empty_fallback)
			var bravo_attacking_slots: Array = roster_probe.call("_get_spawn_points", MatchDirector.Team.BRAVO, 5, empty_fallback)
			var alpha_defending_first: Vector3 = alpha_defending_slots[0]
			var bravo_attacking_first: Vector3 = bravo_attacking_slots[0]
			if not _check(alpha_defending_first.distance_to(bravo_spawn_points[1]) < 0.05, "Alpha bots did not switch to CT-side spawns after halftime."):
				return
			if not _check(bravo_attacking_first.distance_to(alpha_spawn_points[0]) < 0.05, "Bravo bots did not switch to T-side spawns after halftime."):
				return
			roster_probe.free()
			test_director.free()
			if not _check(int(map.get_meta("production_spawn_surface_hits", 0)) >= 2, "Dust II team formations did not resolve onto actual GLB walkable surfaces; only the catch floor may be available."):
				return
			var expected_floor_height := float(map.get_meta("production_floor_height", -1.0))
			if not _check(expected_floor_height > 0.5 and expected_floor_height < 8.0, "Dust II dominant production floor height was not discovered from GLB collision."):
				return
			var production_bombsites: Dictionary = map.get_bombsite_positions()
			var bombsite_surface_offsets: Dictionary = map.get_meta("production_bombsite_surface_offsets", {})
			if not _check(production_bombsites.has("A") and production_bombsites.has("B"), "Production Dust II must expose both ground-aligned bombsites in 5v5 mode."):
				return
			for site_name in production_bombsites:
				var site_position: Vector3 = production_bombsites[site_name]
				if not _check(absf(site_position.y - (expected_floor_height + 0.05)) <= 0.35, "Dust II bombsite %s must resolve to the real walkable GLB floor." % site_name):
					return
				if not _check(bombsite_surface_offsets.has(site_name), "Dust II bombsite %s is missing its surface-resolution diagnostic." % site_name):
					return
			var floor_grid: Dictionary = map.call("get_production_floor_grid")
			if not _check(floor_grid.size() >= 100, "Dust II walkable sample grid is too sparse for bot navigation."):
				return
			for cell_variant in floor_grid.keys():
				var cell: Vector2i = cell_variant
				var sample_point: Vector3 = floor_grid[cell]
				var expected_x := -32.0 + float(cell.x) * 2.0
				var expected_z := -32.0 + float(cell.y) * 2.0
				if not _check(absf(sample_point.x - expected_x) < 0.05 and absf(sample_point.z - expected_z) < 0.05, "Dust II floor-scan cell indices drifted away from the actual map coordinates."):
					return
			for spawn_point in alpha_spawn_points + bravo_spawn_points:
				if not _check(absf(spawn_point.y - (expected_floor_height + 0.05)) <= 0.35, "Dust II spawn did not align with the discovered production floor height."):
					return
			var navigation_scene := load("res://scenes/ai/navigation_region.tscn") as PackedScene
			if not _check(navigation_scene != null, "Navigation region scene could not be loaded for Dust II floor alignment."):
				return
			var navigation_region := navigation_scene.instantiate() as NavigationRegion3D
			root.add_child(navigation_region)
			await physics_frame
			await process_frame
			if not _check(absf(float(navigation_region.get_meta("production_floor_height", -100.0)) - expected_floor_height) < 0.01, "Bot navigation did not use the discovered Dust II production floor height."):
				return
			if not _check(int(navigation_region.get_meta("walkable_polygon_count", 0)) > 0, "Dust II production navigation mesh contains no walkable polygons."):
				return
			# A non-empty navmesh is not enough: each live bombsite must be
			# reachable from at least one real team spawn through NavigationServer.
			var navigation_map: RID = navigation_region.get_navigation_map()
			for _sync_frame in range(10):
				await physics_frame
				await process_frame
				if NavigationServer3D.map_get_iteration_id(navigation_map) > 0:
					break
			var navigation_iteration := NavigationServer3D.map_get_iteration_id(navigation_map)
			var navigation_regions := NavigationServer3D.map_get_regions(navigation_map)
			var generated_navigation_mesh := navigation_region.navigation_mesh
			var mesh_polygon_count := generated_navigation_mesh.get_polygon_count() if generated_navigation_mesh != null else 0
			var first_polygon_center := Vector3.ZERO
			if mesh_polygon_count > 0:
				var first_polygon: PackedInt32Array = generated_navigation_mesh.get_polygon(0)
				var vertices: PackedVector3Array = generated_navigation_mesh.get_vertices()
				for vertex_index in first_polygon:
					first_polygon_center += vertices[vertex_index]
				first_polygon_center /= float(first_polygon.size())
			var sample_query := NavigationServer3D.map_get_closest_point(navigation_map, first_polygon_center)
			var random_query := NavigationServer3D.map_get_random_point(navigation_map, 1, true)
			# Control experiment: confirm the default World3D navigation map accepts
			# a simple, flat quad before attributing zero server polygons to topology.
			var probe_mesh := NavigationMesh.new()
			probe_mesh.agent_radius = 0.1
			probe_mesh.vertices = PackedVector3Array([
				Vector3(100.0, expected_floor_height, 100.0),
				Vector3(104.0, expected_floor_height, 100.0),
				Vector3(104.0, expected_floor_height, 104.0),
				Vector3(100.0, expected_floor_height, 104.0)
			])
			probe_mesh.add_polygon(PackedInt32Array([0, 1, 2, 3]))
			var probe_region := NavigationRegion3D.new()
			probe_region.navigation_layers = 2
			probe_region.navigation_mesh = probe_mesh
			root.add_child(probe_region)
			for _probe_frame in range(4):
				await physics_frame
				await process_frame
			var probe_rid: RID = probe_region.get_rid()
			print("NavigationServer control quad: map_iteration=%d region_iteration=%d polygons=%d region_snap=%s random=%s" % [
				NavigationServer3D.map_get_iteration_id(navigation_map),
				NavigationServer3D.region_get_iteration_id(probe_rid),
				NavigationServer3D.get_process_info(NavigationServer3D.INFO_POLYGON_COUNT),
				str(NavigationServer3D.region_get_closest_point(probe_rid, Vector3(102.0, expected_floor_height, 102.0))),
				str(NavigationServer3D.region_get_random_point(probe_rid, 2, true))
			])
			probe_region.queue_free()
			await physics_frame
			var region_rid: RID = navigation_region.get_rid()
			var closest_owner := NavigationServer3D.map_get_closest_point_owner(navigation_map, first_polygon_center)
			var region_center_snap := NavigationServer3D.region_get_closest_point(region_rid, first_polygon_center)
			var region_random := NavigationServer3D.region_get_random_point(region_rid, 1, true)
			print("Dust II navigation diagnostics: map_iteration=%d region_iteration=%d map_active=%s map_async=%s region_async=%s region_enabled=%s region_layers=%d regions=%d server_polygons=%d map_cell=(%.2f,%.2f) polygons_meta=%d polygons_resource=%d mesh_bounds=%s first_polygon=%s first_center=%s region_snap=%s map_snap=%s region_random=%s map_random=%s owner_valid=%s" % [
				navigation_iteration,
				NavigationServer3D.region_get_iteration_id(region_rid),
				str(NavigationServer3D.map_is_active(navigation_map)),
				str(NavigationServer3D.map_get_use_async_iterations(navigation_map)),
				str(NavigationServer3D.region_get_use_async_iterations(region_rid)),
				str(NavigationServer3D.region_get_enabled(region_rid)),
				NavigationServer3D.region_get_navigation_layers(region_rid),
				navigation_regions.size(),
				NavigationServer3D.get_process_info(NavigationServer3D.INFO_POLYGON_COUNT),
				NavigationServer3D.map_get_cell_size(navigation_map),
				NavigationServer3D.map_get_cell_height(navigation_map),
				int(navigation_region.get_meta("walkable_polygon_count", 0)),
				mesh_polygon_count,
				str(navigation_region.get_bounds()),
				str(generated_navigation_mesh.get_polygon(0)) if mesh_polygon_count > 0 else "none",
				str(first_polygon_center),
				str(region_center_snap),
				str(sample_query),
				str(region_random),
				str(random_query),
				str(closest_owner.is_valid())
			])
			var spawn_candidates: Array[Vector3] = alpha_spawn_points + bravo_spawn_points
			for site_name in production_bombsites.keys():
				var best_path := PackedVector3Array()
				var best_spawn_snap := Vector3.ZERO
				var best_site_snap := Vector3.ZERO
				var best_spawn_distance := INF
				for spawn_point in spawn_candidates:
					var route_destination: Vector3 = production_bombsites[site_name]
					var closest_spawn := NavigationServer3D.map_get_closest_point(navigation_map, spawn_point)
					var closest_site := NavigationServer3D.map_get_closest_point(navigation_map, route_destination)
					var route_path := NavigationServer3D.map_get_path(navigation_map, spawn_point, route_destination, true, 1)
					if route_path.size() > best_path.size():
						best_path = route_path
						best_spawn_snap = closest_spawn
						best_site_snap = closest_site
						best_spawn_distance = spawn_point.distance_to(closest_spawn)
				print("Dust II navigation route probe: site=%s path_points=%d spawn_snap=%s site_snap=%s spawn_snap_distance=%.2f" % [
					site_name,
					best_path.size(),
					str(best_spawn_snap),
					str(best_site_snap),
					best_spawn_distance
				])
				if not _check(best_path.size() >= 2, "Dust II bombsite %s is disconnected from every team spawn in the production navigation mesh." % site_name):
					return
				print("Dust II navigation route validated: site %s, %d path points." % [site_name, best_path.size()])
			navigation_region.queue_free()
			await process_frame
			print("Dust II authentic-map test passed: %d visible meshes, %d textured surfaces, floor %.2f, %d spawn points and aligned bot navigation." % [int(production.get_meta("visible_mesh_count", 0)), int(production.get_meta("textured_surface_count", 0)), expected_floor_height, int(map.get_meta("production_spawn_surface_hits", 0))])
		else:
			if not _check(map.selected_map == map_name, "%s selection resolved to %s instead of the requested map." % [map_name, map.selected_map]):
				return
			if not _check(map.get_meta("fallback_layout_built", false), "%s is missing its procedural fallback ground." % map_name):
				return
			if not _check(not map.get_meta("using_production_map", false), "%s incorrectly reused another map's production model." % map_name):
				return
			if not _check(map.has_node("Bomb Site A") and map.has_node("Bomb Site B"), "%s is missing bomb-site markers." % map_name):
				return
			var expected_geometry := {
				"Inferno": "Apartments block",
				"Sandyard": "Market block",
				"Vertigo": "West tower",
				"Office": "Main hall west north"
			}
			if not _check(map.has_node(str(expected_geometry[map_name])), "%s did not build its own layout geometry." % map_name):
				return
			var expected_visual := {
				"Inferno": "Apartments roof coping",
				"Sandyard": "Warehouse roof fascia",
				"Vertigo": "Bridge north cap",
				"Office": "Office skirting"
			}
			if not _check(map.find_child(str(expected_visual[map_name]), true, false) != null, "%s themed visual dressing is missing." % map_name):
				return
			var expected_landmark := {
				"Inferno": "Banana",
				"Sandyard": "Market",
				"Vertigo": "Bridge",
				"Office": "Lobby"
			}
			if not _check(map.get_route_landmarks().has(str(expected_landmark[map_name])), "%s route landmark metadata is missing." % map_name):
				return
			print("%s map smoke test passed: distinct fallback layout, sites and route landmarks." % map_name)

		map.queue_free()
		await process_frame

	var menu_scene := load("res://scenes/ui/main_menu.tscn") as PackedScene
	if not _check(menu_scene != null, "Main menu scene could not be loaded."):
		return
	var menu := menu_scene.instantiate()
	root.add_child(menu)
	await process_frame
	if not _check(menu.find_children("*", "Panel", true, false).size() > 0, "Reference-style left navigation rail did not initialize."):
		return
	if not _check(menu.find_children("*", "Button", true, false).any(func(button: Node) -> bool: return (button as Button).text == "SF"), "Clickable lobby avatar is missing."):
		return
	var backdrop := menu.get_child(0) as ColorRect
	if not _check(backdrop.material is ShaderMaterial, "Atmospheric lobby backdrop shader did not initialize."):
		return
	if not _check(menu.find_child("MenuOperator", true, false) != null, "3D lobby operator scene did not initialize."):
		return
	if not _check(menu.find_child("ModePicker", true, false) == null, "Mode picker should remain closed until requested."):
		return
	if not _check(str(menu.get("selected_mode")) == "5v5 Rekabetçi", "Hub should default to 5v5 competitive mode."):
		return
	if not _check(menu.find_children("*", "SubViewportContainer", true, false).size() > 0, "Central operator viewport is missing."):
		return
	if not _check(menu.get("mode_display_button") != null and (menu.get("mode_display_button") as Button).text.contains("SELECT GAME MODE"), "Right-side game-mode selector is missing."):
		return
	menu.call("_open_page", "PROFIL")
	await process_frame
	if not _check(menu.find_children("*", "LineEdit", true, false).size() == 1, "Editable player nickname field is missing from profile."):
		return
	var profile_data := root.get_node_or_null("ProfileData")
	if not _check(is_instance_valid(profile_data), "Persistent ProfileData autoload is missing."):
		return
	if not _check(menu.find_children("*", "GridContainer", true, false).size() >= 1, "Career statistics grid is missing from profile page."):
		return
	var nickname_input := menu.find_children("*", "LineEdit", true, false)[0] as LineEdit
	nickname_input.text = "TESTER"
	for profile_button in menu.find_children("*", "Button", true, false):
		if (profile_button as Button).text == "PROFİLİ KAYDET":
			(profile_button as Button).pressed.emit()
			break
	if not _check(str(profile_data.get("player_name")) == "TESTER", "Profile nickname save did not update persistent profile data."):
		return
	var lobby_name := menu.find_child("LobbyPlayerName", true, false) as Button
	if not _check(is_instance_valid(lobby_name) and lobby_name.text == "TESTER  ●", "Lobby header did not refresh after nickname save."):
		return
	menu.call("_open_page", "ARKADAŞLAR")
	await process_frame
	if not _check(menu.find_children("*", "Button", true, false).size() >= 8, "Friend list actions did not initialize."):
		return
	menu.call("_open_page", "ETKİNLİK")
	await process_frame
	if not _check(menu.find_children("*", "Label", true, false).size() >= 2, "Event page did not open from navigation."):
		return
	menu.call("_open_page", "SOHBET")
	await process_frame
	if not _check(menu.find_children("*", "Label", true, false).size() >= 2, "Chat page did not open from navigation."):
		return
	menu.call("_open_page", "KOMUTAN")
	await process_frame
	if not _check(menu.find_children("*", "Label", true, false).size() >= 2, "Commander pass page did not open from the promo button."):
		return
	profile_data.set("credits", 1000)
	menu.call("_open_page", "MAĞAZA")
	await process_frame
	if not _check(menu.find_children("*", "Button", true, false).size() >= 5, "Offline cosmetic store purchase controls are missing."):
		return
	menu.call("_purchase_item", "desert_camo", 250)
	if not _check(profile_data.call("owns_item", "desert_camo") and int(profile_data.get("credits")) == 750, "Local store purchase did not add the item and deduct credits."):
		return
	menu.call("_open_page", "ENVANTER")
	await process_frame
	menu.call("_equip_item", "desert_camo")
	if not _check(str(profile_data.get("equipped_item")) == "desert_camo", "Inventory equip action did not persist the selected cosmetic."):
		return
	menu.call("_open_page", "KASALAR")
	await process_frame
	menu.call("_open_local_case")
	if not _check(int(profile_data.get("credits")) == 500, "Case opening did not deduct its local credit cost."):
		return
	menu.call("_open_mode_picker")
	await process_frame
	var mode_popup := menu.find_child("ModePicker", true, false)
	if not _check(mode_popup != null, "Mode picker popup did not open."):
		return
	var map_choice_found := false
	for choice in mode_popup.find_children("*", "Button", true, false):
		if (choice as Button).text.contains("Inferno"):
			map_choice_found = true
			(choice as Button).pressed.emit()
			break
	if not _check(map_choice_found and str(menu.get("selected_map")) == "Inferno", "Lobby map picker did not change the selected map."):
		return
	if not _check((menu.get("mode_display_button") as Button).text.contains("INFERNO"), "Lobby selector did not display the newly selected map."):
		return
	menu.call("_select_map", "Dust II")
	await process_frame
	menu.call("_open_mode_picker")
	await process_frame
	mode_popup = menu.find_child("ModePicker", true, false)
	if not _check(mode_popup != null, "Mode picker did not reopen after closing the first selection."):
		return
	var duel_choice_found := false
	for choice in mode_popup.find_children("*", "Button", true, false):
		if (choice as Button).text.contains("1v1 Düello"):
			duel_choice_found = true
			(choice as Button).pressed.emit()
			break
	if not _check(duel_choice_found and str(menu.get("selected_mode")) == "1v1 Düello", "Lobby mode selection did not update to 1v1."):
		return
	menu.call("_select_mode", "5v5 Rekabetçi")
	var nav_buttons: Dictionary = menu.get("nav_buttons")
	var settings_nav := nav_buttons.get("AYARLAR") as Button
	var inventory_nav := nav_buttons.get("ENVANTER") as Button
	if not _check(is_instance_valid(settings_nav) and is_instance_valid(inventory_nav), "Inventory/settings navigation buttons are missing or not wired."):
		return
	menu.call("_refresh_navigation_layout", Vector2(1920.0, 1080.0))
	var settings_scroll := menu.get("page_scroll") as ScrollContainer
	if not _check(settings_scroll.anchor_left > 0.25 and settings_scroll.anchor_right < 0.80, "Wide lobby layout should preserve the centered settings panel."):
		return
	menu.call("_refresh_navigation_layout", Vector2(720.0, 405.0))
	if not _check(settings_nav.custom_minimum_size.y <= 54.0, "Compact landscape navigation buttons must fit the visible screen height."):
		return
	if not _check(settings_scroll.anchor_left <= 0.101 and settings_scroll.anchor_right >= 0.95, "Compact-screen settings must expand to a readable, touch-friendly width."):
		return
	var rail_scroll := menu.get("_rail_scroll") as ScrollContainer
	if not _check(is_instance_valid(rail_scroll) and rail_scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_AUTO, "Navigation rail must remain scrollable on very short displays."):
		return
	settings_nav.pressed.emit()
	await process_frame
	if not _check(str(menu.get("current_page")) == "AYARLAR" and bool((menu.get("page_scroll") as ScrollContainer).visible), "Tapping the settings rail action did not open the settings page."):
		return
	inventory_nav.pressed.emit()
	await process_frame
	if not _check(str(menu.get("current_page")) == "ENVANTER", "Tapping the inventory rail action did not open the inventory page."):
		return
	settings_nav.pressed.emit()
	await process_frame
	if not _check(menu.find_children("*", "HSlider", true, false).size() >= 10, "Advanced settings sliders were not created."):
		return
	if not _check(menu.find_children("*", "CheckButton", true, false).size() >= 3, "Touch and gyroscope toggles were not created."):
		return
	if not _check(menu.find_children("*", "OptionButton", true, false).size() >= 6, "Handedness, joystick, sprint, graphics and gyro mode pickers were not created."):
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

	var settings_node := root.get_node_or_null("GameSettings")
	if not is_instance_valid(settings_node):
		var settings_script := load("res://scripts/autoload/game_settings.gd") as Script
		if not _check(settings_script != null, "Game settings script could not be loaded."):
			return
		settings_node = Node.new()
		settings_node.name = "GameSettings"
		settings_node.set_script(settings_script)
		root.add_child(settings_node)
		await process_frame

	var controls_scene := load("res://scenes/ui/mobile_controls.tscn") as PackedScene
	if not _check(controls_scene != null, "Mobile controls scene could not be loaded."):
		return
	var mobile_controls := controls_scene.instantiate()
	root.add_child(mobile_controls)
	settings_node.set("render_scale", 0.76)
	settings_node.set("anisotropic_filtering_level", 4)
	settings_node.set("graphics_quality", "Düşük")
	settings_node.call("apply_graphics")
	if not _check(absf(root.scaling_3d_scale - 0.76) < 0.001, "Render scale did not apply to the main viewport."):
		return
	if not _check(root.msaa_3d == Viewport.MSAA_DISABLED, "Low graphics profile should disable MSAA."):
		return
	if not _check(root.anisotropic_filtering_level == Viewport.ANISOTROPY_16X, "16x anisotropic texture filtering did not apply."):
		return
	settings_node.set("graphics_quality", "Yüksek")
	settings_node.call("apply_graphics")
	if not _check(root.msaa_3d == Viewport.MSAA_4X, "High graphics profile should enable 4x MSAA."):
		return
	settings_node.set("graphics_quality", "Orta")
	settings_node.set("render_scale", 0.88)
	settings_node.set("anisotropic_filtering_level", 2)
	settings_node.call("apply_graphics")
	settings_node.set("control_handedness", "Sağ el")
	settings_node.set("joystick_mode", "Sabit")
	if not _check(mobile_controls.call("_button_center", "aim", Vector2(1000.0, 500.0)) != Vector2.ZERO, "Aim button target is missing."):
		return
	var touch_actions: Dictionary = mobile_controls.get("BUTTONS")
	if not _check(touch_actions.size() == 9, "Mobile HUD should expose nine essential touch actions, including sprint."):
		return
	if not _check(touch_actions.has("sprint") and not touch_actions.has("grenade_cycle"), "Dedicated sprint must be present without a cluttering grenade-cycle action."):
		return
	var right_fire: Vector2 = mobile_controls.call("_button_center", "fire", Vector2(1000.0, 500.0))
	var right_sprint: Vector2 = mobile_controls.call("_button_center", "sprint", Vector2(1000.0, 500.0))
	var right_stick: Vector2 = mobile_controls.call("_joystick_origin", Vector2(1000.0, 500.0))
	settings_node.set("control_handedness", "Sol el")
	var left_fire: Vector2 = mobile_controls.call("_button_center", "fire", Vector2(1000.0, 500.0))
	var left_sprint: Vector2 = mobile_controls.call("_button_center", "sprint", Vector2(1000.0, 500.0))
	var left_stick: Vector2 = mobile_controls.call("_joystick_origin", Vector2(1000.0, 500.0))
	if not _check(right_sprint.x > 800.0 and left_sprint.x < 200.0, "Sprint button did not mirror for left-handed controls."):
		return
	if not _check(right_fire.x > 800.0 and left_fire.x < 200.0, "Left-handed fire button did not mirror to the left side."):
		return
	if not _check(right_stick.x < 300.0 and left_stick.x > 700.0, "Movement joystick did not move to the opposite side."):
		return
	settings_node.set("sprint_mode", "Dokunarak aç/kapat")
	mobile_controls.call("_set_button_action", "sprint", true)
	_check(Input.is_action_pressed("sprint"), "Toggle sprint should activate on the first press.")
	mobile_controls.call("_set_button_action", "sprint", false)
	_check(Input.is_action_pressed("sprint"), "Toggle sprint should stay active after the touch is released.")
	mobile_controls.call("_set_button_action", "sprint", true)
	mobile_controls.call("_set_button_action", "sprint", false)
	_check(not Input.is_action_pressed("sprint"), "Toggle sprint should deactivate on the second tap.")
	settings_node.set("sprint_mode", "Basılı tut")
	settings_node.set("control_handedness", "Sağ el")
	settings_node.set("joystick_mode", "Dinamik")
	mobile_controls.call("_set_movement_actions", Vector2(0.0, -0.95))
	if not _check(Input.is_action_pressed("sprint"), "Pushing the movement joystick to its outer edge did not activate sprint."):
		return
	mobile_controls.call("_set_movement_actions", Vector2(0.0, -0.5))
	if not _check(not Input.is_action_pressed("sprint"), "Sprint did not release when the movement joystick returned below the sprint threshold."):
		return
	var viewport_size: Vector2 = mobile_controls.get_viewport_rect().size
	var dynamic_touch := Vector2(viewport_size.x * 0.25, viewport_size.y * 0.72)
	mobile_controls.call("_begin_touch", 77, dynamic_touch)
	var dynamic_origin: Vector2 = mobile_controls.call("_effective_joystick_origin", viewport_size)
	if not _check(dynamic_origin.distance_to(dynamic_touch) < 1.0, "Dynamic joystick did not anchor to the initial touch point."):
		return
	mobile_controls.call("_end_touch", 77)
	mobile_controls.queue_free()
	print("Left/right HUD layout test passed: joystick and action targets mirror correctly.")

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
