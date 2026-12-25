extends SceneTree
## Comprehensive headless smoke test verifying assets, autoloads, weapons, maps, bots, economy, damage, and UI.

var _fails := 0

func _check(cond: bool, msg: String) -> void:
	if not cond:
		push_error("FAIL: " + msg)
		_fails += 1
	else:
		print("PASS: " + msg)

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var wdb := root.get_node_or_null("WeaponDB")
	var audio := root.get_node_or_null("AudioManager")
	var gs := root.get_node_or_null("GameSettings")
	var pd := root.get_node_or_null("ProfileData")
	_check(wdb != null and audio != null and gs != null and pd != null, "All 4 autoloads registered")

	if wdb == null or audio == null or gs == null or pd == null:
		quit(1)
		return

	# Verify every weapon GLB, icon, and SFX exists
	var weapons: Dictionary = wdb.get("WEAPONS")
	var sound_paths: Dictionary = audio.get("SOUND_PATHS")
	for wid in weapons:
		var w: Dictionary = weapons[wid]
		_check(ResourceLoader.exists(str(w["model"])), "Weapon GLB exists: " + str(wid))
		_check(ResourceLoader.exists(str(w["icon"])), "Weapon SVG exists: " + str(wid))
		_check(sound_paths.has(str(w["sfx"])), "Weapon SFX registered: " + str(wid))

	# Verify characters & props
	_check(ResourceLoader.exists("res://assets/characters/alpha_swat.glb"), "Alpha SWAT GLB exists")
	_check(ResourceLoader.exists("res://assets/characters/bravo_soldier.glb"), "Bravo Soldier GLB exists")
	for p in ["barrel_03", "concrete_road_barrier", "ammo_box", "wooden_crate_01", "wooden_crate_02", "cement_bag"]:
		_check(ResourceLoader.exists("res://assets/props/%s.glb" % p), "Prop GLB exists: " + p)

	# Verify Main Menu instantiates cleanly
	var menu_ps := ResourceLoader.load("res://scenes/main_menu.tscn") as PackedScene
	_check(menu_ps != null, "Main menu scene loads")
	if menu_ps:
		var m := menu_ps.instantiate()
		root.add_child(m)
		await process_frame
		await process_frame
		m.queue_free()
		await process_frame
		print("PASS: Main menu instanced without crash")

	# Verify Solaris 5v5 Match instantiates & spawns player + 9 bots
	pd.set("selected_mode", "5v5")
	pd.set("selected_map", "solaris")
	var match_ps := ResourceLoader.load("res://scenes/match.tscn") as PackedScene
	_check(match_ps != null, "Match scene loads")
	if match_ps:
		var ms := match_ps.instantiate()
		root.add_child(ms)
		for _i in range(6):
			await process_frame
		var mm := get_first_node_in_group("match_manager")
		_check(mm != null, "MatchManager active")
		if mm:
			var player: Node = mm.get("player")
			var bots: Array = mm.get("bots")
			var map_node: Node = mm.get("map_node")
			_check(is_instance_valid(player), "Local player spawned")
			_check(bots.size() == 9, "5v5 spawned 9 bots (got %d)" % bots.size())
			_check(map_node != null and (map_node.get("radar_walls") as Array).size() > 4, "Solaris radar geometry populated")
			# Test buying & weapon grant
			mm.set("money", 5000)
			_check(bool(mm.call("buy_weapon", "ak47")), "Bought AK-47 during buy phase")
			_check(str(player.call("active_weapon_id")) == "ak47", "Player equipped AK-47")
			_check(bool(mm.call("buy_gear", "vesthelm")), "Bought armor + helmet")
			_check(bool(player.get("has_helmet")) and int(player.get("armor")) == 100, "Player armor + helmet applied")
			_check(bool(mm.call("buy_gear", "he_grenade")), "Bought HE grenade")
			# Test damage & helmet protection
			var hp_before := int(player.get("health"))
			player.call("apply_damage", 40, 1, null, true, "ak47")
			var hp_after := int(player.get("health"))
			_check(hp_after < hp_before and hp_after > 75, "Helmet absorbed headshot damage (hp=%d)" % hp_after)
			# Test spray pattern helper
			var sp: Vector2 = wdb.call("get_spray_offset", "ak47", 5)
			_check(sp.y > 1.0, "AK-47 spray rises vertically")
			# Test bomb plant & defuse
			mm.set("state", "LIVE")
			_check(bool(mm.call("plant_bomb", 1, map_node.get("site_a"))), "Bomb planted on site A")
			_check(bool(mm.get("bomb_planted")), "Bomb planted flag true")
			_check(bool(mm.call("begin_defuse", 0, true)), "Defuse started with kit")
			mm.call("cancel_defuse", 0)
		ms.queue_free()
		await process_frame

	# Verify Bastion map loads cleanly
	pd.set("selected_mode", "2v2")
	pd.set("selected_map", "bastion")
	var ms2 := match_ps.instantiate()
	root.add_child(ms2)
	for _i in range(5):
		await process_frame
	var mm2 := get_first_node_in_group("match_manager")
	_check(mm2 != null and (mm2.get("bots") as Array).size() == 3, "2v2 Bastion spawned 3 bots")
	ms2.queue_free()
	await process_frame

	if _fails > 0:
		push_error("Smoke tests finished with %d failure(s)." % _fails)
		quit(1)
	else:
		print("ALL SMOKE TESTS PASSED (0 failures)!")
		quit(0)
