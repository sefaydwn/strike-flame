extends SceneTree

func _finish_round_and_wait(director: MatchDirector, winning_side: String) -> void:
	director.finish_round(winning_side)
	await create_timer(0.02).timeout
	await process_frame

func _initialize() -> void:
	call_deferred("_run_match_tests")

func _run_match_tests() -> void:
	# Exercise the exact menu button path that has failed on device.
	var menu_packed := load("res://scenes/ui/main_menu.tscn") as PackedScene
	assert(menu_packed != null)
	var menu := menu_packed.instantiate() as Control
	root.add_child(menu)
	current_scene = menu
	await process_frame
	menu.call("_start_match")
	await process_frame
	await process_frame
	assert(current_scene != menu)
	assert(current_scene != null and current_scene.name == "Game")
	var loaded_map := get_first_node_in_group("tactical_map") as TacticalMap
	assert(loaded_map != null)
	assert(not loaded_map.get_team_spawn_points(0, 1).is_empty())
	assert(not loaded_map.get_team_spawn_points(1, 1).is_empty())
	current_scene.queue_free()
	current_scene = null
	await process_frame
	await process_frame

	set_meta("selected_game_mode", "1v1 Düello")
	var duel_scene := load("res://scenes/game.tscn")
	assert(duel_scene != null)
	var duel_root: Node = duel_scene.instantiate()
	root.add_child(duel_root)
	await process_frame
	await physics_frame
	await process_frame
	await physics_frame
	var duel_director := root.get_node("Game/MatchDirector") as MatchDirector
	assert(duel_director != null)
	assert(duel_director.players_per_team == 1)
	assert(duel_director.state == MatchDirector.MatchState.BUY_PHASE)
	assert(get_nodes_in_group("team_bravo").size() == 1)
	var dust_map := get_first_node_in_group("tactical_map") as TacticalMap
	assert(dust_map != null)
	var dust_routes := dust_map.get_route_landmarks()
	assert(dust_routes.has("A Long"))
	assert(dust_routes.has("Mid Doors"))
	assert(dust_routes.has("B Tunnels"))
	assert(dust_routes.has("Catwalk"))
	assert(dust_map.get_navigation_obstacles().size() >= 14)
	assert(dust_map.get_bombsite_positions().has("A"))
	assert(dust_map.get_bombsite_positions().has("B"))
	duel_root.queue_free()
	await process_frame
	set_meta("selected_game_mode", "2v2 Yoldaş")
	var duo := MatchDirector.new()
	root.add_child(duo)
	await process_frame
	assert(duo.players_per_team == 2)
	assert(duo.alpha_alive == 2)
	assert(duo.bravo_alive == 2)
	duo.queue_free()
	await process_frame
	set_meta("selected_game_mode", "5v5 Rekabetçi")

	var director := MatchDirector.new()
	director.round_reset_seconds = 0.001
	root.add_child(director)
	await process_frame

	assert(director.state == MatchDirector.MatchState.BUY_PHASE)
	assert(director.can_buy())
	assert(director.alpha_money == 800)
	var first_half_side := director.alpha_attacks
	assert(director.spend(MatchDirector.Team.ALPHA, 400))
	assert(director.alpha_money == 400)
	assert(not director.spend(MatchDirector.Team.ALPHA, 99999))
	assert(not director.spend(MatchDirector.Team.BRAVO, -1))

	for round_index in range(24):
		assert(director.state == MatchDirector.MatchState.BUY_PHASE)
		director.begin_live_round()
		var alpha_wins := round_index % 2 == 0
		var winning_side := "attackers" if alpha_wins == director.alpha_attacks else "defenders"
		await _finish_round_and_wait(director, winning_side)
		if round_index == 11:
			assert(director.alpha_attacks != first_half_side)

	assert(director.overtime)
	assert(director.alpha_score == 12)
	assert(director.bravo_score == 12)
	assert(director.state == MatchDirector.MatchState.BUY_PHASE)
	assert(director.alpha_money == 10000)
	assert(director.bravo_money == 10000)

	var overtime_start_side := director.alpha_attacks
	for round_index in range(4):
		assert(director.state == MatchDirector.MatchState.BUY_PHASE)
		director.begin_live_round()
		var alpha_attacking := director.alpha_attacks
		await _finish_round_and_wait(director, "attackers" if alpha_attacking else "defenders")
		if round_index == 2:
			assert(director.alpha_attacks != overtime_start_side)

	assert(director.state == MatchDirector.MatchState.MATCH_END)
	assert(director.alpha_score == 16)
	assert(director.bravo_score == 12)

	var regulation := MatchDirector.new()
	regulation.round_reset_seconds = 0.001
	root.add_child(regulation)
	await process_frame
	for _round_index in range(13):
		assert(regulation.state == MatchDirector.MatchState.BUY_PHASE)
		regulation.begin_live_round()
		var alpha_attacking := regulation.alpha_attacks
		await _finish_round_and_wait(regulation, "attackers" if alpha_attacking else "defenders")
	assert(regulation.state == MatchDirector.MatchState.MATCH_END)
	assert(regulation.alpha_score == 13)
	assert(regulation.bravo_score == 0)

	var bomb_match := MatchDirector.new()
	bomb_match.round_reset_seconds = 0.001
	bomb_match.bomb_fuse_seconds = 0.2
	bomb_match.defuse_kit_seconds = 0.01
	root.add_child(bomb_match)
	await process_frame
	bomb_match.begin_live_round()
	var attacking_team: MatchDirector.Team = bomb_match.get_attacking_team()
	var defending_team: MatchDirector.Team = bomb_match.get_defending_team()
	assert(bomb_match.plant_bomb(attacking_team))
	assert(not bomb_match.plant_bomb(defending_team))
	assert(bomb_match.begin_defuse(defending_team, true))
	await create_timer(0.04).timeout
	await process_frame
	assert(not bomb_match.bomb_planted)
	assert(bomb_match.state == MatchDirector.MatchState.BUY_PHASE)
	if attacking_team == MatchDirector.Team.ALPHA:
		assert(bomb_match.bravo_score == 1)
	else:
		assert(bomb_match.alpha_score == 1)

	var elimination_match := MatchDirector.new()
	elimination_match.round_reset_seconds = 0.001
	root.add_child(elimination_match)
	await process_frame
	elimination_match.begin_live_round()
	var eliminated_attacker: MatchDirector.Team = elimination_match.get_attacking_team()
	for _player_index in range(elimination_match.players_per_team):
		elimination_match.register_player_eliminated(eliminated_attacker)
	await create_timer(0.05).timeout
	await process_frame
	assert(elimination_match.state == MatchDirector.MatchState.BUY_PHASE)
	assert(elimination_match.round_number == 2)
	quit(0)
