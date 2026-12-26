extends SceneTree
## Quiet-pass headless smoke test for Strike Flame assets, CS2 rigs, all 4 maps, gameplay, and HUD.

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
	"dust2_minaret", "inferno_fountain", "vertigo_crane",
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

func _check_map_node(script_path: String, label: String, min_walls: int) -> void:
	var scr: Script = load(script_path) as Script
	_check(scr != null, label + " script loads")
	if scr == null:
		return
	var m: Node = scr.new() as Node
	root.add_child(m)
	await process_frame
	var walls_var: Variant = m.get("radar_walls")
	var wall_count: int = (walls_var as Array).size() if walls_var is Array else 0
	_check(wall_count >= min_walls, label + " radar walls >= %d (got %d)" % [min_walls, wall_count])
	var callout: String = str(m.call("get_callout_name", Vector3.ZERO))
	_check(not callout.is_empty(), label + " callout non-empty")
	m.queue_free()
	await process_frame

func _run() -> void:
	var wdb: Node = root.get_node_or_null("WeaponDB")
	var audio: Node = root.get_node_or_null("AudioManager")
	var gs: Node = root.get_node_or_null("GameSettings")
	var pd: Node = root.get_node_or_null("ProfileData")
	_check(wdb != null and audio != null and gs != null and pd != null, "All 4 autoloads registered")
	if wdb == null or audio == null or gs == null or pd == null:
		quit(1)
		return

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

	# Current props & Sandstone assets
	for p in EXPECTED_PROPS:
		_check(ResourceLoader.exists("res://assets/props/%s.glb" % p), "Prop GLB exists: " + p)
	_check(ResourceLoader.exists("res://assets/maps/sandstone.glb"), "Sandstone GLB exists")
	_check(FileAccess.file_exists("res://assets/maps/sandstone_radar.json"), "Sandstone radar JSON exists")
	_check(ResourceLoader.exists("res://assets/ui/map_sandstone.jpg"), "Sandstone preview JPG exists")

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

	# 5v5 Match on default Sandstone map + HUD non-inflation check
	pd.set("selected_mode", "5v5")
	pd.set("selected_map", "sandstone")
	var match_ps: PackedScene = ResourceLoader.load("res://scenes/match.tscn") as PackedScene
	_check(match_ps != null, "Match scene loads")
	if match_ps != null:
		var ms: Node = match_ps.instantiate()
		root.add_child(ms)
		for _i in range(6):
			await process_frame
		var mm: Node = get_first_node_in_group("match_manager")
		_check(mm != null, "MatchManager active on sandstone")
		if mm != null:
			var player: Node = mm.get("player") as Node
			var bots: Array = mm.get("bots") as Array
			var map_node: Node = mm.get("map_node") as Node
			_check(is_instance_valid(player), "Local player spawned")
			_check(bots.size() == 9, "5v5 spawned 9 bots (got %d)" % bots.size())
			_check(map_node != null and (map_node.get("radar_walls") as Array).size() > 50, "Sandstone radar walls > 50")
			if not bots.is_empty():
				var b0: Node = bots[0] as Node
				_check(b0.has_method("get_headshot_height"), "Bot exposes get_headshot_height()")
				if b0.has_method("get_headshot_height"):
					var hs_h: float = float(b0.call("get_headshot_height"))
					_check(hs_h >= 0.9 and hs_h <= 1.45, "Bot headshot height in bounds: %.2f" % hs_h)
				var enemy_bot: CombatBot = null
				for candidate in bots:
					if (candidate as CombatBot).team != b0.team:
						enemy_bot = candidate as CombatBot
						break
				if enemy_bot != null:
					b0.apply_damage(1, enemy_bot.team, enemy_bot, false, "ak47")
					_check(float(b0.call("get_target_memory_remaining")) > 5.0, "Bot remembers the attacker after taking damage")
					var remembered: Vector3 = b0.call("get_last_known_target_position")
					_check(remembered.distance_to(enemy_bot.global_position) < 0.1, "Bot stores last confirmed enemy position")
			# Buy & gear checks
			mm.set("money", 5000)
			_check(bool(mm.call("buy_weapon", "ak47")), "Bought AK-47 during buy phase")
			_check(str(player.call("active_weapon_id")) == "ak47", "Player equipped AK-47")
			_check(bool(mm.call("buy_gear", "vesthelm")), "Bought armor + helmet")
			_check(bool(player.get("has_helmet")) and int(player.get("armor")) == 100, "Player armor + helmet applied")
			_check(bool(mm.call("buy_gear", "he_grenade")), "Bought HE grenade")
			# Helmet headshot damage absorption & spray check
			var hp_before: int = int(player.get("health"))
			player.call("apply_damage", 40, 1, null, true, "ak47")
			var hp_after: int = int(player.get("health"))
			_check(hp_after < hp_before and hp_after > 75, "Helmet absorbed headshot damage (hp=%d)" % hp_after)
			var sp: Vector2 = wdb.call("get_spray_offset", "ak47", 5) as Vector2
			_check(sp.y > 1.0, "AK-47 spray rises vertically")
			# Bomb plant & defuse
			mm.set("state", "LIVE")
			_check(bool(mm.call("plant_bomb", 1, map_node.get("site_a"))), "Bomb planted on site A")
			_check(bool(mm.get("bomb_planted")), "Bomb planted flag true")
			_check(bool(mm.call("begin_defuse", 0, true)), "Defuse started with kit")
			mm.call("cancel_defuse", 0)
			# Verify HUD slot buttons do not inflate past 64px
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
		ms.queue_free()
		await process_frame

		# 2v2 Match on Dust 2
		pd.set("selected_mode", "2v2")
		pd.set("selected_map", "dust2")
		var ms2: Node = match_ps.instantiate()
		root.add_child(ms2)
		for _i in range(5):
			await process_frame
		var mm2: Node = get_first_node_in_group("match_manager")
		var map2: Node = mm2.get("map_node") as Node if mm2 != null else null
		_check(mm2 != null and (mm2.get("bots") as Array).size() == 3, "2v2 Dust 2 spawned 3 bots")
		_check(map2 != null and (map2.get("radar_walls") as Array).size() > 20, "Dust 2 radar walls > 20")
		ms2.queue_free()
		await process_frame

	# Verify Inferno & Vertigo maps
	await _check_map_node("res://scripts/maps/inferno_map.gd", "Inferno", 20)
	await _check_map_node("res://scripts/maps/vertigo_map.gd", "Vertigo", 15)

	if _fails > 0:
		push_error("Smoke tests finished with %d failure(s) out of %d checks." % [_fails, _checks])
		quit(1)
	else:
		print("SMOKE_OK: checks=%d weapons=%d rigs=2 maps=4 (0 failures)" % [_checks, weapons.size()])
		quit(0)
