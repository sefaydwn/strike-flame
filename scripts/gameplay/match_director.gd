extends Node3D
class_name MatchDirector

signal round_started(round_number: int)
signal round_ended(round_number: int, winner: String)
signal match_ended(winner: String)

enum MatchState { WARMUP, BUY_PHASE, LIVE, ROUND_END, MATCH_END }
enum Team { ATTACKERS, DEFENDERS }

@export_range(1, 13) var rounds_to_win := 13
@export var buy_phase_seconds := 15.0
@export var round_seconds := 115.0

var state: MatchState = MatchState.WARMUP
var round_number := 0
var attacker_score := 0
var defender_score := 0
var attacker_money := 800
var defender_money := 800
var time_left := 0.0
var half_swapped := false

func _ready() -> void:
	start_next_round()

func _process(delta: float) -> void:
	if state == MatchState.BUY_PHASE or state == MatchState.LIVE:
		time_left = maxf(time_left - delta, 0.0)
		if time_left <= 0.0:
			if state == MatchState.BUY_PHASE:
				begin_live_round()
			else:
				finish_round("defenders")

func start_next_round() -> void:
	if state == MatchState.MATCH_END:
		return
	round_number += 1
	if round_number == 13 and not half_swapped:
		half_swapped = true
		var old_attackers := attacker_score
		attacker_score = defender_score
		defender_score = old_attackers
		var old_money := attacker_money
		attacker_money = defender_money
		defender_money = old_money
	state = MatchState.BUY_PHASE
	time_left = buy_phase_seconds
	round_started.emit(round_number)

func begin_live_round() -> void:
	if state != MatchState.BUY_PHASE:
		return
	state = MatchState.LIVE
	time_left = round_seconds

func finish_round(winner: String) -> void:
	if state != MatchState.LIVE:
		return
	state = MatchState.ROUND_END
	if winner == "attackers":
		attacker_score += 1
		attacker_money += 3250
	else:
		defender_score += 1
		defender_money += 3250
	round_ended.emit(round_number, winner)
	if attacker_score >= rounds_to_win or defender_score >= rounds_to_win:
		state = MatchState.MATCH_END
		match_ended.emit(winner)
	else:
		await get_tree().create_timer(3.0).timeout
		start_next_round()

func can_buy() -> bool:
	return state == MatchState.BUY_PHASE

func spend(team: Team, amount: int) -> bool:
	if amount < 0:
		return false
	if team == Team.ATTACKERS and attacker_money >= amount:
		attacker_money -= amount
		return true
	if team == Team.DEFENDERS and defender_money >= amount:
		defender_money -= amount
		return true
	return false
