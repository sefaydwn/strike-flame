extends CharacterBody3D
class_name BotController

const GRENADE_PROJECTILE_SCRIPT := preload("res://scripts/weapons/grenade_projectile.gd")
const CHARACTER_VISUAL_SCALE := 0.84
const OBJECTIVE_ARRIVAL_DISTANCE := 1.25
const COMBAT_ENGAGEMENT_DISTANCE_FACTOR := 0.65

@export_enum("ALPHA", "BRAVO") var team := 1
@export var max_health := 100
@export var move_speed := 3.7
@export var shoot_distance := 13.0
@export var weapon_range := 34.0
@export var damage_per_shot := 12
@export var fire_interval := 0.72
@export var weapon_id := "ak47"
@export var magazine_capacity := 30
@export var reload_duration := 2.25
@export var burst_size := 3
@export_range(0, 9) var squad_slot := 0
@export_range(1, 10) var squad_size := 5

@onready var navigation_agent: NavigationAgent3D = $NavigationAgent3D

var health := 100
var armor_points := 0
var has_helmet := false
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _target: Node3D
var _retarget_timer := 0.0
var _shot_timer := 0.0
var _team_group := ""
var _formation_offset := Vector3.ZERO
var _strafe_timer := 0.0
var _strafe_sign := 1.0
var _magazine_ammo := 30
var _reserve_ammo := 90
var _weapon_recoil := 3.0
var _recoil_spread := 0.0
var _reload_timer := 0.0
var _burst_remaining := 0
var _burst_pause_timer := 0.0
var _fallback_character_root: Node3D
var _left_arm_pivot: Node3D
var _right_arm_pivot: Node3D
var _left_leg_pivot: Node3D
var _right_leg_pivot: Node3D
var _gait_phase := 0.0
var _authored_animation_player: AnimationPlayer
var _current_character_animation := ""
var _match_director: MatchDirector
var _tactical_map: TacticalMap
var _assigned_site := "A"
var _is_defusing_bomb := false
var _he_grenades_remaining := 1
var _last_seen_target_position := Vector3.ZERO
var _last_seen_target_timer := 0.0
var _cover_active := false
var _cover_position := Vector3.ZERO
var _cover_hold_timer := 0.0
var _cover_search_cooldown := 0.0
var _cover_peeking := false
var _cover_peek_position := Vector3.ZERO
var _cover_peek_timer := 0.0
var _cover_peek_cooldown := 0.0
var _crossfire_target: Node3D
var _crossfire_refresh_timer := 0.0
var _crossfire_approach_position := Vector3.ZERO
var _crossfire_cache_valid := false
var _counter_strafe_timer := 0.0
var _counter_strafe_recovery := 0.0
const COUNTER_STRAFE_TRIGGER_SPEED := 0.72
const COUNTER_STRAFE_BRAKE_SECONDS := 0.14
const COUNTER_STRAFE_RECOVERY_SECONDS := 0.12
const MAX_MOVEMENT_SPREAD_BONUS := 0.08
const MAX_RECOIL_SPREAD_BONUS := 0.16
const RECOIL_RECOVERY_PER_SECOND := 0.11
const LAST_SEEN_MEMORY_SECONDS := 3.5
const LAST_SEEN_ARRIVAL_DISTANCE := 1.8
const COVER_ARRIVAL_DISTANCE := 0.85
const COVER_HOLD_SECONDS := 2.25
const COVER_RECHECK_SECONDS := 5.0
const COVER_HEALTH_THRESHOLD := 0.72
const TARGET_SWITCH_HYSTERESIS := 3.5
const CROSSFIRE_LANE_ANGLE_STEP := 0.9
const CROSSFIRE_APPROACH_RADIUS_MIN := 8.0
const CROSSFIRE_APPROACH_RADIUS_MAX := 11.0
const CROSSFIRE_RECALCULATE_SECONDS := 0.75
const CROSSFIRE_ARRIVAL_DISTANCE := 1.0
const ALLY_SEPARATION_RADIUS := 2.6
const ALLY_SEPARATION_STRENGTH := 0.85

func _ready() -> void:
	_apply_weapon_profile()
	health = max_health
	_magazine_ammo = magazine_capacity
	_team_group = "team_alpha" if team == 0 else "team_bravo"
	_match_director = get_tree().get_first_node_in_group("match_director") as MatchDirector
	_tactical_map = get_tree().get_first_node_in_group("tactical_map") as TacticalMap
	var selected_mode := str(get_tree().get_meta("selected_game_mode", "5v5 Rekabetçi"))
	var single_site_mode := selected_mode.begins_with("1v1") or selected_mode.begins_with("2v2")
	_assigned_site = "A" if single_site_mode or squad_slot % 2 == 0 else "B"
	# Give each bot a stable lane around its current target. This prevents
	# the squad from collapsing into a shoulder-to-shoulder firing line.
	var formation_angle := TAU * float(squad_slot) / float(maxi(squad_size, 1))
	var formation_radius := 3.4 + (1.15 if squad_slot % 2 == 1 else 0.0)
	_formation_offset = Vector3(cos(formation_angle), 0.0, sin(formation_angle)) * formation_radius
	_strafe_sign = -1.0 if int(get_instance_id()) % 2 == 0 else 1.0
	_strafe_timer = randf_range(0.65, 1.25)
	add_to_group(_team_group)
	add_to_group("combatants")
	navigation_agent.path_desired_distance = 0.55
	navigation_agent.target_desired_distance = shoot_distance * 0.75
	navigation_agent.avoidance_enabled = false
	_build_character_visual()

func _apply_weapon_profile() -> void:
	var data := WeaponCatalog.get_weapon(weapon_id)
	if data.is_empty():
		return
	damage_per_shot = int(data.get("damage", damage_per_shot))
	fire_interval = float(data.get("rate", fire_interval))
	magazine_capacity = int(data.get("mag", magazine_capacity))
	_reserve_ammo = int(data.get("reserve", _reserve_ammo))
	_weapon_recoil = float(data.get("recoil", _weapon_recoil))
	reload_duration = float(data.get("reload", reload_duration))
	weapon_range = minf(float(data.get("range", weapon_range)), 240.0)


func _process(delta: float) -> void:
	_animate_fallback_character(delta)

func _animate_fallback_character(delta: float) -> void:
	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	if is_instance_valid(_authored_animation_player):
		var moving := horizontal_speed > 0.2
		_play_authored_character_animation("run" if moving else "idle")
	if not is_instance_valid(_fallback_character_root):
		return
	if horizontal_speed > 0.12:
		_gait_phase += delta * lerpf(5.5, 10.0, clampf(horizontal_speed / move_speed, 0.0, 1.0))
	else:
		_gait_phase = lerpf(_gait_phase, 0.0, delta * 5.0)
	var stride := sin(_gait_phase) * clampf(horizontal_speed / move_speed, 0.0, 1.0)
	_left_leg_pivot.rotation.x = stride * 0.48
	_right_leg_pivot.rotation.x = -stride * 0.48
	_left_arm_pivot.rotation.x = -stride * 0.28 - 0.18
	_right_arm_pivot.rotation.x = stride * 0.28 - 0.24
	_fallback_character_root.position.y = 0.035 * absf(stride)

func _physics_process(delta: float) -> void:
	_shot_timer = maxf(_shot_timer - delta, 0.0)
	_burst_pause_timer = maxf(_burst_pause_timer - delta, 0.0)
	_advance_counter_strafe_state(delta)
	_crossfire_refresh_timer = maxf(_crossfire_refresh_timer - delta, 0.0)
	_recover_recoil(delta)
	if _reload_timer > 0.0:
		_reload_timer = maxf(_reload_timer - delta, 0.0)
		if _reload_timer == 0.0:
			_finish_reload()
	_retarget_timer -= delta
	if _retarget_timer <= 0.0 or not is_instance_valid(_target):
		_target = _find_target()
		_retarget_timer = 0.35

	if not is_on_floor():
		velocity.y -= gravity * delta

	if _update_bomb_objective(delta):
		move_and_slide()
		return

	if is_instance_valid(_target) and _has_line_of_sight_to_target():
		_last_seen_target_position = _target.global_position
		_last_seen_target_timer = LAST_SEEN_MEMORY_SECONDS

	if _cover_active and _update_cover_tactics(delta):
		move_and_slide()
		return

	if not is_instance_valid(_target):
		if _investigate_last_seen_position(delta):
			move_and_slide()
			return
		_move_toward_tactical_objective(delta)
		move_and_slide()
		return

	var target_position := _target.global_position
	var distance := global_position.distance_to(target_position)
	var has_line_of_sight := _has_line_of_sight_to_target()
	if has_line_of_sight and _update_cover_tactics(delta):
		move_and_slide()
		return
	# Do not path directly toward a hidden opponent through walls. Reacquire
	# the last confirmed position first, then resume normal target selection.
	if not has_line_of_sight:
		if _last_seen_target_timer > 0.0 and _investigate_last_seen_position(delta):
			move_and_slide()
			return
		# Once visual memory expires, disengage instead of continuing to path
		# toward a hidden opponent's live position through cover.
		_target = null
		_move_toward_tactical_objective(delta)
		move_and_slide()
		return
	var objective := _get_tactical_objective()
	var objective_distance := global_position.distance_to(objective)
	# When combat is far from the assigned site, keep advancing toward the
	# squad objective instead of dragging every defender across the whole map.
	var prioritize_objective := objective_distance > 4.0 and distance > shoot_distance * 1.65
	var crossfire_position := Vector3.ZERO if prioritize_objective else _get_crossfire_approach_position(_target)
	var has_crossfire_position := not crossfire_position.is_equal_approx(Vector3.ZERO)
	var approach_position := objective + _formation_offset if prioritize_objective else (crossfire_position if has_crossfire_position else target_position + _formation_offset)
	var direction := Vector3.ZERO
	if prioritize_objective or has_crossfire_position or distance > shoot_distance * 0.8 or not has_line_of_sight:
		# An objective carrier must reach plant/defuse range. Combat movement can
		# stop farther out, but the site path must not inherit the 9–10 m combat
		# stopping radius or the bot will never enter its interaction radius.
		navigation_agent.target_desired_distance = OBJECTIVE_ARRIVAL_DISTANCE if prioritize_objective else (CROSSFIRE_ARRIVAL_DISTANCE if has_crossfire_position else maxf(shoot_distance * COMBAT_ENGAGEMENT_DISTANCE_FACTOR, 3.5))
		navigation_agent.target_position = approach_position
		var next_position := navigation_agent.get_next_path_position()
		direction = next_position - global_position
		direction.y = 0.0
		if direction.length_squared() < 0.01:
			direction = approach_position - global_position
			direction.y = 0.0
		if direction.length_squared() > 0.01:
			direction = direction.normalized()
			var separation := _get_ally_separation_vector()
			if separation.length_squared() > 0.0001:
				direction = (direction + separation * ALLY_SEPARATION_STRENGTH).normalized()
		velocity.x = move_toward(velocity.x, direction.x * move_speed, 12.0 * delta)
		velocity.z = move_toward(velocity.z, direction.z * move_speed, 12.0 * delta)
	else:
		_combat_strafe(delta)
		_try_throw_he_grenade(distance)
		_try_fire_at_target(distance)

	if Vector2(target_position.x - global_position.x, target_position.z - global_position.z).length() > 0.1:
		look_at(Vector3(target_position.x, global_position.y, target_position.z), Vector3.UP)
	move_and_slide()

func _update_bomb_objective(delta: float) -> bool:
	if not is_instance_valid(_match_director) or _match_director.state != MatchDirector.MatchState.LIVE:
		if _is_defusing_bomb and is_instance_valid(_match_director):
			_match_director.cancel_defuse(_match_team())
		_is_defusing_bomb = false
		return false

	var own_team := _match_team()
	if _match_director.bomb_planted:
		if own_team != _match_director.get_defending_team():
			if _is_defusing_bomb:
				_match_director.cancel_defuse(own_team)
				_is_defusing_bomb = false
			return false

		# Only the lowest living defender slot commits to the defuse.
		# Teammates hold a wider perimeter and inherit the role if the lead dies.
		if not _is_primary_defender():
			return false

		var bomb_distance := global_position.distance_to(_match_director.bomb_position)
		if _is_defusing_bomb:
			if bomb_distance > 3.0:
				_match_director.cancel_defuse(own_team)
				_is_defusing_bomb = false
				return false
			_brake(delta)
			if is_instance_valid(_target):
				var enemy_distance := global_position.distance_to(_target.global_position)
				if enemy_distance <= 11.5 and _has_line_of_sight_to_target():
					_try_throw_he_grenade_at_bomb_contestant(enemy_distance)
				if enemy_distance <= shoot_distance and _has_line_of_sight_to_target():
					_try_fire_at_target(enemy_distance)
			return true

		if bomb_distance <= 2.6:
			# The lead defender carries a defuse kit. Do not begin an impossible
			# defuse when the remaining fuse is shorter than the required channel.
			var has_kit := squad_slot == 0
			var required_defuse_time := _match_director.defuse_kit_seconds if has_kit else _match_director.defuse_seconds
			if _match_director.bomb_time_left <= required_defuse_time + 0.35:
				return false
			_is_defusing_bomb = _match_director.begin_defuse(own_team, has_kit)
			if _is_defusing_bomb:
				_brake(delta)
				return true
		return false

	if _is_defusing_bomb:
		_match_director.cancel_defuse(own_team)
		_is_defusing_bomb = false

	if own_team != _match_director.get_attacking_team() or not _is_site_carrier():
		return false
	if not is_instance_valid(_tactical_map):
		return false
	var sites := _tactical_map.get_bombsite_positions()
	var site_position: Vector3 = sites.get(_assigned_site, global_position)
	if global_position.distance_to(site_position) > 2.6:
		return false

	# Do not start a plant while an opponent is actively engaging this bot.
	if is_instance_valid(_target):
		var target_distance := global_position.distance_to(_target.global_position)
		if target_distance <= shoot_distance and _has_line_of_sight_to_target():
			return false
	var planted := _match_director.plant_bomb(own_team, global_position)
	if planted:
		_brake(delta)
	return planted


func _is_site_carrier() -> bool:
	# Exactly one living attacker carries the objective for the whole team.
	# The lowest living squad slot takes over automatically after elimination;
	# the remaining bots still keep their A/B lane assignments as escorts.
	for ally in get_tree().get_nodes_in_group(_team_group):
		if ally == self or not ally is BotController:
			continue
		var ally_bot := ally as BotController
		if ally_bot.is_alive() and ally_bot._assigned_site == _assigned_site and ally_bot.squad_slot < squad_slot:
			return false
	return true


func _get_tactical_objective() -> Vector3:
	if not is_instance_valid(_tactical_map):
		return global_position
	var sites := _tactical_map.get_bombsite_positions()
	var assigned_position: Vector3 = sites.get(_assigned_site, global_position)
	if not is_instance_valid(_match_director):
		return assigned_position
	if _match_director.bomb_planted:
		if team == int(_match_director.get_defending_team()):
			if _is_primary_defender():
				return _match_director.bomb_position
			return _match_director.bomb_position + _formation_offset.normalized() * 5.2
		return _match_director.bomb_position + _formation_offset.normalized() * 5.0
	var is_attacker := team == int(_match_director.get_attacking_team())
	if is_attacker:
		# The carrier advances to the site while its lane mates form a moving
		# escort ring. This keeps pressure on the objective without stacking
		# every attacker on the same exact waypoint.
		var carrier := _get_site_carrier()
		if is_instance_valid(carrier) and carrier != self:
			return carrier.global_position + _formation_offset
		return assigned_position
	return assigned_position + _formation_offset.normalized() * 3.0


func _is_primary_defender() -> bool:
	# A single bot owns the defuse channel. If it is eliminated, the next
	# living defender takes over without requiring a new round or assignment.
	for ally in get_tree().get_nodes_in_group(_team_group):
		if ally == self or not ally is BotController:
			continue
		var ally_bot := ally as BotController
		if ally_bot.is_alive() and ally_bot.squad_slot < squad_slot:
			return false
	return true


func _get_site_carrier() -> BotController:
	var carrier: BotController
	for ally in get_tree().get_nodes_in_group(_team_group):
		if not ally is BotController:
			continue
		var ally_bot := ally as BotController
		if not ally_bot.is_alive() or ally_bot._assigned_site != _assigned_site:
			continue
		if carrier == null or ally_bot.squad_slot < carrier.squad_slot:
			carrier = ally_bot
	return carrier


func _move_toward_tactical_objective(delta: float) -> void:
	var objective := _get_tactical_objective()
	var offset := objective - global_position
	offset.y = 0.0
	if offset.length() <= 2.2:
		_brake(delta)
		return
	# Tactical objective travel must end inside bomb plant/defuse interaction
	# range; do not reuse the wider combat approach distance here.
	navigation_agent.target_desired_distance = OBJECTIVE_ARRIVAL_DISTANCE
	navigation_agent.target_position = objective
	var next_position := navigation_agent.get_next_path_position()
	var direction := next_position - global_position
	direction.y = 0.0
	if direction.length_squared() < 0.01:
		direction = offset
	if direction.length_squared() > 0.01:
		direction = direction.normalized()
		velocity.x = move_toward(velocity.x, direction.x * move_speed, 10.0 * delta)
		velocity.z = move_toward(velocity.z, direction.z * move_speed, 10.0 * delta)
		look_at(Vector3(objective.x, global_position.y, objective.z), Vector3.UP)
	else:
		_brake(delta)


func _investigate_last_seen_position(delta: float) -> bool:
	if _last_seen_target_timer <= 0.0:
		return false
	_last_seen_target_timer = maxf(_last_seen_target_timer - delta, 0.0)
	if _last_seen_target_timer <= 0.0:
		_brake(delta)
		return false
	var offset := _last_seen_target_position - global_position
	offset.y = 0.0
	if offset.length() <= LAST_SEEN_ARRIVAL_DISTANCE:
		_brake(delta)
		if _last_seen_target_timer <= 0.0:
			return false
		return true
	navigation_agent.target_desired_distance = LAST_SEEN_ARRIVAL_DISTANCE
	navigation_agent.target_position = _last_seen_target_position
	var next_position := navigation_agent.get_next_path_position()
	var direction := next_position - global_position
	direction.y = 0.0
	if direction.length_squared() < 0.01:
		direction = offset
	if direction.length_squared() > 0.01:
		direction = direction.normalized()
		velocity.x = move_toward(velocity.x, direction.x * move_speed, 10.0 * delta)
		velocity.z = move_toward(velocity.z, direction.z * move_speed, 10.0 * delta)
		look_at(Vector3(_last_seen_target_position.x, global_position.y, _last_seen_target_position.z), Vector3.UP)
	else:
		_brake(delta)
	return true


func _update_cover_tactics(delta: float) -> bool:
	_cover_search_cooldown = maxf(_cover_search_cooldown - delta, 0.0)
	_cover_peek_cooldown = maxf(_cover_peek_cooldown - delta, 0.0)
	if not _cover_active:
		if _cover_search_cooldown > 0.0 or not is_instance_valid(_target):
			return false
		if not _has_line_of_sight_to_target():
			return false
		var health_ratio := float(health) / maxf(float(max_health), 1.0)
		var low_health := health_ratio <= COVER_HEALTH_THRESHOLD
		var low_ammo := _magazine_ammo <= maxi(int(ceil(float(magazine_capacity) * 0.25)), 1) and _reserve_ammo > 0
		if not low_health and not low_ammo and _reload_timer <= 0.0:
			return false
		var cover_result := _find_nearby_cover(_target)
		if cover_result.is_empty():
			_cover_search_cooldown = 1.5
			return false
		_cover_position = cover_result.position
		_cover_active = true
		_cover_peeking = false
		_cover_hold_timer = COVER_HOLD_SECONDS

	if _cover_peeking:
		if not is_instance_valid(_target):
			_cover_peeking = false
			_cover_hold_timer = 0.5
		else:
			var peek_offset := _cover_peek_position - global_position
			peek_offset.y = 0.0
			if peek_offset.length() <= 0.45:
				_brake(delta)
				look_at(Vector3(_target.global_position.x, global_position.y, _target.global_position.z), Vector3.UP)
				var target_distance := global_position.distance_to(_target.global_position)
				if _has_line_of_sight_to_target():
					_try_fire_at_target(target_distance)
				_cover_peek_timer = maxf(_cover_peek_timer - delta, 0.0)
				if _cover_peek_timer <= 0.0:
					_cover_peeking = false
					_cover_peek_cooldown = 2.0
					_cover_hold_timer = 0.7
				return true
			_navigation_toward_cover_point(_cover_peek_position, delta)
			return true

	var cover_offset := _cover_position - global_position
	cover_offset.y = 0.0
	if cover_offset.length() <= COVER_ARRIVAL_DISTANCE:
		_brake(delta)
		_cover_hold_timer = maxf(_cover_hold_timer - delta, 0.0)
		if is_instance_valid(_target):
			var threat_position := _target.global_position
			look_at(Vector3(threat_position.x, global_position.y, threat_position.z), Vector3.UP)
		if _cover_hold_timer <= 0.0:
			if is_instance_valid(_target) and _cover_peek_cooldown <= 0.0:
				var peek_position := _find_cover_peek_position(_cover_position, _target)
				if not peek_position.is_equal_approx(Vector3.ZERO):
					_cover_peek_position = peek_position
					_cover_peeking = true
					_cover_peek_timer = 0.7
					return true
				_cover_peek_cooldown = 1.5
				_cover_hold_timer = 0.6
				return true
			_cover_active = false
			_cover_peeking = false
			_cover_search_cooldown = COVER_RECHECK_SECONDS
			_last_seen_target_timer = 0.0
			_target = null
			return false
		return true

	_navigation_toward_cover_point(_cover_position, delta)
	return true


func _navigation_toward_cover_point(destination: Vector3, delta: float) -> void:
	navigation_agent.target_desired_distance = 0.4
	navigation_agent.target_position = destination
	var next_position := navigation_agent.get_next_path_position()
	var direction := next_position - global_position
	direction.y = 0.0
	if direction.length_squared() < 0.01:
		direction = destination - global_position
		direction.y = 0.0
	if direction.length_squared() > 0.01:
		direction = direction.normalized()
		var cover_speed := move_speed * (0.78 if _reload_timer > 0.0 else 1.0)
		velocity.x = move_toward(velocity.x, direction.x * cover_speed, 10.0 * delta)
		velocity.z = move_toward(velocity.z, direction.z * cover_speed, 10.0 * delta)
		look_at(Vector3(destination.x, global_position.y, destination.z), Vector3.UP)
	else:
		_brake(delta)


func _find_cover_peek_position(cover_position: Vector3, threat: Node3D) -> Vector3:
	if not is_instance_valid(threat):
		return Vector3.ZERO
	var toward_threat := threat.global_position - cover_position
	toward_threat.y = 0.0
	if toward_threat.length_squared() < 0.01:
		return Vector3.ZERO
	toward_threat = toward_threat.normalized()
	var lateral := Vector3(-toward_threat.z, 0.0, toward_threat.x)
	var navigation_map := navigation_agent.get_navigation_map()
	if not navigation_map.is_valid():
		return Vector3.ZERO
	var best_position := Vector3.ZERO
	var best_distance := INF
	for side_value in [-1.0, 1.0]:
		var side := float(side_value)
		for side_distance_value in [1.35, 1.8, 2.25]:
			var side_distance := float(side_distance_value)
			var desired_point: Vector3 = cover_position + lateral * side * side_distance + toward_threat * 0.2
			var nav_point := NavigationServer3D.map_get_closest_point(navigation_map, desired_point)
			if nav_point.distance_to(desired_point) > 0.65:
				continue
			if not _has_line_of_sight_from_position(nav_point, threat):
				continue
			var path := NavigationServer3D.map_get_path(navigation_map, cover_position, nav_point, true)
			if path.size() < 2:
				continue
			var path_length := 0.0
			for path_index in range(1, path.size()):
				path_length += path[path_index - 1].distance_to(path[path_index])
			if path_length > 3.0:
				continue
			if path_length < best_distance:
				best_distance = path_length
				best_position = nav_point
	return best_position


func _has_line_of_sight_from_position(origin_position: Vector3, threat: Node3D) -> bool:
	if not is_instance_valid(threat):
		return false
	var origin := origin_position + Vector3.UP * 1.48
	var destination := threat.global_position + Vector3.UP * 1.15
	if _segment_blocked_by_smoke(origin, destination):
		return false
	var query := PhysicsRayQueryParameters3D.create(origin, destination)
	query.exclude = [get_rid()]
	query.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return false
	var hit_node := hit.get("collider") as Node
	while is_instance_valid(hit_node):
		if hit_node == threat:
			return true
		hit_node = hit_node.get_parent()
	return false


func _find_nearby_cover(threat: Node3D) -> Dictionary:
	if not is_instance_valid(threat):
		return {}
	var navigation_map := navigation_agent.get_navigation_map()
	if not navigation_map.is_valid():
		return {}

	var best_position := Vector3.ZERO
	var best_score := INF
	var found_cover := false
	for radius_value in [2.2, 3.1, 4.0]:
		var radius := float(radius_value)
		for sample_index in range(12):
			var angle := TAU * float(sample_index) / 12.0
			var desired_point: Vector3 = global_position + Vector3(cos(angle), 0.0, sin(angle)) * radius
			var nav_point := NavigationServer3D.map_get_closest_point(navigation_map, desired_point)
			if nav_point.distance_to(desired_point) > 0.95:
				continue
			if nav_point.distance_to(threat.global_position) < 4.0:
				continue
			if not _has_static_cover_from(nav_point, threat):
				continue

			var path := NavigationServer3D.map_get_path(navigation_map, global_position, nav_point, true)
			if path.size() < 2:
				continue
			var path_length := 0.0
			for path_index in range(1, path.size()):
				path_length += path[path_index - 1].distance_to(path[path_index])
			if path_length > 7.0:
				continue

			var crowd_penalty := 0.0
			for ally in get_tree().get_nodes_in_group(_team_group):
				if ally == self or not ally is Node3D:
					continue
				var ally_distance := Vector2(nav_point.x - (ally as Node3D).global_position.x, nav_point.z - (ally as Node3D).global_position.z).length()
				if ally_distance < 2.0:
					crowd_penalty += (2.0 - ally_distance) * 2.0
			var score := path_length + crowd_penalty
			if score < best_score:
				best_score = score
				best_position = nav_point
				found_cover = true

	if not found_cover:
		return {}
	return {"position": best_position, "score": best_score}


func _has_static_cover_from(candidate_position: Vector3, threat: Node3D) -> bool:
	if not is_instance_valid(threat):
		return false
	var destination := threat.global_position + Vector3.UP * 1.15
	# Require both lower-torso and upper-torso rays to hit static world geometry.
	# This avoids treating a thin railing or another combatant as usable cover.
	for height_value in [1.05, 1.55]:
		var height := float(height_value)
		var origin: Vector3 = candidate_position + Vector3.UP * height
		var query := PhysicsRayQueryParameters3D.create(origin, destination)
		query.exclude = [get_rid()]
		query.collision_mask = 1
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if hit.is_empty():
			return false
		var hit_node := hit.get("collider") as Node
		var blocks_as_static_world := hit_node is StaticBody3D or hit_node is AnimatableBody3D
		while is_instance_valid(hit_node):
			if hit_node == threat:
				return false
			hit_node = hit_node.get_parent()
		if not blocks_as_static_world:
			return false
	return true


func _find_target() -> Node3D:
	var opposing_group := "team_bravo" if team == 0 else "team_alpha"
	var candidates := get_tree().get_nodes_in_group(opposing_group)
	var best_target: Node3D
	var best_score := INF
	# Keep the current visible engagement unless another threat is clearly
	# better. If the current target is hidden, this protection is removed so
	# a newly visible opponent can take priority immediately.
	var current_target_visible := is_instance_valid(_target) and _has_line_of_sight_to(_target)
	for candidate in candidates:
		if not candidate is Node3D or candidate == self:
			continue
		if candidate.has_method("is_alive") and not candidate.is_alive():
			continue
		var candidate_node := candidate as Node3D
		var distance := global_position.distance_to(candidate_node.global_position)
		var focused_allies := _count_friendly_focus(candidate_node)
		var objective_distance := candidate_node.global_position.distance_to(_get_tactical_objective())
		var visible := _has_line_of_sight_to(candidate_node)
		var target_score := _calculate_target_score(
			candidate_node,
			distance,
			focused_allies,
			objective_distance,
			visible,
			current_target_visible
		)
		if target_score < best_score:
			best_score = target_score
			best_target = candidate_node
	return best_target


func _calculate_target_score(
	candidate: Node3D,
	distance: float,
	focused_allies: int,
	objective_distance: float,
	is_visible: bool,
	current_target_visible: bool
) -> float:
	# Prefer threats near our assigned site and avoid piling onto the same
	# opponent already covered by several squadmates.
	var focus_penalty := float(focused_allies) * maxf(shoot_distance * 1.8, 24.0)
	# Prefer an enemy the bot can actually engage over one hidden by geometry
	# or smoke. Visibility is evaluated with the same ray used by firing.
	var visibility_bonus := shoot_distance * 2.0 if is_visible else 0.0
	# A small hysteresis margin prevents rapid target swapping between two
	# similarly scored visible opponents as their positions change slightly.
	# Hidden current targets never receive this protection.
	var switch_penalty := TARGET_SWITCH_HYSTERESIS if current_target_visible and candidate != _target else 0.0
	return distance + focus_penalty + objective_distance * 0.32 - visibility_bonus + switch_penalty

func _crossfire_lane_angle(lane_index: int, participant_count: int) -> float:
	var safe_count := maxi(participant_count, 1)
	var centered_lane := float(lane_index) - float(safe_count - 1) * 0.5
	return centered_lane * CROSSFIRE_LANE_ANGLE_STEP


func _get_crossfire_approach_position(threat: Node3D) -> Vector3:
	if not is_instance_valid(threat):
		_crossfire_cache_valid = false
		_crossfire_target = null
		_crossfire_approach_position = Vector3.ZERO
		return Vector3.ZERO
	if _crossfire_cache_valid and _crossfire_target == threat and _crossfire_refresh_timer > 0.0:
		return _crossfire_approach_position

	_crossfire_target = threat
	_crossfire_refresh_timer = CROSSFIRE_RECALCULATE_SECONDS
	_crossfire_cache_valid = true
	_crossfire_approach_position = Vector3.ZERO

	var focused_allies: Array[BotController] = []
	for ally in get_tree().get_nodes_in_group(_team_group):
		if ally == self or not ally is BotController:
			continue
		var ally_bot := ally as BotController
		if not ally_bot.is_alive() or ally_bot._target != threat:
			continue
		focused_allies.append(ally_bot)
	if focused_allies.is_empty():
		return Vector3.ZERO

	# Order all bots sharing this threat by their stable squad slot. Each bot
	# receives a distinct angular lane around the target instead of following
	# the same direct approach vector.
	var lane_index := 0
	for ally_bot in focused_allies:
		if ally_bot.squad_slot < squad_slot:
			lane_index += 1
	var participant_count := focused_allies.size() + 1
	var lane_angle := _crossfire_lane_angle(lane_index, participant_count)
	var radial := global_position - threat.global_position
	radial.y = 0.0
	if radial.length_squared() < 0.01:
		return Vector3.ZERO
	radial = radial.normalized().rotated(Vector3.UP, lane_angle)
	var desired_radius := clampf(shoot_distance * 0.68, CROSSFIRE_APPROACH_RADIUS_MIN, CROSSFIRE_APPROACH_RADIUS_MAX)
	var desired_point := threat.global_position + radial * desired_radius
	var navigation_map := navigation_agent.get_navigation_map()
	if not navigation_map.is_valid():
		return Vector3.ZERO
	var nav_point := NavigationServer3D.map_get_closest_point(navigation_map, desired_point)
	if nav_point.distance_to(desired_point) > 1.0:
		return Vector3.ZERO
	if not _has_line_of_sight_from_position(nav_point, threat):
		return Vector3.ZERO

	var path := NavigationServer3D.map_get_path(navigation_map, global_position, nav_point, true)
	if path.is_empty():
		return Vector3.ZERO
	# A one-point path is valid when the bot is already on its assigned lane.
	var path_length := 0.0
	for path_index in range(1, path.size()):
		path_length += path[path_index - 1].distance_to(path[path_index])
	if path_length > 18.0:
		return Vector3.ZERO

	# Do not select a crossfire lane that collides with an existing teammate.
	for ally in get_tree().get_nodes_in_group(_team_group):
		if ally == self or not ally is Node3D:
			continue
		if ally.has_method("is_alive") and not bool(ally.call("is_alive")):
			continue
		var ally_position := (ally as Node3D).global_position
		var ally_distance := Vector2(nav_point.x - ally_position.x, nav_point.z - ally_position.z).length()
		if ally_distance < 2.4:
			return Vector3.ZERO

	_crossfire_approach_position = nav_point
	return _crossfire_approach_position


func _count_friendly_focus(candidate: Node3D) -> int:
	var focus_count := 0
	for ally in get_tree().get_nodes_in_group(_team_group):
		if ally == self or not ally is BotController:
			continue
		var ally_bot := ally as BotController
		if is_instance_valid(ally_bot._target) and ally_bot._target == candidate:
			focus_count += 1
	return focus_count

func _advance_counter_strafe_state(delta: float) -> void:
	# Advance this state centrally so cover peeks and defuse engagements do
	# not freeze the timer when they bypass the normal strafe movement path.
	if _counter_strafe_timer > 0.0:
		_counter_strafe_timer = maxf(_counter_strafe_timer - delta, 0.0)
		if _counter_strafe_timer <= 0.0:
			_counter_strafe_recovery = COUNTER_STRAFE_RECOVERY_SECONDS
	elif _counter_strafe_recovery > 0.0:
		_counter_strafe_recovery = maxf(_counter_strafe_recovery - delta, 0.0)


func _combat_strafe(delta: float) -> void:
	# Keep the firing platform still throughout the brake and stabilization
	# windows; resume lateral movement only after both have elapsed.
	if _counter_strafe_timer > 0.0 or _counter_strafe_recovery > 0.0:
		_brake(delta)
		return
	_strafe_timer -= delta
	if _strafe_timer <= 0.0:
		_strafe_sign *= -1.0
		_strafe_timer = randf_range(0.65, 1.25)
	var lateral := global_transform.basis.x.normalized() * _strafe_sign
	var strafe_speed := 1.15
	velocity.x = move_toward(velocity.x, lateral.x * strafe_speed, 8.0 * delta)
	velocity.z = move_toward(velocity.z, lateral.z * strafe_speed, 8.0 * delta)


func _is_weapon_platform_stable() -> bool:
	return Vector2(velocity.x, velocity.z).length() <= COUNTER_STRAFE_TRIGGER_SPEED


func _get_movement_spread_bonus() -> float:
	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	var movement_ratio := clampf(horizontal_speed / COUNTER_STRAFE_TRIGGER_SPEED, 0.0, 1.0)
	return movement_ratio * MAX_MOVEMENT_SPREAD_BONUS



func _get_recoil_spread_bonus() -> float:
	return clampf(_recoil_spread, 0.0, MAX_RECOIL_SPREAD_BONUS)


func _recover_recoil(delta: float) -> void:
	_recoil_spread = move_toward(_recoil_spread, 0.0, RECOIL_RECOVERY_PER_SECOND * maxf(delta, 0.0))


func _begin_counter_strafe() -> void:
	if _counter_strafe_timer <= 0.0 and _counter_strafe_recovery <= 0.0:
		_counter_strafe_timer = COUNTER_STRAFE_BRAKE_SECONDS
		_brake(get_physics_process_delta_time())

func _has_line_of_sight_to_target() -> bool:
	return _has_line_of_sight_to(_target)


func _has_line_of_sight_to(candidate: Node3D) -> bool:
	if not is_instance_valid(candidate):
		return false
	var origin := global_position + Vector3.UP * 1.48
	var destination := candidate.global_position + Vector3.UP * 1.15
	if _segment_blocked_by_smoke(origin, destination):
		return false
	var query := PhysicsRayQueryParameters3D.create(origin, destination)
	query.exclude = [get_rid()]
	query.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return false
	var hit_node := hit.get("collider") as Node
	while is_instance_valid(hit_node):
		if hit_node == candidate:
			return true
		hit_node = hit_node.get_parent()
	return false


func _segment_blocked_by_smoke(origin: Vector3, destination: Vector3) -> bool:
	var segment := destination - origin
	var length_squared := segment.length_squared()
	if length_squared <= 0.001:
		return false
	for smoke in get_tree().get_nodes_in_group("smoke_obscurers"):
		if not smoke is Node3D:
			continue
		var center := (smoke as Node3D).global_position
		var t := clampf((center - origin).dot(segment) / length_squared, 0.0, 1.0)
		var closest := origin + segment * t
		var radius := float(smoke.get_meta("radius", 4.8))
		if center.distance_to(closest) <= radius:
			return true
	return false

func _try_throw_he_grenade(distance: float) -> void:
	if _he_grenades_remaining <= 0 or distance < 5.5 or distance > 11.5:
		return
	if not is_instance_valid(_target) or not _has_line_of_sight_to_target():
		return
	var predicted_impact := _target.global_position
	if _target is CharacterBody3D:
		predicted_impact += (_target as CharacterBody3D).velocity * 0.18
	_throw_he_grenade_toward(predicted_impact, distance)


func _throw_he_grenade_toward(target_position: Vector3, distance: float = 8.0) -> bool:
	if _he_grenades_remaining <= 0:
		return false
	# Never throw an explosive into a friendly who is already fighting near the target.
	for ally in get_tree().get_nodes_in_group(_team_group):
		if ally == self or not ally is Node3D:
			continue
		if (ally as Node3D).global_position.distance_to(target_position) < 7.0:
			return false
	var grenade := RigidBody3D.new()
	grenade.set_script(GRENADE_PROJECTILE_SCRIPT)
	grenade.set("grenade_kind", "he_grenade")
	grenade.set("throwing_team", team)
	grenade.set("throwing_actor", self)
	get_tree().current_scene.add_child(grenade)
	grenade.global_position = global_position + Vector3.UP * 1.25
	var launch_direction := target_position - grenade.global_position
	launch_direction.y = 0.0
	if launch_direction.length_squared() < 0.01:
		grenade.queue_free()
		return false
	var launch_speed := clampf(distance * 0.62, 5.5, 8.5)
	grenade.linear_velocity = launch_direction.normalized() * launch_speed + Vector3.UP * 4.0
	_he_grenades_remaining -= 1
	return true


func _try_fire_at_target(distance: float) -> void:
	if distance > weapon_range or not is_instance_valid(_target):
		return
	if _reload_timer > 0.0 or _burst_pause_timer > 0.0 or _shot_timer > 0.0:
		return
	if _magazine_ammo <= 0:
		_start_reload()
		return
	if not _has_line_of_sight_to_target():
		return
	# Do not launch precision fire while the bot is still moving laterally.
	# The movement controller brakes and briefly stabilizes before the shot.
	if not _is_weapon_platform_stable():
		_begin_counter_strafe()
		return
	if _counter_strafe_timer > 0.0 or _counter_strafe_recovery > 0.0:
		return

	var origin := global_position + Vector3.UP * 1.48
	var aim_point := _target.global_position + Vector3.UP * 1.15
	# Spread is applied in the shot's local perpendicular plane, not the
	# world's X/Y axes. This keeps accuracy symmetric while the bot turns.
	var spread := clampf(distance / weapon_range, 0.0, 1.0) * 0.24 + _get_movement_spread_bonus() + _get_recoil_spread_bonus()
	var shot_direction := (aim_point - origin).normalized()
	var shot_right := shot_direction.cross(Vector3.UP).normalized()
	if shot_right.length_squared() < 0.001:
		shot_right = Vector3.RIGHT
	var shot_up := shot_right.cross(shot_direction).normalized()
	aim_point += shot_right * randf_range(-spread, spread)
	aim_point += shot_up * randf_range(-spread * 0.55, spread * 0.55)
	var query := PhysicsRayQueryParameters3D.create(origin, aim_point)
	query.exclude = [get_rid()]
	query.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	# A spread miss is still a fired round: route it through the same
	# ammo, burst and cadence bookkeeping as a successful ray hit.
	_resolve_shot_result(hit, distance)


func _resolve_shot_result(hit: Dictionary, distance: float = 0.0) -> void:
	# A fired round is spent even when spread sends it past every collider.
	# Only damage resolution depends on a ray hit; cadence and ammo do not.
	if not hit.is_empty():
		var hit_node := hit.get("collider") as Node
		while is_instance_valid(hit_node):
			if hit_node == _target and hit_node.has_method("apply_damage"):
				var damage_scale := clampf(1.0 - maxf(distance - shoot_distance, 0.0) / maxf(weapon_range - shoot_distance, 1.0) * 0.5, 0.5, 1.0)
				var shot_damage := maxi(int(round(float(damage_per_shot) * damage_scale)), 1)
				var hit_position: Vector3 = hit.get("position", global_position)
				var is_headshot := _is_headshot(hit_node, hit_position)
				if is_headshot:
					shot_damage *= 4
				hit_node.apply_damage(shot_damage, team, self, is_headshot)
				break
			hit_node = hit_node.get_parent()

	_magazine_ammo = maxi(_magazine_ammo - 1, 0)
	# Consecutive rounds build weapon-specific inaccuracy; recoil settles between bursts.
	_recoil_spread = minf(_recoil_spread + _weapon_recoil * 0.005, MAX_RECOIL_SPREAD_BONUS)
	_shot_timer = fire_interval * randf_range(0.88, 1.16)
	if _burst_remaining <= 0:
		_burst_remaining = maxi(burst_size, 1)
	_burst_remaining -= 1
	if _burst_remaining <= 0:
		_burst_pause_timer = randf_range(0.28, 0.58)
	if _magazine_ammo <= 0:
		_start_reload()


func _start_reload() -> void:
	if _reload_timer > 0.0 or _magazine_ammo >= magazine_capacity or _reserve_ammo <= 0:
		return
	_reload_timer = maxf(reload_duration, 0.1)
	_burst_remaining = 0
	_burst_pause_timer = 0.0


func _finish_reload() -> void:
	var needed := maxi(magazine_capacity - _magazine_ammo, 0)
	var loaded: int = mini(needed, _reserve_ammo)
	_magazine_ammo += loaded
	_reserve_ammo -= loaded
	_reload_timer = 0.0
	_burst_remaining = 0


func get_ammo_status() -> Dictionary:
	return {
		"magazine": _magazine_ammo,
		"capacity": magazine_capacity,
		"reserve": _reserve_ammo,
		"reloading": _reload_timer > 0.0
	}


func _get_ally_separation_vector() -> Vector3:
	var separation := Vector3.ZERO
	for ally in get_tree().get_nodes_in_group(_team_group):
		if ally == self or not ally is Node3D:
			continue
		if ally.has_method("is_alive") and not bool(ally.call("is_alive")):
			continue
		var offset := global_position - (ally as Node3D).global_position
		offset.y = 0.0
		var distance := offset.length()
		if distance <= 0.001 or distance >= ALLY_SEPARATION_RADIUS:
			continue
		var influence := 1.0 - distance / ALLY_SEPARATION_RADIUS
		separation += offset.normalized() * influence
	if separation.length_squared() > 1.0:
		separation = separation.normalized()
	return separation


func _brake(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)

func _is_headshot(target: Node, world_hit_position: Vector3) -> bool:
	if not target is Node3D:
		return false
	var local_hit_position := (target as Node3D).to_local(world_hit_position)
	return local_hit_position.y >= 1.45


func apply_damage(amount: int, attacker_team: int = -1, attacker: Node = null, is_headshot: bool = false) -> void:
	if amount <= 0 or health <= 0:
		return
	var incoming_damage := amount
	if armor_points > 0:
		# Keep bot protection in step with the player: helmets only improve
		# headshot absorption, and the finite armor pool pays the absorbed cost.
		var armor_ratio := 0.65 if is_headshot and has_helmet else 0.50
		var absorbed := mini(armor_points, int(ceil(float(amount) * armor_ratio)))
		armor_points -= absorbed
		incoming_damage = maxi(amount - absorbed, 1)
	health = maxi(health - incoming_damage, 0)
	if health == 0:
		if _is_defusing_bomb and is_instance_valid(_match_director):
			_match_director.cancel_defuse(_match_team())
			_is_defusing_bomb = false
		var director := get_tree().get_first_node_in_group("match_director") as MatchDirector
		if is_instance_valid(director):
			director.record_elimination(attacker_team, _match_team(), attacker, self)
			director.register_player_eliminated(_match_team())
		queue_free()

func is_alive() -> bool:
	return health > 0

func _match_team() -> MatchDirector.Team:
	return MatchDirector.Team.ALPHA if team == 0 else MatchDirector.Team.BRAVO

func _play_authored_character_animation(state: String) -> void:
	if not is_instance_valid(_authored_animation_player):
		return
	var candidates := ["run", "Run", "walk", "Walk"] if state == "run" else ["idle", "Idle", "idle_loop", "Idle_Loop"]
	for animation_name in candidates:
		if _authored_animation_player.has_animation(animation_name):
			if _current_character_animation != animation_name:
				_authored_animation_player.play(animation_name)
				_current_character_animation = animation_name
			return

func _build_character_visual() -> void:
	# Authored team scenes take priority. The fallback is a rounded, animated
	# modular tactical silhouette rather than the old stack of box primitives.
	var asset_pipeline := get_node_or_null("/root/AssetPipeline")
	if is_instance_valid(asset_pipeline) and asset_pipeline.has_method("instantiate_character"):
		var team_asset := "alpha" if team == 0 else "bravo"
		var character_model := asset_pipeline.call("instantiate_character", team_asset) as Node3D
		if character_model != null:
			character_model.name = "CharacterModel"
			character_model.scale = Vector3.ONE * CHARACTER_VISUAL_SCALE
			add_child(character_model)
			var animation_nodes := character_model.find_children("*", "AnimationPlayer", true, false)
			if not animation_nodes.is_empty():
				_authored_animation_player = animation_nodes[0] as AnimationPlayer
				_play_authored_character_animation("idle")
			return

	_fallback_character_root = Node3D.new()
	_fallback_character_root.name = "FallbackTacticalCharacter"
	_fallback_character_root.scale = Vector3.ONE * CHARACTER_VISUAL_SCALE
	add_child(_fallback_character_root)

	var armor := StandardMaterial3D.new()
	armor.albedo_color = Color("#263f43") if team == 0 else Color("#55513a")
	armor.roughness = 0.82
	armor.metallic = 0.08
	var fabric := StandardMaterial3D.new()
	fabric.albedo_color = Color("#172329") if team == 0 else Color("#292b20")
	fabric.roughness = 0.96
	var helmet_material := StandardMaterial3D.new()
	helmet_material.albedo_color = Color("#34494b") if team == 0 else Color("#6a6244")
	helmet_material.roughness = 0.68
	var trim := StandardMaterial3D.new()
	trim.albedo_color = Color("#a8a08a") if team == 0 else Color("#b29a68")
	trim.metallic = 0.38
	trim.roughness = 0.48
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("#101619")
	dark.roughness = 0.88

	_add_mesh_to(_fallback_character_root, "Torso", Vector3(0, 1.08, 0), _capsule_mesh(0.29, 0.76), armor)
	_add_mesh_to(_fallback_character_root, "Pelvis", Vector3(0, 0.68, 0.015), _capsule_mesh(0.245, 0.34), fabric)
	_add_mesh_to(_fallback_character_root, "Neck", Vector3(0, 1.49, 0), _cylinder_mesh(0.09, 0.12), dark)
	_add_mesh_to(_fallback_character_root, "Head", Vector3(0, 1.68, -0.015), _sphere_mesh(0.175), helmet_material)
	_add_mesh_to(_fallback_character_root, "HelmetShell", Vector3(0, 1.79, 0.005), _sphere_mesh(0.205), armor)
	_add_mesh_to(_fallback_character_root, "HelmetVisor", Vector3(0, 1.73, -0.17), _box_mesh(Vector3(0.25, 0.055, 0.055)), dark)
	_add_mesh_to(_fallback_character_root, "ChestPlate", Vector3(0, 1.13, -0.205), _box_mesh(Vector3(0.37, 0.32, 0.075)), trim)
	_add_mesh_to(_fallback_character_root, "ChestRig", Vector3(0, 1.12, -0.252), _box_mesh(Vector3(0.31, 0.24, 0.045)), dark)
	for pouch_index in range(3):
		_add_mesh_to(_fallback_character_root, "MagazinePouch_%d" % pouch_index, Vector3(-0.105 + pouch_index * 0.105, 1.10, -0.29), _box_mesh(Vector3(0.075, 0.13, 0.065)), armor)
	_add_mesh_to(_fallback_character_root, "Backpack", Vector3(0, 1.12, 0.245), _box_mesh(Vector3(0.34, 0.48, 0.19)), fabric)
	_add_mesh_to(_fallback_character_root, "Belt", Vector3(0, 0.82, -0.02), _box_mesh(Vector3(0.43, 0.075, 0.31)), dark)

	_left_arm_pivot = _make_limb_pivot("LeftArmPivot", Vector3(-0.34, 1.34, 0.0))
	_right_arm_pivot = _make_limb_pivot("RightArmPivot", Vector3(0.34, 1.34, 0.0))
	_left_leg_pivot = _make_limb_pivot("LeftLegPivot", Vector3(-0.145, 0.68, 0.0))
	_right_leg_pivot = _make_limb_pivot("RightLegPivot", Vector3(0.145, 0.68, 0.0))
	for arm in [_left_arm_pivot, _right_arm_pivot]:
		_add_mesh_to(arm, "UpperArm", Vector3(0, -0.19, 0), _capsule_mesh(0.105, 0.43), fabric)
		_add_mesh_to(arm, "Forearm", Vector3(0, -0.48, -0.045), _capsule_mesh(0.085, 0.32), armor)
		_add_mesh_to(arm, "Glove", Vector3(0, -0.66, -0.08), _sphere_mesh(0.09), dark)
	for leg in [_left_leg_pivot, _right_leg_pivot]:
		_add_mesh_to(leg, "Thigh", Vector3(0, -0.18, 0), _capsule_mesh(0.135, 0.43), fabric)
		_add_mesh_to(leg, "KneePad", Vector3(0, -0.39, -0.055), _sphere_mesh(0.105), armor)
		_add_mesh_to(leg, "Boot", Vector3(0, -0.61, -0.075), _box_mesh(Vector3(0.19, 0.13, 0.32)), dark)
	_add_mesh_to(_fallback_character_root, "ShoulderPad_L", Vector3(-0.36, 1.31, -0.01), _sphere_mesh(0.135), armor)
	_add_mesh_to(_fallback_character_root, "ShoulderPad_R", Vector3(0.36, 1.31, -0.01), _sphere_mesh(0.135), armor)
	_add_mesh_to(_fallback_character_root, "RifleReceiver", Vector3(0.24, 1.14, -0.34), _box_mesh(Vector3(0.11, 0.12, 0.36)), dark)
	_add_mesh_to(_fallback_character_root, "RifleHandguard", Vector3(0.24, 1.14, -0.57), _box_mesh(Vector3(0.095, 0.10, 0.20)), armor)
	_add_mesh_to(_fallback_character_root, "RifleBarrel", Vector3(0.24, 1.14, -0.76), _cylinder_mesh(0.022, 0.25), trim)

func _make_limb_pivot(label: String, at: Vector3) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = label
	pivot.position = at
	_fallback_character_root.add_child(pivot)
	return pivot

func _capsule_mesh(radius: float, height: float) -> CapsuleMesh:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 16
	mesh.rings = 6
	return mesh

func _sphere_mesh(radius: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 20
	mesh.rings = 10
	return mesh

func _box_mesh(dimensions: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	return mesh

func _cylinder_mesh(radius: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 16
	return mesh

func _add_mesh_to(parent: Node3D, node_name: String, at: Vector3, mesh: Mesh, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.position = at
	instance.mesh = mesh
	instance.material_override = material
	parent.add_child(instance)
	return instance

func _add_capsule(node_name: String, at: Vector3, radius: float, height: float, material: Material) -> void:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 12
	mesh.rings = 4
	_add_mesh(node_name, at, mesh, material)

func _add_sphere(node_name: String, at: Vector3, radius: float, material: Material) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 16
	mesh.rings = 8
	_add_mesh(node_name, at, mesh, material)

func _add_box(node_name: String, at: Vector3, box_size: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = box_size
	_add_mesh(node_name, at, mesh, material)

func _add_cylinder(node_name: String, at: Vector3, radius: float, height: float, material: Material) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 10
	var instance := _add_mesh(node_name, at, mesh, material)
	instance.rotation.x = deg_to_rad(90.0)

func _add_mesh(node_name: String, at: Vector3, mesh: Mesh, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.position = at
	instance.mesh = mesh
	instance.material_override = material
	add_child(instance)
	return instance


func _try_throw_he_grenade_at_bomb_contestant(enemy_distance: float) -> void:
	if _he_grenades_remaining <= 0 or enemy_distance < 5.5 or enemy_distance > 11.5:
		return
	if not is_instance_valid(_target) or not is_instance_valid(_match_director):
		return
	# Save the grenade for an opponent contesting the planted objective; do
	# not spend it on a distant fight while the defuse channel is active.
	if _target.global_position.distance_to(_match_director.bomb_position) > 8.0:
		return
	var predicted_impact := _target.global_position
	if _target is CharacterBody3D:
		predicted_impact += (_target as CharacterBody3D).velocity * 0.12
	_throw_he_grenade_toward(predicted_impact, enemy_distance)
