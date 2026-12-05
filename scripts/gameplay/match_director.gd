extends Node3D
class_name MatchDirector

signal round_started(round_number: int)
signal buy_phase_started(round_number: int, duration: float, pistol_round: bool)
signal live_phase_started(round_number: int, duration: float)
signal round_ended(round_number: int, winning_team: String)
signal score_changed(alpha_score: int, bravo_score: int)
signal economy_changed(alpha_money: int, bravo_money: int)
signal sides_swapped(alpha_attacks: bool)
signal overtime_started(set_number: int)
signal bomb_plant_completed(team: int, fuse_seconds: float)
signal bomb_defused(team: int)
signal bomb_detonated
signal player_eliminated(team: int, alive_remaining: int)
signal kill_awarded(team: int, reward: int)
signal match_ended(winning_team: String)

enum MatchState { WARMUP, BUY_PHASE, LIVE, ROUND_END, MATCH_END }
enum Team { ALPHA, BRAVO }

@export_range(1, 13) var rounds_to_win := 13
@export_range(1, 60) var buy_phase_seconds := 15.0
@export_range(30, 180) var round_seconds := 115.0
@export_range(1, 10) var round_reset_seconds := 3.0
@export_range(1, 5) var players_per_team := 5
@export var starting_money := 800
@export var round_win_reward := 3250
@export var kill_reward := 300
@export var bomb_plant_reward := 300
@export_range(10.0, 90.0) var bomb_fuse_seconds := 40.0
@export_range(1.0, 15.0) var defuse_seconds := 10.0
@export_range(1.0, 10.0) var defuse_kit_seconds := 5.0

const LOSS_BONUSES := [1400, 1900, 2400, 2900, 3400]

var state: MatchState = MatchState.WARMUP
var round_number := 0
var alpha_score := 0
var bravo_score := 0
var alpha_money := 800
var bravo_money := 800
var alpha_loss_streak := 0
var bravo_loss_streak := 0
var alpha_attacks := true
var time_left := 0.0
var overtime := false
var overtime_set := 0
var overtime_rounds_played := 0
var overtime_alpha_score := 0
var overtime_bravo_score := 0
var alpha_alive := 5
var bravo_alive := 5
var alpha_kills := 0
var bravo_kills := 0
var alpha_deaths := 0
var bravo_deaths := 0
var player_stats: Dictionary = {}
var bomb_planted := false
var bomb_time_left := 0.0
var bomb_position := Vector3.ZERO
var _defuse_time_left := 0.0
var _defusing_team: Team = Team.BRAVO
var _defusing := false
var _round_transition_pending := false

func _ready() -> void:
	add_to_group("match_director")
	# The menu stores the selected mode on SceneTree before loading this scene.
	# Apply it before the first round signal so BotRoster builds the correct teams.
	var selected_mode := str(get_tree().get_meta("selected_game_mode", "5v5 Rekabetçi"))
	players_per_team = 1 if selected_mode.begins_with("1v1") else (2 if selected_mode.begins_with("2v2") else 5)
	alpha_alive = players_per_team
	bravo_alive = players_per_team
	start_next_round()

func _process(delta: float) -> void:
	if state != MatchState.BUY_PHASE and state != MatchState.LIVE:
		return
	if state == MatchState.BUY_PHASE:
		time_left = maxf(time_left - delta, 0.0)
		if time_left <= 0.0:
			begin_live_round()
		return

	if bomb_planted:
		bomb_time_left = maxf(bomb_time_left - delta, 0.0)
		if _defusing:
			_defuse_time_left = maxf(_defuse_time_left - delta, 0.0)
			if _defuse_time_left <= 0.0:
				_complete_defuse()
				return
		if bomb_time_left <= 0.0 and state == MatchState.LIVE:
			bomb_planted = false
			_defusing = false
			bomb_detonated.emit()
			finish_round("attackers")
		return

	time_left = maxf(time_left - delta, 0.0)
	if time_left <= 0.0:
		finish_round("defenders")

func start_next_round() -> void:
	if state == MatchState.MATCH_END:
		return
	round_number += 1
	if not overtime and round_number == 13:
		alpha_attacks = not alpha_attacks
		sides_swapped.emit(alpha_attacks)
	state = MatchState.BUY_PHASE
	time_left = buy_phase_seconds
	_round_transition_pending = false
	bomb_planted = false
	bomb_time_left = 0.0
	bomb_position = Vector3.ZERO
	_defusing = false
	_defuse_time_left = 0.0
	alpha_alive = players_per_team
	bravo_alive = players_per_team
	var pistol_round := round_number == 1 or round_number == 13 or (overtime and overtime_rounds_played == 0)
	round_started.emit(round_number)
	buy_phase_started.emit(round_number, buy_phase_seconds, pistol_round)

func begin_live_round() -> void:
	if state != MatchState.BUY_PHASE:
		return
	state = MatchState.LIVE
	time_left = round_seconds
	live_phase_started.emit(round_number, round_seconds)

func finish_round(winning_side: String) -> void:
	if state != MatchState.LIVE or _round_transition_pending:
		return
	if winning_side != "attackers" and winning_side != "defenders":
		push_warning("finish_round expects attackers or defenders.")
		return
	_round_transition_pending = true
	state = MatchState.ROUND_END
	bomb_planted = false
	bomb_position = Vector3.ZERO
	_defusing = false
	var alpha_won := (winning_side == "attackers") == alpha_attacks
	if alpha_won:
		alpha_score += 1
		alpha_money += round_win_reward
		alpha_loss_streak = 0
		bravo_loss_streak += 1
		bravo_money += _loss_bonus(bravo_loss_streak)
	else:
		bravo_score += 1
		bravo_money += round_win_reward
		bravo_loss_streak = 0
		alpha_loss_streak += 1
		alpha_money += _loss_bonus(alpha_loss_streak)
	score_changed.emit(alpha_score, bravo_score)
	economy_changed.emit(alpha_money, bravo_money)
	var winning_team := "alpha" if alpha_won else "bravo"
	round_ended.emit(round_number, winning_team)

	if not overtime:
		if alpha_score >= rounds_to_win or bravo_score >= rounds_to_win:
			_end_match(winning_team)
			return
		if round_number >= 24 and alpha_score == bravo_score:
			_begin_overtime()
			return
	else:
		if alpha_won:
			overtime_alpha_score += 1
		else:
			overtime_bravo_score += 1
		overtime_rounds_played += 1
		var overtime_winner := _overtime_set_winner()
		if overtime_winner != "":
			_end_match(overtime_winner)
			return
		if overtime_rounds_played == 3:
			alpha_attacks = not alpha_attacks
			sides_swapped.emit(alpha_attacks)
		elif overtime_rounds_played >= 6:
			overtime_set += 1
			overtime_rounds_played = 0
			overtime_alpha_score = 0
			overtime_bravo_score = 0
			alpha_attacks = not alpha_attacks
			alpha_money = 10000
			bravo_money = 10000
			alpha_loss_streak = 0
			bravo_loss_streak = 0
			overtime_started.emit(overtime_set)
			sides_swapped.emit(alpha_attacks)
			economy_changed.emit(alpha_money, bravo_money)

	_schedule_round_transition()

func plant_bomb(team: Team, at_position: Vector3 = Vector3.ZERO) -> bool:
	if state != MatchState.LIVE or bomb_planted or team != get_attacking_team():
		return false
	bomb_planted = true
	bomb_position = at_position
	bomb_time_left = bomb_fuse_seconds
	_defusing = false
	award_bomb_plant()
	bomb_plant_completed.emit(team, bomb_fuse_seconds)
	return true

func begin_defuse(team: Team, has_kit: bool = false) -> bool:
	if state != MatchState.LIVE or not bomb_planted or team != get_defending_team() or _defusing:
		return false
	_defusing = true
	_defusing_team = team
	_defuse_time_left = defuse_kit_seconds if has_kit else defuse_seconds
	return true

func cancel_defuse(team: Team) -> void:
	if _defusing and team == _defusing_team:
		_defusing = false
		_defuse_time_left = 0.0

func _complete_defuse() -> void:
	if not _defusing or state != MatchState.LIVE:
		return
	_defusing = false
	bomb_planted = false
	bomb_defused.emit(_defusing_team)
	finish_round("defenders")

func register_player_eliminated(team: Team) -> void:
	if state != MatchState.LIVE:
		return
	var remaining: int
	if team == Team.ALPHA:
		alpha_alive = maxi(alpha_alive - 1, 0)
		remaining = alpha_alive
	else:
		bravo_alive = maxi(bravo_alive - 1, 0)
		remaining = bravo_alive
	player_eliminated.emit(team, remaining)
	if remaining > 0:
		return
	var eliminated_team_attacks := team == get_attacking_team()
	if eliminated_team_attacks and bomb_planted:
		return
	finish_round("defenders" if eliminated_team_attacks else "attackers")

func _loss_bonus(streak: int) -> int:
	return LOSS_BONUSES[mini(streak - 1, LOSS_BONUSES.size() - 1)]

func _overtime_set_winner() -> String:
	if overtime_alpha_score >= 4 and overtime_alpha_score - overtime_bravo_score >= 2:
		return "alpha"
	if overtime_bravo_score >= 4 and overtime_bravo_score - overtime_alpha_score >= 2:
		return "bravo"
	return ""

func _begin_overtime() -> void:
	overtime = true
	overtime_set = 1
	overtime_rounds_played = 0
	overtime_alpha_score = 0
	overtime_bravo_score = 0
	alpha_money = 10000
	bravo_money = 10000
	alpha_loss_streak = 0
	bravo_loss_streak = 0
	economy_changed.emit(alpha_money, bravo_money)
	overtime_started.emit(overtime_set)
	_schedule_round_transition()

func _schedule_round_transition() -> void:
	get_tree().create_timer(round_reset_seconds).timeout.connect(_on_round_reset_timeout)

func _on_round_reset_timeout() -> void:
	if is_inside_tree() and state == MatchState.ROUND_END:
		start_next_round()

func _end_match(winning_team: String) -> void:
	state = MatchState.MATCH_END
	_record_local_career_result(winning_team)
	match_ended.emit(winning_team)


func _record_local_career_result(winning_team: String) -> void:
	var profile := get_node_or_null("/root/ProfileData")
	var local_player := get_tree().get_first_node_in_group("local_player")
	if not is_instance_valid(profile) or not is_instance_valid(local_player):
		return
	var key := str(local_player.get_instance_id())
	var row: Dictionary = player_stats.get(key, {})
	var won := winning_team.to_lower() == "alpha"
	profile.call("record_match", won, int(row.get("kills", 0)), int(row.get("deaths", 0)))

func can_buy() -> bool:
	return state == MatchState.BUY_PHASE

func is_pistol_round() -> bool:
	return round_number == 1 or round_number == 13 or (overtime and overtime_rounds_played == 0)

func spend(team: Team, amount: int) -> bool:
	if not can_buy() or amount <= 0:
		return false
	if team == Team.ALPHA and alpha_money >= amount:
		alpha_money -= amount
	elif team == Team.BRAVO and bravo_money >= amount:
		bravo_money -= amount
	else:
		return false
	economy_changed.emit(alpha_money, bravo_money)
	return true

func register_combatant(player: Node, player_team: int) -> void:
	if not is_instance_valid(player):
		return
	var key := str(player.get_instance_id())
	if player_stats.has(key):
		return
	player_stats[key] = {"name": str(player.name), "team": player_team, "kills": 0, "deaths": 0}


func record_elimination(killer_team: int, victim_team: Team, killer: Node = null, victim: Node = null) -> void:
	if state != MatchState.LIVE:
		return
	if victim_team == Team.ALPHA:
		alpha_deaths += 1
	else:
		bravo_deaths += 1
	_record_player_death(victim, victim_team)
	if killer_team < 0 or killer_team == victim_team:
		return
	if killer_team == Team.ALPHA:
		alpha_kills += 1
		alpha_money += kill_reward
	else:
		bravo_kills += 1
		bravo_money += kill_reward
	_record_player_kill(killer, killer_team)
	economy_changed.emit(alpha_money, bravo_money)
	kill_awarded.emit(killer_team, kill_reward)


func _record_player_kill(player: Node, player_team: int) -> void:
	if not is_instance_valid(player):
		return
	var key := str(player.get_instance_id())
	var entry: Dictionary = player_stats.get(key, {"name": player.name, "team": player_team, "kills": 0, "deaths": 0})
	entry["kills"] = int(entry.get("kills", 0)) + 1
	entry["name"] = str(player.name)
	entry["team"] = player_team
	player_stats[key] = entry


func _record_player_death(player: Node, player_team: Team) -> void:
	if not is_instance_valid(player):
		return
	var key := str(player.get_instance_id())
	var entry: Dictionary = player_stats.get(key, {"name": player.name, "team": int(player_team), "kills": 0, "deaths": 0})
	entry["deaths"] = int(entry.get("deaths", 0)) + 1
	entry["name"] = str(player.name)
	entry["team"] = int(player_team)
	player_stats[key] = entry


func get_player_scoreboard_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for entry in player_stats.values():
		rows.append(entry.duplicate())
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a.get("kills", 0)) == int(b.get("kills", 0)):
			return int(a.get("deaths", 0)) < int(b.get("deaths", 0))
		return int(a.get("kills", 0)) > int(b.get("kills", 0)))
	return rows


func award_kill(team: Team) -> void:
	# Kept for non-character reward sources; character deaths use record_elimination().
	if state != MatchState.LIVE:
		return
	if team == Team.ALPHA:
		alpha_money += kill_reward
	else:
		bravo_money += kill_reward
	economy_changed.emit(alpha_money, bravo_money)
	kill_awarded.emit(team, kill_reward)

func award_bomb_plant() -> void:
	var attacking_team := get_attacking_team()
	if attacking_team == Team.ALPHA:
		alpha_money += bomb_plant_reward
	else:
		bravo_money += bomb_plant_reward
	economy_changed.emit(alpha_money, bravo_money)

func get_attacking_team() -> Team:
	return Team.ALPHA if alpha_attacks else Team.BRAVO

func get_defending_team() -> Team:
	return Team.BRAVO if alpha_attacks else Team.ALPHA
