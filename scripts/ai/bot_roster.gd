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
	# Let round-state listeners and NavigationServer finish their frame before agents appear.
	await get_tree().physics_frame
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
	bot.position = spawn_position
	get_parent().add_child(bot)
	_director.register_combatant(bot, int(bot_team))
	_active_bots.append(bot)

func _get_spawn_points(team: MatchDirector.Team, count: int, fallback: Array[Vector3]) -> Array[Vector3]:
	if is_instance_valid(_map):
		return _map.get_team_spawn_points(int(team), count)
	var points: Array[Vector3] = []
	for index in range(mini(count, fallback.size())):
		points.append(fallback[index])
	return points
