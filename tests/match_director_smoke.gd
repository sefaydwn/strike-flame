extends SceneTree

func _initialize() -> void:
	call_deferred("_run_match_tests")

func _run_match_tests() -> void:
	var director := MatchDirector.new()
	director.round_reset_seconds = 0.001
	root.add_child(director)
	await process_frame

	assert(director.state == MatchDirector.MatchState.BUY_PHASE)
	assert(director.can_buy())
	assert(director.alpha_money == 800)
	assert(director.spend(MatchDirector.Team.ALPHA, 400))
	assert(director.alpha_money == 400)
	assert(not director.spend(MatchDirector.Team.ALPHA, 99999))
	assert(not director.spend(MatchDirector.Team.BRAVO, -1))

	for round_index in range(24):
		assert(director.state == MatchDirector.MatchState.BUY_PHASE)
		director.begin_live_round()
		var alpha_wins := round_index % 2 == 0
		var winning_side := "attackers" if alpha_wins == director.alpha_attacks else "defenders"
		await director.finish_round(winning_side)

	assert(director.overtime)
	assert(director.alpha_score == 12)
	assert(director.bravo_score == 12)
	assert(director.state == MatchDirector.MatchState.BUY_PHASE)
	assert(director.alpha_money == 10000)
	assert(director.bravo_money == 10000)

	for _round_index in range(4):
		assert(director.state == MatchDirector.MatchState.BUY_PHASE)
		director.begin_live_round()
		var alpha_attacking := director.alpha_attacks
		await director.finish_round("attackers" if alpha_attacking else "defenders")

	assert(director.state == MatchDirector.MatchState.MATCH_END)
	assert(director.alpha_score == 16)
	assert(director.bravo_score == 12)
	quit(0)
