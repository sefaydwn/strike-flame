extends SceneTree

func _finish_round_and_wait(director: MatchDirector, winning_side: String) -> void:
	director.finish_round(winning_side)
	await create_timer(0.02).timeout
	await process_frame

func _check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		quit(1)

func _initialize() -> void:
	var watchdog := create_timer(90.0)
	watchdog.timeout.connect(_on_test_timeout)
	call_deferred("_run_match_tests")

func _on_test_timeout() -> void:
	push_error("Match regression tests timed out.")
	quit(124)

func _run_match_tests() -> void:
	# Weapon damage should stay consistent up close, then taper toward long range.
	var damage_probe := WeaponBase.new()
	damage_probe.damage = 40
	damage_probe.damage_falloff_start = 10.0
	damage_probe.minimum_damage_multiplier = 0.5
	damage_probe.max_range = 50.0
	_check(damage_probe.get_damage_at_distance(5.0) == 40, "Weapon damage must remain full inside its falloff start.")
	_check(damage_probe.get_damage_at_distance(30.0) == 30, "Weapon damage must interpolate through the configured falloff range.")
	_check(damage_probe.get_damage_at_distance(50.0) == 20, "Weapon damage must reach its configured minimum at max range.")
	_check(damage_probe.get_damage_at_distance(50.0, true) == 80, "Headshot multiplier must apply after range falloff.")
	damage_probe.free()

	# Exercise the exact menu button path that has failed on device.
	var menu_packed := load("res://scenes/ui/main_menu.tscn") as PackedScene
	_check(menu_packed != null, "Assertion failed at test line 14")
	var menu := menu_packed.instantiate() as Control
	root.add_child(menu)
	current_scene = menu
	await process_frame
	menu.call("_select_mode", "5v5 Rekabetçi")
	menu.call("_start_match")
	await process_frame
	await process_frame
	_check(current_scene != menu, "Assertion failed at test line 22")
	_check(current_scene != null and current_scene.name == "Game", "Assertion failed at test line 23")
	var loaded_map := get_first_node_in_group("tactical_map") as TacticalMap
	_check(loaded_map != null, "Assertion failed at test line 25")
	_check(not loaded_map.get_team_spawn_points(0, 1).is_empty(), "Assertion failed at test line 26")
	_check(not loaded_map.get_team_spawn_points(1, 1).is_empty(), "Assertion failed at test line 27")
	var local_player := get_first_node_in_group("local_player") as FPSController
	_check(local_player != null, "Local player was not created in the match scene.")
	var player_operator := local_player.get_node_or_null("BodyVisual") as OperatorVisual
	_check(player_operator != null and player_operator.is_built(), "The local player must own a shared third-person operator rig.")
	_check(player_operator.get_mesh_count() >= 45, "The local operator rig must contain a complete layered character silhouette.")
	_check(not player_operator.visible, "The local body must stay hidden in first person to avoid camera clipping.")
	player_operator.set_equipment(100, false, false)
	_check(player_operator.is_armor_visible(), "Armor plates must follow the purchased armor pool.")
	_check(not player_operator.is_helmet_visible(), "Helmet meshes must stay hidden when no helmet is owned.")
	_check(not player_operator.is_defuse_kit_visible(), "Defuse kit prop must stay hidden until purchased.")
	player_operator.set_equipment(100, true, true)
	_check(player_operator.is_helmet_visible() and player_operator.is_defuse_kit_visible(), "Helmet and defuse kit props must appear when equipped.")
	player_operator.set_quality_profile("Düşük")
	_check(not bool(player_operator.get_equipment_state().get("low_detail_enabled", true)), "Low graphics must disable small operator details.")
	player_operator.set_quality_profile("Yüksek")
	_check(bool(player_operator.get_equipment_state().get("low_detail_enabled", false)), "High graphics must restore small operator details.")
	player_operator.set_equipment(0, false, false)
	_check(local_player.walk_speed <= 2.5, "Tactical walk speed must remain controlled against the normalized Dust II scale.")
	_check(local_player.walk_speed * 1.18 <= 2.9, "Sprint speed must remain below the tactical movement cap.")
	# Camera recoil is a temporary offset layered over deliberate look input.
	var base_pitch := float(local_player.get("_look_pitch"))
	local_player.call("_on_weapon_shot_fired")
	var initial_recoil := float(local_player.get("_camera_recoil_offset"))
	_check(initial_recoil > 0.0, "Weapon fire must add a camera recoil offset.")
	_check(is_equal_approx(local_player.head.rotation.x, base_pitch - initial_recoil), "Camera pitch must compose player look and recoil separately.")
	local_player.apply_touch_look(Vector2(0.0, -10.0))
	var adjusted_look_pitch := float(local_player.get("_look_pitch"))
	_check(adjusted_look_pitch > base_pitch, "Touch look must remain independent while recoil is active.")
	local_player.call("_process", 0.05)
	var recovered_recoil := float(local_player.get("_camera_recoil_offset"))
	_check(recovered_recoil < initial_recoil, "Camera recoil must recover when firing stops.")
	_check(is_equal_approx(local_player.head.rotation.x, adjusted_look_pitch - recovered_recoil), "Recoil recovery must preserve intentional look pitch.")
	for _shot_index in range(20):
		local_player.call("_on_weapon_shot_fired")
	_check(float(local_player.get("_camera_recoil_offset")) <= deg_to_rad(9.0) + 0.0001, "Repeated fire must respect the camera recoil ceiling.")
	local_player.set("_look_pitch", base_pitch)
	local_player.set("_camera_recoil_offset", 0.0)
	local_player.call("_sync_view_pitch")

	# Weapon handling: movement opens the spread, crouching/ADS tighten it,
	# consecutive shots bloom, and the viewmodel animates on an isolated pivot.
	var handling_weapon := local_player.get("_active_weapon") as WeaponBase
	_check(handling_weapon != null, "The local player must have an active weapon for handling tests.")
	local_player.velocity = Vector3.ZERO
	local_player.set("_is_crouching", false)
	Input.action_release("aim")
	var standing_spread := handling_weapon.get_current_spread_degrees()
	local_player.velocity = Vector3(0.0, 0.0, -local_player.walk_speed)
	var moving_spread := handling_weapon.get_current_spread_degrees()
	_check(moving_spread > standing_spread, "Moving while firing must increase weapon spread.")
	local_player.velocity = Vector3.ZERO
	local_player.set("_is_crouching", true)
	var crouched_spread := handling_weapon.get_current_spread_degrees()
	_check(crouched_spread < standing_spread, "Crouching must reduce weapon spread.")
	local_player.set("_is_crouching", false)
	Input.action_press("aim")
	var aimed_spread := handling_weapon.get_current_spread_degrees()
	_check(aimed_spread < standing_spread, "ADS must reduce weapon spread.")
	Input.action_release("aim")
	handling_weapon.call("_register_shot_spread")
	var bloomed_spread := handling_weapon.get_current_spread_degrees()
	_check(bloomed_spread > standing_spread, "Each fired round must add temporary accuracy bloom.")
	handling_weapon.call("_process", 0.05)
	var recovered_spread := handling_weapon.get_current_spread_degrees()
	_check(recovered_spread < bloomed_spread and recovered_spread > standing_spread, "Weapon accuracy bloom must recover gradually rather than disappear in one frame.")
	for _burst_shot in range(3):
		handling_weapon.call("_register_shot_spread")
	_check(handling_weapon.get_current_spread_degrees() > recovered_spread, "A sustained burst must build additional accuracy bloom.")
	handling_weapon.set("_shot_spread_accumulation", 0.0)

	var viewmodel_pivot := handling_weapon.get_node_or_null("ViewModelMotion") as Node3D
	_check(viewmodel_pivot != null, "Weapon visuals must be isolated under the procedural motion pivot.")
	local_player.velocity = Vector3(0.0, 0.0, -local_player.walk_speed)
	handling_weapon.call("_update_viewmodel_motion", 0.25)
	var moving_viewmodel_position := viewmodel_pivot.position
	_check(moving_viewmodel_position.length() > 0.003, "Moving must animate the first-person weapon viewmodel.")
	local_player.velocity = Vector3.ZERO
	handling_weapon.call("_update_viewmodel_motion", 0.50)
	_check(viewmodel_pivot.position.length() < moving_viewmodel_position.length(), "The weapon viewmodel must recenter after movement stops.")
	Input.action_press("aim")
	handling_weapon.call("_update_viewmodel_motion", 0.12)
	_check(float(handling_weapon.get("_aim_blend")) > 0.0, "ADS must smoothly blend the weapon viewmodel toward its sight position.")
	Input.action_release("aim")
	handling_weapon.call("_update_viewmodel_motion", 0.12)
	local_player.velocity = Vector3.ZERO
	local_player.set("_is_crouching", false)

	var crosshair_hud := get_first_node_in_group("game_hud") as HUDController
	if is_instance_valid(crosshair_hud):
		crosshair_hud.call("_process", 0.10)
		var stationary_crosshair_gap := float(crosshair_hud.get("_crosshair_gap"))
		local_player.velocity = Vector3(0.0, 0.0, -local_player.walk_speed)
		crosshair_hud.call("_process", 0.10)
		var moving_crosshair_gap := float(crosshair_hud.get("_crosshair_gap"))
		_check(moving_crosshair_gap > stationary_crosshair_gap, "HUD crosshair should expand as movement lowers weapon accuracy.")
		local_player.velocity = Vector3.ZERO

	# Armor absorbs a finite share of body damage; a helmet adds headshot protection.
	local_player.health = 100
	local_player.armor_points = 100
	local_player.has_helmet = false
	local_player.apply_damage(40)
	_check(local_player.health == 80 and local_player.armor_points == 80, "Body armor should absorb half of torso damage.")
	local_player.health = 100
	local_player.armor_points = 100
	local_player.has_helmet = true
	local_player.apply_damage(40, -1, null, true)
	_check(local_player.health == 86 and local_player.armor_points == 74, "Helmet armor should absorb 65 percent of headshot damage while health loses the unabsorbed 35 percent.")
	var damage_hud := get_first_node_in_group("game_hud") as HUDController
	_check(damage_hud != null, "The live match must create a HUD for incoming damage feedback.")
	damage_hud.call("_bind_local_player")
	_check(local_player.damage_feedback.is_connected(Callable(damage_hud, "_on_player_damage_feedback")), "HUD must bind to the active player's damage signal before damage can arrive.")
	damage_hud.call("_process", 0.016)
	# Earlier armor calculations may already have emitted legitimate feedback
	# through the HUD's automatic player binding. Assert new events relative to
	# the existing queue instead of assuming it starts empty.
	var damage_indicator_baseline := damage_hud.get_damage_indicator_count()
	local_player.damage_feedback.emit(Vector3(1.0, 0.0, 0.0), 22, false)
	_check(damage_hud.get_damage_indicator_count() == damage_indicator_baseline + 1, "Incoming damage must create a directional screen indicator.")
	local_player.damage_feedback.emit(Vector3(-1.0, 0.0, 0.0), 75, true)
	_check(damage_hud.get_damage_indicator_count() == damage_indicator_baseline + 2, "Headshot damage must create a second, stronger directional indicator.")
	damage_hud.call("_process", 1.0)
	_check(damage_hud.get_damage_indicator_count() == 0, "Directional damage indicators must expire instead of remaining on screen.")
	local_player.health = 100
	local_player.armor_points = 0
	local_player.has_helmet = false
	local_player.request_jump()
	_check(bool(local_player.get("_jump_request_pending")), "A direct mobile jump tap must be queued without running physics queries from the input callback.")
	_check(float(local_player.get("_jump_buffer_remaining")) == 0.0, "A jump tap must not mutate the physics-owned buffer before the next physics tick.")
	_check(float(local_player.get("_coyote_time_remaining")) >= 0.0, "Jump grace timer must be initialized.")
	local_player.set("_jump_request_pending", false)
	var mobile_controls := get_first_node_in_group("mobile_controls")
	if is_instance_valid(mobile_controls):
		mobile_controls.call("_set_button_action", "jump", true)
		_check(bool(local_player.get("_jump_request_pending")), "The actual mobile jump-button action must queue a jump request.")
		_check(float(local_player.get("_jump_buffer_remaining")) == 0.0, "Mobile jump callbacks must leave the physics-owned jump buffer untouched until the physics tick.")
		mobile_controls.call("_set_button_action", "jump", false)
		_check(bool(local_player.get("_jump_request_pending")), "Releasing the jump button must not cancel a jump request already queued for the next physics tick.")
		# Releasing the joystick sprint source must not cancel a held sprint button.
		mobile_controls.set("_joystick_sprint_active", true)
		mobile_controls.call("_refresh_sprint_action")
		_check(Input.is_action_pressed("sprint"), "Joystick sprint source should activate sprint.")
		mobile_controls.call("_set_button_action", "sprint", true)
		mobile_controls.set("_joystick_sprint_active", false)
		mobile_controls.call("_refresh_sprint_action")
		_check(Input.is_action_pressed("sprint"), "Releasing joystick sprint must preserve the held sprint button.")
		mobile_controls.call("_set_button_action", "sprint", false)
		_check(not Input.is_action_pressed("sprint"), "Sprint should release after all mobile sprint sources are inactive.")
		# The request must be consumed by the next physics update, not merely
		# remain latched by the UI after the finger has been lifted.
		await physics_frame
		await physics_frame
		_check(not bool(local_player.get("_jump_request_pending")), "The physics tick must consume the queued mobile jump request.")
	local_player.set("_jump_buffer_remaining", 0.0)
	local_player.set("_jump_request_pending", false)
	# Simulate Android sending the app to the background while several
	# virtual buttons and the movement stick are still held.
	var held_mobile_actions := ["fire", "aim", "reload", "crouch", "use", "grenade_throw"]
	var active_touch_map: Dictionary = {}
	var active_action_counts: Dictionary = {}
	for action_index in range(held_mobile_actions.size()):
		var action_name: String = held_mobile_actions[action_index]
		mobile_controls.call("_set_button_action", action_name, true)
		active_touch_map[action_index] = action_name
		active_action_counts[action_name] = 1
	mobile_controls.set("_button_touches", active_touch_map)
	mobile_controls.set("_button_action_counts", active_action_counts)
	mobile_controls.call("_set_movement_actions", Vector2(0.7, -0.6))
	mobile_controls.set("_joystick_touch", 20)
	mobile_controls.set("_look_touch", 21)
	_check(Input.is_action_pressed("fire") and Input.is_action_pressed("crouch"), "Mobile test setup must activate held combat actions.")
	mobile_controls.call("_notification", Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	for action_name in held_mobile_actions:
		_check(not Input.is_action_pressed(action_name), "App focus loss must release the held mobile action: %s." % action_name)
	_check(not Input.is_action_pressed("move_right") and not Input.is_action_pressed("move_forward"), "App focus loss must release virtual joystick movement.")
	_check(mobile_controls.get("_button_touches").is_empty(), "App focus loss must clear tracked button touch IDs.")
	_check(mobile_controls.get("_button_action_counts").is_empty(), "App focus loss must clear held action reference counts.")
	_check(int(mobile_controls.get("_joystick_touch")) == -1 and int(mobile_controls.get("_look_touch")) == -1, "App focus loss must clear joystick and look touch ownership.")
	_check((mobile_controls.get("_stick_vector") as Vector2).is_zero_approx(), "App focus loss must reset the virtual joystick vector.")
	_check(InputMap.has_action("weapon_switch"), "Weapon switch input action is missing.")
	var starting_weapon := local_player.get("_active_weapon") as WeaponBase
	_check(starting_weapon != null, "The player must start with a valid sidearm.")
	var hands_rig := starting_weapon.get_node_or_null("ViewModelMotion/WeaponHandsRig") as WeaponHandsRig
	_check(hands_rig != null and hands_rig.get_mesh_count() >= 28, "First-person weapon viewmodels must include articulated arms and gloves.")
	hands_rig.set_motion_state({"move_ratio":0.8,"sprinting":true,"crouched":false,"aiming":false})
	hands_rig.play_fire_impulse()
	hands_rig.play_reload(1.5)
	_check(hands_rig.is_reloading_pose(), "Reload must animate the first-person support hand.")
	hands_rig.call("_process", 0.32)
	_check(hands_rig.get_reload_phase() == "remove" or hands_rig.get_reload_phase() == "hold", "Reload must progress through staged magazine removal.")
	hands_rig.play_equip()
	_check(float(hands_rig.get("_equip_elapsed")) == 0.0, "Weapon equip must start its raise animation.")
	hands_rig.play_holster()
	_check(float(hands_rig.get("_holster_elapsed")) == 0.0, "Weapon holster must start its lower animation.")
	hands_rig.play_hit_reaction()
	_check(starting_weapon.weapon_name == "Glock-18", "Glock-18 should be the default sidearm.")
	_check(starting_weapon.magazine_size == 20, "Default Glock-18 magazine should contain 20 rounds.")
	# The reload path must visibly remove/reinsert a detachable magazine and
	# prevent firing until ammunition has been transferred from reserve.
	starting_weapon.magazine_ammo = 5
	starting_weapon.reserve_ammo = 40
	var reload_magazine := starting_weapon.find_child("Magazine", true, false) as Node3D
	_check(reload_magazine != null and reload_magazine.visible, "Fallback Glock-18 must expose a visible detachable magazine.")
	var reload_magazine_start := reload_magazine.position
	var reload_magazine_start_scale := reload_magazine.scale
	starting_weapon.reload_weapon()
	_check(starting_weapon.reloading, "Reload state should engage immediately.")
	_check(not starting_weapon.try_fire(), "Weapon must not fire while its reload is in progress.")
	await create_timer(starting_weapon.reload_seconds * 0.22).timeout
	_check(reload_magazine.scale.x < reload_magazine_start_scale.x * 0.1, "Reload animation should pull the magazine clear of the weapon before reinserting it.")
	await create_timer(starting_weapon.reload_seconds * 0.82).timeout
	_check(not starting_weapon.reloading, "Reload state should clear when the animation finishes.")
	_check(starting_weapon.magazine_ammo == 20 and starting_weapon.reserve_ammo == 25, "Reload should fill only the missing 15 rounds from reserve.")
	_check(reload_magazine.visible and reload_magazine.position.distance_to(reload_magazine_start) < 0.001, "Reload animation must restore the magazine to its authored transform.")
	local_player.call("_switch_weapon")
	var rifle_weapon := local_player.get("_active_weapon") as WeaponBase
	# Weapon switching is intentionally animated; let the transition unlock
	# before the test issues the next equip action.
	await create_timer(0.30).timeout
	await process_frame
	_check(rifle_weapon != null and rifle_weapon.weapon_name == "AK-47", "Weapon switch did not select the primary weapon.")
	# Switching away from a reloading weapon cancels the reload; its delayed
	# completion coroutine must not refill the magazine in the background.
	rifle_weapon.magazine_ammo = 4
	rifle_weapon.reserve_ammo = 40
	var rifle_magazine := rifle_weapon.find_child("Magazine", true, false) as Node3D
	_check(rifle_magazine != null, "Fallback AK-47 must expose a detachable magazine.")
	var rifle_magazine_start := rifle_magazine.position
	var rifle_magazine_scale := rifle_magazine.scale
	var rifle_magazine_was_visible := rifle_magazine.visible
	rifle_weapon.reload_weapon()
	_check(rifle_weapon.reloading, "Rifle reload should start before the switch-cancel test.")
	local_player.call("_switch_weapon")
	_check(not rifle_weapon.reloading, "Switching away must cancel the active reload.")
	_check(rifle_magazine.visible == rifle_magazine_was_visible, "Cancelling reload must restore the magazine's prior visibility state.")
	_check(rifle_magazine.position.distance_to(rifle_magazine_start) < 0.001, "Cancelling reload must restore magazine position: actual %s expected %s." % [str(rifle_magazine.position), str(rifle_magazine_start)])
	_check(rifle_magazine.scale.distance_to(rifle_magazine_scale) < 0.001, "Cancelling reload must restore magazine scale: actual %s expected %s." % [str(rifle_magazine.scale), str(rifle_magazine_scale)])
	await create_timer(rifle_weapon.reload_seconds + 0.12).timeout
	_check(rifle_weapon.magazine_ammo == 4 and rifle_weapon.reserve_ammo == 40, "A cancelled reload must not transfer reserve ammunition after its timer expires.")
	local_player.call("_switch_weapon")
	await create_timer(0.30).timeout
	_check(local_player.get("_active_weapon") == rifle_weapon, "Player should be able to re-equip the rifle after cancelling its reload.")
	_check(WeaponCatalog.WEAPONS.size() >= 34, "Full CS2-inspired weapon catalog is missing entries.")
	var expected_accuracy_categories := ["TABANCA", "HAFİF MAKİNELİ", "POMPALI", "TÜFEK", "KESKİN NİŞANCI", "AĞIR SİLAH"]
	for category in expected_accuracy_categories:
		_check(WeaponCatalog.ACCURACY_PROFILES.has(category), "Weapon accuracy profile is missing category: " + category)
	for weapon_id in WeaponCatalog.WEAPONS:
		var weapon_data: Dictionary = WeaponCatalog.WEAPONS[weapon_id]
		if str(weapon_data.get("slot", "")) == "gear":
			continue
		var accuracy_profile := WeaponCatalog.get_accuracy_profile(str(weapon_id))
		_check(float(accuracy_profile.get("base", -1.0)) >= 0.0, "Weapon has no valid base accuracy: " + str(weapon_id))
		_check(float(accuracy_profile.get("move", -1.0)) >= 0.0, "Weapon has no movement accuracy profile: " + str(weapon_id))
		_check(float(accuracy_profile.get("air", -1.0)) > 0.0, "Weapon has no airborne accuracy penalty: " + str(weapon_id))
		_check(float(accuracy_profile.get("recovery", 0.0)) > 0.0, "Weapon has no accuracy recovery rate: " + str(weapon_id))
	_check(WeaponCatalog.get_accuracy_profile("awp").base < WeaponCatalog.get_accuracy_profile("mp9").base, "Precision rifles should start with tighter spread than SMGs.")
	_check(WeaponCatalog.get_accuracy_profile("mp9").move > WeaponCatalog.get_accuracy_profile("ak47").move, "SMGs should carry a stronger movement spread profile than rifles.")
	_check(local_player.can_buy_at_spawn(), "Player should be able to buy from the spawn area during buy phase.")
	_check(not local_player.purchase_weapon("ak47"), "Primary weapons must be blocked during pistol rounds.")
	_check(local_player.purchase_weapon("p250"), "Player should be able to purchase an affordable pistol during buy phase.")
	_check(local_player.get("_active_weapon").weapon_name == "P250", "Purchased P250 should be equipped.")
	_check(root.get_node("Game/MatchDirector").alpha_money == 500, "P250 purchase should deduct its price from team economy.")
	_check(local_player.purchase_weapon("defusekit"), "Player should be able to purchase a defuse kit during buy phase.")
	_check(local_player.has_defuse_kit, "Purchased defuse kit was not equipped.")
	_check(player_operator.is_defuse_kit_visible(), "The purchased defuse kit must appear on the live player operator.")
	_check(root.get_node("Game/MatchDirector").alpha_money == 100, "Defuse kit purchase should deduct its price from team economy.")
	var test_director := root.get_node("Game/MatchDirector") as MatchDirector
	test_director.alpha_money = 1000
	_check(local_player.purchase_weapon("flashbang"), "Flashbang purchase should succeed.")
	_check(local_player.purchase_weapon("smoke_grenade"), "Smoke grenade purchase should succeed.")
	_check(local_player.purchase_weapon("he_grenade"), "HE grenade purchase should succeed.")
	var utility_status: Dictionary = local_player.get_utility_status()
	_check(str(utility_status.get("selected", "")) == "he_grenade", "The last purchased grenade should become selected.")
	local_player.call("_cycle_grenade")
	utility_status = local_player.get_utility_status()
	_check(str(utility_status.get("selected", "")) == "flashbang", "Grenade cycling should skip empty slots and select the next owned grenade.")
	local_player.call("_cycle_grenade")
	utility_status = local_player.get_utility_status()
	_check(str(utility_status.get("selected", "")) == "smoke_grenade", "Grenade cycling order should advance to smoke after flash.")
	test_director.alpha_money = 1000
	_check(local_player.purchase_weapon("vesthelm"), "A player should be able to buy the combined armor and helmet package.")
	_check(local_player.armor_points == 100 and local_player.has_helmet, "Vesthelm purchase must set both armor and helmet gameplay state.")
	_check(player_operator.is_armor_visible() and player_operator.is_helmet_visible(), "The player operator must render the vest and helmet immediately after purchase.")
	local_player.call("_switch_weapon")
	_check(local_player.get("_active_weapon") == rifle_weapon, "Weapon switch did not return to the primary weapon.")

	# Verify that the attacking squad assigns exactly one bomb carrier and
	# promotes the next living bot when the carrier is eliminated.
	for _spawn_frame in range(5):
		await physics_frame
	var alpha_bots: Array[BotController] = []
	for combatant in get_nodes_in_group("team_alpha"):
		if combatant is BotController:
			alpha_bots.append(combatant as BotController)
	_check(alpha_bots.size() == 4, "5v5 should spawn four Alpha bots alongside the local player.")
	var bravo_bots: Array[BotController] = []
	for combatant in get_nodes_in_group("team_bravo"):
		if combatant is BotController:
			bravo_bots.append(combatant as BotController)
	_check(bravo_bots.size() == 5, "5v5 should spawn five Bravo bots.")
	var alpha_visual := alpha_bots[0].get_node_or_null("OperatorVisual") as OperatorVisual
	var bravo_visual := bravo_bots[0].get_node_or_null("OperatorVisual") as OperatorVisual
	_check(alpha_visual != null and alpha_visual.is_built(), "Alpha bots must use the shared tactical operator rig.")
	_check(bravo_visual != null and bravo_visual.is_built(), "Bravo bots must use the shared tactical operator rig.")
	_check(alpha_visual.get_mesh_count() >= 45 and bravo_visual.get_mesh_count() >= 45, "Both teams must have complete character gear and world-weapon geometry.")
	_check(alpha_visual.team != bravo_visual.team, "Opposing teams must retain distinct visual palettes.")
	alpha_visual.set_motion(Vector3(0.0, 0.0, -3.2), false, true, false)
	alpha_visual.set_equipment(100, true, false)
	_check(alpha_visual.is_armor_visible() and alpha_visual.is_helmet_visible(), "AI armor and helmet loadouts must render visibly.")
	alpha_visual.call("_process", 0.18)
	_check(alpha_visual.get_motion_blend() > 0.0, "Operator movement animation must respond to live bot velocity.")
	alpha_visual.play_action("fire")
	alpha_visual.play_action("reload")

	# Bot damage must use the same finite armor pool and helmet headshot ratio as the player.
	var armored_bot := alpha_bots[0]
	armored_bot.health = 100
	armored_bot.armor_points = 100
	armored_bot.has_helmet = false
	armored_bot.apply_damage(40)
	_check(armored_bot.health == 80 and armored_bot.armor_points == 80, "Bot body armor should absorb half of torso damage.")
	armored_bot.health = 100
	armored_bot.armor_points = 100
	armored_bot.has_helmet = true
	armored_bot.apply_damage(40, -1, null, true)
	_check(armored_bot.health == 86 and armored_bot.armor_points == 74, "Bot helmet should absorb 65 percent of headshot damage.")
	armored_bot.health = 100
	armored_bot.armor_points = 20
	armored_bot.apply_damage(40, -1, null, true)
	_check(armored_bot.health == 80 and armored_bot.armor_points == 0, "Bot armor must never absorb more damage than its remaining armor points.")
	armored_bot.health = 100
	armored_bot.armor_points = 0
	armored_bot.has_helmet = false

	# Bot fire resolves the actual hit location: headshots receive the same
	# multiplier, then the player's helmet absorbs its configured share.
	var saved_bot_target := armored_bot._target
	var saved_bot_damage := armored_bot.damage_per_shot
	var saved_bot_ammo := armored_bot._magazine_ammo
	armored_bot._target = local_player
	armored_bot.damage_per_shot = 12
	armored_bot._magazine_ammo = 20
	local_player.health = 100
	local_player.armor_points = 100
	local_player.has_helmet = true
	armored_bot._resolve_shot_result({"collider": local_player, "position": local_player.global_position + Vector3.UP * 1.6}, 0.0)
	_check(local_player.health == 84 and local_player.armor_points == 68, "Bot headshots should apply the four-times multiplier before helmet armor absorption.")
	local_player.health = 100
	local_player.armor_points = 100
	armored_bot._resolve_shot_result({"collider": local_player, "position": local_player.global_position + Vector3.UP * 1.1}, 0.0)
	_check(local_player.health == 94 and local_player.armor_points == 94, "Bot body shots should use standard 50-percent armor absorption.")
	armored_bot._target = saved_bot_target
	armored_bot.damage_per_shot = saved_bot_damage
	armored_bot._magazine_ammo = saved_bot_ammo
	local_player.health = 100
	local_player.armor_points = 0
	local_player.has_helmet = false

	# Dynamic squad spacing must push a bot away from nearby living allies,
	# while ignoring teammates outside the separation radius.
	var alpha_team_nodes := get_nodes_in_group("team_alpha")
	var saved_alpha_positions: Dictionary = {}
	for ally_index in range(alpha_team_nodes.size()):
		var ally_node := alpha_team_nodes[ally_index] as Node3D
		if is_instance_valid(ally_node):
			saved_alpha_positions[ally_node] = ally_node.global_position
			ally_node.global_position = Vector3(100.0 + float(ally_index) * 10.0, 0.0, 0.0)
	alpha_bots[0].global_position = Vector3.ZERO
	alpha_bots[1].global_position = Vector3(1.0, 0.0, 0.0)
	var close_ally_separation: Vector3 = alpha_bots[0].call("_get_ally_separation_vector")
	_check(close_ally_separation.x < -0.5, "Bot navigation should steer away from a living teammate inside the separation radius.")
	alpha_bots[1].global_position = Vector3(4.0, 0.0, 0.0)
	var distant_ally_separation: Vector3 = alpha_bots[0].call("_get_ally_separation_vector")
	_check(distant_ally_separation.length_squared() < 0.0001, "Bot navigation should ignore teammates outside the separation radius.")
	for ally_node in saved_alpha_positions:
		if is_instance_valid(ally_node):
			(ally_node as Node3D).global_position = saved_alpha_positions[ally_node]

	var expected_alpha_pistol := "glock_18" if test_director.get_attacking_team() == MatchDirector.Team.ALPHA else "usp_s"
	var expected_bravo_pistol := "usp_s" if test_director.get_attacking_team() == MatchDirector.Team.ALPHA else "glock_18"
	_check(alpha_bots[0].weapon_id == expected_alpha_pistol, "Alpha bots should receive the correct side-specific pistol-round weapon.")
	_check(bravo_bots[0].weapon_id == expected_bravo_pistol, "Bravo bots should receive the correct side-specific pistol-round weapon.")
	var pistol_profile := WeaponCatalog.get_weapon(expected_alpha_pistol)
	_check(alpha_bots[0].damage_per_shot == int(pistol_profile.damage) and alpha_bots[0]._magazine_ammo == int(pistol_profile.mag), "Bot weapon profile should use the catalog's damage and magazine values.")
	var bot_ammo_status: Dictionary = alpha_bots[0].get_ammo_status()
	_check(int(bot_ammo_status.get("reserve", -1)) == int(pistol_profile.reserve), "Bot reserve ammunition should come from the weapon catalog.")
	alpha_bots[0]._magazine_ammo = 4
	alpha_bots[0]._reserve_ammo = 5
	alpha_bots[0].call("_start_reload")
	_check(bool(alpha_bots[0].get_ammo_status().get("reloading", false)), "Bot should enter reload state when its empty magazine has reserve ammunition.")
	alpha_bots[0].call("_finish_reload")
	bot_ammo_status = alpha_bots[0].get_ammo_status()
	_check(int(bot_ammo_status.get("magazine", -1)) == 9 and int(bot_ammo_status.get("reserve", -1)) == 0, "Bot partial reload must transfer only the five available reserve rounds.")
	alpha_bots[0].call("_start_reload")
	_check(not bool(alpha_bots[0].get_ammo_status().get("reloading", false)), "Bot must not start an infinite-ammo reload after its reserve is exhausted.")
	# A spread miss still consumes one round and observes the weapon cadence.
	alpha_bots[0]._magazine_ammo = 3
	alpha_bots[0]._reserve_ammo = 0
	alpha_bots[0]._shot_timer = 0.0
	alpha_bots[0]._burst_pause_timer = 0.0
	alpha_bots[0]._burst_remaining = 0
	alpha_bots[0].call("_resolve_shot_result", {})
	_check(int(alpha_bots[0].get_ammo_status().get("magazine", -1)) == 2, "A bot shot that misses all colliders must still consume ammunition.")
	_check(float(alpha_bots[0].get("_shot_timer")) > 0.0, "A missed bot shot must still enforce the weapon fire interval.")
	var recoil_after_shot := float(alpha_bots[0].call("_get_recoil_spread_bonus"))
	_check(recoil_after_shot > 0.0, "Every fired round should add a weapon-specific recoil accuracy penalty.")
	alpha_bots[0].call("_recover_recoil", 0.25)
	_check(float(alpha_bots[0].call("_get_recoil_spread_bonus")) < recoil_after_shot, "Bot recoil spread should recover during a pause between shots.")

	# Precision fire must wait for lateral movement to settle. The bot should
	# brake its strafe, then become eligible to fire below the stability limit.
	alpha_bots[0].velocity = Vector3.ZERO
	_check(is_equal_approx(float(alpha_bots[0].call("_get_movement_spread_bonus")), 0.0), "A stationary bot must not receive a movement-spread penalty.")
	alpha_bots[0].velocity = Vector3(0.36, 0.0, 0.0)
	var residual_movement_spread := float(alpha_bots[0].call("_get_movement_spread_bonus"))
	_check(residual_movement_spread > 0.0 and residual_movement_spread < BotController.MAX_MOVEMENT_SPREAD_BONUS, "Residual drift below the firing threshold must add a bounded spread penalty.")
	alpha_bots[0].velocity = Vector3(1.15, 0.0, 0.0)
	alpha_bots[0].set("_counter_strafe_timer", 0.0)
	alpha_bots[0].set("_counter_strafe_recovery", 0.0)
	_check(not bool(alpha_bots[0].call("_is_weapon_platform_stable")), "A bot moving laterally at strafe speed must not be considered stable for precision fire.")
	alpha_bots[0].call("_begin_counter_strafe")
	_check(float(alpha_bots[0].get("_counter_strafe_timer")) > 0.0, "A moving bot must start a counter-strafe brake window before firing.")
	alpha_bots[0].call("_advance_counter_strafe_state", 0.05)
	alpha_bots[0].call("_combat_strafe", 0.05)
	_check(bool(alpha_bots[0].call("_is_weapon_platform_stable")), "Counter-strafe braking must settle lateral speed below the precision-fire threshold.")
	alpha_bots[0].call("_advance_counter_strafe_state", 0.2)
	_check(float(alpha_bots[0].get("_counter_strafe_timer")) == 0.0, "The global counter-strafe timer must expire instead of being reset during a firing attempt.")
	_check(float(alpha_bots[0].get("_counter_strafe_recovery")) > 0.0, "Counter-strafe should enter a brief stabilization hold after the brake phase.")
	alpha_bots[0].velocity = Vector3(0.5, 0.0, 0.0)
	alpha_bots[0].call("_advance_counter_strafe_state", 0.05)
	alpha_bots[0].call("_combat_strafe", 0.05)
	_check(alpha_bots[0].velocity.x < 0.5, "The stabilization hold must continue braking instead of immediately resuming the strafe.")
	alpha_bots[0].velocity = Vector3.ZERO
	alpha_bots[0].set("_counter_strafe_timer", 0.0)
	alpha_bots[0].set("_counter_strafe_recovery", 0.0)

	# Objective movement must drive the NavigationAgent inside the plant
	# radius. The previous 9.75 m default was wider than bomb interaction range.
	var objective_nav_bot := alpha_bots[0]
	# Target selection should not flick between equally visible opponents,
	# but must abandon that protection when the current target is occluded.
	var previous_score_target: Node3D = objective_nav_bot.get("_target") as Node3D
	var current_score_target := Node3D.new()
	var alternate_score_target := Node3D.new()
	objective_nav_bot.set("_target", current_score_target)
	var current_visible_score := float(objective_nav_bot.call(
		"_calculate_target_score", current_score_target, 10.0, 0, 4.0, true, true
	))
	var alternative_visible_score := float(objective_nav_bot.call(
		"_calculate_target_score", alternate_score_target, 11.0, 0, 4.0, true, true
	))
	_check(current_visible_score < alternative_visible_score, "Bot target hysteresis should preserve a current visible engagement when threats are otherwise comparable.")
	var hidden_current_score := float(objective_nav_bot.call(
		"_calculate_target_score", current_score_target, 10.0, 0, 4.0, false, false
	))
	var newly_visible_score := float(objective_nav_bot.call(
		"_calculate_target_score", alternate_score_target, 11.0, 0, 4.0, true, false
	))
	_check(newly_visible_score < hidden_current_score, "A newly visible opponent must outrank a hidden current target without focus hysteresis.")

	# Squad members assigned to the same threat must receive stable, symmetric
	# angular lanes so they can establish a crossfire instead of stacking.
	var crossfire_left := float(objective_nav_bot.call("_crossfire_lane_angle", 0, 2))
	var crossfire_right := float(objective_nav_bot.call("_crossfire_lane_angle", 1, 2))
	_check(crossfire_left < 0.0 and crossfire_right > 0.0, "Two bots sharing a target must be assigned opposite crossfire lanes.")
	_check(crossfire_right - crossfire_left >= BotController.CROSSFIRE_LANE_ANGLE_STEP, "Crossfire lanes must preserve a meaningful angular gap.")
	var crossfire_three_left := float(objective_nav_bot.call("_crossfire_lane_angle", 0, 3))
	var crossfire_three_center := float(objective_nav_bot.call("_crossfire_lane_angle", 1, 3))
	var crossfire_three_right := float(objective_nav_bot.call("_crossfire_lane_angle", 2, 3))
	_check(crossfire_three_left < crossfire_three_center and crossfire_three_center < crossfire_three_right, "A three-bot engagement must distribute lanes across both flanks and center.")

	objective_nav_bot.set("_target", previous_score_target)
	current_score_target.free()
	alternate_score_target.free()
	objective_nav_bot.call("_move_toward_tactical_objective", 0.016)
	_check(
		is_equal_approx(objective_nav_bot.navigation_agent.target_desired_distance, BotController.OBJECTIVE_ARRIVAL_DISTANCE),
		"Bot objective movement must use the close arrival radius required for bomb plant/defuse."
	)
	# When a target disappears after being seen, the bot should investigate
	# the last visible position before returning to its assigned objective.
	var remembered_enemy_position := objective_nav_bot.global_position + Vector3(0.0, 0.0, -8.0)
	objective_nav_bot.set("_last_seen_target_position", remembered_enemy_position)
	objective_nav_bot.set("_last_seen_target_timer", 2.0)
	_check(bool(objective_nav_bot.call("_investigate_last_seen_position", 0.016)), "Bot should investigate a recently seen enemy position.")
	_check(objective_nav_bot.navigation_agent.target_position.distance_to(remembered_enemy_position) < 0.01, "Investigation navigation must target the last seen enemy position.")
	objective_nav_bot.set("_last_seen_target_timer", 0.001)
	_check(not bool(objective_nav_bot.call("_investigate_last_seen_position", 0.01)), "Bot should stop investigating when its last-seen memory expires.")

	# Cover must be real static world geometry, not smoke or another player.
	var cover_wall := StaticBody3D.new()
	cover_wall.name = "CoverRegressionWall"
	cover_wall.position = Vector3(600.0, 1.25, 600.0)
	var cover_wall_shape := CollisionShape3D.new()
	var cover_box := BoxShape3D.new()
	cover_box.size = Vector3(3.0, 2.5, 0.5)
	cover_wall_shape.shape = cover_box
	cover_wall.add_child(cover_wall_shape)
	root.add_child(cover_wall)

	var cover_target := CharacterBody3D.new()
	cover_target.name = "CoverRegressionTarget"
	cover_target.position = Vector3(600.0, 0.0, 604.0)
	var cover_target_shape := CollisionShape3D.new()
	var cover_target_capsule := CapsuleShape3D.new()
	cover_target_capsule.radius = 0.4
	cover_target_capsule.height = 1.8
	cover_target_shape.shape = cover_target_capsule
	cover_target_shape.position = Vector3.UP * 0.9
	cover_target.add_child(cover_target_shape)
	root.add_child(cover_target)
	await physics_frame

	var covered_test_position := Vector3(600.0, 0.0, 596.0)
	var exposed_test_position := Vector3(605.0, 0.0, 596.0)
	_check(bool(objective_nav_bot.call("_has_static_cover_from", covered_test_position, cover_target)), "A solid wall must qualify as bot cover when both torso rays are blocked.")
	_check(not bool(objective_nav_bot.call("_has_static_cover_from", exposed_test_position, cover_target)), "An exposed angle must not be classified as cover.")
	_check(not bool(objective_nav_bot.call("_has_line_of_sight_from_position", covered_test_position, cover_target)), "A bot must not see or fire through its cover point.")
	_check(bool(objective_nav_bot.call("_has_line_of_sight_from_position", exposed_test_position, cover_target)), "A peek position beyond the wall edge must restore a valid firing lane.")

	# Reposition the same wall to the edge of the live Dust II navmesh around
	# this bot, then verify the tactical search returns a reachable hidden point.
	var navigation_cover_origin: Vector3 = objective_nav_bot.global_position
	cover_wall.position = navigation_cover_origin + Vector3(5.0, 1.25, 0.0)
	cover_box.size = Vector3(0.5, 2.5, 10.0)
	cover_target.position = navigation_cover_origin + Vector3(10.0, 0.0, 0.0)
	await physics_frame
	var selected_cover: Dictionary = objective_nav_bot.call("_find_nearby_cover", cover_target)
	_check(not selected_cover.is_empty(), "Bot cover search must find a concealed, reachable point on the active navigation mesh.")
	var selected_cover_position: Vector3 = selected_cover.get("position", Vector3.ZERO)
	_check(selected_cover_position.distance_to(navigation_cover_origin) <= 5.0, "Bot cover selection must remain local rather than routing across the map.")

	# A bot that reaches cover holds briefly, then disengages and returns to
	# objective logic instead of remaining trapped behind the same wall.
	var previous_cover_target: Node3D = objective_nav_bot.get("_target") as Node3D
	objective_nav_bot.set("_target", cover_target)
	objective_nav_bot.set("_cover_active", true)
	objective_nav_bot.set("_cover_position", objective_nav_bot.global_position)
	objective_nav_bot.set("_cover_hold_timer", 0.05)
	objective_nav_bot.set("_cover_peek_cooldown", 2.0)
	_check(bool(objective_nav_bot.call("_update_cover_tactics", 0.02)), "A bot at its cover point must enter the short hold state.")
	_check(not bool(objective_nav_bot.call("_update_cover_tactics", 0.05)), "A bot must leave cover after its hold window expires.")
	_check(not bool(objective_nav_bot.get("_cover_active")) and float(objective_nav_bot.get("_cover_search_cooldown")) > 0.0, "Leaving cover must clear the state and apply a recheck cooldown.")
	objective_nav_bot.set("_target", previous_cover_target)
	cover_wall.queue_free()
	cover_target.queue_free()
	await process_frame

	var bot_roster := root.get_node("Game/BotRoster")
	test_director.round_number = 2
	test_director.alpha_money = 5000
	test_director.bravo_money = 5000
	var defense_team := test_director.get_defending_team()
	var attack_team := test_director.get_attacking_team()
	var defense_bot := alpha_bots[0] if defense_team == MatchDirector.Team.ALPHA else bravo_bots[0]
	var attack_bot := bravo_bots[0] if attack_team == MatchDirector.Team.BRAVO else alpha_bots[0]
	bot_roster.call("_apply_bot_equipment_loadout", defense_bot, defense_team, 0)
	_check(defense_bot.armor_points == 100 and defense_bot.has_helmet, "A full economy should equip the defending AI with armor and a helmet.")
	_check(defense_bot.has_defuse_kit, "The primary defender should receive the defuse kit.")
	bot_roster.call("_apply_bot_equipment_loadout", defense_bot, defense_team, 1)
	_check(not defense_bot.has_defuse_kit, "Only the designated primary defender should carry the kit.")
	bot_roster.call("_apply_bot_equipment_loadout", attack_bot, attack_team, 0)
	_check(not attack_bot.has_defuse_kit, "Attackers must never receive a defuse kit as part of their loadout.")
	test_director.bravo_money = 3000
	var low_budget_bot := bravo_bots[1] if attack_team == MatchDirector.Team.ALPHA else alpha_bots[1]
	bot_roster.call("_apply_bot_equipment_loadout", low_budget_bot, MatchDirector.Team.BRAVO if attack_team == MatchDirector.Team.ALPHA else MatchDirector.Team.ALPHA, 1)
	_check(low_budget_bot.armor_points == 0 and not low_budget_bot.has_helmet, "A low-budget AI should not receive premium armor beyond the economy thresholds.")
	test_director.bravo_money = 5000
	_check(str(bot_roster.call("_select_bot_weapon", MatchDirector.Team.ALPHA, 0)) == "awp", "A well-funded team should assign one AWP role.")
	var expected_alpha_rifle := "ak47" if test_director.get_attacking_team() == MatchDirector.Team.ALPHA else "m4a4"
	_check(str(bot_roster.call("_select_bot_weapon", MatchDirector.Team.ALPHA, 2)) == expected_alpha_rifle, "Bot rifle loadout should respect its attacking/defending side.")
	test_director.round_number = 1
	var carriers_by_site := {"A": 0, "B": 0}
	var first_carrier: BotController
	for bot in alpha_bots:
		if bot._is_site_carrier():
			carriers_by_site[bot._assigned_site] += 1
			if first_carrier == null:
				first_carrier = bot
	_check(carriers_by_site["A"] == 1 and carriers_by_site["B"] == 1, "The attacking squad must assign one bomb carrier to each active site lane.")
	if test_director.get_attacking_team() == MatchDirector.Team.ALPHA:
		var escort: BotController
		for bot in alpha_bots:
			if bot != null and bot.is_alive() and bot._assigned_site == "A" and not bot._is_site_carrier():
				escort = bot
				break
		if is_instance_valid(escort):
			var carrier := alpha_bots.filter(func(candidate): return candidate.is_alive() and candidate._assigned_site == "A" and candidate._is_site_carrier())[0] as BotController
			var escort_goal := escort._get_tactical_objective()
			_check(escort_goal.distance_to(carrier.global_position) > 0.5, "Non-carrier attackers should take escort positions around their lane carrier.")
	var next_carrier: BotController
	if is_instance_valid(first_carrier):
		var eliminated_site: String = first_carrier._assigned_site
		first_carrier.health = 0
		var replacement_count := 0
		for bot in alpha_bots:
			if bot.is_alive() and bot._assigned_site == eliminated_site and bot._is_site_carrier():
				replacement_count += 1
				next_carrier = bot
		_check(replacement_count == 1, "The next living bot in the eliminated carrier's lane must take over bomb duty.")

	# Exercise the bot's real plant and defuse interaction paths, not only the
	# MatchDirector's standalone timer methods.
	if is_instance_valid(next_carrier) and not bravo_bots.is_empty():
		test_director.begin_live_round()
		var sites := loaded_map.get_bombsite_positions()
		next_carrier.global_position = sites.get(next_carrier._assigned_site, sites.get("A", Vector3.ZERO))
		next_carrier.set("_target", null)
		next_carrier.call("_update_bomb_objective", 0.016)
		_check(test_director.bomb_planted, "The assigned living carrier should plant the bomb at its site.")
		var defender := bravo_bots[0]
		var support_defender := bravo_bots[1]
		support_defender.global_position = test_director.bomb_position
		support_defender.set("_target", null)
		_check(not bool(support_defender.call("_update_bomb_objective", 0.016)), "A support defender must not compete for the active defuse channel.")
		var support_goal: Vector3 = support_defender._get_tactical_objective()
		_check(support_goal.distance_to(test_director.bomb_position) > 4.5, "Support defenders should hold a perimeter instead of stacking on the bomb.")
		defender.global_position = test_director.bomb_position
		defender.set("_target", null)
		defender.call("_update_bomb_objective", 0.016)
		_check(bool(defender.get("_is_defusing_bomb")), "The lead defender reaching the planted bomb should begin defusing.")
		# A defender under an active defuse should spend its HE only on a
		# visible opponent contesting the planted objective and only when allies
		# are outside the blast-safety radius.
		var defender_target_position := test_director.bomb_position + Vector3(8.0, 0.0, 0.0)
		next_carrier.global_position = defender_target_position
		defender.set("_target", next_carrier)
		support_defender.global_position = test_director.bomb_position + Vector3(0.0, 0.0, 12.0)
		# The HE safety gate checks every defender teammate, not just the
		# designated support bot. Move the remaining defenders outside the
		# blast radius so this assertion tests the safe-throw path deterministically.
		for ally_index in range(bravo_bots.size()):
			var friendly_defender := bravo_bots[ally_index]
			if friendly_defender != defender and friendly_defender != support_defender:
				friendly_defender.global_position = test_director.bomb_position + Vector3(-12.0 - float(ally_index), 0.0, 14.0)
		# A teammate inside the blast-safety radius must block the throw
		# without consuming the defuser's only HE grenade.
		support_defender.global_position = test_director.bomb_position + Vector3(5.0, 0.0, 0.0)
		defender.call("_try_throw_he_grenade_at_bomb_contestant", 8.0)
		var unsafe_defuse_grenade := current_scene.find_child("Thrown_he_grenade", true, false) as GrenadeProjectile
		_check(unsafe_defuse_grenade == null, "A defuser must not throw HE when a teammate is inside the blast-safety radius.")
		_check(int(defender.get("_he_grenades_remaining")) == 1, "A blocked friendly-fire throw must preserve the defuser's HE grenade.")
		# Do not waste utility on a fight away from the planted objective.
		support_defender.global_position = test_director.bomb_position + Vector3(0.0, 0.0, 12.0)
		next_carrier.global_position = test_director.bomb_position + Vector3(9.5, 0.0, 0.0)
		defender.call("_try_throw_he_grenade_at_bomb_contestant", 9.5)
		_check(current_scene.find_child("Thrown_he_grenade", true, false) == null, "Defuse utility must be reserved for opponents contesting the bombsite.")
		_check(int(defender.get("_he_grenades_remaining")) == 1, "An off-site opponent must not consume the defuser's HE grenade.")
		next_carrier.global_position = defender_target_position
		defender.call("_try_throw_he_grenade_at_bomb_contestant", 8.0)
		var defuse_cover_grenade := current_scene.find_child("Thrown_he_grenade", true, false) as GrenadeProjectile
		_check(defuse_cover_grenade != null and defuse_cover_grenade.throwing_actor == defender, "A defusing defender should throw HE at a nearby bomb-site contestant when the blast is ally-safe.")
		if is_instance_valid(defuse_cover_grenade):
			defuse_cover_grenade.queue_free()
		test_director.cancel_defuse(MatchDirector.Team.BRAVO)
		defender.health = 0
		defender.queue_free()
		await process_frame
		support_defender.global_position = test_director.bomb_position
		support_defender.call("_update_bomb_objective", 0.016)
		_check(bool(support_defender.get("_is_defusing_bomb")), "The next living defender must inherit the defuse role when the lead is eliminated.")
		test_director.cancel_defuse(MatchDirector.Team.BRAVO)

		# Verify the bot can throw an HE, the projectile credits its owner,
		# and the blast damages opponents without hurting the throwing team.
		var grenade_target := bravo_bots[1]
		var impact_point := Vector3(30.0, 0.0, 30.0)
		grenade_target.global_position = impact_point
		var friendly_health_before := next_carrier.health
		var target_health_before := grenade_target.health
		var grenade_thrown: bool = next_carrier.call("_throw_he_grenade_toward", impact_point, 8.0)
		_check(grenade_thrown, "Bot should spend its per-round HE grenade when a safe target point is available.")
		var grenade := current_scene.find_child("Thrown_he_grenade", true, false) as GrenadeProjectile
		_check(grenade != null and grenade.throwing_actor == next_carrier, "Bot HE grenade must preserve attacker attribution.")
		if is_instance_valid(grenade):
			grenade.global_position = impact_point
			grenade.call("_detonate")
		_check(grenade_target.health < target_health_before, "Bot HE grenade should damage an opponent inside its blast radius.")
		_check(next_carrier.health == friendly_health_before, "Bot HE grenade must not damage its throwing teammate.")

	# A killed local player must stay in spectator mode until the next round.
	# The next round signal restores health, camera parenting and movement.
	var spectator_camera := local_player.get_node("Head/Camera3D") as Camera3D
	local_player.apply_damage(1000, MatchDirector.Team.BRAVO)
	_check(not local_player.is_alive() and bool(local_player.get("_is_spectating")), "A lethal hit must switch the local player into spectator mode.")
	_check(spectator_camera.top_level and spectator_camera.current, "Spectator mode must detach and activate the follow camera.")
	_check(is_instance_valid(local_player.get("_spectator_target")), "Spectator mode must select a living teammate to follow.")
	_check(not rifle_weapon.visible, "The first-person rifle must be hidden while spectating.")
	_check(bool(local_player.call("has_spectator_targets")), "Spectator mode must expose surviving players as camera targets.")
	_check(bool(local_player.call("can_cycle_spectator_target")), "A 5v5 death should allow cycling between surviving teammates.")
	var first_spectator_target := local_player.get("_spectator_target") as Node3D
	_check(bool(local_player.call("cycle_spectator_target")), "Manual spectator target cycling should succeed when multiple teammates survive.")
	var second_spectator_target := local_player.get("_spectator_target") as Node3D
	_check(is_instance_valid(second_spectator_target) and second_spectator_target != first_spectator_target, "Spectator cycle must select a different living teammate.")
	_check(str(local_player.call("get_spectator_target_name")) == str(second_spectator_target.name), "Spectator target name should reflect the selected player.")
	await process_frame
	var game_hud := get_first_node_in_group("game_hud") as HUDController
	_check(is_instance_valid(game_hud), "Match HUD must be present while spectating.")
	var spectator_label := game_hud.get("_spectator_label") as Label
	var spectator_button := game_hud.get("_spectator_button") as Button
	var scoreboard_text := game_hud.get("_scoreboard_label") as RichTextLabel
	_check(is_instance_valid(scoreboard_text) and not scoreboard_text.fit_content and scoreboard_text.scroll_active, "Scoreboard text must scroll inside a bounded responsive panel.")
	_check(is_equal_approx(float(game_hud.call("_buy_ui_scale", Rect2(Vector2.ZERO, Vector2(1280.0, 720.0)))), 1.0), "Buy market should use its reference density at 720p landscape.")
	_check(is_equal_approx(float(game_hud.call("_buy_ui_scale", Rect2(Vector2.ZERO, Vector2(720.0, 320.0)))), 0.78), "Buy market should enforce a readable minimum density on compact landscape screens.")
	_check(is_equal_approx(float(game_hud.call("_buy_ui_scale", Rect2(Vector2.ZERO, Vector2(1920.0, 1080.0)))), 1.18), "Buy market should cap UI density on large tablets and high-resolution screens.")
	var synthetic_safe_area := Rect2(Vector2(36.0, 24.0), Vector2(1848.0, 1032.0))
	game_hud.call("_layout_hud", synthetic_safe_area)
	for hud_control in [
		game_hud.get("_score_label"),
		game_hud.get("_phase_label"),
		game_hud.get("_context_label"),
		game_hud.get("_money_label"),
		game_hud.get("_utility_label"),
		game_hud.get("_health_label"),
		game_hud.get("_ammo_label"),
		game_hud.get("_interaction_label"),
		game_hud.get("_headshot_label"),
		game_hud.get("_kill_feed_label"),
		game_hud.get("_buy_button"),
		game_hud.get("_scoreboard_button"),
		game_hud.get("_spectator_label"),
		game_hud.get("_spectator_button"),
		game_hud.get("_buy_panel"),
		game_hud.get("_scoreboard_panel")
	]:
		var placed_control := hud_control as Control
		_check(is_instance_valid(placed_control), "A HUD control expected for safe-area layout is missing.")
		_check(synthetic_safe_area.encloses(Rect2(placed_control.position, placed_control.size)), "HUD control %s extends beyond the synthetic safe-area bounds." % placed_control.name)
	_check(is_instance_valid(spectator_label) and spectator_label.visible, "HUD must display the spectator status after local elimination.")
	_check(is_instance_valid(spectator_button) and spectator_button.visible, "HUD must expose a next-player touch button when multiple targets survive.")
	var before_ui_cycle := local_player.get("_spectator_target") as Node3D
	spectator_button.pressed.emit()
	await process_frame
	var after_ui_cycle := local_player.get("_spectator_target") as Node3D
	_check(after_ui_cycle != before_ui_cycle, "The spectator HUD button must switch the followed teammate.")

	test_director.start_next_round()
	await process_frame
	await physics_frame
	_check(local_player.is_alive() and not bool(local_player.get("_is_spectating")), "The local player must respawn when the next round starts.")
	_check(not spectator_camera.top_level and spectator_camera.current, "Round reset must restore the player's first-person camera.")
	_check(local_player.is_physics_processing(), "Round reset must re-enable player movement physics.")
	_check(not spectator_label.visible and not spectator_button.visible, "Spectator HUD controls must disappear when the player respawns.")

	# If the local squad is completely eliminated, the camera should fall back
	# to an opponent instead of remaining at the dead player's position.
	test_director.begin_live_round()
	await process_frame
	await physics_frame
	var remaining_alpha := get_nodes_in_group("team_alpha")
	for survivor in remaining_alpha:
		if survivor != local_player and survivor.has_method("apply_damage") and survivor.has_method("is_alive") and survivor.is_alive():
			survivor.call("apply_damage", 1000, MatchDirector.Team.BRAVO)
	local_player.apply_damage(1000, MatchDirector.Team.BRAVO)
	_check(local_player.is_spectating(), "The local player should enter spectator mode after the final teammate is eliminated.")
	var fallback_target := local_player.get("_spectator_target") as Node3D
	_check(is_instance_valid(fallback_target) and fallback_target.is_in_group("team_bravo"), "With no surviving teammates, spectator mode must follow a living opponent.")
	_check(bool(local_player.call("can_cycle_spectator_target")), "The spectator HUD should allow cycling between surviving opponents.")
	await process_frame
	_check(spectator_label.visible and spectator_button.visible, "The spectator HUD must remain active when following opponents.")
	test_director.start_next_round()
	await process_frame
	await physics_frame

	current_scene.queue_free()
	current_scene = null
	await process_frame
	await process_frame

	set_meta("selected_game_mode", "1v1 Düello")
	var duel_scene := load("res://scenes/game.tscn")
	_check(duel_scene != null, "Assertion failed at test line 35")
	var duel_root: Node = duel_scene.instantiate()
	root.add_child(duel_root)
	await process_frame
	await physics_frame
	await process_frame
	await physics_frame
	var duel_director := root.get_node("Game/MatchDirector") as MatchDirector
	_check(duel_director != null, "Assertion failed at test line 43")
	_check(duel_director.players_per_team == 1, "Assertion failed at test line 44")
	_check(duel_director.state == MatchDirector.MatchState.BUY_PHASE, "Assertion failed at test line 45")
	# BotRoster now correctly waits for the asynchronous Dust II Recast bake.
	# Observe only bots that belong to this duel scene, not a previous match's
	# group members that may still be queued for deletion.
	var duel_navigation := root.get_node("Game/NavigationRegion3D") as NavigationRegion3D
	for _bake_frame in range(240):
		if bool(duel_navigation.get_meta("navigation_bake_complete", false)):
			break
		await physics_frame
		await process_frame
	var duel_bots: Array[BotController] = []
	for _spawn_frame in range(240):
		duel_bots.clear()
		for candidate in get_nodes_in_group("team_bravo"):
			if candidate is BotController and duel_root.is_ancestor_of(candidate):
				duel_bots.append(candidate as BotController)
		if not duel_bots.is_empty():
			break
		await physics_frame
		await process_frame
	_check(duel_bots.size() == 1, "Duel roster must spawn exactly one Bravo bot after navigation is ready.")
	var dust_map := get_first_node_in_group("tactical_map") as TacticalMap
	_check(dust_map != null, "Assertion failed at test line 48")
	var dust_routes := dust_map.get_route_landmarks()
	_check(dust_routes.has("A Long"), "Assertion failed at test line 50")
	_check(dust_routes.has("Mid Doors"), "Assertion failed at test line 51")
	_check(dust_routes.has("B Tunnels"), "Assertion failed at test line 52")
	_check(dust_routes.has("Catwalk"), "Assertion failed at test line 53")
	_check(dust_map.get_navigation_obstacles().size() >= 14, "Assertion failed at test line 54")
	_check(dust_map.get_bombsite_positions().has("A"), "Duel mode must retain bombsite A.")
	_check(dust_map.get_bombsite_positions().size() == 1 and not dust_map.get_bombsite_positions().has("B"), "Duel mode must expose exactly one active bombsite.")
	_check(not dust_map.has_node("Bomb Site B"), "Duel mode must hide the unused B-site marker.")
	var duel_bot := duel_bots[0]
	_check(duel_bot._assigned_site == "A", "Duel bot must use the single active A site.")
	duel_root.queue_free()
	await process_frame
	set_meta("selected_game_mode", "2v2 Yoldaş")
	var duo_map_scene := load("res://scenes/maps/tactical_map.tscn") as PackedScene
	var duo_map := duo_map_scene.instantiate() as TacticalMap
	root.add_child(duo_map)
	await process_frame
	_check(duo_map.get_bombsite_positions().size() == 1 and duo_map.get_bombsite_positions().has("A"), "2v2 mode must expose exactly one active bombsite.")
	_check(not duo_map.has_node("Bomb Site B"), "2v2 mode must hide the unused B-site marker.")
	duo_map.queue_free()
	await process_frame
	var duo := MatchDirector.new()
	root.add_child(duo)
	await process_frame
	_check(duo.players_per_team == 2, "Assertion failed at test line 63")
	_check(duo.alpha_alive == 2, "Assertion failed at test line 64")
	_check(duo.bravo_alive == 2, "Assertion failed at test line 65")
	var bot_scene := load("res://scenes/ai/bot.tscn") as PackedScene
	var duo_bot_a := bot_scene.instantiate() as BotController
	duo_bot_a.team = int(MatchDirector.Team.BRAVO)
	duo_bot_a.squad_slot = 0
	duo_bot_a.squad_size = 2
	root.add_child(duo_bot_a)
	var duo_bot_b := bot_scene.instantiate() as BotController
	duo_bot_b.team = int(MatchDirector.Team.BRAVO)
	duo_bot_b.squad_slot = 1
	duo_bot_b.squad_size = 2
	root.add_child(duo_bot_b)
	await process_frame
	_check(duo_bot_a._assigned_site == "A" and duo_bot_b._assigned_site == "A", "Both 2v2 bots must coordinate around the single active A site.")
	duo_bot_a.queue_free()
	duo_bot_b.queue_free()
	duo.queue_free()
	await process_frame
	set_meta("selected_game_mode", "5v5 Rekabetçi")

	var director := MatchDirector.new()
	director.round_reset_seconds = 0.001
	root.add_child(director)
	await process_frame

	_check(director.state == MatchDirector.MatchState.BUY_PHASE, "Assertion failed at test line 75")
	_check(director.can_buy(), "Assertion failed at test line 76")
	_check(director.alpha_money == 800, "Assertion failed at test line 77")
	var first_half_side := director.alpha_attacks
	_check(director.spend(MatchDirector.Team.ALPHA, 400), "Assertion failed at test line 79")
	_check(director.alpha_money == 400, "Assertion failed at test line 80")
	_check(not director.spend(MatchDirector.Team.ALPHA, 99999), "Assertion failed at test line 81")
	_check(not director.spend(MatchDirector.Team.BRAVO, -1), "Assertion failed at test line 82")

	for round_index in range(24):
		_check(director.state == MatchDirector.MatchState.BUY_PHASE, "Assertion failed at test line 85")
		director.begin_live_round()
		var alpha_wins := round_index % 2 == 0
		var winning_side := "attackers" if alpha_wins == director.alpha_attacks else "defenders"
		await _finish_round_and_wait(director, winning_side)
		if round_index == 11:
			_check(director.alpha_attacks != first_half_side, "Assertion failed at test line 91")

	_check(director.overtime, "Assertion failed at test line 93")
	_check(director.alpha_score == 12, "Assertion failed at test line 94")
	_check(director.bravo_score == 12, "Assertion failed at test line 95")
	_check(director.state == MatchDirector.MatchState.BUY_PHASE, "Assertion failed at test line 96")
	_check(director.alpha_money == 10000, "Assertion failed at test line 97")
	_check(director.bravo_money == 10000, "Assertion failed at test line 98")

	var overtime_start_side := director.alpha_attacks
	for round_index in range(4):
		_check(director.state == MatchDirector.MatchState.BUY_PHASE, "Assertion failed at test line 102")
		director.begin_live_round()
		var alpha_attacking := director.alpha_attacks
		await _finish_round_and_wait(director, "attackers" if alpha_attacking else "defenders")
		if round_index == 2:
			_check(director.alpha_attacks != overtime_start_side, "Assertion failed at test line 107")

	_check(director.state == MatchDirector.MatchState.MATCH_END, "Assertion failed at test line 109")
	_check(director.alpha_score == 16, "Assertion failed at test line 110")
	_check(director.bravo_score == 12, "Assertion failed at test line 111")

	var profile_data := root.get_node("ProfileData")
	var career_wins_before := int(profile_data.get("wins"))
	var career_test_player := Node.new()
	career_test_player.name = "CareerTestPlayer"
	career_test_player.add_to_group("local_player")
	root.add_child(career_test_player)
	var regulation := MatchDirector.new()
	regulation.round_reset_seconds = 0.001
	root.add_child(regulation)
	await process_frame
	for _round_index in range(13):
		_check(regulation.state == MatchDirector.MatchState.BUY_PHASE, "Assertion failed at test line 118")
		regulation.begin_live_round()
		var alpha_attacking := regulation.alpha_attacks
		await _finish_round_and_wait(regulation, "attackers" if alpha_attacking else "defenders")
	_check(regulation.state == MatchDirector.MatchState.MATCH_END, "Assertion failed at test line 122")
	_check(regulation.alpha_score == 13, "Assertion failed at test line 123")
	_check(regulation.bravo_score == 0, "Assertion failed at test line 124")
	_check(int(profile_data.get("wins")) == career_wins_before + 1, "A completed Alpha victory must increment local career wins.")
	_check(int(profile_data.get("matches_played")) >= 1, "A completed match must increment local career match count.")
	career_test_player.remove_from_group("local_player")
	career_test_player.queue_free()

	var bomb_match := MatchDirector.new()
	bomb_match.round_reset_seconds = 0.001
	bomb_match.bomb_fuse_seconds = 0.2
	bomb_match.defuse_kit_seconds = 0.01
	root.add_child(bomb_match)
	await process_frame
	bomb_match.begin_live_round()
	var attacking_team: MatchDirector.Team = bomb_match.get_attacking_team()
	var defending_team: MatchDirector.Team = bomb_match.get_defending_team()
	_check(bomb_match.plant_bomb(attacking_team, Vector3(2, 0, 3)), "Assertion failed at test line 135")
	_check(bomb_match.bomb_position == Vector3(2, 0, 3), "Bomb position should be recorded for defuse interaction.")
	_check(not bomb_match.plant_bomb(defending_team), "Assertion failed at test line 136")
	_check(bomb_match.begin_defuse(defending_team, true), "Assertion failed at test line 137")
	await create_timer(0.04).timeout
	await process_frame
	_check(not bomb_match.bomb_planted, "Assertion failed at test line 140")
	_check(bomb_match.state == MatchDirector.MatchState.BUY_PHASE, "Assertion failed at test line 141")
	if attacking_team == MatchDirector.Team.ALPHA:
		_check(bomb_match.bravo_score == 1, "Assertion failed at test line 143")
	else:
		_check(bomb_match.alpha_score == 1, "Assertion failed at test line 145")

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
	_check(elimination_match.state == MatchDirector.MatchState.BUY_PHASE, "Assertion failed at test line 157")
	_check(elimination_match.round_number == 2, "Assertion failed at test line 158")
	quit(0)
