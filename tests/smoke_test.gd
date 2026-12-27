extends SceneTree
## Quiet-pass headless smoke test for Strike Flame v0.11.0:
## weapons, CS2 rigs, 7 imported GLB maps, C4 detail, Team Select & balance,
## 2v2 single-site, training mode, and automatic stair climbing (zero jump).

const REQUIRED_BONES: Array[String] = [
	"Hips", "Spine02", "Spine01", "Spine", "neck", "Head",
	"RightArm", "RightForeArm", "RightHand",
	"LeftArm", "LeftForeArm", "LeftHand",
	"LeftUpLeg", "LeftLeg", "LeftFoot",
	"RightUpLeg", "RightLeg", "RightFoot",
]

const EXPECTED_PROPS: Array[String] = [
	"barrel_03", "concrete_road_barrier", "ammo_box",
	"military_crate", "sandbag_stack", "oil_barrel",
]

const DELETED_MAP_SCRIPTS: Array[String] = [
	"res://scripts/maps/dust2_map.gd",
	"res://scripts/maps/inferno_map.gd",
	"res://scripts/maps/vertigo_map.gd",
]

const ALL_MAPS: Array[String] = [
	"sandstone", "sakura", "office", "nuke",
	"dust2_short", "stornig", "polygon",
]

var _checks: int = 0
var _fails: int = 0

func _check(cond: bool, msg: String) -> void:
	_checks += 1
	if not cond:
		push_error("FAIL: " + msg)
		_fails += 1

func _init() -> void:
	call_deferred("_run")

func _check_rig(path: String, label: String) -> void:
	var exists: bool = ResourceLoader.exists(path)
	_check(exists, label + " GLB exists")
	if not exists:
		return
	var ps: PackedScene = ResourceLoader.load(path) as PackedScene
	_check(ps != null, label + " GLB loads")
	if ps == null:
		return
	var inst: Node = ps.instantiate()
	var skel: Skeleton3D = null
	for ch in inst.find_children("*", "Skeleton3D", true, false):
		skel = ch as Skeleton3D
		break
	_check(skel != null, label + " has Skeleton3D")
	if skel != null:
		var missing: Array[String] = []
		for bname in REQUIRED_BONES:
			if skel.find_bone(bname) < 0:
				missing.append(bname)
		_check(missing.is_empty(), label + " missing bones: " + str(missing))
	var textured_surfs: int = 0
	for ch in inst.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = ch as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		for si in range(mi.mesh.get_surface_count()):
			var mat: Material = mi.get_surface_override_material(si)
			if mat == null:
				mat = mi.mesh.surface_get_material(si)
			if mat is BaseMaterial3D and (mat as BaseMaterial3D).albedo_texture != null:
				textured_surfs += 1
	_check(textured_surfs > 0, label + " has textured PBR surfaces")
	inst.free()

func _check_c4_assets() -> void:
	var c4_path: String = "res://assets/weapons/c4.glb"
	var exists: bool = ResourceLoader.exists(c4_path)
	_check(exists, "c4.glb exists")
	if exists:
		var ps: PackedScene = ResourceLoader.load(c4_path) as PackedScene
		_check(ps != null, "c4.glb loads")
		if ps != null:
			var inst: Node = ps.instantiate()
			var meshes: Array = inst.find_children("*", "MeshInstance3D", true, false)
			_check(meshes.size() >= 10, "c4.glb detailed mesh count >= 10 (got %d)" % meshes.size())
			var lp: Node = inst.find_child("LEDPoint", true, false)
			_check(lp != null, "c4.glb exposes LEDPoint node")
			inst.free()
	var be := BombEntity.new()
	root.add_child(be)
	await process_frame
	var radius: float = 999.0
	if is_instance_valid(be.led_mesh) and be.led_mesh.mesh is SphereMesh:
		radius = (be.led_mesh.mesh as SphereMesh).radius
	_check(radius <= 0.02, "BombEntity LED sphere radius <= 0.02 (got %.4f)" % radius)
	be.queue_free()
	await process_frame

func _check_map_spawn_points(m: MapBuilder, label: String) -> void:
	var nav_map: RID = m.get_world_3d().navigation_map
	var center: Vector2 = m.map_bounds.get_center()
	var y_hint: float = 0.0
	if not m.alpha_spawns.is_empty() and not m.bravo_spawns.is_empty():
		y_hint = (m.alpha_spawns[0].y + m.bravo_spawns[0].y) * 0.5
	var anchor: Vector3 = NavigationServer3D.map_get_closest_point(nav_map, Vector3(center.x, y_hint, center.y))
	_check(NavigationServer3D.map_get_closest_point_owner(nav_map, anchor).is_valid(), label + " has navigation anchor")
	var sites: Dictionary = m.get_bombsite_positions()
	var site_keys: Array = sites.keys()
	for site_key in site_keys:
		var site_pos: Vector3 = sites[site_key] as Vector3
		var site_floor: Vector3 = NavigationServer3D.map_get_closest_point(nav_map, site_pos + Vector3.UP * 0.4)
		_check(NavigationServer3D.map_get_closest_point_owner(nav_map, site_floor).is_valid(), label + " site " + str(site_key) + " is on playable NavMesh")
		_check(Vector2(site_floor.x - site_pos.x, site_floor.z - site_pos.z).length() <= 4.0 and absf(site_floor.y - site_pos.y) <= 2.0, label + " site " + str(site_key) + " is near walkable floor")
	if sites.size() == 2:
		_check((sites["A"] as Vector3).distance_to(sites["B"] as Vector3) >= 8.0, label + " A/B sites are distinct")
	var team_centers: Array[Vector2] = []
	for team_i in [0, 1]:
		var spawns: Array[Vector3] = m.get_spawns(team_i, 5)
		_check(spawns.size() == 5, label + " team %d returns five spawn points" % team_i)
		var team_center := Vector2.ZERO
		for spawn_pos in spawns:
			team_center += Vector2(spawn_pos.x, spawn_pos.z)
		team_centers.append(team_center / float(maxi(spawns.size(), 1)))
		for i in range(spawns.size()):
			var p: Vector3 = spawns[i]
			_check(m.map_bounds.grow(-0.75).has_point(Vector2(p.x, p.z)), label + " team %d spawn %d inside playable bounds" % [team_i, i])
			var nearest: Vector3 = NavigationServer3D.map_get_closest_point(nav_map, p - Vector3.UP * 0.08)
			_check(NavigationServer3D.map_get_closest_point_owner(nav_map, nearest).is_valid(), label + " team %d spawn %d on NavMesh" % [team_i, i])
			_check(Vector2(nearest.x - p.x, nearest.z - p.z).length() <= 0.25, label + " team %d spawn %d grounded" % [team_i, i])
			_check(bool(m.call("_spawn_has_clearance", p - Vector3.UP * 0.08)), label + " team %d spawn %d has standing clearance" % [team_i, i])
			var path: PackedVector3Array = NavigationServer3D.map_get_path(nav_map, nearest, anchor, true)
			_check(not path.is_empty() and path[path.size() - 1].distance_to(anchor) <= 1.5, label + " team %d spawn %d connected to map" % [team_i, i])
			if i > 0:
				_check(Vector2(spawns[i - 1].x - p.x, spawns[i - 1].z - p.z).length() >= 0.85, label + " team %d spawns do not overlap" % team_i)
	_check(team_centers[0].distance_to(team_centers[1]) >= 6.0, label + " CT/T spawn regions remain separated")

func _check_imported_map(map_id: String, min_walls: int) -> void:
	var m := ImportedMap.new(map_id)
	root.add_child(m)
	await process_frame
	await physics_frame
	await physics_frame
	var walls: Array = m.get("radar_walls") as Array
	_check(walls.size() >= min_walls, map_id + " radar walls >= %d (got %d)" % [min_walls, walls.size()])
	var callout: String = m.get_callout_name(Vector3.ZERO)
	_check(not callout.is_empty(), map_id + " callout non-empty")
	var poly_count: int = 0
	if is_instance_valid(m.nav_region) and m.nav_region.navigation_mesh != null:
		poly_count = m.nav_region.navigation_mesh.get_polygon_count()
	_check(poly_count > 0, map_id + " NavMesh polygons > 0 (got %d)" % poly_count)
	_check_map_spawn_points(m, map_id)
	m.queue_free()
	await process_frame

func _make_box_body(parent: Node3D, pos: Vector3, size: Vector3) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 1
	sb.position = pos
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	sb.add_child(cs)
	parent.add_child(sb)
	return sb

func _check_stair_climbing() -> void:
	var rig := Node3D.new()
	rig.name = "StairTestRig"
	rig.position = Vector3(0.0, 200.0, 0.0) # isolated from stray nodes
	root.add_child(rig)
	_make_box_body(rig, Vector3(0.0, -0.2, 0.0), Vector3(12.0, 0.4, 6.0))
	# 4-step staircase (0.22m rise, 0.45m tread depth reaching Y=0.88m)
	for i in range(4):
		var h: float = 0.22 * float(i + 1)
		var zc: float = -1.0 - 0.45 * float(i)
		_make_box_body(rig, Vector3(0.0, h * 0.5, zc), Vector3(4.0, h, 0.45))
	# Top landing platform covering Z=-2.55..-9.65 so 90-frame walk (7.5m) stays on the 0.88m deck
	_make_box_body(rig, Vector3(0.0, 0.44, -6.10), Vector3(4.0, 0.88, 7.1))
	# Also verify a single 0.38m high step on a parallel lane (x=3.5)
	_make_box_body(rig, Vector3(3.5, 0.19, -1.2), Vector3(2.0, 0.38, 1.8))

	await physics_frame
	await physics_frame

	var p := PlayerController.new()
	p.set_physics_process(false)
	p.set_process(false)
	rig.add_child(p)
	p.global_position = rig.global_position + Vector3(0.0, 0.05, 0.2)
	await physics_frame
	for _s in range(90):
		var dt_p: float = maxf(p.get_physics_process_delta_time(), 1.0 / 60.0)
		if not p.is_on_floor():
			p.velocity.y -= 18.0 * dt_p
		else:
			p.velocity.y = maxf(p.velocity.y, 0.0)
		p.velocity.x = 0.0
		p.velocity.z = -5.0
		p.call("_move_and_step", dt_p, 0.48)
		await physics_frame
		if (p.global_position.z - rig.global_position.z) < -4.2:
			break
	var p_rise: float = p.global_position.y - rig.global_position.y
	_check(p_rise > 0.75 and p_rise < 1.15, "Player climbs stairs without jump onto deck (y=%.2f)" % p_rise)
	p.queue_free()

	var bot := CombatBot.new()
	bot.set_physics_process(false)
	bot.set_process(false)
	rig.add_child(bot)
	bot.global_position = rig.global_position + Vector3(0.0, 0.05, 0.2)
	await physics_frame
	for _s in range(90):
		var dt_b: float = maxf(bot.get_physics_process_delta_time(), 1.0 / 60.0)
		if not bot.is_on_floor():
			bot.velocity.y -= 18.0 * dt_b
		else:
			bot.velocity.y = maxf(bot.velocity.y, 0.0)
		bot.velocity.x = 0.0
		bot.velocity.z = -5.0
		bot.call("_move_and_step", dt_b, 0.48)
		await physics_frame
		if (bot.global_position.z - rig.global_position.z) < -4.2:
			break
	var b_rise: float = bot.global_position.y - rig.global_position.y
	_check(b_rise > 0.75 and b_rise < 1.15, "CombatBot climbs stairs without jump onto deck (y=%.2f)" % b_rise)
	bot.queue_free()

	rig.queue_free()
	await process_frame

func _count_team_members(mm: Node, team_i: int) -> int:
	var n: int = 0
	var p: Node = mm.get("player") as Node
	if is_instance_valid(p) and int(p.get("team")) == team_i:
		n += 1
	var bots: Array = mm.get("bots") as Array
	for b in bots:
		if is_instance_valid(b) and int((b as Node).get("team")) == team_i:
			n += 1
	return n

func _run() -> void:
	var wdb: Node = root.get_node_or_null("WeaponDB")
	var audio: Node = root.get_node_or_null("AudioManager")
	var gs: Node = root.get_node_or_null("GameSettings")
	var pd: Node = root.get_node_or_null("ProfileData")
	_check(wdb != null and audio != null and gs != null and pd != null, "All 4 autoloads registered")
	if wdb == null or audio == null or gs == null or pd == null:
		quit(1)
		return

	# Match rules and combat-state regression checks.
	var rules_probe: MatchManager = MatchManager.new()
	rules_probe.mode = "5v5"
	_check(int(rules_probe.call("_half_round")) == 12, "5v5 MR12 switches sides after 12 rounds")
	_check(int(rules_probe.call("_win_score")) == 13, "5v5 MR12 is first to 13 rounds")
	rules_probe.mode = "2v2"
	_check(int(rules_probe.call("_half_round")) == 4, "2v2 MR8 switches sides after 4 rounds")
	_check(int(rules_probe.call("_win_score")) == 5, "2v2 MR8 is first to 5 rounds")
	rules_probe.mode = "tdm"
	_check(int(rules_probe.call("_win_score")) == 30, "TDM remains first to 30")
	rules_probe.state = "LIVE"
	_check(rules_probe.can_buy_now(), "TDM allows purchases while LIVE")
	rules_probe.state = "MATCH_END"
	_check(not rules_probe.can_buy_now(), "TDM closes purchases after match end")
	rules_probe.mode = "training"
	rules_probe.state = "LIVE"
	_check(rules_probe.can_buy_now(), "Training keeps its live buy menu")
	for locked_state in ["TEAM_SELECT", "BUY", "ROUND_END", "MATCH_END"]:
		rules_probe.state = str(locked_state)
		_check(rules_probe.is_combat_locked(), "Combat locked during " + str(locked_state))
		_check(rules_probe.is_buy_frozen(), "Legacy input-freeze API locks " + str(locked_state))
	rules_probe.state = "LIVE"
	_check(not rules_probe.is_combat_locked(), "Combat enabled during LIVE")
	_check(not rules_probe.is_buy_frozen(), "Legacy input-freeze API permits LIVE")

	# C4 fuse expiry wins over a defuse that would finish in the same frame.
	rules_probe.mode = "5v5"
	rules_probe.player = PlayerController.new()
	rules_probe.attacking_team = 1
	rules_probe.state = "LIVE"
	rules_probe.bomb_planted = true
	rules_probe.bomb_timer = 0.01
	rules_probe.defusing = true
	rules_probe.defuse_team = 0
	rules_probe.defuse_duration = 0.01
	rules_probe.defuse_progress = 0.99
	rules_probe.call("_process", 0.02)
	_check(str(rules_probe.state) == "ROUND_END", "Expired C4 resolves before same-frame defuse completion")
	_check(int(rules_probe.score_bravo) == 1, "C4 detonation awards the round to the attacking team")
	_check(not bool(rules_probe.defusing), "C4 detonation clears the defuse channel")
	rules_probe.player.free()
	rules_probe.free()

	# Player movement input and camera pitch/yaw limits.
	var controls_probe := PlayerController.new()
	root.add_child(controls_probe)
	controls_probe.set_physics_process(false)
	controls_probe.set_process(false)
	controls_probe.apply_look_delta(Vector2(100.0, 50000.0), false)
	_check(absf(rad_to_deg(controls_probe.head.rotation.x)) <= 84.001, "Camera pitch remains clamped to the safe 84-degree range")
	var yaw_after_first_look: float = controls_probe.rotation.y
	controls_probe.apply_look_delta(Vector2(100.0, 0.0), false)
	_check(not is_equal_approx(controls_probe.rotation.y, yaw_after_first_look), "Camera look input updates player yaw")
	controls_probe.request_jump()
	_check(bool(controls_probe._jump_queued), "Jump input enters the movement buffer")
	controls_probe.free()

	# Bot combat memory, tactical C4 timing, and nearest-defender assignment.
	var memory_bot := CombatBot.new()
	var enemy_bot := CombatBot.new()
	var cover_bot := CombatBot.new()
	memory_bot.team = 0
	enemy_bot.team = 1
	cover_bot.team = 0
	root.add_child(memory_bot)
	root.add_child(enemy_bot)
	root.add_child(cover_bot)
	enemy_bot.global_position = Vector3(2.0, 0.0, 0.0)
	memory_bot.apply_damage(1, enemy_bot.team, enemy_bot, false, "ak47")
	_check(memory_bot.get_target_memory_remaining() > 5.0, "Bot remembers attacker after taking damage")
	_check(memory_bot.get_last_known_target_position().distance_to(enemy_bot.global_position) < 0.1, "Bot stores last confirmed enemy position")
	memory_bot.has_defuse_kit = true
	_check(memory_bot._has_enough_defuse_time(5.7), "Defuse-kit bot accepts a safe 5s fuse window")
	_check(not memory_bot._has_enough_defuse_time(5.6), "Defuse-kit bot rejects an unsafe fuse window")
	memory_bot.has_defuse_kit = false
	_check(memory_bot._has_enough_defuse_time(10.7), "No-kit bot accepts a safe 10s fuse window")
	_check(not memory_bot._has_enough_defuse_time(10.6), "No-kit bot rejects an unsafe fuse window")
	memory_bot.global_position = Vector3.ZERO
	cover_bot.global_position = Vector3(1.0, 0.0, 0.0)
	_check(not memory_bot._is_nearest_defender_to_bomb([memory_bot, cover_bot], Vector3(2.0, 0.0, 0.0)), "Farther defender leaves defuse to nearer teammate")
	cover_bot.global_position = Vector3(5.0, 0.0, 0.0)
	_check(memory_bot._is_nearest_defender_to_bomb([memory_bot, cover_bot], Vector3(2.0, 0.0, 0.0)), "Nearest defender takes the defuse role")
	memory_bot.free()
	enemy_bot.free()
	cover_bot.free()

	# Simultaneous use touches must not cancel a defuse until both are released.
	var touch_manager := MatchManager.new()
	var touch_player := PlayerController.new()
	touch_player.team = 0
	touch_player._defusing = true
	touch_manager.player = touch_player
	touch_manager.state = "LIVE"
	touch_manager.bomb_planted = true
	touch_manager.attacking_team = 1
	touch_manager.defusing = true
	touch_manager.defuse_team = 0
	root.add_child(touch_manager)
	touch_manager.add_to_group("match_manager")
	root.add_child(touch_player)
	var touch_probe := TouchControls.new()
	touch_probe.player = touch_player
	root.add_child(touch_probe)
	touch_probe._btn_touches[1] = "use"
	touch_probe._btn_touches[2] = "use"
	touch_probe._btn_touches.erase(1)
	touch_probe._handle_btn("use", false)
	_check(bool(touch_manager.defusing), "First released use touch does not cancel a second held use touch")
	touch_probe._btn_touches.erase(2)
	touch_probe._handle_btn("use", false)
	_check(not bool(touch_manager.defusing), "Final use touch release cancels defuse")
	touch_probe.queue_free()
	touch_player.queue_free()
	touch_manager.queue_free()
	await process_frame

	# Weapons, icons, and SFX
	var weapons: Dictionary = wdb.get("WEAPONS") as Dictionary
	var sound_paths: Dictionary = audio.get("SOUND_PATHS") as Dictionary
	for wid in weapons:
		var w: Dictionary = weapons[wid] as Dictionary
		_check(ResourceLoader.exists(str(w["model"])), "Weapon GLB exists: " + str(wid))
		_check(ResourceLoader.exists(str(w["icon"])), "Weapon SVG exists: " + str(wid))
		_check(sound_paths.has(str(w["sfx"])), "Weapon SFX registered: " + str(wid))

	# CS2 PBR operator rigs (18 bones + textures)
	_check_rig("res://assets/characters/alpha_swat.glb", "Alpha SAS")
	_check_rig("res://assets/characters/bravo_soldier.glb", "Bravo Phoenix")

	# Deleted procedural maps must stay removed
	for old_scr in DELETED_MAP_SCRIPTS:
		_check(not FileAccess.file_exists(old_scr), "Deleted procedural map absent: " + old_scr)

	# Current shared props & all 7 imported maps
	for p in EXPECTED_PROPS:
		_check(ResourceLoader.exists("res://assets/props/%s.glb" % p), "Prop GLB exists: " + p)
	for mid in ALL_MAPS:
		_check(ResourceLoader.exists("res://assets/maps/%s.glb" % mid), "Map GLB exists: " + mid)
		_check(FileAccess.file_exists("res://assets/maps/%s_radar.json" % mid), "Map radar JSON exists: " + mid)
		_check(ResourceLoader.exists("res://assets/ui/map_%s.jpg" % mid), "Map preview JPG exists: " + mid)

	# Mode-map categorization
	_check((pd.call("get_maps_for_mode", "5v5") as Array).size() == 4, "5v5 has 4 maps")
	_check((pd.call("get_maps_for_mode", "2v2") as Array).size() == 2, "2v2 has 2 maps")
	_check((pd.call("get_maps_for_mode", "tdm") as Array).size() == 5, "tdm has 5 maps")
	_check((pd.call("get_maps_for_mode", "training") as Array).size() == 1, "training has 1 map")

	await _check_c4_assets()

	# Main Menu boot
	var menu_ps: PackedScene = ResourceLoader.load("res://scenes/main_menu.tscn") as PackedScene
	_check(menu_ps != null, "Main menu scene loads")
	if menu_ps != null:
		var m: Node = menu_ps.instantiate()
		root.add_child(m)
		await process_frame
		await process_frame
		m.queue_free()
		await process_frame

	# 5v5 Match on Sandstone: TEAM_SELECT -> T (1) -> plant -> CT (0) -> buy/helmet/HUD
	pd.set("selected_mode", "5v5")
	pd.set("selected_map", "sandstone")
	var match_ps: PackedScene = ResourceLoader.load("res://scenes/match.tscn") as PackedScene
	_check(match_ps != null, "Match scene loads")
	if match_ps != null:
		var ms: Node = match_ps.instantiate()
		root.add_child(ms)
		for _i in range(6):
			await process_frame
		await physics_frame
		await physics_frame
		var mm: Node = get_first_node_in_group("match_manager")
		_check(mm != null, "MatchManager active on sandstone")
		if mm != null:
			_check(str(mm.get("state")) == "TEAM_SELECT", "5v5 starts in TEAM_SELECT")
			if is_instance_valid(mm.get("map_node")):
				_check_map_spawn_points(mm.get("map_node") as MapBuilder, "sandstone")
			var player: Node = mm.get("player") as Node
			var map_node: Node = mm.get("map_node") as Node
			_check(is_instance_valid(player), "Local player spawned")
			_check(map_node != null and (map_node.get("radar_walls") as Array).size() > 50, "Sandstone radar walls > 50")

			# Choose T • PHOENIX (1)
			mm.call("select_player_team", 1)
			await process_frame
			var bots_t: Array = mm.get("bots") as Array
			_check(str(mm.get("state")) == "BUY", "After T pick state is BUY")
			_check(int(player.get("team")) == 1, "Player switched to T (team 1)")
			_check(bots_t.size() == 9, "5v5 spawned 9 bots for T pick (got %d)" % bots_t.size())
			_check(_count_team_members(mm, 0) == 5 and _count_team_members(mm, 1) == 5, "Strict 5v5 balance after T pick")
			_check(str(player.call("active_weapon_id")) == "glock_18", "T pistol round equips glock_18")
			_check(mm.get("bomb_carrier") == player, "Player carries C4 as T")
			var ppos: Vector3 = (player as Node3D).global_position
			_check(ppos.x > 25.0 and ppos.z > 12.0, "T spawns in Sandstone SE courtyard (got %s)" % str(ppos))

			# Bomb plant snaps to floor
			mm.set("state", "LIVE")
			var site_a: Vector3 = map_node.get("site_a") as Vector3
			_check(bool(mm.call("plant_bomb", 1, site_a)), "Bomb planted on site A")
			_check(bool(mm.get("bomb_planted")), "Bomb planted flag true")
			var bpos: Vector3 = mm.get("bomb_pos") as Vector3
			_check(absf(bpos.y - site_a.y) < 0.35, "Planted C4 snapped to floor (dy=%.2f)" % absf(bpos.y - site_a.y))
			_check(bool(mm.call("begin_defuse", 0, true)), "Defuse started with kit")
			mm.call("cancel_defuse", 0)

			# Switch to CT • SAS (0)
			mm.call("select_player_team", 0)
			await process_frame
			var bots_ct: Array = mm.get("bots") as Array
			_check(int(player.get("team")) == 0, "Player switched to CT (team 0)")
			_check(bots_ct.size() == 9, "5v5 spawned 9 bots for CT pick (got %d)" % bots_ct.size())
			_check(_count_team_members(mm, 0) == 5 and _count_team_members(mm, 1) == 5, "Strict 5v5 balance after CT pick")
			var carrier: Node = mm.get("bomb_carrier") as Node
			_check(carrier is CombatBot and int(carrier.get("team")) == 1, "T bot carries C4 when player is CT")
			if not bots_ct.is_empty():
				var b0: Node = bots_ct[0] as Node
				_check(b0.has_method("get_headshot_height"), "Bot exposes get_headshot_height()")
				var hs_h: float = float(b0.call("get_headshot_height"))
				_check(hs_h >= 0.9 and hs_h <= 1.45, "Bot headshot height in bounds: %.2f" % hs_h)

			# Buy, armor absorption, spray
			mm.set("money", 5000)
			_check(bool(mm.call("buy_weapon", "ak47")), "Bought AK-47 during buy phase")
			_check(str(player.call("active_weapon_id")) == "ak47", "Player equipped AK-47")
			_check(bool(mm.call("buy_gear", "vesthelm")), "Bought armor + helmet")
			_check(bool(player.get("has_helmet")) and int(player.get("armor")) == 100, "Player armor + helmet applied")
			_check(bool(mm.call("buy_gear", "he_grenade")), "Bought HE grenade")
			var hp_before: int = int(player.get("health"))
			player.call("apply_damage", 40, 1, null, true, "ak47")
			var hp_after: int = int(player.get("health"))
			_check(hp_after < hp_before and hp_after > 75, "Helmet absorbed headshot damage (hp=%d)" % hp_after)
			var sp: Vector2 = wdb.call("get_spray_offset", "ak47", 5) as Vector2
			_check(sp.y > 1.0, "AK-47 spray rises vertically")

			# Competitive dead players retain purchased equipment into the next normal round.
			mm.set("round_num", 2)
			player.set("health", 0)
			mm.call("_begin_round", false, false)
			_check(str(player.call("active_weapon_id")) == "ak47", "Dead player keeps primary weapon between normal rounds")
			_check(int(player.get("armor")) > 0 and bool(player.get("has_helmet")), "Dead player keeps purchased armor and helmet")
			_check(int((player.get("grenades") as Dictionary).get("he_grenade", 0)) == 1, "Dead player keeps purchased grenade")

			# HUD slot strip non-inflation check
			var max_slot_h: float = 0.0
			for ch in ms.find_children("*", "Control", true, false):
				var btns_var: Variant = ch.get("_slot_btns")
				if btns_var is Dictionary:
					var btns: Dictionary = btns_var as Dictionary
					for k in btns:
						var btn: Button = btns[k] as Button
						if btn != null:
							max_slot_h = maxf(max_slot_h, btn.get_combined_minimum_size().y)
			_check(max_slot_h > 0.0 and max_slot_h <= 64.0, "HUD slot strip min height <= 64px (got %.1f)" % max_slot_h)
		var buy_panel_centered: bool = false
		for ch in ms.find_children("*", "Control", true, false):
			var panel_var: Variant = ch.get("_buy_panel")
			if panel_var is PanelContainer:
				var bp: PanelContainer = panel_var as PanelContainer
				buy_panel_centered = is_equal_approx(bp.anchor_left, 0.5) and is_equal_approx(bp.anchor_right, 0.5) and is_equal_approx(bp.anchor_top, 0.5) and is_equal_approx(bp.anchor_bottom, 0.5)
				break
		_check(buy_panel_centered, "In-match buy market remains anchored to screen center")
		ms.queue_free()
		await process_frame

		# 2v2 Match on Dust2 Short (auto-balance + single site)
		pd.set("selected_mode", "2v2")
		pd.set("selected_map", "dust2_short")
		var ms2: Node = match_ps.instantiate()
		root.add_child(ms2)
		for _i in range(5):
			await process_frame
		await physics_frame
		await physics_frame
		var mm2: Node = get_first_node_in_group("match_manager")
		_check(mm2 != null and str(mm2.get("state")) == "TEAM_SELECT", "2v2 starts in TEAM_SELECT")
		if mm2 != null:
			mm2.call("select_player_team", -1)
			await process_frame
			var map2: Node = mm2.get("map_node") as Node
			_check((mm2.get("bots") as Array).size() == 3, "2v2 spawned 3 bots")
			_check(_count_team_members(mm2, 0) == 2 and _count_team_members(mm2, 1) == 2, "Strict 2v2 auto-balance")
			if map2 != null:
				_check_map_spawn_points(map2 as MapBuilder, "dust2_short")
			_check(map2 != null and bool(map2.get("single_site")), "dust2_short single_site true")
			_check(map2 != null and (map2.call("get_bombsite_positions") as Dictionary).size() == 1, "dust2_short has 1 bombsite")
		ms2.queue_free()
		await process_frame

		# Stornig 2v2 — regression for the old CT container spawn.
		pd.set("selected_mode", "2v2")
		pd.set("selected_map", "stornig")
		var ms_stornig: Node = match_ps.instantiate()
		root.add_child(ms_stornig)
		for _i in range(5):
			await process_frame
		await physics_frame
		await physics_frame
		var mm_stornig: Node = get_first_node_in_group("match_manager")
		_check(mm_stornig != null and str(mm_stornig.get("state")) == "TEAM_SELECT", "Stornig 2v2 starts in TEAM_SELECT")
		if mm_stornig != null:
			mm_stornig.call("select_player_team", 0)
			await process_frame
			await physics_frame
			var stornig_map: Node = mm_stornig.get("map_node") as Node
			var stornig_player: Node3D = mm_stornig.get("player") as Node3D
			_check(stornig_map != null, "Stornig map loaded in 2v2")
			_check(_count_team_members(mm_stornig, 0) == 2 and _count_team_members(mm_stornig, 1) == 2, "Stornig 2v2 team balance")
			if stornig_map != null:
				_check_map_spawn_points(stornig_map as MapBuilder, "stornig 2v2")
			if stornig_map != null and is_instance_valid(stornig_player):
				_check(bool(stornig_map.call("_spawn_has_clearance", stornig_player.global_position - Vector3.UP * 0.08)), "Stornig player spawn has standing clearance")
				_check(Vector2(stornig_player.global_position.x - 3.5, stornig_player.global_position.z + 31.5).length() <= 3.0, "Stornig CT player no longer spawns inside the container")
		ms_stornig.queue_free()
		await process_frame

		# Training mode on Polygon
		pd.set("selected_mode", "training")
		pd.set("selected_map", "polygon")
		var ms3: Node = match_ps.instantiate()
		root.add_child(ms3)
		for _i in range(5):
			await process_frame
		var mm3: Node = get_first_node_in_group("match_manager")
		_check(mm3 != null, "MatchManager active on polygon training")
		if mm3 != null:
			if is_instance_valid(mm3.get("map_node")):
				_check_map_spawn_points(mm3.get("map_node") as MapBuilder, "polygon")
			_check(str(mm3.get("state")) == "LIVE", "Training skips TEAM_SELECT straight to LIVE")
			_check(int(mm3.get("money")) == 16000, "Training starts with $16000")
			_check(bool(mm3.call("buy_weapon", "awp")), "Training allows buying AWP")
			_check(int(mm3.get("money")) == 16000, "Training keeps $16000 locked")
			var t_bots: Array = mm3.get("bots") as Array
			_check(t_bots.size() == 5, "Training spawns 5 targets")
			if not t_bots.is_empty():
				_check(bool((t_bots[0] as Node).get("passive_target")), "Training bots are passive targets")
		ms3.queue_free()
		await process_frame

	# Verify remaining 4 imported maps instantiate with radar walls + NavMesh polygons
	await _check_imported_map("sakura", 20)
	await _check_imported_map("office", 20)
	await _check_imported_map("nuke", 20)
	await _check_imported_map("stornig", 20)

	# Automated stair-climbing verification (zero jump)
	await _check_stair_climbing()

	if _fails > 0:
		push_error("Smoke tests finished with %d failure(s) out of %d checks." % [_fails, _checks])
		quit(1)
	else:
		print("SMOKE_OK: checks=%d weapons=%d rigs=2 maps=%d (0 failures)" % [_checks, weapons.size(), ALL_MAPS.size()])
		quit(0)
