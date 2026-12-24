extends Node

@export var bot_scene: PackedScene
@export var alpha_spawn_points: Array[Vector3] = [
	Vector3(-5.0, 0.0, 7.0),
	Vector3(5.0, 0.0, 7.0),
	Vector3(-9.0, 0.0, 4.0),
	Vector3(9.0, 0.0, 4.0)
]
@export var bravo_spawn_points: Array[Vector3] = [
	Vector3(-7.0, 0.0, -7.0),
	Vector3(-3.5, 0.0, -9.0),
	Vector3(0.0, 0.0, -10.0),
	Vector3(3.5, 0.0, -9.0),
	Vector3(7.0, 0.0, -7.0)
]

var _director: MatchDirector
var _map: TacticalMap
var _active_bots: Array[BotController] = []
var _spawning := false

func _ready() -> void:
	call_deferred("_connect_and_spawn")

func _connect_and_spawn() -> void:
	await get_tree().process_frame
	_director = get_tree().get_first_node_in_group("match_director") as MatchDirector
	_map = get_tree().get_first_node_in_group("tactical_map") as TacticalMap
	if not is_instance_valid(_director) or bot_scene == null:
		push_warning("BotRoster requires a MatchDirector and bot scene.")
		return
	if not _director.round_started.is_connected(_on_round_started):
		_director.round_started.connect(_on_round_started)
	_spawn_roster()

func _on_round_started(_round_number: int) -> void:
	_spawn_roster()

func _spawn_roster() -> void:
	if _spawning or not is_instance_valid(_director) or bot_scene == null:
		return
	_spawning = true
	_clear_previous_bots()
	# Production Dust II spawns must use the baked Recast region. Wait for its
	# async build once per roster instead of creating bots on disconnected points.
	await get_tree().physics_frame
	if is_instance_valid(_map) and _map.selected_map == "Dust II" and bool(_map.get_meta("using_production_map", false)):
		var navigation_setup := get_tree().get_first_node_in_group("navigation_setup")
		for _bake_frame in range(240):
			if is_instance_valid(navigation_setup) and bool(navigation_setup.get_meta("navigation_bake_complete", false)):
				break
			await get_tree().physics_frame
		if not is_instance_valid(navigation_setup) or not bool(navigation_setup.get_meta("production_navigation_baked", false)):
			push_error("BotRoster stopped spawning: Dust II production navigation did not bake.")
			_spawning = false
			return
	var alpha_count := maxi(_director.players_per_team - 1, 0)
	var bravo_count := _director.players_per_team
	var alpha_points := _get_spawn_points(MatchDirector.Team.ALPHA, alpha_count, alpha_spawn_points)
	var bravo_points := _get_spawn_points(MatchDirector.Team.BRAVO, bravo_count, bravo_spawn_points)
	for index in range(alpha_points.size()):
		_spawn_bot(MatchDirector.Team.ALPHA, alpha_points[index], index, maxi(alpha_points.size(), 1))
	for index in range(bravo_points.size()):
		_spawn_bot(MatchDirector.Team.BRAVO, bravo_points[index], index, maxi(bravo_points.size(), 1))
	_spawning = false

func _clear_previous_bots() -> void:
	for bot in _active_bots:
		if is_instance_valid(bot):
			bot.queue_free()
	_active_bots.clear()

func _spawn_bot(bot_team: MatchDirector.Team, spawn_position: Vector3, squad_slot: int, squad_size: int) -> void:
	var bot := bot_scene.instantiate() as BotController
	if bot == null:
		push_error("Bot scene root must use BotController.")
		return
	bot.team = int(bot_team)
	bot.squad_slot = squad_slot
	bot.squad_size = squad_size
	bot.weapon_id = _select_bot_weapon(bot_team, squad_slot)
	_apply_bot_equipment_loadout(bot, bot_team, squad_slot)
	bot.position = spawn_position
	get_parent().add_child(bot)
	_director.register_combatant(bot, int(bot_team))
	_active_bots.append(bot)
	if OS.is_debug_build():
		var side_label := "T" if bot_team == _director.get_attacking_team() else "CT"
		print("Bot spawn assigned: team=%d side=%s squad_slot=%d position=%s" % [int(bot_team), side_label, squad_slot, str(bot.global_position)])

func _apply_bot_equipment_loadout(bot: BotController, bot_team: MatchDirector.Team, squad_slot: int) -> void:
	var team_money := _director.alpha_money if bot_team == MatchDirector.Team.ALPHA else _director.bravo_money
	var per_player_share := float(team_money) / float(maxi(_director.players_per_team, 1))
	# Bots model an individual share of the team wallet; the full squad is not
	# charged sequentially for identical armor buys.
	bot.armor_points = 100 if per_player_share >= 650.0 else 0
	bot.has_helmet = per_player_share >= 1000.0
	bot.has_defuse_kit = bot_team == _director.get_defending_team() and squad_slot == 0


func _select_bot_weapon(bot_team: MatchDirector.Team, squad_slot: int) -> String:
	if _director.is_pistol_round():
		return "glock_18" if bot_team == _director.get_attacking_team() else "usp_s"
	var team_money := _director.alpha_money if bot_team == MatchDirector.Team.ALPHA else _director.bravo_money
	var is_attacker := bot_team == _director.get_attacking_team()
	if team_money >= 4750 and squad_slot == 0:
		return "awp"
	if team_money >= 3000:
		if squad_slot == 1:
			return "sg553" if is_attacker else "aug"
		return "ak47" if is_attacker else "m4a4"
	if team_money >= 2050:
		return "galil_ar" if is_attacker else "famas"
	if team_money >= 1250:
		return "mac10" if is_attacker else "mp9"
	if team_money >= 700:
		return "desert_eagle"
	return "glock_18" if is_attacker else "usp_s"


func _get_spawn_points(team: MatchDirector.Team, count: int, fallback: Array[Vector3]) -> Array[Vector3]:
	if is_instance_valid(_map):
		# The local player occupies Alpha slot 0; Alpha bots must begin at slot 1.
		# Bravo has no local human player in this offline 5v5 setup.
		var start_index := 1 if team == MatchDirector.Team.ALPHA else 0
		var spawn_side := 0
		if team == MatchDirector.Team.ALPHA:
			spawn_side = 0 if _director.alpha_attacks else 1
		else:
			spawn_side = 1 if _director.alpha_attacks else 0
		return _map.get_team_spawn_points(spawn_side, count, start_index)
	# The emergency fallback arrays contain bots only, so do not skip a slot.
	var points: Array[Vector3] = []
	for index in range(mini(count, fallback.size())):
		points.append(fallback[index])
	return points
