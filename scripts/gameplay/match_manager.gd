extends Node
class_name MatchManager
## Orchestrates complete CS2 / Standoff 2 offline matches:
## - 5v5 Rekabetçi (MR12 Defuse, economy, buy timer, half-time swap, C4)
## - 2v2 Wingman (MR8 Defuse)
## - Takım Ölüm Maçı (TDM — first to 30 kills, instant respawn)
## - Eğitim Poligonu (Range — instant target respawns, unlimited money)

signal hud_updated(state: Dictionary)
signal killfeed_event(killer_name: String, killer_team: int, victim_name: String, victim_team: int, weapon_id: String, is_headshot: bool)
signal round_banner(title: String, subtitle: String, color: Color)
signal match_over(won: bool, score_a: int, score_b: int)

var mode := "5v5"
var map_id: String = "sandstone"
var state := "BUY" # "BUY", "LIVE", "ROUND_END", "MATCH_END"
var round_num := 1
var score_alpha := 0
var score_bravo := 0
var money := 800
var attacking_team := 1 # Bravo (T) attacks first half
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
var _match_cr_earned: int = 0
var _last_radio_msec: int = 0
var last_killer_info: Dictionary = {} # {name, weapon, is_hs, hp_left}

func _ready() -> void:
	add_to_group("match_manager")

func start_match(selected_mode: String, selected_map: String) -> void:
	mode = selected_mode if selected_mode in ["5v5", "2v2", "tdm"] else "5v5"
	map_id = selected_map if selected_map in ["sandstone", "dust2", "inferno", "vertigo"] else "sandstone"
	state = "BUY"
	round_num = 1
	score_alpha = 0
	score_bravo = 0
	attacking_team = 1
	money = 16000 if mode == "tdm" else 800

	fx_pool = FXPool.new()
	get_parent().add_child(fx_pool)

	# Build selected map
	match map_id:
		"sandstone":
			map_node = SandstoneMap.new()
		"dust2":
			map_node = Dust2Map.new()
		"inferno":
			map_node = InfernoMap.new()
		"vertigo":
			map_node = VertigoMap.new()
		_:
			map_node = SandstoneMap.new()
	get_parent().add_child(map_node)

	# Spawn local player
	player = PlayerController.new()
	player.team = 0
	get_parent().add_child(player)
	stats["SEN"] = {"team": 0, "kills": 0, "deaths": 0, "hs": 0}

	# Spawn team rosters
	var per_team: int = 2 if mode == "2v2" else 5
	var allies: int = per_team - 1
	var enemies: int = per_team
	var alpha_names: Array[String] = ["KARTAL", "ŞAHİN", "BARS", "ATMACA"]
	var bravo_names: Array[String] = ["KOBRA", "AKREP", "GÖLGE", "KURT", "VIPER"]

	for i in range(allies):
		var b: CombatBot = _spawn_bot(0, alpha_names[i % alpha_names.size()], i)
		bots.append(b)
	for i in range(enemies):
		var b: CombatBot = _spawn_bot(1, bravo_names[i % bravo_names.size()], i)
		bots.append(b)

	await get_tree().process_frame
	_begin_round(true)

func _spawn_bot(team_i: int, bname: String, slot: int) -> CombatBot:
	var b := CombatBot.new()
	b.team = team_i
	b.bot_name = bname
	b.squad_slot = slot
	b.assigned_site = "A" if (slot % 2 == 0 or mode == "2v2") else "B"
	get_parent().add_child(b)
	stats[bname] = {"team": team_i, "kills": 0, "deaths": 0, "hs": 0}
	return b

func is_buy_frozen() -> bool:
	return state == "BUY" and (mode == "5v5" or mode == "2v2")

func can_buy_now() -> bool:
	if mode == "tdm":
		return true
	return state == "BUY"

func buy_weapon(w_id: String) -> bool:
	if not can_buy_now() or not is_instance_valid(player):
		return false
	var w := WeaponDB.get_weapon(w_id)
	if w.is_empty():
		return false
	var price := int(w.get("price", 0))
	if money < price:
		AudioManager.play_ui("ui_error")
		return false
	money -= price
	player.grant_weapon(w_id)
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
	if money < price:
		AudioManager.play_ui("ui_error")
		return false
	if not player.grant_gear(g_id):
		AudioManager.play_ui("ui_error")
		return false
	money -= price
	AudioManager.play_ui("ui_buy")
	_emit_hud()
	return true

func _begin_round(first: bool = false, is_halftime: bool = false) -> void:
	_round_player_kills = 0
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
	bomb_dropped = false
	bomb_carrier = null
	defusing = false
	defuse_progress = 0.0
	if is_instance_valid(fx_pool):
		fx_pool.clear_holes()
	for sc in get_tree().get_nodes_in_group("smoke_clouds"):
		sc.queue_free()
	for fz in get_tree().get_nodes_in_group("fire_zones"):
		fz.queue_free()
	for dw in get_tree().get_nodes_in_group("dropped_weapons"):
		dw.queue_free()

	var ct_side: int = 0 if attacking_team == 1 else 1
	var p_spawn_side: int = 0 if attacking_team == 1 else 1
	var p_spawns: Array[Vector3] = map_node.get_spawns(p_spawn_side, 5)
	var e_spawns: Array[Vector3] = map_node.get_spawns(1 - p_spawn_side, 5)
	var p_yaw: float = map_node.alpha_yaw if p_spawn_side == 0 else map_node.bravo_yaw
	var e_yaw: float = map_node.bravo_yaw if p_spawn_side == 0 else map_node.alpha_yaw
	var is_pistol_round: bool = (mode == "5v5" or mode == "2v2") and (round_num == 1 or round_num == _half_round() + 1)
	var starter_gun: String = "usp_s" if ct_side == 0 else "glock_18"
	var grant_rifle: String = "ak47" if mode == "tdm" else ""
	player.reset_for_round(p_spawns[0], p_yaw, not first and not is_pistol_round and not is_halftime and player.is_alive(), starter_gun, grant_rifle)

	var a_idx: int = 1
	var b_idx: int = 0
	var atk_bots: Array[CombatBot] = []
	for b in bots:
		var is_ally: bool = b.team == 0
		var pos: Vector3 = p_spawns[a_idx % p_spawns.size()] if is_ally else e_spawns[b_idx % e_spawns.size()]
		if is_ally:
			a_idx += 1
		else:
			b_idx += 1
		var yaw: float = p_yaw if is_ally else e_yaw
		var bot_gun: String = _pick_bot_weapon(b.team, is_pistol_round)
		b.reset_bot(pos, yaw, bot_gun)
		if b.team == attacking_team:
			atk_bots.append(b)

	if mode == "5v5" or mode == "2v2":
		if player.team == attacking_team:
			bomb_carrier = player
		elif not atk_bots.is_empty():
			bomb_carrier = atk_bots[randi() % atk_bots.size()]

	if mode == "tdm":
		state = "LIVE"
		timer = 300.0
		round_banner.emit("TAKIM ÖLÜM MAÇI", "İlk 30 skora ulaşan takım kazanır!", Color("#ffab38"))
	else:
		state = "BUY"
		timer = 7.0 # crisp mobile buy phase
		var role_txt: String = "SAVUNMA (ALPHA)" if player.team != attacking_team else "SALDIRI (BOMBA)"
		if is_halftime:
			round_banner.emit("DEVRE ARASI — RAUND %d" % round_num, "TARAF DEĞİŞTİ • " + role_txt, Color("#ffab38"))
		else:
			round_banner.emit("RAUND %d" % round_num, role_txt + " • SATIN ALMA SÜRESİ", Color("#3cd3e6"))
	_emit_hud()

func command_allies(cmd: String) -> void:
	var now: int = Time.get_ticks_msec()
	if now - _last_radio_msec < 1200:
		return
	_last_radio_msec = now
	AudioManager.play_ui("ui_confirm")
	match cmd:
		"A":
			for b in bots:
				if is_instance_valid(b) and b.team == player.team and b.is_alive():
					b.assigned_site = "A"
			round_banner.emit("TELSİZ: A BÖLGESİ", "Takım arkadaşları A'ya yönlendirildi", Color("#ffab38"))
		"B":
			for b in bots:
				if is_instance_valid(b) and b.team == player.team and b.is_alive():
					b.assigned_site = "B"
			round_banner.emit("TELSİZ: B BÖLGESİ", "Takım arkadaşları B'ye yönlendirildi", Color("#3cd3e6"))
		"HELP":
			var near_site: String = "A"
			if is_instance_valid(map_node) and is_instance_valid(player):
				var sites: Dictionary = map_node.get_bombsite_positions()
				var da: float = player.global_position.distance_to(sites.get("A", Vector3.ZERO))
				var db: float = player.global_position.distance_to(sites.get("B", Vector3.ZERO))
				near_site = "A" if da <= db else "B"
			for b in bots:
				if is_instance_valid(b) and b.team == player.team and b.is_alive():
					b.assigned_site = near_site
			round_banner.emit("TELSİZ: DESTEK GEREKİYOR!", "Takım %s bölgesine toplanıyor" % near_site, Color("#3de89a"))

func _pick_bot_weapon(b_team: int, pistol_round: bool) -> String:
	if pistol_round:
		return "usp_s" if b_team == 0 else "glock_18"
	var pool: Array[String] = ["m4a4", "m4a1_s", "famas", "p90", "mp9", "ssg08", "desert_eagle"] if b_team == 0 else ["ak47", "p90", "mp9", "ssg08", "awp", "nova"]
	return pool[randi() % pool.size()]

func _half_round() -> int:
	return 4 if mode == "2v2" else 6 # Fast mobile MR6 / MR12 regulation (first to 7 wins 5v5, 5 wins 2v2!)

func _win_score() -> int:
	if mode == "tdm":
		return 30
	return 5 if mode == "2v2" else 7

func _process(delta: float) -> void:
	if state == "MATCH_END":
		return
	if state == "BUY":
		timer -= delta
		if timer <= 0.0:
			state = "LIVE"
			timer = 115.0
			AudioManager.play_ui("ui_confirm")
			round_banner.emit("BAŞLA!", "Bölgeleri koru veya rakipleri ele", Color("#3de89a"))
			_emit_hud()
	elif state == "LIVE":
		if bomb_planted:
			bomb_timer -= delta
			if is_instance_valid(bomb_entity):
				bomb_entity.update_timer(bomb_timer, delta)
			if defusing:
				defuse_progress += delta / defuse_duration
				if defuse_progress >= 1.0:
					defusing = false
					if is_instance_valid(bomb_entity):
						bomb_entity.set_defusing(false)
					if defuse_team == player.team:
						money = mini(money + 300, 16000)
						_match_cr_earned += 50
						ProfileData.record_defuse()
					AudioManager.play_2d("c4_defused", -1.5, 0.0)
					_end_round(1 - attacking_team, "BOMBA İMHA EDİLDİ")
					return
			if bomb_timer <= 0.0:
				if is_instance_valid(bomb_entity):
					bomb_entity.trigger_explosion()
				_end_round(attacking_team, "BOMBA PATLADI")
				return
		elif mode == "5v5" or mode == "2v2":
			if bomb_dropped:
				_check_dropped_bomb_pickup()
			timer -= delta
			if timer <= 0.0:
				_end_round(1 - attacking_team, "SÜRE DOLDU — SAVUNMA KAZANDI")
				return
		elif mode == "tdm":
			timer -= delta
			if timer <= 0.0:
				_finish_match(score_alpha >= score_bravo)
				return
	elif state == "ROUND_END":
		timer -= delta
		if timer <= 0.0:
			round_num += 1
			var is_half: bool = (mode == "5v5" or mode == "2v2") and (round_num == _half_round() + 1)
			if is_half:
				attacking_team = 1 - attacking_team
				money = 800
				_loss_streak = 0
			_begin_round(false, is_half)
			return

	# Throttle routine HUD broadcasts to 10Hz to keep mobile FPS locked smooth!
	_hud_emit_timer += delta
	if _hud_emit_timer >= 0.10:
		_hud_emit_timer = 0.0
		_emit_hud()

func _drop_bomb(pos: Vector3) -> void:
	if bomb_planted or bomb_dropped:
		return
	bomb_carrier = null
	bomb_dropped = true
	dropped_bomb_pos = Vector3(pos.x, maxf(pos.y, 0.0) + 0.08, pos.z)
	if is_instance_valid(dropped_bomb_node):
		dropped_bomb_node.queue_free()
	dropped_bomb_node = Node3D.new()
	dropped_bomb_node.name = "DroppedC4"
	dropped_bomb_node.position = dropped_bomb_pos
	var path: String = "res://assets/weapons/c4.glb"
	if ResourceLoader.exists(path):
		var m := (ResourceLoader.load(path) as PackedScene).instantiate() as Node3D
		if m:
			m.scale = Vector3.ONE * 2.2
			dropped_bomb_node.add_child(m)
	var beacon := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.12
	sph.height = 0.24
	beacon.mesh = sph
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("#ffab38")
	beacon.material_override = mat
	beacon.position = Vector3(0.0, 0.28, 0.0)
	dropped_bomb_node.add_child(beacon)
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

func can_player_plant(pos: Vector3) -> bool:
	if state != "LIVE" or bomb_planted or player.team != attacking_team or bomb_carrier != player:
		return false
	for s in map_node.get_bombsite_positions().values():
		var sv: Vector3 = s
		if Vector2(pos.x - sv.x, pos.z - sv.z).length() < 4.8 and absf(pos.y - sv.y) < 1.6:
			return true
	return false

func can_player_defuse(pos: Vector3) -> bool:
	return state == "LIVE" and bomb_planted and player.team != attacking_team and pos.distance_to(bomb_pos) < 3.6

func plant_bomb(p_team: int, pos: Vector3) -> bool:
	if state != "LIVE" or bomb_planted or p_team != attacking_team:
		return false
	bomb_planted = true
	bomb_dropped = false
	bomb_carrier = null
	if is_instance_valid(dropped_bomb_node):
		dropped_bomb_node.queue_free()
		dropped_bomb_node = null
	bomb_pos = Vector3(pos.x, maxf(pos.y, 0.0) + 0.04, pos.z)
	bomb_timer = 40.0
	bomb_entity = BombEntity.new()
	# Set position BEFORE add_child so _ready() plays c4_plant SFX at the actual bombsite!
	bomb_entity.position = bomb_pos
	get_parent().add_child(bomb_entity)
	if p_team == player.team:
		money = mini(money + 300, 16000)
		_match_cr_earned += 35
		ProfileData.record_plant()
	round_banner.emit("BOMBA KURULDU!", "40 saniye kaldı!", Color("#ff5040"))
	_emit_hud()
	return true

func begin_defuse(d_team: int, has_kit: bool) -> bool:
	if not bomb_planted or d_team == attacking_team or defusing:
		return false
	defusing = true
	defuse_team = d_team
	defuse_duration = 5.0 if has_kit else 10.0
	defuse_progress = 0.0
	if is_instance_valid(bomb_entity):
		bomb_entity.set_defusing(true)
	AudioManager.play_3d("c4_defuse_start", bomb_pos, 0.5, 0.02, 42.0)
	_emit_hud()
	return true

func cancel_defuse(d_team: int) -> void:
	if defusing and defuse_team == d_team:
		defusing = false
		defuse_progress = 0.0
		if is_instance_valid(bomb_entity):
			bomb_entity.set_defusing(false)
		_emit_hud()

func on_elimination(attacker: Node, victim: Node, is_hs: bool, w_id: String) -> void:
	var k_name: String = "DÜŞÜŞ"
	var k_team: int = -1
	if is_instance_valid(attacker):
		if attacker == player:
			k_name = "SEN"
			k_team = player.team
			var w: Dictionary = WeaponDB.get_weapon(w_id)
			money = mini(money + int(w.get("kill_reward", 300)), 16000)
			_match_cr_earned += (40 if is_hs else 25)
			_round_player_kills += 1
			ProfileData.record_kill(is_hs)
			if mode != "tdm":
				match _round_player_kills:
					2:
						AudioManager.play_2d("kill_double", -2.5, 0.0)
						round_banner.emit("İKİLİ ÖLDÜRME!", "Harika tempo — devam et!", Color("#3cd3e6"))
					3:
						AudioManager.play_2d("kill_triple", -2.0, 0.0)
						round_banner.emit("ÜÇLÜ SERİ!", "Raunt kontrolü sende!", Color("#a78bfa"))
					4:
						AudioManager.play_2d("kill_quad", -1.5, 0.0)
						round_banner.emit("DÖRTLÜ SERİ!", "Bir kişi kaldı!", Color("#ffab38"))
					5:
						AudioManager.play_2d("kill_ace", -1.0, 0.0)
						round_banner.emit("ACE!", "Tüm rakip takımı eledin!", Color("#ffcf56"))
		elif attacker is CombatBot:
			k_name = (attacker as CombatBot).bot_name
			k_team = (attacker as CombatBot).team
	var v_name: String = "SEN" if victim == player else ((victim as CombatBot).bot_name if victim is CombatBot else "BOT")
	var v_team: int = int(victim.team) if victim.get("team") != null else -1
	if victim == player:
		var k_hp: int = int(attacker.health) if (is_instance_valid(attacker) and attacker.get("health") != null) else 0
		last_killer_info = {"name": k_name, "weapon": w_id, "is_hs": is_hs, "hp_left": k_hp}
		ProfileData.record_death()

	if stats.has(k_name):
		stats[k_name]["kills"] += 1
		if is_hs:
			stats[k_name]["hs"] += 1
	if stats.has(v_name):
		stats[v_name]["deaths"] += 1

	killfeed_event.emit(k_name, k_team, v_name, v_team, w_id, is_hs)

	if (mode == "5v5" or mode == "2v2") and not bomb_planted and victim == bomb_carrier and is_instance_valid(victim) and victim is Node3D:
		_drop_bomb((victim as Node3D).global_position)

	if mode == "tdm":
		if k_team == 0:
			score_alpha += 1
		elif k_team == 1:
			score_bravo += 1
		_emit_hud()
		if score_alpha >= _win_score() or score_bravo >= _win_score():
			_finish_match(score_alpha >= score_bravo)
			return
		# Instant respawn in TDM with correct spawn facing!
		get_tree().create_timer(2.2).timeout.connect(func():
			if state != "LIVE" or not is_instance_valid(map_node):
				return
			if victim == player and is_instance_valid(player):
				var sp: Array[Vector3] = map_node.get_spawns(0, 5)
				player.reset_for_round(sp[randi() % sp.size()], map_node.alpha_yaw, false, "usp_s", "ak47")
			elif victim is CombatBot:
				var bot := victim as CombatBot
				var sp: Array[Vector3] = map_node.get_spawns(bot.team, 5)
				bot.reset_bot(sp[randi() % sp.size()], map_node.alpha_yaw if bot.team == 0 else map_node.bravo_yaw, _pick_bot_weapon(bot.team, false))
		)
		return

	# CS2 elimination win rules
	if state == "LIVE":
		var a_alive: int = _count_alive(0)
		var b_alive: int = _count_alive(1)
		if b_alive == 0 and (not bomb_planted or attacking_team == 0):
			_end_round(0, "ALPHA EKİBİ KAZANDI")
		elif a_alive == 0 and (not bomb_planted or attacking_team == 1):
			_end_round(1, "BRAVO EKİBİ KAZANDI")
	_emit_hud()

func _count_alive(t: int) -> int:
	var n: int = 0
	if is_instance_valid(player) and player.team == t and player.is_alive():
		n += 1
	for b in bots:
		if is_instance_valid(b) and b.team == t and b.is_alive():
			n += 1
	return n

func _end_round(winner_team: int, reason: String) -> void:
	if state == "ROUND_END" or state == "MATCH_END":
		return
	state = "ROUND_END"
	defusing = false
	defuse_progress = 0.0
	if is_instance_valid(bomb_entity):
		bomb_entity.set_defusing(false)
	timer = 3.6
	if winner_team == 0:
		score_alpha += 1
		_loss_streak = 0
		money = mini(money + 3250, 16000)
		AudioManager.play_2d("round_win", -2.0, 0.0)
		round_banner.emit("RAUND ALPHA'NIN", reason + "  (+$3250)", Color("#3cd3e6"))
	else:
		score_bravo += 1
		_loss_streak = mini(_loss_streak + 1, 5)
		var loss_bonus: int = 1400 + (_loss_streak - 1) * 500
		money = mini(money + loss_bonus, 16000)
		AudioManager.play_2d("round_lose", -2.0, 0.0)
		round_banner.emit("RAUND BRAVO'NUN", reason + "  (+$%d)" % loss_bonus, Color("#ff8a2b"))

	_emit_hud()
	if score_alpha >= _win_score() or score_bravo >= _win_score():
		_finish_match(score_alpha > score_bravo)

func get_match_summary() -> Dictionary:
	var mvp_name: String = "SEN"
	var mvp_score: int = -1
	var mvp_team: int = 0
	for nm in stats:
		var r: Dictionary = stats[nm]
		var sc: int = int(r["kills"]) * 3 + int(r["hs"])
		if sc > mvp_score:
			mvp_score = sc
			mvp_name = str(nm)
			mvp_team = int(r["team"])
	var me: Dictionary = stats.get("SEN", {"kills": 0, "deaths": 0, "hs": 0})
	return {
		"mvp_name": mvp_name,
		"mvp_team": mvp_team,
		"kills": int(me["kills"]),
		"deaths": int(me["deaths"]),
		"hs": int(me["hs"]),
		"cr_earned": _match_cr_earned,
	}

func _finish_match(won: bool) -> void:
	state = "MATCH_END"
	_match_cr_earned += (250 if won else 90)
	ProfileData.record_match_result(won)
	match_over.emit(won, score_alpha, score_bravo)
	_emit_hud()

func _emit_hud() -> void:
	var a_states: Array = []
	var b_states: Array = []
	if is_instance_valid(player):
		a_states.append(player.is_alive())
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
		"defusing": defusing,
		"defuse_progress": defuse_progress,
		"can_buy": can_buy_now(),
		"a_alive": a_states,
		"b_alive": b_states,
		"stats": stats,
	})
