extends Node
class_name MatchManager
## Orchestrates complete CS2 / Standoff 2 offline matches:
## - 5v5 Rekabetçi (MR12 Defuse, economy, buy timer, half-time swap, C4)
## - 2v2 Yoldaş (MR8 Single-Site Defuse)
## - Takım Ölüm Maçı (TDM — first to 30 kills, instant respawn)
## - Antrenman Poligonu (Training — unlimited cash, passive respawning targets)
## Includes strict equal-team Team Selection (CT • SAS vs T • PHOENIX vs Auto).

signal hud_updated(state: Dictionary)
signal killfeed_event(killer_name: String, killer_team: int, victim_name: String, victim_team: int, weapon_id: String, is_headshot: bool)
signal round_banner(title: String, subtitle: String, color: Color)
signal combat_callout(title: String, subtitle: String, count: int, color: Color)
signal match_over(won: bool, score_a: int, score_b: int)
signal loading_progress_changed(progress: float, status: String)

var mode := "5v5"
var map_id: String = "sandstone"
var state := "TEAM_SELECT" # "TEAM_SELECT", "BUY", "LIVE", "ROUND_END", "MATCH_END"
var round_num := 1
var score_alpha := 0
var score_bravo := 0
var money := 800
var attacking_team := 1 # Bravo (T) attacks first half
var per_team_size: int = 5
var timer := 10.0
var bomb_planted := false
var bomb_pos := Vector3.ZERO
var bomb_timer := 40.0
var bomb_carrier: Node = null
var bomb_dropped := false
var dropped_bomb_pos := Vector3.ZERO
var dropped_bomb_node: Node3D = null
var defusing := false
var defuse_team := -1
var defuse_progress := 0.0
var defuse_duration := 10.0

var player: PlayerController
var map_node: MapBuilder
var fx_pool: FXPool
var bots: Array[CombatBot] = []
var bomb_entity: BombEntity
var stats := {} # actor_name -> {team, kills, deaths, hs}
var _loss_streak: int = 0
var _hud_emit_timer: float = 0.0
var _round_player_kills: int = 0
var _player_clutch_start_enemies: int = 0
var _clutch_announced: bool = false
var _last_bought_loadout: Dictionary = {}
var _bought_this_round_gen: int = -1
var last_kill_tags: Array[String] = []
var _match_cr_earned: int = 0
var _last_radio_msec: int = 0
var last_killer_info: Dictionary = {} # {name, weapon, is_hs, hp_left}
var _initial_team_picked: bool = false
var _bomb_planted_this_round: bool = false
var planting: bool = false
var plant_team: int = -1
var plant_progress: float = 0.0
var plant_duration: float = 3.2
var planted_site: String = ""
var _plant_pos: Vector3 = Vector3.ZERO
var _plant_actor: Node = null
var _defuse_actor: Node = null
var overtime_level: int = 0
var _team_loss_streak: Array[int] = [0, 0]
var _round_dmg: Dictionary = {} # victim_name -> {attacker_name: int}
var _round_hits: Dictionary = {} # victim_name -> {attacker_name: int}
var _round_kills: Dictionary = {} # actor_name -> int
var _round_assists: Dictionary = {} # actor_name -> int
var _round_planter_name: String = ""
var _round_defuser_name: String = ""
var _round_generation: int = 0
var last_round_mvp: Dictionary = {} # {name, reason, team}

const ARMS_RACE_LADDER: Array[String] = ["mp9", "p90", "nova", "famas", "m4a4", "m4a1_s", "ak47", "ssg08", "awp", "desert_eagle", "usp_s", "glock_18", "knife"]
var training_drill: String = "free" # "free", "timed_30", "timed_60", "hs_only"
var training_drill_active: bool = false
var training_drill_timer: float = 0.0
var training_drill_kills: int = 0
var training_drill_hs: int = 0
var training_moving_targets: bool = true
var _arms_race_lvl: Dictionary = {} # actor_name -> tier index (0..12)
var _arms_race_sub: Dictionary = {} # actor_name -> kills on current tier
var _prewarmed_resources: Array[Resource] = []
var _match_ready: bool = false
var _c4_tension_started: bool = false

func _ready() -> void:
	add_to_group("match_manager")

func _exit_tree() -> void:
	_prewarmed_resources.clear()
	if is_instance_valid(AudioManager):
		AudioManager.stop_ambience(0.2)
		AudioManager.stop_music(0.2)
		AudioManager.stop_all_3d()

func start_training_drill(drill_id: String) -> void:
	if mode != "training":
		return
	var chosen: String = drill_id if drill_id in ["free", "timed_30", "timed_60", "hs_only"] else "free"
	training_drill = chosen
	training_drill_kills = 0
	training_drill_hs = 0
	training_drill_timer = 30.0 if (chosen == "timed_30" or chosen == "hs_only") else (60.0 if chosen == "timed_60" else 0.0)
	training_drill_active = (chosen != "free")
	var tsp: Array[Vector3] = []
	if is_instance_valid(map_node):
		tsp = map_node.get_spawns(1, 6)
	for b in bots:
		if not is_instance_valid(b):
			continue
		b.hs_only_target = (chosen == "hs_only")
		b.stationary_target = not training_moving_targets
		if not tsp.is_empty():
			b.reset_bot(tsp[b.squad_slot % tsp.size()], map_node.bravo_yaw, "usp_s")
	var title: String = "SERBEST POLİGON"
	var sub: String = "Hedefleri dilediğin gibi çalış"
	var col: Color = Color("#3cd3e6")
	match chosen:
		"timed_30":
			title = "30s HIZLI HEDEF EGZERSİZİ"
			sub = "30 saniyede en fazla hedefi vur!"
			col = Color("#ffcf56")
		"timed_60":
			title = "60s DAYANIKLILIK EGZERSİZİ"
			sub = "60 saniye boyunca temponu koru!"
			col = Color("#3de89a")
		"hs_only":
			title = "SADECE KAFA VURUŞU (30s)"
			sub = "Gövde atışları sayılmaz • HS çalış!"
			col = Color("#ff6b57")
	round_banner.emit(title, sub, col)
	_emit_hud()

func set_training_moving(moving: bool) -> void:
	training_moving_targets = moving
	for b in bots:
		if is_instance_valid(b):
			b.stationary_target = not moving
	_emit_hud()

func get_arms_race_weapon(lvl: int) -> String:
	return ARMS_RACE_LADDER[clampi(lvl, 0, ARMS_RACE_LADDER.size() - 1)]

func get_arms_race_kills_needed(lvl: int) -> int:
	return 1 if lvl >= ARMS_RACE_LADDER.size() - 1 else 2

func _init_arms_race_roster() -> void:
	_arms_race_lvl.clear()
	_arms_race_sub.clear()
	_arms_race_lvl["SEN"] = 0
	_arms_race_sub["SEN"] = 0
	for b in bots:
		if is_instance_valid(b):
			_arms_race_lvl[b.bot_name] = 0
			_arms_race_sub[b.bot_name] = 0

func _sync_arms_race_scores() -> void:
	var max_a: int = 0
	var max_b: int = 0
	if is_instance_valid(player):
		var pl_l: int = int(_arms_race_lvl.get("SEN", 0))
		if player.team == 0:
			max_a = maxi(max_a, pl_l)
		else:
			max_b = maxi(max_b, pl_l)
	for b in bots:
		if is_instance_valid(b):
			var bl: int = int(_arms_race_lvl.get(b.bot_name, 0))
			if b.team == 0:
				max_a = maxi(max_a, bl)
			else:
				max_b = maxi(max_b, bl)
	score_alpha = mini(max_a, ARMS_RACE_LADDER.size())
	score_bravo = mini(max_b, ARMS_RACE_LADDER.size())

func broadcast_sound(pos: Vector3, radius: float, source_team: int, source: Node3D = null) -> void:
	for b in bots:
		if is_instance_valid(b) and b.is_alive():
			b.notify_sound(pos, radius, source_team, source)

func _team_avg_bot_money(team_i: int) -> int:
	var total: int = 0
	var count: int = 0
	if is_instance_valid(player) and player.team == team_i:
		total += money
		count += 1
	for b in bots:
		if is_instance_valid(b) and b.team == team_i:
			total += b.bot_money
			count += 1
	return (total / count) if count > 0 else 800

func _plan_bot_buy(b: CombatBot, is_pistol_round: bool, keep_gear: bool, team_avg_cash: int, team_has_awp: bool) -> Dictionary:
	var starter: String = "glock_18" if b.team == attacking_team else "usp_s"
	var cfg: Dictionary = {"weapon": starter, "armor": 0, "has_helmet": false, "has_defuse_kit": false, "has_nade": false}
	if is_pistol_round:
		if b.team != attacking_team and b.squad_slot == 0 and b.bot_money >= 400:
			b.bot_money -= 400
			cfg["has_defuse_kit"] = true
			if b.bot_money >= 300:
				b.bot_money -= 300
				cfg["has_nade"] = true
		elif b.bot_money >= 650:
			b.bot_money -= 650
			cfg["armor"] = 100
		return cfg

	if keep_gear and b.survived_last_round and WeaponDB.get_weapon_tier(b.weapon_id) >= 4:
		cfg["weapon"] = b.weapon_id
		cfg["armor"] = b.armor
		cfg["has_helmet"] = b.has_helmet
		cfg["has_defuse_kit"] = b.has_defuse_kit
		if int(cfg["armor"]) < 65 and b.bot_money >= 650:
			b.bot_money -= 650
			cfg["armor"] = 100
		if not bool(cfg["has_helmet"]) and int(cfg["armor"]) > 0 and b.bot_money >= 350:
			b.bot_money -= 350
			cfg["has_helmet"] = true
		if b.team != attacking_team and not bool(cfg["has_defuse_kit"]) and b.bot_money >= 400:
			b.bot_money -= 400
			cfg["has_defuse_kit"] = true
		if b.bot_money >= 300:
			b.bot_money -= 300
			cfg["has_nade"] = true
		return cfg

	if b.bot_money >= 3700:
		b.bot_money -= 1000
		cfg["armor"] = 100
		cfg["has_helmet"] = true
		var chosen: String = starter
		if (not team_has_awp) and b.bot_money >= 4750 and (b.squad_slot % 3 == 2):
			chosen = "awp"
			b.bot_money -= int(WeaponDB.get_weapon("awp").get("price", 4750))
		else:
			var rifles: Array[String] = []
			if b.team != attacking_team:
				rifles.assign(["m4a1_s", "m4a4", "famas"])
			else:
				rifles.assign(["ak47", "p90"])
			var affordable: Array[String] = []
			for wid in rifles:
				var p: int = int(WeaponDB.get_weapon(wid).get("price", 99999))
				if b.bot_money >= p:
					affordable.append(wid)
			if not affordable.is_empty():
				chosen = affordable[randi() % affordable.size()]
				b.bot_money -= int(WeaponDB.get_weapon(chosen).get("price", 0))
		cfg["weapon"] = chosen
		if b.team != attacking_team and b.bot_money >= 400:
			b.bot_money -= 400
			cfg["has_defuse_kit"] = true
		if b.bot_money >= 300:
			b.bot_money -= 300
			cfg["has_nade"] = true
		return cfg

	if b.bot_money >= 2000 and (team_avg_cash >= 2400 or overtime_level > 0 or round_num == _half_round()):
		b.bot_money -= 650
		cfg["armor"] = 100
		var mids: Array[String] = ["famas", "mp9", "p90", "nova", "ssg08"]
		var aff_m: Array[String] = []
		for wid in mids:
			var pm: int = int(WeaponDB.get_weapon(wid).get("price", 99999))
			if b.bot_money >= pm:
				aff_m.append(wid)
		if not aff_m.is_empty():
			var cm: String = aff_m[randi() % aff_m.size()]
			b.bot_money -= int(WeaponDB.get_weapon(cm).get("price", 0))
			cfg["weapon"] = cm
		if b.bot_money >= 300:
			b.bot_money -= 300
			cfg["has_nade"] = true
		return cfg

	# Eco / save round: preserve cash for full-buy next round.
	if b.bot_money >= 2200:
		var dp: int = int(WeaponDB.get_weapon("desert_eagle").get("price", 700))
		b.bot_money -= dp
		cfg["weapon"] = "desert_eagle"
	return cfg

func _actor_name(n: Node) -> String:
	if not is_instance_valid(n):
		return ""
	if n == player:
		return "SEN"
	if n is CombatBot:
		return (n as CombatBot).bot_name
	return ""

func record_damage(attacker: Node, victim: Node, amount: int) -> void:
	if state != "LIVE" or amount <= 0 or not is_instance_valid(attacker) or not is_instance_valid(victim) or attacker == victim:
		return
	var a_nm: String = _actor_name(attacker)
	var v_nm: String = _actor_name(victim)
	if a_nm.is_empty() or v_nm.is_empty():
		return
	if not _round_dmg.has(v_nm):
		_round_dmg[v_nm] = {}
	if not _round_hits.has(v_nm):
		_round_hits[v_nm] = {}
	var dm: Dictionary = _round_dmg[v_nm] as Dictionary
	var hm: Dictionary = _round_hits[v_nm] as Dictionary
	dm[a_nm] = int(dm.get(a_nm, 0)) + amount
	hm[a_nm] = int(hm.get(a_nm, 0)) + 1

func get_player_damage_report() -> Dictionary:
	var given: Array[Dictionary] = []
	var taken: Array[Dictionary] = []
	for v_raw in _round_dmg:
		var v_nm: String = str(v_raw)
		var dm: Dictionary = _round_dmg[v_raw] as Dictionary
		if v_nm != "SEN" and dm.has("SEN"):
			var hm_g: Dictionary = _round_hits.get(v_nm, {}) as Dictionary
			given.append({"name": v_nm, "dmg": int(dm["SEN"]), "hits": int(hm_g.get("SEN", 0))})
	var my_dm: Dictionary = _round_dmg.get("SEN", {}) as Dictionary
	var my_hm: Dictionary = _round_hits.get("SEN", {}) as Dictionary
	for a_raw in my_dm:
		var a_nm: String = str(a_raw)
		taken.append({"name": a_nm, "dmg": int(my_dm[a_raw]), "hits": int(my_hm.get(a_nm, 0))})
	var sort_dmg := func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["dmg"]) > int(b["dmg"])
	given.sort_custom(sort_dmg)
	taken.sort_custom(sort_dmg)
	return {"given": given, "taken": taken}

static func get_match_warmup_paths(selected_map: String) -> Array[String]:
	var safe_map: String = selected_map if selected_map in ["sandstone", "sakura", "dust2_short", "stornig", "polygon"] else "sandstone"
	var paths: Array[String] = [
		"res://assets/maps/%s.glb" % safe_map,
		"res://assets/characters/alpha_swat.glb",
		"res://assets/characters/bravo_soldier.glb",
		"res://assets/characters/fps_arms_ct.glb",
		"res://assets/characters/fps_arms_t.glb",
		"res://assets/weapons/ak47.glb",
		"res://assets/weapons/m4a1_s.glb",
		"res://assets/weapons/m4a4.glb",
		"res://assets/weapons/famas.glb",
		"res://assets/weapons/awp.glb",
		"res://assets/weapons/ssg08.glb",
		"res://assets/weapons/mp9.glb",
		"res://assets/weapons/p90.glb",
		"res://assets/weapons/nova.glb",
		"res://assets/weapons/desert_eagle.glb",
		"res://assets/weapons/usp_s.glb",
		"res://assets/weapons/glock_18.glb",
		"res://assets/weapons/knife.glb",
		"res://assets/weapons/c4.glb",
		"res://assets/weapons/grenade.glb",
	]
	return paths

func _warm_match_resources() -> void:
	_prewarmed_resources.clear()
	var warm_paths: Array[String] = get_match_warmup_paths(map_id)
	var total_count: int = warm_paths.size()
	var completed_count: int = 0
	loading_progress_changed.emit(4.0, "HARİTA VE MODEL KAYNAKLARI HAZIRLANIYOR...")
	var slice_start_ms: int = Time.get_ticks_msec()
	for path in warm_paths:
		if not ResourceLoader.exists(path):
			push_warning("MatchManager: warmup asset missing; regular loading will continue: " + path)
			completed_count += 1
			continue
		var warmed_resource: Resource = ResourceLoader.load(path, "PackedScene")
		if warmed_resource != null:
			_prewarmed_resources.append(warmed_resource)
		else:
			push_warning("MatchManager: warmup returned an empty resource: " + path)
		completed_count += 1
		var warm_progress: float = 4.0 + 32.0 * float(completed_count) / float(maxi(total_count, 1))
		loading_progress_changed.emit(warm_progress, "MODELLER HAZIRLANIYOR: %d/%d" % [completed_count, total_count])
		if is_inside_tree() and (completed_count % 2 == 0 or (Time.get_ticks_msec() - slice_start_ms) >= 12):
			await get_tree().process_frame
			slice_start_ms = Time.get_ticks_msec()
	loading_progress_changed.emit(38.0, "HARİTA OLUŞTURULUYOR...")

func start_match(selected_mode: String, selected_map: String) -> void:
	_match_ready = false
	_round_generation += 1
	overtime_level = 0
	_team_loss_streak = [0, 0]
	mode = selected_mode if selected_mode in ["5v5", "2v2", "tdm", "arms_race", "training"] else "5v5"
	training_drill = "free"
	training_drill_active = false
	training_drill_timer = 0.0
	training_drill_kills = 0
	training_drill_hs = 0
	training_moving_targets = true
	_arms_race_lvl.clear()
	_arms_race_sub.clear()
	_last_bought_loadout.clear()
	_bought_this_round_gen = -1
	last_kill_tags.clear()
	var allowed_maps: Array[String] = ProfileData.get_maps_for_mode(mode)
	map_id = selected_map if allowed_maps.has(selected_map) else allowed_maps[0]
	per_team_size = 2 if mode == "2v2" else 5
	round_num = 1
	score_alpha = 0
	score_bravo = 0
	attacking_team = 1
	_loss_streak = 0
	_initial_team_picked = false
	money = 16000 if (mode == "tdm" or mode == "training") else 800
	await _warm_match_resources()

	fx_pool = FXPool.new()
	get_parent().add_child(fx_pool)

	var prev_nav_iter: int = 0
	if get_parent() != null and get_parent().get_world_3d() != null:
		var pre_map: RID = get_parent().get_world_3d().navigation_map
		if pre_map.is_valid():
			prev_nav_iter = NavigationServer3D.map_get_iteration_id(pre_map)

	# Build selected user-provided GLB map
	if map_id == "sandstone":
		map_node = SandstoneMap.new()
	else:
		map_node = ImportedMap.new(map_id)
	get_parent().add_child(map_node)
	if is_instance_valid(AudioManager):
		AudioManager.stop_music(0.45)
		AudioManager.play_ambience(AudioManager.get_ambience_for_map(map_id), -18.0, 0.8)

	loading_progress_changed.emit(68.0, "OYUNCULAR VE NAVİGASYON HAZIRLANIYOR...")
	# Spawn local player
	player = PlayerController.new()
	player.team = 0
	get_parent().add_child(player)
	stats["SEN"] = {"team": 0, "kills": 0, "deaths": 0, "hs": 0, "assists": 0, "mvp": 0}

	await get_tree().process_frame
	# Navigation baking is synchronized by the physics server; wait until the
	# baked region advances past prev_nav_iter before spawning players or bots.
	var nav_map: RID = map_node.get_world_3d().navigation_map if (is_instance_valid(map_node) and map_node.get_world_3d() != null) else RID()
	var center_pt := Vector3(map_node.map_bounds.get_center().x, 0.0, map_node.map_bounds.get_center().y) if is_instance_valid(map_node) else Vector3.ZERO
	var target_region: RID = map_node.nav_region.get_rid() if (is_instance_valid(map_node) and map_node.nav_region != null) else RID()
	for _sync_i in range(16):
		await get_tree().physics_frame
		if nav_map.is_valid() and NavigationServer3D.map_get_iteration_id(nav_map) > prev_nav_iter:
			var owner_rid: RID = NavigationServer3D.map_get_closest_point_owner(nav_map, center_pt)
			if owner_rid.is_valid() and (not target_region.is_valid() or owner_rid == target_region):
				break

	if mode == "training":
		_initial_team_picked = true
		player.set_team(0)
		_rebuild_roster_for_team(0)
		_begin_round(true)
	else:
		state = "TEAM_SELECT"
		var preview_spawns: Array[Vector3] = map_node.get_spawns(0, 1)
		var preview_pos: Vector3 = preview_spawns[0] if not preview_spawns.is_empty() else Vector3.ZERO
		player.reset_for_round(preview_pos, map_node.alpha_yaw, false, "usp_s", "")
		_emit_hud()
	_match_ready = true
	loading_progress_changed.emit(100.0, "MAÇ HAZIR")

func select_player_team(chosen_team: int) -> void:
	if mode == "training" or not is_instance_valid(map_node) or not is_instance_valid(player):
		return
	var target_team: int = chosen_team
	if target_team < 0 or target_team > 1:
		# Auto-balance: assign to the side with fewer members (random tiebreak on fresh start)
		var c0: int = 0
		var c1: int = 0
		for b in bots:
			if is_instance_valid(b):
				if b.team == 0:
					c0 += 1
				else:
					c1 += 1
		if c0 < c1:
			target_team = 0
		elif c1 < c0:
			target_team = 1
		else:
			target_team = randi() % 2

	var first_start: bool = not _initial_team_picked
	var team_changed: bool = (player.team != target_team)
	_initial_team_picked = true

	player.set_team(target_team)
	_rebuild_roster_for_team(target_team)
	if team_changed and not first_start and (mode == "5v5" or mode == "2v2"):
		money = maxi(money, 800)
	_begin_round(first_start)

func request_team_select() -> void:
	if mode == "training" or state == "MATCH_END":
		return
	state = "TEAM_SELECT"
	_emit_hud()

func _rebuild_roster_for_team(player_team: int) -> void:
	for b in bots:
		if is_instance_valid(b):
			b.queue_free()
	bots.clear()
	stats.clear()
	stats["SEN"] = {"team": player_team, "kills": 0, "deaths": 0, "hs": 0, "assists": 0, "mvp": 0}

	if mode == "training":
		for i in range(5):
			var tb: CombatBot = _spawn_bot(1, "HEDEF %d" % (i + 1), i, true)
			bots.append(tb)
		return

	# Strict CS2 / Standoff 2 equal team distribution (e.g. 5v5 or 2v2, max diff 0/1)
	var allies: int = per_team_size - 1
	var enemies: int = per_team_size
	var ct_names: Array[String] = ["KARTAL", "ŞAHİN", "BARS", "ATMACA", "BOZKURT"]
	var t_names: Array[String] = ["KOBRA", "AKREP", "GÖLGE", "KURT", "VIPER"]
	var ally_pool: Array[String] = ct_names if player_team == 0 else t_names
	var enemy_pool: Array[String] = t_names if player_team == 0 else ct_names

	for i in range(allies):
		bots.append(_spawn_bot(player_team, ally_pool[i % ally_pool.size()], i, false))
	for i in range(enemies):
		bots.append(_spawn_bot(1 - player_team, enemy_pool[i % enemy_pool.size()], i, false))

func _spawn_bot(team_i: int, bname: String, slot: int, is_passive: bool = false) -> CombatBot:
	var b := CombatBot.new()
	b.team = team_i
	b.bot_name = bname
	b.squad_slot = slot
	b.passive_target = is_passive
	b.assigned_site = "A" if (slot % 2 == 0 or mode == "2v2" or (is_instance_valid(map_node) and map_node.single_site)) else "B"
	get_parent().add_child(b)
	stats[bname] = {"team": team_i, "kills": 0, "deaths": 0, "hs": 0, "assists": 0, "mvp": 0}
	return b

func is_combat_locked() -> bool:
	# Combat is enabled only during LIVE; this also locks players and bots after round/match end.
	return state != "LIVE"

func is_buy_frozen() -> bool:
	# Keep the existing API for player/bot callers while applying the full combat lock.
	return is_combat_locked()

func can_buy_now() -> bool:
	if state == "TEAM_SELECT" or mode == "arms_race":
		return false
	if is_instance_valid(player) and not player.is_alive():
		return false
	if mode == "tdm" or mode == "training":
		return state == "LIVE"
	return state == "BUY"

func buy_weapon(w_id: String) -> bool:
	if not can_buy_now() or not is_instance_valid(player):
		return false
	var w := WeaponDB.get_weapon(w_id)
	if w.is_empty():
		return false
	var price := int(w.get("price", 0))
	if mode != "training":
		if money < price:
			if is_instance_valid(AudioManager):
				AudioManager.play_ui("ui_error")
			return false
		money -= price
	if (mode == "5v5" or mode == "2v2") and str(w.get("slot", "")) == "primary":
		var old_prim: String = str(player.owned_slots.get("primary", ""))
		if not old_prim.is_empty() and old_prim != w_id and get_tree().current_scene != null:
			var dw_old := DroppedWeapon.new()
			dw_old.weapon_id = old_prim
			dw_old.pickup_lock = 0.85
			dw_old.position = snap_to_floor(player.global_position) + Vector3(0.0, 0.03, 0.0)
			get_tree().current_scene.add_child(dw_old)
	player.grant_weapon(w_id)
	_record_player_purchase("weapon", w_id)
	if is_instance_valid(AudioManager):
		AudioManager.play_ui("ui_buy")
	_emit_hud()
	return true

func buy_gear(g_id: String) -> bool:
	if not can_buy_now() or not is_instance_valid(player):
		return false
	var g := WeaponDB.get_gear(g_id)
	if g.is_empty():
		return false
	var price := int(g.get("price", 0))
	if mode != "training" and money < price:
		if is_instance_valid(AudioManager):
			AudioManager.play_ui("ui_error")
		return false
	if not player.grant_gear(g_id):
		if is_instance_valid(AudioManager):
			AudioManager.play_ui("ui_error")
		return false
	if mode != "training":
		money -= price
	_record_player_purchase("gear", g_id)
	if is_instance_valid(AudioManager):
		AudioManager.play_ui("ui_buy")
	_emit_hud()
	return true

func _record_player_purchase(kind: String, id: String) -> void:
	if mode == "training" or mode == "arms_race":
		return
	if _last_bought_loadout.is_empty():
		_last_bought_loadout = {
			"primary": "",
			"secondary": "",
			"armor": "",
			"defusekit": false,
			"grenades": [],
		}
	if _bought_this_round_gen != _round_generation:
		_bought_this_round_gen = _round_generation
		_last_bought_loadout["grenades"] = []
	if kind == "weapon":
		var slot: String = str(WeaponDB.get_weapon(id).get("slot", ""))
		if slot == "primary":
			_last_bought_loadout["primary"] = id
		elif slot == "secondary":
			_last_bought_loadout["secondary"] = id
	elif kind == "gear":
		if id == "vesthelm" or id == "kevlar":
			_last_bought_loadout["armor"] = id
		elif id == "defusekit":
			_last_bought_loadout["defusekit"] = true
		elif id in ["he_grenade", "flashbang", "smoke_grenade", "molotov"]:
			var nades: Array = _last_bought_loadout.get("grenades", []) as Array
			if not nades.has(id):
				nades.append(id)
			_last_bought_loadout["grenades"] = nades

func has_rebuy_loadout() -> bool:
	if _last_bought_loadout.is_empty():
		return false
	if not str(_last_bought_loadout.get("primary", "")).is_empty():
		return true
	if not str(_last_bought_loadout.get("secondary", "")).is_empty():
		return true
	if not str(_last_bought_loadout.get("armor", "")).is_empty():
		return true
	if bool(_last_bought_loadout.get("defusekit", false)):
		return true
	var nades: Array = _last_bought_loadout.get("grenades", []) as Array
	return not nades.is_empty()

func rebuy_last_loadout() -> int:
	if not can_buy_now() or not has_rebuy_loadout() or not is_instance_valid(player):
		return 0
	var snap: Dictionary = _last_bought_loadout.duplicate(true)
	var bought: int = 0
	var armor_id: String = str(snap.get("armor", ""))
	if armor_id == "vesthelm":
		if buy_gear("vesthelm"):
			bought += 1
		elif player.armor < 100 and money >= 650:
			if buy_gear("kevlar"):
				bought += 1
	elif armor_id == "kevlar":
		if player.armor < 100 and buy_gear("kevlar"):
			bought += 1
	var prim_id: String = str(snap.get("primary", ""))
	if not prim_id.is_empty() and str(player.owned_slots.get("primary", "")) != prim_id:
		if buy_weapon(prim_id):
			bought += 1
	var sec_id: String = str(snap.get("secondary", ""))
	if not sec_id.is_empty() and str(player.owned_slots.get("secondary", "")) != sec_id:
		if buy_weapon(sec_id):
			bought += 1
	var is_ct_def: bool = (mode == "5v5" or mode == "2v2") and player.team != attacking_team
	if bool(snap.get("defusekit", false)) and is_ct_def and not player.has_defuse_kit:
		if buy_gear("defusekit"):
			bought += 1
	var nades: Array = snap.get("grenades", []) as Array
	for g_raw in nades:
		if buy_gear(str(g_raw)):
			bought += 1
	return bought

func buy_smart_quick_loadout() -> int:
	if not can_buy_now() or not is_instance_valid(player):
		return 0
	var bought: int = 0
	var is_defuse: bool = (mode == "5v5" or mode == "2v2")
	var is_ct_def: bool = is_defuse and player.team != attacking_team
	var has_prim: bool = not str(player.owned_slots.get("primary", "")).is_empty()
	if money < 1250 and not has_prim:
		# Pistol / eco round recommendation
		if player.armor < 100 and money >= 650:
			if buy_gear("kevlar"):
				bought += 1
		if is_ct_def and not player.has_defuse_kit and money >= 400:
			if buy_gear("defusekit"):
				bought += 1
		for u_eco in ["smoke_grenade", "flashbang"]:
			if money >= 200 and buy_gear(u_eco):
				bought += 1
		return bought

	# Mid / full buy recommendation
	if money >= 1000 and (player.armor < 100 or not player.has_helmet):
		if buy_gear("vesthelm"):
			bought += 1
	elif player.armor < 100 and money >= 650:
		if buy_gear("kevlar"):
			bought += 1
	if not has_prim:
		var pick: String = ""
		if money >= 2900 and is_ct_def:
			pick = "m4a1_s"
		elif money >= 2700:
			pick = "ak47"
		elif money >= 2050:
			pick = "famas"
		elif money >= 1250:
			pick = "mp9"
		if not pick.is_empty() and buy_weapon(pick):
			bought += 1
	if is_ct_def and not player.has_defuse_kit and money >= 400:
		if buy_gear("defusekit"):
			bought += 1
	for u_full in ["smoke_grenade", "flashbang", "he_grenade"]:
		if buy_gear(u_full):
			bought += 1
	return bought

func get_team_economy_snapshot() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var pt: int = player.team if is_instance_valid(player) else 0
	if is_instance_valid(player):
		var pw: String = str(player.owned_slots.get("primary", ""))
		if pw.is_empty():
			pw = str(player.owned_slots.get("secondary", ""))
		out.append({
			"name": "SEN",
			"weapon": pw,
			"money": money,
			"armor": player.armor,
			"has_helmet": player.has_helmet,
			"has_kit": player.has_defuse_kit,
			"has_c4": (bomb_carrier == player and not bomb_planted),
			"is_player": true,
		})
	for bot in bots:
		if not is_instance_valid(bot) or bot.team != pt:
			continue
		out.append({
			"name": bot.bot_name,
			"weapon": bot.weapon_id,
			"money": bot.bot_money,
			"armor": bot.armor,
			"has_helmet": bot.has_helmet,
			"has_kit": bot.has_defuse_kit,
			"has_c4": (bomb_carrier == bot and not bomb_planted),
			"is_player": false,
		})
	return out

func snap_to_floor(pos: Vector3) -> Vector3:
	if not is_instance_valid(player) or not is_instance_valid(player.get_world_3d()):
		return pos
	var space: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
	if space == null:
		return pos
	var q := PhysicsRayQueryParameters3D.create(
		Vector3(pos.x, pos.y + 0.85, pos.z),
		Vector3(pos.x, pos.y - 3.2, pos.z),
		1
	)
	var hit: Dictionary = space.intersect_ray(q)
	if not hit.is_empty():
		return hit["position"] as Vector3
	return pos

static func should_keep_player_gear(player_alive: bool, first_round: bool, pistol_round: bool, halftime: bool) -> bool:
	return player_alive and not first_round and not pistol_round and not halftime

static func get_multikill_callout(round_kills: int) -> Dictionary:
	match round_kills:
		2:
			return {"title": "İKİLİ ÖLDÜRME", "sub": "2 RAKİP ELENDİ", "col": Color("#59c8df")}
		3:
			return {"title": "ÜÇLÜ ÖLDÜRME", "sub": "3 RAKİP ELENDİ", "col": Color("#3de89a")}
		4:
			return {"title": "DÖRTLÜ ÖLDÜRME", "sub": "4 RAKİP ELENDİ", "col": Color("#f07828")}
	if round_kills >= 5:
		return {"title": "ACE • 5'TE 5!", "sub": "TÜM TAKIMI TEK BAŞINA SİLDİN", "col": Color("#ffcf56")}
	return {}

func _begin_round(first: bool = false, is_halftime: bool = false) -> void:
	_round_generation += 1
	_round_player_kills = 0
	_player_clutch_start_enemies = 0
	_clutch_announced = false
	last_killer_info.clear()
	if first:
		_match_cr_earned = 0
	if is_instance_valid(bomb_entity):
		bomb_entity.queue_free()
		bomb_entity = null
	if is_instance_valid(dropped_bomb_node):
		dropped_bomb_node.queue_free()
		dropped_bomb_node = null
	bomb_planted = false
	_bomb_planted_this_round = false
	_c4_tension_started = false
	if is_instance_valid(AudioManager) and AudioManager.get_current_music() == "c4_tension":
		AudioManager.stop_music(0.25)
	planting = false
	plant_progress = 0.0
	planted_site = ""
	_plant_actor = null
	_defuse_actor = null
	_round_dmg.clear()
	_round_hits.clear()
	_round_kills.clear()
	_round_assists.clear()
	_round_planter_name = ""
	_round_defuser_name = ""
	bomb_dropped = false
	bomb_carrier = null
	defusing = false
	defuse_progress = 0.0
	if is_instance_valid(fx_pool):
		fx_pool.clear_holes()
	for gr in get_tree().get_nodes_in_group("active_grenades"):
		gr.queue_free()
	for sc in get_tree().get_nodes_in_group("smoke_clouds"):
		sc.queue_free()
	for fz in get_tree().get_nodes_in_group("fire_zones"):
		fz.queue_free()
	for dw in get_tree().get_nodes_in_group("dropped_weapons"):
		dw.queue_free()

	var is_defuse: bool = (mode == "5v5" or mode == "2v2")
	var alpha_spawns: Array[Vector3] = map_node.get_spawns(0, 5) # Defender / CT gate
	var bravo_spawns: Array[Vector3] = map_node.get_spawns(1, 6) # Attacker / T / Targets
	var p_is_atk: bool = (player.team == attacking_team)
	var p_spawn_side: int = (1 if p_is_atk else 0) if is_defuse else player.team
	var p_spawns: Array[Vector3] = bravo_spawns if p_spawn_side == 1 else alpha_spawns
	var p_yaw: float = map_node.bravo_yaw if p_spawn_side == 1 else map_node.alpha_yaw
	var is_pistol_round: bool = is_defuse and (round_num == 1 or round_num == _half_round() + 1)

	var starter_gun: String = "usp_s"
	var grant_rifle: String = ""
	if mode == "training":
		starter_gun = "usp_s"
		grant_rifle = "ak47"
		money = 16000
	elif mode == "tdm":
		starter_gun = "usp_s" if player.team == 0 else "glock_18"
		grant_rifle = "m4a1_s" if player.team == 0 else "ak47"
	elif mode == "arms_race":
		_init_arms_race_roster()
		starter_gun = "usp_s" if player.team == 0 else "glock_18"
	else:
		starter_gun = "glock_18" if p_is_atk else "usp_s"

	var p_spawn_pos: Vector3 = p_spawns[0] if not p_spawns.is_empty() else Vector3.ZERO
	player.reset_for_round(
		p_spawn_pos,
		p_yaw,
		should_keep_player_gear(player.is_alive(), first, is_pistol_round, is_halftime),
		starter_gun,
		grant_rifle
	)
	if mode == "training":
		player.grant_gear("vesthelm")
	elif mode == "arms_race":
		player.grant_gear("vesthelm")
		player.equip_arms_race_weapon(get_arms_race_weapon(0))

	if is_defuse:
		for b in bots:
			if not is_instance_valid(b):
				continue
			if first or (is_halftime and overtime_level == 0):
				b.bot_money = 800
				b.survived_last_round = false
			elif is_halftime and overtime_level > 0:
				b.bot_money = 10000
				b.survived_last_round = false
	var p_idx: int = 1
	var e_idx: int = 0
	var atk_bots: Array[CombatBot] = []
	var avg_cash_0: int = _team_avg_bot_money(0)
	var avg_cash_1: int = _team_avg_bot_money(1)
	var awp_bought: Array[bool] = [false, false]
	for b in bots:
		if not is_instance_valid(b):
			continue
		var b_spawn_side: int = (1 if b.team == attacking_team else 0) if is_defuse else b.team
		var pool_spawns: Array[Vector3] = bravo_spawns if b_spawn_side == 1 else alpha_spawns
		var pos: Vector3 = Vector3.ZERO
		if not pool_spawns.is_empty():
			if b_spawn_side == p_spawn_side:
				pos = pool_spawns[p_idx % pool_spawns.size()]
				p_idx += 1
			else:
				pos = pool_spawns[e_idx % pool_spawns.size()]
				e_idx += 1
		var yaw: float = map_node.bravo_yaw if b_spawn_side == 1 else map_node.alpha_yaw
		if is_defuse:
			var t_avg: int = avg_cash_0 if b.team == 0 else avg_cash_1
			var keep_bot: bool = not first and not is_pistol_round and not is_halftime
			var cfg: Dictionary = _plan_bot_buy(b, is_pistol_round, keep_bot, t_avg, awp_bought[b.team])
			var chosen_w: String = str(cfg["weapon"])
			if chosen_w == "awp":
				awp_bought[b.team] = true
			b.reset_bot(pos, yaw, chosen_w, cfg)
		elif mode == "arms_race":
			var ar_w0: String = get_arms_race_weapon(0)
			var cfg_ar: Dictionary = {"weapon": ar_w0, "armor": 100, "has_helmet": true, "has_defuse_kit": false, "has_nade": false}
			b.reset_bot(pos, yaw, ar_w0, cfg_ar)
		elif mode == "tdm":
			var bot_gun: String = _pick_bot_weapon(b.team, is_pistol_round)
			var cfg_tdm: Dictionary = {"weapon": bot_gun, "armor": 100, "has_helmet": true, "has_defuse_kit": false, "has_nade": randf() < 0.20}
			b.reset_bot(pos, yaw, bot_gun, cfg_tdm)
		else:
			var bot_gun: String = _pick_bot_weapon(b.team, is_pistol_round)
			b.reset_bot(pos, yaw, bot_gun)
		if is_defuse and b.team == attacking_team:
			atk_bots.append(b)

	if is_defuse and map_node.has_bombsites:
		if player.team == attacking_team:
			bomb_carrier = player
		elif not atk_bots.is_empty():
			bomb_carrier = atk_bots[randi() % atk_bots.size()]

	if mode == "training":
		state = "LIVE"
		timer = 0.0
		round_banner.emit("ANTRENMAN POLİGONU", "MARKET'ten istediğin silahı al • Sınırsız cephane", Color("#3cd3e6"))
	elif mode == "tdm":
		state = "LIVE"
		timer = 300.0
		round_banner.emit("TAKIM ÖLÜM MAÇI", "İlk 30 skora ulaşan takım kazanır!", Color("#ffab38"))
	elif mode == "arms_race":
		state = "LIVE"
		timer = 360.0
		round_banner.emit("SİLAH YARIŞI", "Her 2 öldürmede yeni silah • Bıçakla bitiren kazanır!", Color("#ffcf56"))
	else:
		state = "BUY"
		timer = 7.0
		var team_txt: String = "CT • SAS" if player.team == 0 else "T • PHOENIX"
		var role_txt: String = ("%s — SALDIRI (C4)" if p_is_atk else "%s — SAVUNMA (İMHA)") % team_txt
		if overtime_level > 0:
			round_banner.emit("UZATMA %d — RAUND %d" % [overtime_level, round_num], role_txt + " • SATIN ALMA", Color("#ffcf56"))
		elif is_halftime:
			round_banner.emit("DEVRE ARASI — RAUND %d" % round_num, "TARAF DEĞİŞTİ • " + role_txt, Color("#ffab38"))
		else:
			round_banner.emit("RAUND %d" % round_num, role_txt + " • SATIN ALMA", Color("#3cd3e6"))
	_emit_hud()

func command_allies(cmd: String) -> void:
	if mode == "training" or not is_instance_valid(map_node) or not map_node.has_bombsites:
		return
	var now: int = Time.get_ticks_msec()
	if now - _last_radio_msec < 1200:
		return
	_last_radio_msec = now
	var target_cmd: String = "A" if (cmd == "B" and map_node.single_site) else cmd
	AudioManager.play_2d("radio_alert" if target_cmd == "HELP" else "radio_roger", -2.5, 0.03)
	match target_cmd:
		"A":
			for b in bots:
				if is_instance_valid(b) and b.team == player.team and b.is_alive():
					b.assign_tactical_order("A", 28.0)
			round_banner.emit("TELSİZ: A BÖLGESİ", "Takım arkadaşları A'ya yönlendirildi", Color("#ffab38"))
		"B":
			for b in bots:
				if is_instance_valid(b) and b.team == player.team and b.is_alive():
					b.assign_tactical_order("B", 28.0)
			round_banner.emit("TELSİZ: B BÖLGESİ", "Takım arkadaşları B'ye yönlendirildi", Color("#3cd3e6"))
		"HELP":
			var near_site: String = "A"
			if is_instance_valid(player) and not map_node.single_site:
				var sites: Dictionary = map_node.get_bombsite_positions()
				var da: float = player.global_position.distance_to(sites.get("A", Vector3.ZERO))
				var db: float = player.global_position.distance_to(sites.get("B", Vector3.ZERO))
				near_site = "A" if da <= db else "B"
			var rally_p: Vector3 = player.global_position if is_instance_valid(player) else Vector3.INF
			for b in bots:
				if is_instance_valid(b) and b.team == player.team and b.is_alive():
					b.assign_tactical_order(near_site, 22.0, rally_p)
			round_banner.emit("TELSİZ: DESTEK GEREKİYOR!", "Takım %s bölgesine toplanıyor" % near_site, Color("#3de89a"))

func _pick_bot_weapon(b_team: int, pistol_round: bool) -> String:
	if mode == "training":
		return "usp_s"
	if pistol_round:
		return "glock_18" if b_team == attacking_team else "usp_s"
	var pool: Array[String] = []
	if b_team == 0:
		pool = ["m4a4", "m4a1_s", "famas", "p90", "mp9", "ssg08", "desert_eagle"]
	else:
		pool = ["ak47", "p90", "mp9", "ssg08", "awp", "nova"]
	return pool[randi() % pool.size()]

func _half_round() -> int:
	# MR12 changes sides after 12 rounds; Wingman MR8 changes after 4.
	return 4 if mode == "2v2" else 12

func _ot_half() -> int:
	return 3 if mode == "5v5" else 2

func _win_score() -> int:
	if mode == "tdm":
		return 30
	if mode == "arms_race":
		return ARMS_RACE_LADDER.size()
	# First to 13 wins MR12; first to 5 wins MR8; overtime extends win target.
	return (_half_round() + 1) + overtime_level * _ot_half()

func _process(delta: float) -> void:
	if state == "MATCH_END":
		return
	if state == "TEAM_SELECT" or mode == "training":
		if mode == "training" and training_drill_active:
			training_drill_timer -= delta
			if training_drill_timer <= 0.0:
				training_drill_timer = 0.0
				training_drill_active = false
				var hs_pct: int = int(round(float(training_drill_hs) * 100.0 / maxf(float(training_drill_kills), 1.0))) if training_drill_kills > 0 else 0
				var is_rec: bool = ProfileData.record_training_score(training_drill, training_drill_kills)
				var best_sc: int = ProfileData.get_training_best(training_drill)
				AudioManager.play_2d("round_win" if is_rec else "ui_confirm", -2.5, 0.0)
				round_banner.emit(
					"YENİ REKOR!" if is_rec else "EGZERSİZ BİTTİ!",
					"Skor: %d • HS: %%%d • Rekor: %d" % [training_drill_kills, hs_pct, best_sc],
					Color("#ffcf56") if is_rec else Color("#3cd3e6")
				)
				_emit_hud()
				return
		_hud_emit_timer += delta
		if _hud_emit_timer >= 0.15:
			_hud_emit_timer = 0.0
			_emit_hud()
		return
	if state == "BUY":
		timer -= delta
		if timer <= 0.0:
			state = "LIVE"
			timer = 115.0
			AudioManager.play_ui("ui_confirm")
			if is_instance_valid(AudioManager):
				AudioManager.play_music("round_start", -9.5, false, 0.06)
			round_banner.emit("BAŞLA!", "Bölgeleri koru veya rakipleri ele", Color("#3de89a"))
			_emit_hud()
	elif state == "LIVE":
		if bomb_planted:
			bomb_timer -= delta
			if bomb_timer <= 10.2 and not _c4_tension_started:
				_c4_tension_started = true
				if is_instance_valid(AudioManager):
					AudioManager.play_music("c4_tension", -6.5, false, 0.35)
			if is_instance_valid(bomb_entity):
				bomb_entity.update_timer(bomb_timer, delta)
			# An expired fuse resolves before defuse progress on the same frame.
			if bomb_timer <= 0.0:
				defusing = false
				defuse_progress = 0.0
				_defuse_actor = null
				if is_instance_valid(bomb_entity):
					bomb_entity.set_defusing(false)
					bomb_entity.trigger_explosion()
				_end_round(attacking_team, "BOMBA PATLADI")
				return
			if defusing:
				defuse_progress += delta / maxf(defuse_duration, 0.001)
				if defuse_progress >= 1.0:
					defusing = false
					var defuser_node: Node = _defuse_actor
					_round_defuser_name = _actor_name(defuser_node)
					_defuse_actor = null
					if is_instance_valid(defuser_node) and defuser_node is CombatBot:
						var db := defuser_node as CombatBot
						db.bot_money = mini(db.bot_money + 300, 16000)
					if is_instance_valid(bomb_entity):
						bomb_entity.set_defusing(false)
					if defuse_team == player.team:
						money = mini(money + 300, 16000)
						_match_cr_earned += 50
						ProfileData.record_defuse()
					if defuser_node == player and is_instance_valid(GameSettings):
						GameSettings.trigger_haptic("bomb", 0)
					AudioManager.play_2d("c4_defused", -1.5, 0.0)
					_end_round(1 - attacking_team, "BOMBA İMHA EDİLDİ")
					return
		elif mode == "5v5" or mode == "2v2":
			if planting:
				plant_progress += delta / plant_duration
				if plant_progress >= 1.0:
					var p_pos: Vector3 = (_plant_actor as Node3D).global_position if (is_instance_valid(_plant_actor) and _plant_actor is Node3D) else _plant_pos
					var p_act: Node = _plant_actor
					plant_bomb(plant_team, p_pos, p_act)
					return
			if bomb_dropped:
				_check_dropped_bomb_pickup()
			timer -= delta
			if timer <= 0.0:
				_end_round(1 - attacking_team, "SÜRE DOLDU — SAVUNMA KAZANDI")
				return
		elif mode == "tdm":
			timer -= delta
			if timer <= 0.0:
				var won_tdm: bool = (score_alpha >= score_bravo) if player.team == 0 else (score_bravo >= score_alpha)
				_finish_match(won_tdm)
				return
		elif mode == "arms_race":
			timer -= delta
			if timer <= 0.0:
				var won_ar: bool = (score_alpha >= score_bravo) if player.team == 0 else (score_bravo >= score_alpha)
				_finish_match(won_ar)
				return
	elif state == "ROUND_END":
		timer -= delta
		if timer <= 0.0:
			round_num += 1
			var is_half: bool = (mode == "5v5" or mode == "2v2") and overtime_level == 0 and (round_num == _half_round() + 1)
			if is_half:
				attacking_team = 1 - attacking_team
				money = 800
				_loss_streak = 0
				_team_loss_streak = [0, 0]
			else:
				var reg_total: int = _half_round() * 2
				if (mode == "5v5" or mode == "2v2") and overtime_level > 0 and round_num > reg_total:
					var ot_idx: int = round_num - reg_total - 1
					if ot_idx % _ot_half() == 0:
						if ot_idx > 0:
							attacking_team = 1 - attacking_team
						money = 10000
						_loss_streak = 0
						_team_loss_streak = [0, 0]
						is_half = true
			_begin_round(false, is_half)
			return

	_hud_emit_timer += delta
	if _hud_emit_timer >= 0.10:
		_hud_emit_timer = 0.0
		_emit_hud()

func _drop_bomb(pos: Vector3) -> void:
	if bomb_planted or bomb_dropped:
		return
	bomb_carrier = null
	bomb_dropped = true
	dropped_bomb_pos = snap_to_floor(pos) + Vector3(0.0, 0.015, 0.0)
	if is_instance_valid(dropped_bomb_node):
		dropped_bomb_node.queue_free()
	dropped_bomb_node = Node3D.new()
	dropped_bomb_node.name = "DroppedC4"
	dropped_bomb_node.position = dropped_bomb_pos
	var path: String = "res://assets/weapons/c4.glb"
	if ResourceLoader.exists(path):
		var m := (ResourceLoader.load(path) as PackedScene).instantiate() as Node3D
		if m:
			m.scale = Vector3.ONE * 1.15
			dropped_bomb_node.add_child(m)
	get_parent().add_child(dropped_bomb_node)
	AudioManager.play_3d("c4_drop", dropped_bomb_pos, 0.5, 0.04, 48.0)
	round_banner.emit("C4 DÜŞÜRÜLDÜ!", "Saldıran takım radardan alıp kurabilir", Color("#ffab38"))
	_emit_hud()

func _check_dropped_bomb_pickup() -> void:
	if is_instance_valid(player) and player.team == attacking_team and player.is_alive():
		if player.global_position.distance_to(dropped_bomb_pos) < 2.25:
			_pickup_bomb(player)
			return
	for b in bots:
		if is_instance_valid(b) and b.team == attacking_team and b.is_alive():
			if b.global_position.distance_to(dropped_bomb_pos) < 2.25:
				_pickup_bomb(b)
				return

func _pickup_bomb(actor: Node) -> void:
	bomb_dropped = false
	bomb_carrier = actor
	if is_instance_valid(dropped_bomb_node):
		dropped_bomb_node.queue_free()
		dropped_bomb_node = null
	var ppos: Vector3 = (actor as Node3D).global_position if actor is Node3D else dropped_bomb_pos
	AudioManager.play_3d("c4_pickup", ppos, 0.5, 0.02, 42.0)
	if actor == player:
		round_banner.emit("C4 SENDE!", "A veya B bölgesinde KUR butonuna bas", Color("#3de89a"))
	else:
		round_banner.emit("C4 ALINDI!", "Takım arkadaşı bombayı taşıyor", Color("#ffab38"))
	_emit_hud()

func get_bombsite_name_at(pos: Vector3) -> String:
	if not is_instance_valid(map_node) or not map_node.has_bombsites:
		return ""
	var sites: Dictionary = map_node.get_bombsite_positions()
	for k_raw in sites:
		var sv: Vector3 = sites[k_raw] as Vector3
		if Vector2(pos.x - sv.x, pos.z - sv.z).length() < 4.8 and absf(pos.y - sv.y) < 1.8:
			return str(k_raw)
	return ""

func can_player_plant(pos: Vector3) -> bool:
	if mode == "training" or mode == "tdm" or not is_instance_valid(map_node) or not map_node.has_bombsites:
		return false
	if state != "LIVE" or bomb_planted or player.team != attacking_team or bomb_carrier != player:
		return false
	return not get_bombsite_name_at(pos).is_empty()

func can_player_defuse(pos: Vector3) -> bool:
	return state == "LIVE" and bomb_planted and player.team != attacking_team and pos.distance_to(bomb_pos) < 3.6

func begin_plant(p_team: int, pos: Vector3, actor: Node = null) -> bool:
	if state != "LIVE" or bomb_planted or planting or p_team != attacking_team:
		return false
	if get_bombsite_name_at(pos).is_empty():
		return false
	planting = true
	plant_team = p_team
	plant_progress = 0.0
	_plant_pos = pos
	_plant_actor = actor
	AudioManager.play_3d("c4_plant", pos, 0.5, 0.03, 32.0)
	broadcast_sound(pos, 24.0, p_team, actor as Node3D)
	_emit_hud()
	return true

func cancel_plant(p_team: int) -> void:
	if planting and plant_team == p_team:
		planting = false
		plant_progress = 0.0
		_plant_actor = null
		_emit_hud()

func plant_bomb(p_team: int, pos: Vector3, actor: Node = null) -> bool:
	if state != "LIVE" or bomb_planted or p_team != attacking_team:
		return false
	planting = false
	plant_progress = 0.0
	planted_site = get_bombsite_name_at(pos)
	if planted_site.is_empty() and is_instance_valid(map_node):
		var best_d: float = 99999.0
		var sites: Dictionary = map_node.get_bombsite_positions()
		for k_raw in sites:
			var sv: Vector3 = sites[k_raw] as Vector3
			var d: float = pos.distance_to(sv)
			if d < best_d:
				best_d = d
				planted_site = str(k_raw)
	if planted_site.is_empty():
		planted_site = "A"
	var planter_node: Node = actor if actor != null else _plant_actor
	_round_planter_name = _actor_name(planter_node)
	_plant_actor = null
	if is_instance_valid(planter_node) and planter_node is CombatBot:
		var pb := planter_node as CombatBot
		pb.bot_money = mini(pb.bot_money + 300, 16000)
	bomb_planted = true
	_bomb_planted_this_round = true
	_c4_tension_started = false
	bomb_dropped = false
	bomb_carrier = null
	if is_instance_valid(dropped_bomb_node):
		dropped_bomb_node.queue_free()
		dropped_bomb_node = null
	bomb_pos = snap_to_floor(pos) + Vector3(0.0, 0.015, 0.0)
	bomb_timer = 40.0
	bomb_entity = BombEntity.new()
	bomb_entity.position = bomb_pos
	get_parent().add_child(bomb_entity)
	if p_team == player.team:
		money = mini(money + 300, 16000)
		_match_cr_earned += 35
		ProfileData.record_plant()
	if planter_node == player and is_instance_valid(GameSettings):
		GameSettings.trigger_haptic("bomb", 0)
	AudioManager.play_2d("c4_beep", -2.0, 0.0)
	broadcast_sound(bomb_pos, 28.0, p_team, null)
	round_banner.emit("BOMBA %s BÖLGESİNE KURULDU!" % planted_site, "40 saniye kaldı!", Color("#ff5040"))
	_emit_hud()
	return true

func begin_defuse(d_team: int, has_kit: bool, actor: Node = null) -> bool:
	if not bomb_planted or d_team == attacking_team or defusing:
		return false
	defusing = true
	defuse_team = d_team
	_defuse_actor = actor
	defuse_duration = 5.0 if has_kit else 10.0
	defuse_progress = 0.0
	if is_instance_valid(bomb_entity):
		bomb_entity.set_defusing(true)
	AudioManager.play_3d("c4_defuse_start", bomb_pos, 0.5, 0.02, 42.0)
	broadcast_sound(bomb_pos, 22.0, d_team, null)
	_emit_hud()
	return true

func cancel_defuse(d_team: int) -> void:
	if defusing and defuse_team == d_team:
		defusing = false
		_defuse_actor = null
		defuse_progress = 0.0
		if is_instance_valid(bomb_entity):
			bomb_entity.set_defusing(false)
		_emit_hud()

static func score_tdm_spawn_candidate(min_enemy_distance: float, visible_enemy_count: int, tie_breaker: float = 0.0) -> float:
	return maxf(min_enemy_distance, 0.0) - float(maxi(visible_enemy_count, 0)) * 12.0 + clampf(tie_breaker, 0.0, 0.99)

func _choose_tdm_spawn(team_i: int, spawns: Array[Vector3]) -> Vector3:
	if spawns.is_empty():
		return Vector3.ZERO
	if spawns.size() == 1 or not is_instance_valid(map_node):
		return spawns[0]
	var enemies: Array[Node3D] = []
	if is_instance_valid(player) and player.team != team_i and player.is_alive():
		enemies.append(player)
	for bot in bots:
		if is_instance_valid(bot) and bot.team != team_i and bot.is_alive():
			enemies.append(bot)
	if enemies.is_empty():
		return spawns[randi() % spawns.size()]
	var space: PhysicsDirectSpaceState3D = map_node.get_world_3d().direct_space_state
	var best_index: int = 0
	var best_score: float = -INF
	for i in range(spawns.size()):
		var spawn_pos: Vector3 = spawns[i]
		var spawn_eye: Vector3 = spawn_pos + Vector3.UP * 1.25
		var min_distance: float = INF
		var visible_enemies: int = 0
		for enemy in enemies:
			if not is_instance_valid(enemy):
				continue
			var enemy_eye: Vector3 = enemy.global_position + Vector3.UP * 1.25
			var distance: float = spawn_eye.distance_to(enemy_eye)
			min_distance = minf(min_distance, distance)
			if distance <= 26.0:
				var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(spawn_eye, enemy_eye)
				query.collision_mask = 1
				if space.intersect_ray(query).is_empty():
					visible_enemies += 1
		var score: float = score_tdm_spawn_candidate(min_distance, visible_enemies, randf() * 0.5)
		if score > best_score:
			best_score = score
			best_index = i
	return spawns[best_index]

static func format_kill_tag_badge(tag: String) -> Dictionary:
	match tag:
		"wallbang":
			return {"text": "DUVAR", "col": Color("#ffab38")}
		"smoke":
			return {"text": "SİS", "col": Color("#a9c0d0")}
		"noscope":
			return {"text": "DÜRBÜNSÜZ", "col": Color("#3cd3e6")}
		"blind":
			return {"text": "KÖR", "col": Color("#f5f7fa")}
	return {}

func on_elimination(attacker: Node, victim: Node, is_hs: bool, w_id: String, kill_tags: Array[String] = []) -> void:
	# Ignore delayed grenade/area damage after a round or match has already ended.
	if state != "LIVE":
		return
	var k_name: String = "DÜŞÜŞ"
	var k_team: int = -1
	if is_instance_valid(attacker):
		if attacker == player:
			k_name = "SEN"
			k_team = player.team
			if mode != "training":
				var w: Dictionary = WeaponDB.get_weapon(w_id)
				money = mini(money + int(w.get("kill_reward", 300)), 16000)
				_match_cr_earned += (40 if is_hs else 25)
				_round_player_kills += 1
				ProfileData.record_kill(is_hs)
				if mode != "tdm":
					var mk_info: Dictionary = get_multikill_callout(_round_player_kills)
					match _round_player_kills:
						2:
							AudioManager.play_2d("kill_double", -2.5, 0.0)
						3:
							AudioManager.play_2d("kill_triple", -2.0, 0.0)
						4:
							AudioManager.play_2d("kill_quad", -1.5, 0.0)
						5:
							AudioManager.play_2d("kill_ace", -1.0, 0.0)
					if not mk_info.is_empty():
						combat_callout.emit(str(mk_info["title"]), str(mk_info["sub"]), _round_player_kills, mk_info["col"] as Color)
		elif attacker is CombatBot:
			var ab := attacker as CombatBot
			k_name = ab.bot_name
			k_team = ab.team
			if mode == "5v5" or mode == "2v2":
				var wb: Dictionary = WeaponDB.get_weapon(w_id)
				ab.bot_money = mini(ab.bot_money + int(wb.get("kill_reward", 300)), 16000)
	var v_name: String = "SEN" if victim == player else ((victim as CombatBot).bot_name if victim is CombatBot else "BOT")
	var v_team: int = int(victim.team) if victim.get("team") != null else -1
	if victim == player:
		var k_hp: int = int(attacker.health) if (is_instance_valid(attacker) and attacker.get("health") != null) else 0
		last_killer_info = {"name": k_name, "weapon": w_id, "is_hs": is_hs, "hp_left": k_hp}
		if mode != "training":
			ProfileData.record_death()

	if stats.has(k_name):
		stats[k_name]["kills"] += 1
		if is_hs:
			stats[k_name]["hs"] += 1
		_round_kills[k_name] = int(_round_kills.get(k_name, 0)) + 1
	if stats.has(v_name):
		stats[v_name]["deaths"] += 1

	var assist_nm: String = ""
	var assist_best: int = 39
	if _round_dmg.has(v_name):
		var v_map: Dictionary = _round_dmg[v_name] as Dictionary
		for a_raw in v_map:
			var a_nm: String = str(a_raw)
			if a_nm == k_name or not stats.has(a_nm):
				continue
			if int(stats[a_nm]["team"]) != k_team:
				continue
			var ad: int = int(v_map[a_raw])
			if ad > assist_best:
				assist_best = ad
				assist_nm = a_nm
	if not assist_nm.is_empty():
		stats[assist_nm]["assists"] = int(stats[assist_nm].get("assists", 0)) + 1
		_round_assists[assist_nm] = int(_round_assists.get(assist_nm, 0)) + 1

	var feed_k: String = ("%s + %s" % [k_name, assist_nm]) if not assist_nm.is_empty() else k_name
	last_kill_tags = kill_tags.duplicate()
	killfeed_event.emit(feed_k, k_team, v_name, v_team, w_id, is_hs)

	if mode == "training":
		if attacker == player:
			training_drill_kills += 1
			if is_hs:
				training_drill_hs += 1
		if victim is CombatBot:
			var tbot := victim as CombatBot
			var respawn_t: float = 0.65 if training_drill_active else 1.15
			get_tree().create_timer(respawn_t).timeout.connect(func():
				if not is_instance_valid(tbot) or not is_instance_valid(map_node):
					return
				var tsp: Array[Vector3] = map_node.get_spawns(1, 6)
				tbot.hs_only_target = (training_drill == "hs_only")
				tbot.stationary_target = not training_moving_targets
				tbot.reset_bot(tsp[tbot.squad_slot % tsp.size()], map_node.bravo_yaw, "usp_s")
			)
		_emit_hud()
		return

	if (mode == "5v5" or mode == "2v2") and not bomb_planted and victim == bomb_carrier and is_instance_valid(victim) and victim is Node3D:
		_drop_bomb((victim as Node3D).global_position)

	if mode == "tdm":
		if k_team == 0:
			score_alpha += 1
		elif k_team == 1:
			score_bravo += 1
		_emit_hud()
		if score_alpha >= _win_score() or score_bravo >= _win_score():
			var won_tdm: bool = (score_alpha >= score_bravo) if player.team == 0 else (score_bravo >= score_alpha)
			_finish_match(won_tdm)
			return
		var tdm_gen: int = _round_generation
		get_tree().create_timer(2.2).timeout.connect(func():
			if tdm_gen != _round_generation or state != "LIVE" or not is_instance_valid(map_node):
				return
			if victim == player and is_instance_valid(player):
				var sp: Array[Vector3] = map_node.get_spawns(player.team, 5)
				if sp.is_empty():
					return
				var py: float = map_node.alpha_yaw if player.team == 0 else map_node.bravo_yaw
				player.reset_for_round(_choose_tdm_spawn(player.team, sp), py, false, "usp_s" if player.team == 0 else "glock_18", "m4a1_s" if player.team == 0 else "ak47")
				player.grant_spawn_protection(1.2)
			elif victim is CombatBot and is_instance_valid(victim):
				var bot := victim as CombatBot
				var sp: Array[Vector3] = map_node.get_spawns(bot.team, 5)
				if sp.is_empty():
					return
				var w_tdm: String = _pick_bot_weapon(bot.team, false)
				var cfg_tdm: Dictionary = {"weapon": w_tdm, "armor": 100, "has_helmet": true, "has_defuse_kit": false, "has_nade": randf() < 0.20}
				bot.reset_bot(_choose_tdm_spawn(bot.team, sp), map_node.alpha_yaw if bot.team == 0 else map_node.bravo_yaw, w_tdm, cfg_tdm)
				bot.grant_spawn_protection(1.2)
		)
		return

	if mode == "arms_race":
		# Knife kill demotes victim one tier on the ladder
		if w_id == "knife" and not v_name.is_empty() and k_name != v_name:
			_arms_race_lvl[v_name] = maxi(int(_arms_race_lvl.get(v_name, 0)) - 1, 0)
			_arms_race_sub[v_name] = 0
			if victim == player:
				round_banner.emit("BIÇAKLANDIN!", "1 silah seviyesi düştün!", Color("#ff5040"))
		# Attacker ladder progression (2 kills per gun, 1 knife kill to win)
		if not k_name.is_empty() and k_team != v_team:
			var cur_l: int = int(_arms_race_lvl.get(k_name, 0))
			var need: int = get_arms_race_kills_needed(cur_l)
			var cur_s: int = int(_arms_race_sub.get(k_name, 0)) + 1
			if cur_s >= need:
				cur_l += 1
				_arms_race_lvl[k_name] = cur_l
				_arms_race_sub[k_name] = 0
				_sync_arms_race_scores()
				if cur_l >= ARMS_RACE_LADDER.size():
					_emit_hud()
					_finish_match(k_team == player.team)
					return
				var next_w: String = get_arms_race_weapon(cur_l)
				if attacker == player and is_instance_valid(player) and player.is_alive():
					player.equip_arms_race_weapon(next_w)
					player.health = mini(player.health + 25, 100)
					player.health_changed.emit(player.health, player.armor, player.has_helmet)
					AudioManager.play_2d("round_win", -4.0, 0.05)
					var nw_name: String = str(WeaponDB.get_weapon(next_w).get("name", next_w.to_upper()))
					round_banner.emit(
						"SEVİYE %d/%d — %s" % [cur_l + 1, ARMS_RACE_LADDER.size(), nw_name],
						"Son aşama: Bıçakla kazan!" if next_w == "knife" else "Yeni silaha geçtin! (+25 HP)",
						Color("#ffcf56") if next_w == "knife" else Color("#3de89a")
					)
				elif attacker is CombatBot and is_instance_valid(attacker) and (attacker as CombatBot).is_alive():
					var ab := attacker as CombatBot
					ab.equip_scavenged_weapon(next_w)
					ab.health = mini(ab.health + 25, 100)
			else:
				_arms_race_sub[k_name] = cur_s
		_sync_arms_race_scores()
		_emit_hud()
		if is_inside_tree():
			var ar_gen: int = _round_generation
			get_tree().create_timer(2.0).timeout.connect(func():
				if ar_gen != _round_generation or state != "LIVE" or not is_instance_valid(map_node):
					return
				var v_w: String = get_arms_race_weapon(int(_arms_race_lvl.get(v_name, 0)))
				if victim == player and is_instance_valid(player):
					var sp_a: Array[Vector3] = map_node.get_spawns(player.team, 5)
					if sp_a.is_empty():
						return
					var py_a: float = map_node.alpha_yaw if player.team == 0 else map_node.bravo_yaw
					player.reset_for_round(sp_a[randi() % sp_a.size()], py_a, false, "usp_s", "")
					player.grant_gear("vesthelm")
					player.equip_arms_race_weapon(v_w)
				elif victim is CombatBot and is_instance_valid(victim):
					var bot_a := victim as CombatBot
					var sp_b: Array[Vector3] = map_node.get_spawns(bot_a.team, 5)
					if sp_b.is_empty():
						return
					var cfg_a: Dictionary = {"weapon": v_w, "armor": 100, "has_helmet": true, "has_defuse_kit": false, "has_nade": false}
					bot_a.reset_bot(sp_b[randi() % sp_b.size()], map_node.alpha_yaw if bot_a.team == 0 else map_node.bravo_yaw, v_w, cfg_a)
			)
		return

	if state == "LIVE":
		var a_alive: int = _count_alive(0)
		var b_alive: int = _count_alive(1)
		if (mode == "5v5" or mode == "2v2") and not _clutch_announced and is_instance_valid(player) and player.is_alive():
			var ally_alive: int = a_alive if player.team == 0 else b_alive
			var enemy_alive: int = b_alive if player.team == 0 else a_alive
			if ally_alive == 1 and enemy_alive >= 2:
				_clutch_announced = true
				_player_clutch_start_enemies = enemy_alive
				if is_instance_valid(AudioManager):
					AudioManager.play_ui("ui_click")
				combat_callout.emit("SON OYUNCU • 1v%d" % enemy_alive, "TAKIMIN SANA GÜVENİYOR", enemy_alive, Color("#ffab38"))
		if b_alive == 0 and (not bomb_planted or attacking_team == 0):
			_end_round(0, "CT • SAS EKİBİ KAZANDI")
		elif a_alive == 0 and (not bomb_planted or attacking_team == 1):
			_end_round(1, "T • PHOENIX EKİBİ KAZANDI")
	_emit_hud()

func _count_alive(t: int) -> int:
	var n: int = 0
	if is_instance_valid(player) and player.team == t and player.is_alive():
		n += 1
	for b in bots:
		if is_instance_valid(b) and b.team == t and b.is_alive():
			n += 1
	return n

func _compute_round_mvp(winner_team: int, reason: String) -> Dictionary:
	var best_nm: String = ""
	var best_sc: int = -1
	var best_why: String = "Takım Katkısı"
	for nm_raw in stats:
		var nm: String = str(nm_raw)
		var r: Dictionary = stats[nm_raw] as Dictionary
		if int(r["team"]) != winner_team:
			continue
		var k: int = int(_round_kills.get(nm, 0))
		var a: int = int(_round_assists.get(nm, 0))
		var sc: int = k * 2 + a
		var why: String = ("%d Öldürme" % k) if k > 0 else "Takım Katkısı"
		if "PATLADI" in reason and nm == _round_planter_name:
			sc += 3
			why = "C4 Patlatma"
		elif "İMHA" in reason and nm == _round_defuser_name:
			sc += 3
			why = "C4 İmha"
		if sc > best_sc or (sc == best_sc and nm == "SEN"):
			best_sc = sc
			best_nm = nm
			best_why = why
	if not best_nm.is_empty():
		stats[best_nm]["mvp"] = int(stats[best_nm].get("mvp", 0)) + 1
	return {"name": best_nm, "reason": best_why, "team": winner_team}

func _end_round(winner_team: int, reason: String) -> void:
	if state == "ROUND_END" or state == "MATCH_END":
		return
	state = "ROUND_END"
	planting = false
	plant_progress = 0.0
	_plant_actor = null
	_c4_tension_started = false
	if is_instance_valid(AudioManager) and AudioManager.get_current_music() == "c4_tension":
		AudioManager.stop_music(0.35)
	defusing = false
	_defuse_actor = null
	defuse_progress = 0.0
	if is_instance_valid(bomb_entity):
		bomb_entity.set_defusing(false)
	timer = 3.6
	if winner_team == 0:
		score_alpha += 1
	else:
		score_bravo += 1

	last_round_mvp = _compute_round_mvp(winner_team, reason) if (mode == "5v5" or mode == "2v2") else {}
	var mvp_nm: String = str(last_round_mvp.get("name", ""))
	var mvp_tag: String = ("  •  MVP: %s" % mvp_nm) if not mvp_nm.is_empty() else ""

	var player_won_round: bool = (winner_team == player.team)
	var win_label: String = "RAUND CT • SAS'IN" if winner_team == 0 else "RAUND T • PHOENIX'İN"
	if _player_clutch_start_enemies >= 2 and is_instance_valid(player) and player_won_round:
		money = mini(money + 300, 16000)
		_match_cr_earned += 40
		combat_callout.emit("CLUTCH ZAFERİ! • 1v%d" % _player_clutch_start_enemies, "+$300 EKSTRA ÖDÜL", _player_clutch_start_enemies, Color("#ffcf56"))
	if player_won_round:
		_loss_streak = 0
		money = mini(money + 3250, 16000)
		AudioManager.play_2d("round_win", -2.0, 0.0)
		round_banner.emit(win_label, reason + "  (+$3250)" + mvp_tag, Color("#3cd3e6") if winner_team == 0 else Color("#ffab38"))
	else:
		_loss_streak = mini(_loss_streak + 1, 5)
		var loss_bonus: int = 1400 + (_loss_streak - 1) * 500
		var plant_bonus: int = 800 if (player.team == attacking_team and _bomb_planted_this_round) else 0
		money = mini(money + loss_bonus + plant_bonus, 16000)
		AudioManager.play_2d("round_lose", -2.0, 0.0)
		var sub_txt: String = reason + ("  (+$%d + $800 C4)" % loss_bonus if plant_bonus > 0 else "  (+$%d)" % loss_bonus) + mvp_tag
		round_banner.emit(win_label, sub_txt, Color("#ff8a2b"))

	if mode == "5v5" or mode == "2v2":
		var loser_team: int = 1 - winner_team
		_team_loss_streak[winner_team] = 0
		_team_loss_streak[loser_team] = mini(_team_loss_streak[loser_team] + 1, 5)
		var bot_loss_bonus: int = 1400 + (_team_loss_streak[loser_team] - 1) * 500
		for b in bots:
			if not is_instance_valid(b):
				continue
			b.survived_last_round = b.is_alive()
			if b.team == winner_team:
				b.bot_money = mini(b.bot_money + 3250, 16000)
			else:
				var bp_bonus: int = 800 if (b.team == attacking_team and _bomb_planted_this_round) else 0
				b.bot_money = mini(b.bot_money + bot_loss_bonus + bp_bonus, 16000)
		var tie_mark: int = _half_round() + overtime_level * _ot_half()
		if score_alpha == tie_mark and score_bravo == tie_mark:
			overtime_level += 1
			round_banner.emit("UZATMA %d!" % overtime_level, "Skor %d-%d • $10000 ile devam" % [score_alpha, score_bravo], Color("#ffcf56"))

	_emit_hud()
	if score_alpha >= _win_score() or score_bravo >= _win_score():
		var player_won_match: bool = (score_alpha > score_bravo) if player.team == 0 else (score_bravo > score_alpha)
		_finish_match(player_won_match)

func get_match_summary() -> Dictionary:
	var mvp_name: String = "SEN"
	var mvp_score: int = -1
	var mvp_team: int = 0
	for nm in stats:
		var r: Dictionary = stats[nm]
		var sc: int = int(r["kills"]) * 3 + int(r.get("assists", 0)) + int(r["hs"]) + int(r.get("mvp", 0)) * 2
		if sc > mvp_score:
			mvp_score = sc
			mvp_name = str(nm)
			mvp_team = int(r["team"])
	var me: Dictionary = stats.get("SEN", {"kills": 0, "assists": 0, "deaths": 0, "hs": 0, "mvp": 0})
	return {
		"mvp_name": mvp_name,
		"mvp_team": mvp_team,
		"kills": int(me["kills"]),
		"assists": int(me.get("assists", 0)),
		"deaths": int(me["deaths"]),
		"hs": int(me["hs"]),
		"mvp": int(me.get("mvp", 0)),
		"cr_earned": _match_cr_earned,
	}

func _finish_match(won: bool) -> void:
	state = "MATCH_END"
	_c4_tension_started = false
	if is_instance_valid(AudioManager) and AudioManager.get_current_music() == "c4_tension":
		AudioManager.stop_music(0.35)
	_match_cr_earned += (250 if won else 90)
	ProfileData.record_match_result(won)
	match_over.emit(won, score_alpha, score_bravo)
	_emit_hud()

func _emit_hud() -> void:
	var a_states: Array = []
	var b_states: Array = []
	if is_instance_valid(player):
		if player.team == 0:
			a_states.append(player.is_alive())
		else:
			b_states.append(player.is_alive())
	for b in bots:
		if is_instance_valid(b):
			if b.team == 0:
				a_states.append(b.is_alive())
			else:
				b_states.append(b.is_alive())
	hud_updated.emit({
		"mode": mode,
		"state": state,
		"round": round_num,
		"score_a": score_alpha,
		"score_b": score_bravo,
		"money": money,
		"timer": bomb_timer if bomb_planted else timer,
		"bomb_planted": bomb_planted,
		"planted_site": planted_site,
		"planting": planting,
		"plant_progress": plant_progress,
		"defusing": defusing,
		"defuse_progress": defuse_progress,
		"overtime_level": overtime_level,
		"can_buy": can_buy_now(),
		"a_alive": a_states,
		"b_alive": b_states,
		"stats": stats,
		"player_team": player.team if is_instance_valid(player) else 0,
		"attacking_team": attacking_team,
		"per_team": per_team_size,
		"training_drill": training_drill,
		"training_drill_active": training_drill_active,
		"training_drill_timer": training_drill_timer,
		"training_drill_kills": training_drill_kills,
		"training_drill_hs": training_drill_hs,
		"training_moving": training_moving_targets,
		"arms_race_lvl": int(_arms_race_lvl.get("SEN", 0)),
		"arms_race_max": ARMS_RACE_LADDER.size(),
		"arms_race_sub": int(_arms_race_sub.get("SEN", 0)),
		"arms_race_need": get_arms_race_kills_needed(int(_arms_race_lvl.get("SEN", 0))),
		"arms_race_wpn": get_arms_race_weapon(int(_arms_race_lvl.get("SEN", 0))),
	})
