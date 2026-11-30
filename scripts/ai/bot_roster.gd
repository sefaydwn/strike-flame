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

func _ready() -> void:
	call_deferred("_spawn_roster")

func _spawn_roster() -> void:
	await get_tree().process_frame
	var director := get_tree().get_first_node_in_group("match_director") as MatchDirector
	if not is_instance_valid(director) or bot_scene == null:
		return
	var alpha_count := mini(maxi(director.players_per_team - 1, 0), alpha_spawn_points.size())
	var bravo_count := mini(director.players_per_team, bravo_spawn_points.size())
	for index in range(alpha_count):
		_spawn_bot(MatchDirector.Team.ALPHA, alpha_spawn_points[index])
	for index in range(bravo_count):
		_spawn_bot(MatchDirector.Team.BRAVO, bravo_spawn_points[index])

func _spawn_bot(bot_team: MatchDirector.Team, spawn_position: Vector3) -> void:
	var bot := bot_scene.instantiate() as BotController
	bot.team = int(bot_team)
	bot.position = spawn_position
	get_parent().add_child(bot)
