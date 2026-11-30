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
var _active_bots: Array[BotController] = []
var _spawning := false

func _ready() -> void:
	call_deferred("_connect_and_spawn")

func _connect_and_spawn() -> void:
	await get_tree().process_frame
	_director = get_tree().get_first_node_in_group("match_director") as MatchDirector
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
	var alpha_count := mini(maxi(_director.players_per_team - 1, 0), alpha_spawn_points.size())
	var bravo_count := mini(_director.players_per_team, bravo_spawn_points.size())
	for index in range(alpha_count):
		_spawn_bot(MatchDirector.Team.ALPHA, alpha_spawn_points[index])
	for index in range(bravo_count):
		_spawn_bot(MatchDirector.Team.BRAVO, bravo_spawn_points[index])
	_spawning = false

func _clear_previous_bots() -> void:
	for bot in _active_bots:
		if is_instance_valid(bot):
			bot.queue_free()
	_active_bots.clear()

func _spawn_bot(bot_team: MatchDirector.Team, spawn_position: Vector3) -> void:
	var bot := bot_scene.instantiate() as BotController
	if bot == null:
		push_error("Bot scene root must use BotController.")
		return
	bot.team = int(bot_team)
	bot.position = spawn_position
	get_parent().add_child(bot)
	_active_bots.append(bot)
