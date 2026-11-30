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
signal match_ended(winning_team: String)

enum MatchState { WARMUP, BUY_PHASE, LIVE, ROUND_END, MATCH_END }
enum Team { ALPHA, BRAVO }

@export_range(1, 13) var rounds_to_win := 13
@export_range(1, 60) var buy_phase_seconds := 15.0
@export_range(30, 180) var round_seconds := 115.0
@export_range(1, 10) var round_reset_seconds := 3.0
@export var starting_money := 800
@export var round_win_reward := 3250
@export var kill_reward := 300
@export var bomb_plant_reward := 300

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
var _round_transition_pending := false

func _ready() -> void:
	add_to_group("match_director")
	start_next_round()

func _process(delta: float) -> void:
	if state != MatchState.BUY_PHASE and state != MatchState.LIVE:
		return
	time_left = maxf(time_left - delta, 0.0)
	if time_left > 0.0:
		return
	if state == MatchState.BUY_PHASE:
		begin_live_round()
	else:
		# Time expiration is a defender win unless a bomb has already been planted.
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
			await _begin_overtime()
			return
	else:
		if alpha_won:
			overtime_alpha_score += 1
		else:
			overtime_bravo_score += 1
		overtime_rounds_played += 1
		if _overtime_set_winner() != "":
			_end_match(_overtime_set_winner())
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

	await get_tree().create_timer(round_reset_seconds).timeout
	if is_inside_tree() and state == MatchState.ROUND_END:
		start_next_round()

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
	await get_tree().create_timer(round_reset_seconds).timeout
	if is_inside_tree() and state == MatchState.ROUND_END:
		start_next_round()

func _end_match(winning_team: String) -> void:
	state = MatchState.MATCH_END
	match_ended.emit(winning_team)

func can_buy() -> bool:
	return state == MatchState.BUY_PHASE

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

func award_kill(team: Team) -> void:
	if team == Team.ALPHA:
		alpha_money += kill_reward
	else:
		bravo_money += kill_reward
	economy_changed.emit(alpha_money, bravo_money)

func award_bomb_plant() -> void:
	var attacking_team := Team.ALPHA if alpha_attacks else Team.BRAVO
	if attacking_team == Team.ALPHA:
		alpha_money += bomb_plant_reward
	else:
		bravo_money += bomb_plant_reward
	economy_changed.emit(alpha_money, bravo_money)

func get_attacking_team() -> Team:
	return Team.ALPHA if alpha_attacks else Team.BRAVO

func get_defending_team() -> Team:
	return Team.BRAVO if alpha_attacks else Team.ALPHA
