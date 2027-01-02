extends CharacterBody3D
class_name CombatBot
## Tactical FPS bot powered by Quaternius CC0 rigged humanoids:
## - Auto-normalizes GLB scale to 1.78m eye/head height
## - Procedural Skeleton3D aiming, stride gait, hit flinch & death fall
## - Team color/visor differentiation for instant CS2/Standoff 2 readability
## - Visible 3D weapon prop + muzzle flash + tracers + spatial gunfire & footsteps
## - Smoke-aware LOS, site navigation, cover strafing, C4 plant/defuse, difficulty scaling

signal bot_died(bot: CombatBot)

const COVER_APPROACH: int = 0
const COVER_HOLD: int = 1
const COVER_PEEK_MOVE: int = 2
const COVER_PEEK_HOLD: int = 3
const COVER_RETURN: int = 4
const BOT_STAND_HEIGHT: float = 1.76
const BOT_CROUCH_HEIGHT: float = 1.05
const BOT_JUMP_VEL: float = 7.0

var team := 0 # 0=Alpha (CT/Blue), 1=Bravo (T/Amber)
var bot_name := "BOT"
var weapon_id := "ak47"
var health := 100
var armor := 50
var has_helmet := false
var has_defuse_kit := false
var squad_slot := 0
var assigned_site := "A"
var stationary_target := false
var passive_target: bool = false
var hs_only_target: bool = false
var bot_money: int = 800
var survived_last_round: bool = false
var _relay_cooldown: float = 0.0
var _scavenge_check_timer: float = 0.0

var _alive := true
var _nav: NavigationAgent3D
var _visual_root: Node3D
var _skeleton: Skeleton3D
var _bone_ids: Dictionary = {}
var _bone_rest_rots: Dictionary = {}
var _bone_global_rest_rots: Dictionary = {}
var _arm_rest_dirs: Dictionary = {}
var _anim_player: AnimationPlayer
var _idle_anim: String = ""
var _walk_anim: String = ""
var _run_anim: String = ""
var _cur_anim: String = ""
var _weapon_node: Node3D
var _muzzle_flash: MeshInstance3D
var _flash_timer := 0.0
var _gait := 0.0
var _step_timer := 0.25
var _retarget_timer := 0.0
var _target: Node3D
var _target_los_timer: float = 0.0
var _target_los_cached: bool = false
var _los_cached_target: Node3D = null
var _shot_timer := 0.5
var _burst_left := 0
var _strafe_dir := 1.0
var _strafe_timer := 1.2
var _blind_timer: float = 0.0
var _spawn_protection_timer: float = 0.0
var _is_defusing: bool = false
var _spotted_timer: float = 0.0 # for radar blip visibility
var _last_spotted_pos: Vector3 = Vector3.ZERO
var _last_spotted_timer: float = 0.0
var _radar_fire_ping_timer: float = 0.0
var _death_tween: Tween
var _flinch_tween: Tween
var _has_nade: bool = true
var _crouch_blend: float = 0.0
var _combat_crouch: bool = false
var _crouch_timer: float = 0.0
var _nav_refresh_timer: float = 0.0
var _nav_last_goal := Vector3(9999, 9999, 9999)
var _nav_last_raw_goal := Vector3(9999, 9999, 9999)
var _whisker_frame: int = 0
var _whisker_steer := Vector3.ZERO
var _stuck_timer: float = 0.0
var _unstick_timer: float = 0.0
var _unstick_dir := Vector3.RIGHT
var _last_pos_chk := Vector3.ZERO
var _plant_timer: float = 0.0
var _post_plant_bomb_pos: Vector3 = Vector3.ZERO
var _post_plant_is_attacker: bool = false
var _post_plant_goal: Vector3 = Vector3.ZERO
var _post_plant_goal_valid: bool = false
var _post_plant_phase: int = 0
var _post_plant_hold_timer: float = 0.0
var _post_plant_travel_timer: float = 0.0
var _col_shape: CollisionShape3D
var _cap_shape: CapsuleShape3D
var _alert_pos: Vector3 = Vector3.ZERO
var _alert_timer: float = 0.0
var _alert_target: Node3D = null
var _last_seen_target: Node3D = null
var _last_seen_target_pos: Vector3 = Vector3.ZERO
var _last_seen_target_valid: bool = false
var _shot_recoil: float = 0.0
var _cover_goal: Vector3 = Vector3.ZERO
var _cover_goal_valid: bool = false
var _cover_arrived: bool = false
var _cover_retry_timer: float = 0.0
var _cover_hold_timer: float = 0.0
var _cover_travel_timer: float = 0.0
var _cover_phase: int = COVER_APPROACH
var _cover_phase_timer: float = 0.0
var _cover_peek_goal: Vector3 = Vector3.ZERO
var _cover_peek_goal_valid: bool = false
var _last_floor_surface: String = "concrete"
var _cached_scavenge_pos: Vector3 = Vector3.ZERO
var _has_cached_scavenge: bool = false
var _support_goal_timer: float = 0.0
var _cached_support_goal: Vector3 = Vector3.ZERO
var _has_cached_support: bool = false
var _step_params: PhysicsTestMotionParameters3D = null
var _step_result: PhysicsTestMotionResult3D = null
var _aim_blend: float = 0.0
var _breath_phase: float = 0.0
var _hip_yaw_cur: float = 0.0
var _flinch_impulse: float = 0.0
var _flinch_dir_x: float = 0.0
var _hips_rest_pos: Vector3 = Vector3.ZERO
var _w_r_grip_node: Node3D = null
var _w_l_grip_node: Node3D = null
var _w_muzzle_node: Node3D = null
var _arm_lengths: Dictionary = {}
var _bot_fingers_l_data: Dictionary = {}
var _bot_fingers_r_data: Dictionary = {}
var _arm_parent_ids: Dictionary = {}
var _arm_child_dirs: Dictionary = {}
var _anim_lod_accum: float = 0.0
var _anim_frame_idx: int = 0
var _traverse_crouch_timer: float = 0.0
var _crouch_jump_timer: float = 0.0
var _vault_dir: Vector3 = Vector3.ZERO
var _ceiling_blocked: bool = false
var _jump_cooldown: float = 0.0
var _blocked_time: float = 0.0
var _traverse_probe_frame: int = 0
var _stuck_strikes: int = 0
var _was_airborne: bool = false
var _roam_goal: Vector3 = Vector3.ZERO
var _roam_goal_valid: bool = false
var _roam_phase: int = 0
var _roam_hold_timer: float = 0.0
var _roam_travel_timer: float = 0.0
var _roam_site_visits: int = 0
var _roam_last_site: String = ""
var _round_live_time: float = 0.0
var _order_lock_timer: float = 0.0
var _rally_goal: Vector3 = Vector3.ZERO
var _rally_timer: float = 0.0
var _scan_timer: float = 0.0
var _scan_yaw_offset: float = 0.0
var _clearance_probe_timer: float = 0.0
var _cached_standing_clearance: bool = true
var _fire_zone_refresh_timer: float = 0.0
var _cached_fire_zones: Array[Node3D] = []

static var _shared_char_cache: Dictionary = {}
static var _shared_wpn_cache: Dictionary = {}
static var _shared_weapon_material_cache: Dictionary = {}
static var _shared_muzzle_quad: QuadMesh = null
static var _shared_muzzle_mat: StandardMaterial3D = null

func _ready() -> void:
	add_to_group("bots")
	add_to_group("combatants")
	add_to_group("team_alpha" if team == 0 else "team_bravo")
	collision_layer = 2
	collision_mask = 1
	floor_stop_on_slope = true
	floor_constant_speed = true
	floor_snap_length = 0.12
	floor_max_angle = deg_to_rad(55.0)
	max_slides = 5
	safe_margin = 0.015
	_step_params = PhysicsTestMotionParameters3D.new()
	_step_params.exclude_bodies = [get_rid()]
	_step_params.margin = 0.015
	_step_result = PhysicsTestMotionResult3D.new()

	_col_shape = CollisionShape3D.new()
	_cap_shape = CapsuleShape3D.new()
	_cap_shape.radius = 0.36
	_cap_shape.height = BOT_STAND_HEIGHT
	_col_shape.shape = _cap_shape
	_col_shape.position = Vector3(0, 0.88, 0)
	add_child(_col_shape)

	_nav = NavigationAgent3D.new()
	_nav.path_desired_distance = 0.65
	_nav.target_desired_distance = 1.4
	_nav.avoidance_enabled = false
	add_child(_nav)

	_build_character_visual()
	_equip_weapon_visual(weapon_id)
	_retarget_timer = get_retarget_stagger(team, squad_slot)
	_strafe_dir = -1.0 if (randi() % 2 == 0) else 1.0

func is_alive() -> bool:
	return _alive and health > 0

func set_spectator_first_person_view(active: bool) -> void:
	if not is_instance_valid(_visual_root):
		return
	# First-person spectator view renders a dedicated WeaponRig on the observer camera.
	# Hide the complete third-person visual hierarchy (body, weapon, shadow and marker)
	# or the watched bot's world-space gun is drawn over the FPS viewmodel as a duplicate.
	_visual_root.visible = not active

func get_spectator_forward() -> Vector3:
	var aim_target: Node3D = _target if is_instance_valid(_target) else (_last_seen_target if is_instance_valid(_last_seen_target) else null)
	if is_instance_valid(aim_target):
		var aim_direction: Vector3 = aim_target.global_position + Vector3.UP * 1.15 - (global_position + Vector3.UP * 1.35)
		if aim_direction.length_squared() > 0.01:
			return aim_direction.normalized()
	return (-global_basis.z).normalized()

func is_spotted() -> bool:
	return _spotted_timer > 0.0

func mark_spotted(duration: float = 2.0, known_pos: Vector3 = Vector3.INF) -> void:
	_spotted_timer = maxf(_spotted_timer, duration)
	if known_pos == Vector3.INF:
		_last_spotted_pos = global_position if is_inside_tree() else position
	else:
		_last_spotted_pos = known_pos
	_last_spotted_timer = maxf(_last_spotted_timer, duration + 3.2)

func has_last_spotted_marker() -> bool:
	return _alive and _spotted_timer <= 0.0 and _last_spotted_timer > 0.0

func get_last_spotted_pos() -> Vector3:
	return _last_spotted_pos

func get_last_spotted_alpha() -> float:
	return clampf(_last_spotted_timer / 3.2, 0.0, 1.0)

func get_fire_ping_alpha() -> float:
	return clampf(_radar_fire_ping_timer / 0.65, 0.0, 1.0)

func get_headshot_height() -> float:
	return 1.38 - 0.34 * _crouch_blend

func apply_flash(seconds: float) -> void:
	_blind_timer = maxf(_blind_timer, seconds)

func notify_sound(pos: Vector3, radius: float, source_team: int, source: Node3D = null) -> void:
	if not _alive or passive_target or stationary_target or source_team == team:
		return
	if global_position.distance_to(pos) > radius:
		return
	_alert_pos = pos
	_alert_timer = maxf(_alert_timer, 3.0)
	if is_instance_valid(source):
		_alert_target = source

func _is_in_vision_cone(target_pos: Vector3, dist: float, target: Node3D) -> bool:
	if dist <= 3.2:
		return true
	if _alert_timer > 0.0 and is_instance_valid(_alert_target) and _alert_target == target:
		return true
	var to_t: Vector3 = target_pos - global_position
	to_t.y = 0.0
	if to_t.length_squared() < 0.001:
		return true
	var fwd: Vector3 = -global_basis.z
	fwd.y = 0.0
	if fwd.length_squared() < 0.001:
		return true
	var d_dot: float = fwd.normalized().dot(to_t.normalized())
	return d_dot >= (0.17 if dist <= 10.0 else 0.42)

func _turn_toward(world_pos: Vector3, turn_speed: float, delta: float) -> float:
	var to_p: Vector3 = world_pos - global_position
	to_p.y = 0.0
	if to_p.length_squared() < 0.001:
		return 0.0
	var tgt_yaw: float = atan2(-to_p.x, -to_p.z)
	var diff_ang: float = wrapf(tgt_yaw - rotation.y, -PI, PI)
	var step: float = clampf(diff_ang, -turn_speed * delta, turn_speed * delta)
	rotation.y += step
	return absf(diff_ang - step)

func equip_scavenged_weapon(new_w_id: String) -> void:
	weapon_id = new_w_id
	_equip_weapon_visual(weapon_id)

func notify_ally_callout(pos: Vector3, source: Node3D = null) -> void:
	if not _alive or passive_target or stationary_target:
		return
	if is_instance_valid(_target) and _has_los(_target):
		return
	_alert_pos = pos
	_alert_timer = maxf(_alert_timer, 2.5)
	if is_instance_valid(source):
		_alert_target = source

static func get_retarget_stagger(team_id: int, slot: int) -> float:
	return float(posmod(team_id * 5 + slot, 10)) * 0.035

static func get_retarget_interval(team_id: int, slot: int) -> float:
	return 0.42 + float(posmod(team_id * 5 + slot, 4)) * 0.025

static func should_refresh_los(target_changed: bool, timer: float) -> bool:
	return target_changed or timer <= 0.0

static func should_refresh_nav_goal(goal: Vector3, cached_goal: Vector3, timer: float) -> bool:
	return timer <= 0.0 or goal.distance_squared_to(cached_goal) > 0.30

static func compute_tactical_ring_offset(slot: int, is_attacker: bool) -> Vector3:
	var rad: float = (5.8 + float(slot % 2) * 1.4) if is_attacker else (5.0 + float(slot % 2) * 1.3)
	var ang: float = (float(slot) * 1.55 + 0.65) if is_attacker else (float(slot) * 1.65 + 0.2)
	return Vector3(cos(ang) * rad, 0.0, sin(ang) * rad)

static func compute_post_plant_patrol_offset(slot: int, is_attacker: bool, phase: int) -> Vector3:
	var base: Vector3 = compute_tactical_ring_offset(slot, is_attacker)
	var turn_dir: float = 1.0 if slot % 2 == 0 else -1.0
	var angle: float = atan2(base.z, base.x) + float(phase) * 0.95 * turn_dir
	var radius_delta: float = 0.35 if posmod(phase, 2) == 0 else -0.15
	var radius: float = base.length() + radius_delta
	return Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)

static func should_fallback_to_direct_goal(next_distance_squared: float, navigation_finished: bool, goal_distance_squared: float) -> bool:
	return navigation_finished and next_distance_squared <= 0.04 and goal_distance_squared > 0.16

static func should_investigate_alert(alert_time: float, distance_to_alert: float) -> bool:
	return alert_time > 0.15 and distance_to_alert > 2.4

static func compute_target_score(distance: float, alignment: float, keep_current: bool, objective_critical: bool, nearby_allies_focusing: int = 0) -> float:
	var score: float = maxf(distance, 0.0) + (1.0 - clampf(alignment, -1.0, 1.0)) * 7.0
	if keep_current:
		score -= 2.0
	if objective_critical:
		score -= 5.5
	# Nearby teammates already engaging this target create a useful focus-fire priority.
	score -= float(mini(maxi(nearby_allies_focusing, 0), 2)) * 1.15
	return score

static func should_throw_tactical_grenade(difficulty: int, distance: float, roll: float, nearest_ally_distance: float, has_line_of_sight: bool) -> bool:
	var chance: float = 0.055 if difficulty == 1 else 0.085
	return difficulty >= 1 and distance > 7.0 and distance < 26.0 and roll < chance and nearest_ally_distance > 6.5 and has_line_of_sight

static func compute_bot_shot_spread(difficulty: int, distance: float, move_speed: float, crouch_blend: float) -> float:
	var base: float = 0.14 if difficulty <= 0 else (0.085 if difficulty == 1 else 0.048)
	var range_factor: float = 1.0 + maxf(distance, 0.0) * 0.01
	var movement_factor: float = 1.0 + clampf(move_speed / 5.0, 0.0, 1.0) * 0.55
	var stance_factor: float = lerpf(1.0, 0.72, clampf(crouch_blend, 0.0, 1.0))
	return base * range_factor * movement_factor * stance_factor

static func should_seek_combat_cover(current_health: int, enemy_distance: float, carrying_objective: bool, defusing: bool) -> bool:
	return current_health <= 42 and enemy_distance >= 4.0 and enemy_distance <= 22.0 and not carrying_objective and not defusing

static func compute_cover_peek_offset(enemy_direction: Vector3, side: float, distance: float) -> Vector3:
	var flat: Vector3 = Vector3(enemy_direction.x, 0.0, enemy_direction.z)
	if flat.length_squared() < 0.001:
		return Vector3.ZERO
	flat = flat.normalized()
	var lateral: Vector3 = flat.cross(Vector3.UP).normalized()
	return lateral * signf(side) * maxf(distance, 0.0) + flat * 0.35

static func should_start_cover_peek(phase_timer: float, has_enemy_memory: bool) -> bool:
	return phase_timer <= 0.0 and has_enemy_memory

static func should_flank_enemy(slot: int, enemy_distance: float, difficulty: int, current_health: int, carrying_objective: bool, defusing: bool, seeking_cover: bool) -> bool:
	return posmod(slot, 2) == 1 and difficulty >= 1 and enemy_distance >= 13.0 and enemy_distance <= 32.0 and current_health > 42 and not carrying_objective and not defusing and not seeking_cover

static func compute_flank_goal(target_pos: Vector3, bot_pos: Vector3, slot: int) -> Vector3:
	var approach: Vector3 = target_pos - bot_pos
	approach.y = 0.0
	if approach.length_squared() < 0.001:
		approach = Vector3.FORWARD
	else:
		approach = approach.normalized()
	var lateral: Vector3 = Vector3.UP.cross(approach).normalized()
	var side_sign: float = 1.0 if posmod(slot, 4) == 1 else -1.0
	return target_pos - approach * 2.4 + lateral * side_sign * 4.5

static func compute_carrier_support_offset(slot: int, route_forward: Vector3) -> Vector3:
	var forward: Vector3 = Vector3(route_forward.x, 0.0, route_forward.z)
	if forward.length_squared() < 0.001:
		forward = Vector3.FORWARD
	else:
		forward = forward.normalized()
	var right: Vector3 = Vector3(-forward.z, 0.0, forward.x)
	var depth: float = 2.7 + float(int(slot / 2)) * 2.0
	var lateral: float = 2.4 if slot < 2 else 4.0
	var side_sign: float = 1.0 if posmod(slot, 2) == 0 else -1.0
	return -forward * depth + right * lateral * side_sign

static func select_nearest_site(site_positions: Dictionary, from_position: Vector3, fallback_site: String = "A") -> String:
	var best_site: String = fallback_site if site_positions.has(fallback_site) else ""
	var best_distance: float = INF
	for raw_key in site_positions:
		var key: String = str(raw_key)
		var site_pos: Vector3 = site_positions[raw_key] as Vector3
		var distance: float = from_position.distance_to(site_pos)
		if distance < best_distance:
			best_distance = distance
			best_site = key
	return best_site

static func should_follow_bomb_carrier(carrier_is_player: bool, bot_slot: int, carrier_slot: int, bot_site: String, carrier_site: String, distance_to_site: float) -> bool:
	if carrier_is_player:
		return false
	return bot_site == carrier_site and posmod(bot_slot - carrier_slot, 2) == 1 and distance_to_site > 10.5

static func should_crouch_for_passage(upper_blocked: bool, lower_blocked: bool) -> bool:
	return upper_blocked and not lower_blocked

static func should_jump_for_obstacle(on_floor: bool, jump_cooldown: float, lower_blocked: bool, upper_clear: bool, ceiling_clear: bool, has_valid_landing: bool) -> bool:
	return on_floor and jump_cooldown <= 0.0 and lower_blocked and upper_clear and ceiling_clear and has_valid_landing

static func compute_patrol_anchor_offset(slot: int, phase: int, wide_roam: bool = false) -> Vector3:
	var min_r: float = 6.5 if wide_roam else 3.8
	var span_r: float = 6.0 if wide_roam else 5.0
	var rad: float = min_r + float(posmod(phase + slot, 3)) * (span_r * 0.5)
	var ang: float = float(slot) * 1.45 + float(phase) * 1.95
	return Vector3(cos(ang) * rad, 0.0, sin(ang) * rad)

static func choose_locomotion_animation(speed: float, walk_name: String, run_name: String, idle_name: String) -> String:
	if speed > 2.8 and not run_name.is_empty():
		return run_name
	if speed > 0.35 and not walk_name.is_empty():
		return walk_name
	return idle_name

static func choose_tactical_grenade(enemy_distance: float) -> String:
	if enemy_distance <= 9.0:
		return "molotov"
	if enemy_distance <= 14.0:
		return "he_grenade"
	if enemy_distance <= 21.0:
		return "flashbang"
	return "smoke_grenade"

func _build_post_plant_goal(bomb_p: Vector3, is_attacker: bool) -> Vector3:
	for attempt in range(8):
		var candidate_phase: int = _post_plant_phase + attempt
		var off: Vector3 = compute_post_plant_patrol_offset(squad_slot, is_attacker, candidate_phase)
		var raw: Vector3 = bomb_p + off
		if is_inside_tree() and get_world_3d() != null:
			var nav_map: RID = get_world_3d().navigation_map
			if nav_map.is_valid():
				var snapped: Vector3 = NavigationServer3D.map_get_closest_point(nav_map, raw)
				var d_xz: float = Vector2(snapped.x - bomb_p.x, snapped.z - bomb_p.z).length()
				var separated: bool = not _post_plant_goal_valid or snapped.distance_to(_post_plant_goal) >= 2.4
				if d_xz >= 3.2 and d_xz <= 12.0 and absf(snapped.y - bomb_p.y) <= 2.4 and separated:
					_post_plant_phase = candidate_phase
					return snapped
			elif not _post_plant_goal_valid or raw.distance_to(_post_plant_goal) >= 2.4:
				_post_plant_phase = candidate_phase
				return raw
		elif not _post_plant_goal_valid or raw.distance_to(_post_plant_goal) >= 2.4:
			_post_plant_phase = candidate_phase
			return raw
	var fallback: Vector3 = compute_post_plant_patrol_offset(squad_slot, is_attacker, _post_plant_phase + 1)
	_post_plant_phase += 1
	return bomb_p + fallback.normalized() * 4.0

func _advance_post_plant_patrol(bomb_p: Vector3, is_attacker: bool) -> void:
	_post_plant_phase += 1
	_post_plant_goal = _build_post_plant_goal(bomb_p, is_attacker)
	_post_plant_hold_timer = 0.0
	_post_plant_travel_timer = 0.0
	_nav_refresh_timer = 0.0

func _get_post_plant_anchor(bomb_p: Vector3, is_attacker: bool, delta: float = 0.0) -> Vector3:
	var new_plant: bool = not _post_plant_goal_valid or _post_plant_bomb_pos.distance_to(bomb_p) > 0.75 or _post_plant_is_attacker != is_attacker
	if new_plant:
		_post_plant_bomb_pos = bomb_p
		_post_plant_is_attacker = is_attacker
		_post_plant_phase = 0
		_post_plant_goal_valid = false
		_post_plant_goal = _build_post_plant_goal(bomb_p, is_attacker)
		_post_plant_goal_valid = true
		_post_plant_hold_timer = 0.0
		_post_plant_travel_timer = 0.0
		_nav_refresh_timer = 0.0
		return _post_plant_goal

	var goal_distance: float = Vector2(_post_plant_goal.x - global_position.x, _post_plant_goal.z - global_position.z).length()
	if goal_distance <= 1.65:
		_post_plant_travel_timer = 0.0
		if _post_plant_hold_timer <= 0.0:
			_post_plant_hold_timer = randf_range(2.2, 3.6)
		else:
			_post_plant_hold_timer -= delta
			if _post_plant_hold_timer <= 0.0:
				_advance_post_plant_patrol(bomb_p, is_attacker)
	else:
		_post_plant_hold_timer = 0.0
		_post_plant_travel_timer += delta
		if _post_plant_travel_timer >= 7.5:
			_advance_post_plant_patrol(bomb_p, is_attacker)
	return _post_plant_goal

func has_enough_defuse_time(remaining_fuse: float, safety_margin: float = 0.35) -> bool:
	# Never commit to a defuse that cannot finish before the C4 detonates.
	var required_time: float = 5.0 if has_defuse_kit else 10.0
	return remaining_fuse > required_time + maxf(safety_margin, 0.0)

func _pick_designated_defuser(mm: MatchManager) -> CombatBot:
	if not is_instance_valid(mm):
		return self
	var best: CombatBot = null
	var best_score: float = 99999.0
	for b in mm.bots:
		if not is_instance_valid(b) or not b.is_alive() or b.team == mm.attacking_team:
			continue
		if not b.has_enough_defuse_time(mm.bomb_timer):
			continue
		var d: float = b.global_position.distance_to(mm.bomb_pos)
		var sc: float = d - (8.0 if b.has_defuse_kit else 0.0)
		if best == null or sc < best_score - 0.01 or (absf(sc - best_score) <= 0.01 and b.squad_slot < best.squad_slot):
			best_score = sc
			best = b
	return best

func _find_upgrade_weapon() -> DroppedWeapon:
	if _is_defusing or _plant_timer > 0.0 or passive_target or stationary_target or not is_inside_tree():
		return null
	var mm_scav := get_tree().get_first_node_in_group("match_manager") as MatchManager
	if is_instance_valid(mm_scav) and mm_scav.mode == "arms_race":
		return null
	var cur_tier: int = WeaponDB.get_weapon_tier(weapon_id)
	var max_r: float = 11.0 if cur_tier < 5 else 4.5
	var best: DroppedWeapon = null
	var best_tier: int = cur_tier
	var best_d: float = max_r
	for node in get_tree().get_nodes_in_group("dropped_weapons"):
		if not is_instance_valid(node) or not (node is DroppedWeapon):
			continue
		var dw := node as DroppedWeapon
		if not dw.can_be_picked_up():
			continue
		if absf(dw.global_position.y - global_position.y) >= 1.8:
			continue
		var d: float = global_position.distance_to(dw.global_position)
		if d >= max_r:
			continue
		var t: int = WeaponDB.get_weapon_tier(dw.weapon_id)
		if t > best_tier or (t == best_tier and t > cur_tier and d < best_d):
			best_tier = t
			best_d = d
			best = dw
	return best

func reset_bot(spawn_pos: Vector3, yaw: float, new_weapon: String, buy_cfg: Dictionary = {}) -> void:
	_alive = true
	_spawn_protection_timer = 0.0
	health = 100
	if buy_cfg.is_empty():
		var is_pistol: bool = new_weapon in ["usp_s", "glock_18", "desert_eagle"]
		armor = 0 if is_pistol else 100
		has_helmet = new_weapon in ["ak47", "m4a4", "m4a1_s", "famas", "awp", "ssg08", "p90"]
		has_defuse_kit = (team == 0 and not is_pistol and randf() < 0.55)
		_has_nade = true
	else:
		armor = int(buy_cfg.get("armor", 0))
		has_helmet = bool(buy_cfg.get("has_helmet", false))
		has_defuse_kit = bool(buy_cfg.get("has_defuse_kit", false))
		_has_nade = bool(buy_cfg.get("has_nade", false))
	weapon_id = new_weapon
	_target = null
	_target_los_timer = 0.0
	_target_los_cached = false
	_los_cached_target = null
	_blind_timer = 0.0
	_is_defusing = false
	_spotted_timer = 0.0
	_last_spotted_pos = Vector3.ZERO
	_last_spotted_timer = 0.0
	_radar_fire_ping_timer = 0.0
	_shot_timer = randf_range(0.55, 1.1)
	_burst_left = 0
	_crouch_blend = 0.0
	_combat_crouch = false
	_crouch_timer = 0.0
	_traverse_crouch_timer = 0.0
	_crouch_jump_timer = 0.0
	_vault_dir = Vector3.ZERO
	_ceiling_blocked = false
	_jump_cooldown = 0.0
	_blocked_time = 0.0
	_traverse_probe_frame = 0
	_stuck_strikes = 0
	_was_airborne = false
	_nav_refresh_timer = 0.0
	_nav_last_goal = Vector3(9999, 9999, 9999)
	_nav_last_raw_goal = Vector3(9999, 9999, 9999)
	_has_cached_scavenge = false
	_support_goal_timer = 0.0
	_has_cached_support = false
	_retarget_timer = get_retarget_stagger(team, squad_slot)
	_whisker_steer = Vector3.ZERO
	_stuck_timer = 0.0
	_unstick_timer = 0.0
	_plant_timer = 0.0
	_alert_pos = Vector3.ZERO
	_alert_timer = 0.0
	_alert_target = null
	_last_seen_target = null
	_last_seen_target_pos = Vector3.ZERO
	_last_seen_target_valid = false
	_shot_recoil = 0.0
	_aim_blend = 0.0
	_hip_yaw_cur = 0.0
	_flinch_impulse = 0.0
	_flinch_dir_x = 0.0
	_cover_goal = Vector3.ZERO
	_cover_goal_valid = false
	_cover_arrived = false
	_cover_retry_timer = 0.0
	_cover_hold_timer = 0.0
	_cover_travel_timer = 0.0
	_cover_phase = COVER_APPROACH
	_cover_phase_timer = 0.0
	_cover_peek_goal = Vector3.ZERO
	_cover_peek_goal_valid = false
	_post_plant_bomb_pos = Vector3.ZERO
	_post_plant_is_attacker = false
	_post_plant_goal = Vector3.ZERO
	_post_plant_goal_valid = false
	_post_plant_phase = 0
	_post_plant_hold_timer = 0.0
	_post_plant_travel_timer = 0.0
	_roam_goal = Vector3.ZERO
	_roam_goal_valid = false
	_roam_phase = squad_slot
	_roam_hold_timer = 0.0
	_roam_travel_timer = 0.0
	_roam_site_visits = 0
	_roam_last_site = assigned_site
	_round_live_time = 0.0
	_order_lock_timer = 0.0
	_rally_goal = Vector3.ZERO
	_rally_timer = 0.0
	_scan_timer = randf_range(0.5, 1.2)
	_scan_yaw_offset = 0.0
	_clearance_probe_timer = 0.0
	_cached_standing_clearance = true
	_fire_zone_refresh_timer = 0.0
	_cached_fire_zones.clear()
	_relay_cooldown = 0.0
	_scavenge_check_timer = randf_range(0.2, 0.6)
	_last_pos_chk = spawn_pos
	if is_instance_valid(_cap_shape) and is_instance_valid(_col_shape):
		_cap_shape.height = BOT_STAND_HEIGHT
		_col_shape.position.y = 0.88
	global_position = spawn_pos
	rotation = Vector3(0, yaw, 0)
	velocity = Vector3.ZERO
	visible = true
	collision_layer = 2
	if is_instance_valid(_death_tween):
		_death_tween.kill()
		_death_tween = null
	if is_instance_valid(_flinch_tween):
		_flinch_tween.kill()
		_flinch_tween = null
	if is_instance_valid(_muzzle_flash):
		_muzzle_flash.visible = false
	if is_instance_valid(_visual_root):
		_visual_root.rotation = Vector3.ZERO
		_visual_root.position.y = 0.0
	_anim_lod_accum = 0.0
	_anim_frame_idx = 0
	if is_instance_valid(_skeleton):
		_skeleton.reset_bone_poses()
		if _bone_ids.has("Hips"):
			_skeleton.set_bone_pose_position(int(_bone_ids["Hips"]), _hips_rest_pos)
		_apply_bot_finger_grip()
	_equip_weapon_visual(weapon_id)
	_animate_skeleton(0.0)

func _build_character_visual() -> void:
	var model_path: String = "res://assets/characters/alpha_swat.glb" if team == 0 else "res://assets/characters/bravo_soldier.glb"
	if not ResourceLoader.exists(model_path):
		return
	if not _shared_char_cache.has(model_path):
		_shared_char_cache[model_path] = ResourceLoader.load(model_path)
	var packed: PackedScene = _shared_char_cache[model_path]
	if packed == null:
		return
	_visual_root = Node3D.new()
	_visual_root.name = "CharVisual"
	add_child(_visual_root)

	var inst := packed.instantiate() as Node3D
	_visual_root.add_child(inst)

	# CS2 SAS & Phoenix rigs (~2.00m in bind space) -> scale 0.90 = 1.80m tactical height
	inst.scale = Vector3.ONE * 0.90
	# Both models face +Z in glTF Y-up space -> rotate 180 deg to face -Z forward in Godot
	inst.rotation_degrees = Vector3(0, 180, 0)

	# Keep authentic PBR BaseColor/Normal/ORM textures intact (do NOT flatten colors!)
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	# Subtle ground contact shadow disc (cheap & grounds characters cleanly on mobile)
	var disc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.40
	cm.bottom_radius = 0.40
	cm.height = 0.01
	disc.mesh = cm
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.albedo_color = Color(0.0, 0.0, 0.0, 0.34)
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	disc.material_override = dm
	disc.position = Vector3(0, 0.02, 0)
	_visual_root.add_child(disc)

	# Crisp team marker above head for quick ally recognition (only allies!)
	if team == 0:
		var marker := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.065
		sm.height = 0.13
		marker.mesh = sm
		var mm := StandardMaterial3D.new()
		mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mm.albedo_color = Color("#46e0f5")
		marker.material_override = mm
		marker.position = Vector3(0, 1.98, 0)
		_visual_root.add_child(marker)

	# Find AnimationPlayer if present & register idle/walk/run clips for deterministic stepping.
	for child in inst.find_children("*", "AnimationPlayer", true, false):
		_anim_player = child as AnimationPlayer
		break
	if is_instance_valid(_anim_player):
		_anim_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		for aname in _anim_player.get_animation_list():
			var low: String = str(aname).to_lower()
			var anim: Animation = _anim_player.get_animation(aname)
			if anim != null and (low.contains("idle") or low.contains("walk") or low.contains("run")):
				anim.loop_mode = Animation.LOOP_LINEAR
			if low.contains("idle") and _idle_anim.is_empty():
				_idle_anim = str(aname)
			elif low.contains("walk") and _walk_anim.is_empty():
				_walk_anim = str(aname)
			elif low.contains("run") and _run_anim.is_empty():
				_run_anim = str(aname)

	# Cache skeleton bones & rest limb directions in skeleton space (+X=Left, +Y=Up, +Z=Forward)
	for child in inst.find_children("*", "Skeleton3D", true, false):
		_skeleton = child as Skeleton3D
		break
	if is_instance_valid(_skeleton):
		for bname in [
			"Hips", "Spine02", "Spine01", "Spine03", "Spine", "neck", "Head",
			"LeftShoulder", "RightShoulder",
			"RightArm", "RightForeArm", "RightHand",
			"LeftArm", "LeftForeArm", "LeftHand",
			"LeftUpLeg", "LeftLeg", "LeftFoot", "LeftToeBase",
			"RightUpLeg", "RightLeg", "RightFoot", "RightToeBase"
		]:
			var idx: int = _skeleton.find_bone(bname)
			if idx >= 0:
				_bone_ids[bname] = idx
				_bone_rest_rots[bname] = _skeleton.get_bone_rest(idx).basis.get_rotation_quaternion()
				_bone_global_rest_rots[bname] = _skeleton.get_bone_global_rest(idx).basis.get_rotation_quaternion()
		if _bone_ids.has("Hips"):
			_hips_rest_pos = _skeleton.get_bone_rest(int(_bone_ids["Hips"])).origin
		_cache_arm_dir("RightArm", "RightForeArm")
		_cache_arm_dir("RightForeArm", "RightHand")
		_cache_arm_dir("LeftArm", "LeftForeArm")
		_cache_arm_dir("LeftForeArm", "LeftHand")
		_cache_arm_dir("LeftUpLeg", "LeftLeg")
		_cache_arm_dir("LeftLeg", "LeftFoot")
		_cache_arm_dir("LeftFoot", "LeftToeBase")
		_cache_arm_dir("RightUpLeg", "RightLeg")
		_cache_arm_dir("RightLeg", "RightFoot")
		_cache_arm_dir("RightFoot", "RightToeBase")
		for pair in [["L1", "LeftArm", "LeftForeArm"], ["L2", "LeftForeArm", "LeftHand"], ["R1", "RightArm", "RightForeArm"], ["R2", "RightForeArm", "RightHand"]]:
			var pk: String = str(pair[0])
			var bb: String = str(pair[2])
			if _bone_ids.has(str(pair[1])) and _bone_ids.has(bb):
				_arm_lengths[pk] = maxf(_skeleton.get_bone_rest(int(_bone_ids[bb])).origin.length(), 0.08)
		_arm_parent_ids.clear()
		_arm_child_dirs.clear()
		for arm_b in ["RightArm", "LeftArm"]:
			if _bone_ids.has(arm_b):
				_arm_parent_ids[arm_b] = _skeleton.get_bone_parent(int(_bone_ids[arm_b]))
		for c_pair in [["RightArm", "RightForeArm"], ["RightForeArm", "RightHand"], ["LeftArm", "LeftForeArm"], ["LeftForeArm", "LeftHand"]]:
			var ca: String = str(c_pair[0])
			var cb: String = str(c_pair[1])
			if _bone_ids.has(ca) and _bone_ids.has(cb):
				_arm_child_dirs[ca] = _skeleton.get_bone_rest(int(_bone_ids[cb])).origin.normalized()
		_bot_fingers_l_data.clear()
		_bot_fingers_r_data.clear()
		if _bone_ids.has("LeftHand"):
			_bot_fingers_l_data = HandPoseIK.collect_hand_fingers(_skeleton, int(_bone_ids["LeftHand"]), false)
		if _bone_ids.has("RightHand"):
			_bot_fingers_r_data = HandPoseIK.collect_hand_fingers(_skeleton, int(_bone_ids["RightHand"]), true)
		_apply_bot_finger_grip()
		_animate_skeleton(0.0)

func _apply_bot_finger_grip() -> void:
	if not is_instance_valid(_skeleton):
		return
	var spec: Dictionary = HandPoseIK.get_weapon_grip_spec(weapon_id)
	HandPoseIK.apply_hand_fingers(_skeleton, _bot_fingers_r_data, str(spec.get("r_preset", "trigger_grip")))
	HandPoseIK.apply_hand_fingers(_skeleton, _bot_fingers_l_data, str(spec.get("l_preset", "cradle_grip")))

func _cache_arm_dir(bone_a: String, bone_b: String) -> void:
	if not _bone_ids.has(bone_a) or not _bone_ids.has(bone_b):
		return
	var p_a: Vector3 = _skeleton.get_bone_global_rest(int(_bone_ids[bone_a])).origin
	var p_b: Vector3 = _skeleton.get_bone_global_rest(int(_bone_ids[bone_b])).origin
	var d: Vector3 = p_b - p_a
	if d.length_squared() > 0.0001:
		_arm_rest_dirs[bone_a] = d.normalized()

func _equip_weapon_visual(w_id: String) -> void:
	if is_instance_valid(_weapon_node):
		_weapon_node.queue_free()
		_weapon_node = null
	_w_r_grip_node = null
	_w_l_grip_node = null
	_w_muzzle_node = null
	var w := WeaponDB.get_weapon(w_id)
	var path: String = str(w.get("model", ""))
	if path.is_empty() or not ResourceLoader.exists(path):
		return
	if not _shared_wpn_cache.has(path):
		_shared_wpn_cache[path] = ResourceLoader.load(path)
	var packed: PackedScene = _shared_wpn_cache[path]
	if packed == null:
		return
	var inst := packed.instantiate() as Node3D
	inst.name = "BotWeapon"
	# Hide any legacy FPS gloved hands while preserving handle/handguard parts; bind shared PBR maps
	for mi_raw in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := mi_raw as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var n: String = mi.name.to_lower()
		if (not n.contains("handguard")) and (not n.contains("handle")) and (n.contains("hand") or n.contains("finger") or n.contains("wrist") or n.contains("forearm") or n.contains("thumb") or n.contains("glove") or n.contains("sleeve") or n.contains("knuckle") or n.contains("cuff")):
			mi.visible = false
			continue
		for si in range(mi.mesh.get_surface_count()):
			var src: Material = mi.mesh.surface_get_material(si)
			if src is StandardMaterial3D:
				var mn: String = (src as StandardMaterial3D).resource_name.to_lower()
				if mn.contains("reddot") or mn.contains("tritium") or mn.contains("lens") or mn.contains("bore") or mn.contains("amber"):
					continue
				var material_key: String = "%s|%s|%d" % [path, mn, si]
				if not _shared_weapon_material_cache.has(material_key):
					var cached_mat: StandardMaterial3D = (src as StandardMaterial3D).duplicate() as StandardMaterial3D
					if mn.contains("walnut"):
						SkinVisuals.apply_surface_detail(cached_mat, "wood", 2.6, Color(0.68, 0.56, 0.48) if mn.contains("dark") else Color.WHITE)
					elif mn.contains("olive"):
						SkinVisuals.apply_surface_detail(cached_mat, "olive", 2.8, Color.WHITE)
					elif mn.contains("chrome") or mn.contains("blade"):
						SkinVisuals.apply_surface_detail(cached_mat, "chrome", 3.4, Color.WHITE)
					elif mn.contains("darksteel"):
						SkinVisuals.apply_surface_detail(cached_mat, "dark_steel", 3.0, Color.WHITE)
					elif mn.contains("steel"):
						SkinVisuals.apply_surface_detail(cached_mat, "gunmetal", 3.0, Color.WHITE)
					elif mn.contains("grip") or mn.contains("polymer"):
						SkinVisuals.apply_surface_detail(cached_mat, "polymer", 4.4, Color(0.76, 0.78, 0.82) if mn.contains("grip") else Color.WHITE)
					_shared_weapon_material_cache[material_key] = cached_mat
				var mat: StandardMaterial3D = _shared_weapon_material_cache[material_key] as StandardMaterial3D
				mi.set_surface_override_material(si, mat)
				continue
	inst.position = Vector3(0.08, 1.23, -0.28)
	inst.rotation_degrees = Vector3(0.0, 4.0, 0.0)
	inst.scale = Vector3.ONE * 0.90
	_visual_root.add_child(inst)
	_weapon_node = inst
	_w_r_grip_node = inst.find_child("RightGripPoint", true, false) as Node3D
	_w_l_grip_node = inst.find_child("LeftGripPoint", true, false) as Node3D
	_w_muzzle_node = inst.find_child("MuzzlePoint", true, false) as Node3D
	_apply_bot_finger_grip()

	if _shared_muzzle_quad == null:
		_shared_muzzle_quad = QuadMesh.new()
		_shared_muzzle_quad.size = Vector2(0.46, 0.46)
	if _shared_muzzle_mat == null:
		_shared_muzzle_mat = StandardMaterial3D.new()
		_shared_muzzle_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_shared_muzzle_mat.albedo_texture = FXPool.get_muzzle_flash_texture()
		_shared_muzzle_mat.albedo_color = Color(1.0, 0.94, 0.82, 0.98)
		_shared_muzzle_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_shared_muzzle_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_shared_muzzle_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_shared_muzzle_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	if not is_instance_valid(_muzzle_flash):
		_muzzle_flash = MeshInstance3D.new()
		_muzzle_flash.name = "BotMuzzleFlash"
		_muzzle_flash.mesh = _shared_muzzle_quad
		_muzzle_flash.material_override = _shared_muzzle_mat
		_visual_root.add_child(_muzzle_flash)
	_muzzle_flash.position = Vector3(0.05, 1.24, -0.92)
	_muzzle_flash.visible = false

func _process(delta: float) -> void:
	_spotted_timer = maxf(_spotted_timer - delta, 0.0)
	_last_spotted_timer = maxf(_last_spotted_timer - delta, 0.0)
	_radar_fire_ping_timer = maxf(_radar_fire_ping_timer - delta, 0.0)
	if _alive and _spotted_timer > 0.0 and is_inside_tree():
		_last_spotted_pos = global_position
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0 and is_instance_valid(_muzzle_flash):
			_muzzle_flash.visible = false
	if not _alive:
		return
	# Audible 3D spatial surface-aware bot footsteps (surface cached in _physics_process, unaffected by animation LOD)
	var hspd_step: float = Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and hspd_step > 1.8:
		_step_timer -= delta
		if _step_timer <= 0.0:
			var is_bot_crouching: bool = _crouch_blend > 0.55
			_step_timer = clampf(0.50 - hspd_step * 0.025, 0.30, 0.48)
			AudioManager.play_footstep(global_position, false, is_bot_crouching, _last_floor_surface)
			if hspd_step > 2.4 and _crouch_blend < 0.45:
				var mm_step: MatchManager = get_tree().get_first_node_in_group("match_manager") as MatchManager
				if is_instance_valid(mm_step):
					mm_step.broadcast_sound(global_position, 12.5, team, self)
	else:
		_step_timer = 0.16
	var lod_stride: int = 1
	var vp: Viewport = get_viewport()
	var cam: Camera3D = vp.get_camera_3d() if vp != null else null
	if is_instance_valid(cam):
		var d_sq: float = cam.global_position.distance_squared_to(global_position)
		var behind: bool = cam.is_position_behind(global_position + Vector3.UP * 1.1)
		if behind and d_sq > 144.0:
			lod_stride = 4
		elif behind or d_sq > 484.0:
			lod_stride = 2
	_anim_lod_accum += delta
	_anim_frame_idx += 1
	if lod_stride == 1 or ((_anim_frame_idx + squad_slot) % lod_stride == 0):
		_animate_skeleton(_anim_lod_accum)
		_anim_lod_accum = 0.0

static func _safe_quat_between(a: Vector3, b: Vector3) -> Quaternion:
	var na: Vector3 = a.normalized()
	var nb: Vector3 = b.normalized()
	var d: float = clampf(na.dot(nb), -1.0, 1.0)
	if d > 0.9999:
		return Quaternion.IDENTITY
	if d < -0.9999:
		var ortho: Vector3 = na.cross(Vector3.UP)
		if ortho.length_squared() < 0.001:
			ortho = na.cross(Vector3.RIGHT)
		return Quaternion(ortho.normalized(), PI)
	return Quaternion(na, nb)

func _pose_bone(bname: String, world_delta_q: Quaternion) -> void:
	if not _bone_ids.has(bname):
		return
	var idx: int = int(_bone_ids[bname])
	var rest_q: Quaternion = _bone_rest_rots[bname] as Quaternion
	var g_rest_q: Quaternion = _bone_global_rest_rots[bname] as Quaternion
	var local_q: Quaternion = g_rest_q.inverse() * world_delta_q * g_rest_q
	_skeleton.set_bone_pose_rotation(idx, (rest_q * local_q).normalized())

func _aim_arm_chain(upper_b: String, fore_b: String, upper_target: Vector3, fore_target: Vector3) -> void:
	if not _arm_rest_dirs.has(upper_b) or not _arm_rest_dirs.has(fore_b):
		return
	var u_rest_dir: Vector3 = _arm_rest_dirs[upper_b] as Vector3
	var f_rest_dir: Vector3 = _arm_rest_dirs[fore_b] as Vector3
	var u_delta: Quaternion = _safe_quat_between(u_rest_dir, upper_target)
	var f_delta: Quaternion = _safe_quat_between(f_rest_dir, fore_target)
	var f_local_delta: Quaternion = u_delta.inverse() * f_delta
	_pose_bone(upper_b, u_delta)
	_pose_bone(fore_b, f_local_delta)

func _solve_bot_arm_ik(upper_b: String, fore_b: String, l1_key: String, l2_key: String, parent_g_rot: Quaternion, shoulder_pos: Vector3, target_skel: Vector3, pole_hint: Vector3) -> void:
	if not (_bone_ids.has(upper_b) and _bone_ids.has(fore_b) and _arm_child_dirs.has(upper_b) and _arm_child_dirs.has(fore_b)):
		return
	var u_idx: int = int(_bone_ids[upper_b])
	var f_idx: int = int(_bone_ids[fore_b])
	var l1: float = float(_arm_lengths.get(l1_key, 0.29))
	var l2: float = float(_arm_lengths.get(l2_key, 0.29))
	var to_t: Vector3 = target_skel - shoulder_pos
	var d_raw: float = to_t.length()
	if d_raw < 0.0005 or not is_finite(d_raw):
		return
	var d: float = clampf(d_raw, absf(l1 - l2) + 0.03, (l1 + l2) * 0.98)
	var dir: Vector3 = to_t / d_raw
	var bend: Vector3 = pole_hint - dir * pole_hint.dot(dir)
	if bend.length_squared() < 0.0001:
		bend = Vector3.DOWN - dir * Vector3.DOWN.dot(dir)
	bend = bend.normalized()
	var x: float = (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var y: float = sqrt(maxf(l1 * l1 - x * x, 0.0))
	var elbow_pos: Vector3 = shoulder_pos + dir * x + bend * y
	var wrist_pos: Vector3 = shoulder_pos + dir * d

	var u_rest_rot: Quaternion = _bone_rest_rots[upper_b] as Quaternion
	var u_bind_g_rot: Quaternion = (parent_g_rot * u_rest_rot).normalized()
	var u_child_dir: Vector3 = _arm_child_dirs[upper_b] as Vector3
	var u_bind_dir: Vector3 = (u_bind_g_rot * u_child_dir).normalized()
	var new_u_g_rot: Quaternion = (_safe_quat_between(u_bind_dir, (elbow_pos - shoulder_pos).normalized()) * u_bind_g_rot).normalized()
	var new_u_pose: Quaternion = (parent_g_rot.inverse() * new_u_g_rot).normalized()
	if new_u_pose.is_finite():
		_skeleton.set_bone_pose_rotation(u_idx, new_u_pose)

	var f_rest_rot: Quaternion = _bone_rest_rots[fore_b] as Quaternion
	var f_bind_g_rot: Quaternion = (new_u_g_rot * f_rest_rot).normalized()
	var f_child_dir: Vector3 = _arm_child_dirs[fore_b] as Vector3
	var f_bind_dir: Vector3 = (f_bind_g_rot * f_child_dir).normalized()
	var new_f_g_rot: Quaternion = (_safe_quat_between(f_bind_dir, (wrist_pos - elbow_pos).normalized()) * f_bind_g_rot).normalized()
	var new_f_pose: Quaternion = (new_u_g_rot.inverse() * new_f_g_rot).normalized()
	if new_f_pose.is_finite():
		_skeleton.set_bone_pose_rotation(f_idx, new_f_pose)

func _pose_stride_leg(up_b: String, low_b: String, foot_b: String, phase: float, sx: float, stride_amp: float) -> void:
	var s: float = sin(phase)
	var c: float = cos(phase)
	var lift: float = maxf(c, 0.0)
	# Expressive athletic stride: +44 deg forward swing, -28 deg back, 72 deg knee flexion
	var thigh_fwd: float = (maxf(s, 0.0) * 0.72 + minf(s, 0.0) * 0.48 + lift * 0.24) * stride_amp
	var knee_flex: float = (lift * 0.88 + maxf(-s, 0.0) * 0.34 + 0.08) * stride_amp
	var stand_thigh := Vector3(0.045 * sx, -1.0, thigh_fwd)
	var stand_shin := Vector3(0.03 * sx, -1.0, thigh_fwd - knee_flex)
	var crouch_thigh := Vector3(0.11 * sx, -0.50, 0.86 + s * 0.28 * stride_amp)
	var crouch_shin := Vector3(0.04 * sx, -0.86, -0.52 + s * 0.16 * stride_amp - lift * 0.18 * stride_amp)
	var thigh: Vector3 = stand_thigh.lerp(crouch_thigh, _crouch_blend)
	var shin: Vector3 = stand_shin.lerp(crouch_shin, _crouch_blend)
	_aim_arm_chain(up_b, low_b, thigh, shin)
	# Ankle articulation: heel strike (+toes up = -X) -> flat -> toe-off (+toes down = +X)
	var ankle_pitch: float = (-c * deg_to_rad(16.0) + maxf(-s, 0.0) * deg_to_rad(26.0)) * stride_amp - deg_to_rad(12.0) * _crouch_blend
	_pose_bone(foot_b, Quaternion(Vector3.RIGHT, ankle_pitch))

func _pose_idle_leg(up_b: String, low_b: String, foot_b: String, sx: float) -> void:
	var thigh: Vector3 = Vector3(0.045 * sx, -1.0, 0.14).lerp(Vector3(0.11 * sx, -0.50, 0.86), _crouch_blend)
	var shin: Vector3 = Vector3(0.03 * sx, -1.0, -0.18).lerp(Vector3(0.04 * sx, -0.86, -0.52), _crouch_blend)
	_aim_arm_chain(up_b, low_b, thigh, shin)
	_pose_bone(foot_b, Quaternion(Vector3.RIGHT, deg_to_rad(-4.0) - deg_to_rad(14.0) * _crouch_blend))

func _wpn_child_to_skel(child: Node3D, local_off: Vector3 = Vector3.ZERO) -> Vector3:
	if not is_instance_valid(child) or not is_instance_valid(_weapon_node) or not is_instance_valid(_skeleton) or not is_instance_valid(_visual_root):
		return Vector3.ZERO
	# Convert child local -> _visual_root -> skeleton local (scale 0.90 + Ry(180))
	var p_vis: Vector3 = local_off
	var cur: Node = child
	while cur != null and cur != _visual_root:
		if cur is Node3D:
			p_vis = (cur as Node3D).transform * p_vis
		cur = cur.get_parent()
	return Vector3(-p_vis.x / 0.90, p_vis.y / 0.90, -p_vis.z / 0.90)

func _wpn_dir_to_skel(dir_w: Vector3) -> Vector3:
	if not is_instance_valid(_weapon_node):
		return dir_w.normalized()
	var d_vis: Vector3 = _weapon_node.basis.orthonormalized() * dir_w
	return Vector3(-d_vis.x, d_vis.y, -d_vis.z).normalized()

func _animate_skeleton(delta: float) -> void:
	if not is_instance_valid(_skeleton):
		return
	var local_vel: Vector3 = global_basis.inverse() * velocity
	var hspd: float = Vector2(velocity.x, velocity.z).length()
	var run_factor: float = clampf(hspd / 4.6, 0.0, 1.0)
	_breath_phase += delta * 1.9
	_shot_recoil = maxf(_shot_recoil - delta * 6.8, 0.0)
	_flinch_impulse = maxf(_flinch_impulse - delta * 5.2, 0.0)
	var force_crouch_vis: bool = _is_defusing or (_traverse_crouch_timer > 0.0) or _ceiling_blocked or (_crouch_jump_timer > 0.0)
	var want_crouch: bool = force_crouch_vis or (_combat_crouch and hspd < 1.35)
	_crouch_blend = lerpf(_crouch_blend, 1.0 if want_crouch else 0.0, 1.0 - exp(-(20.0 if force_crouch_vis else 10.0) * maxf(delta, 0.001)))

	# Determine combat aiming blend & target look direction
	var look_pos: Vector3 = Vector3.ZERO
	var has_look_pos: bool = false
	if _target_los_cached and is_instance_valid(_target) and _target.is_alive():
		look_pos = _target.global_position + Vector3.UP * 1.35
		has_look_pos = true
	elif _alert_timer > 0.0:
		look_pos = _alert_pos + Vector3.UP * 1.25
		has_look_pos = true
	var aim_want: float = 1.0 if ((has_look_pos or _shot_recoil > 0.05) and not _is_defusing) else 0.0
	_aim_blend = lerpf(_aim_blend, aim_want, 1.0 - exp(-8.5 * maxf(delta, 0.001)))

	# Directional hip yaw split (hips pivot into strafe while upper spine counter-rotates)
	var tgt_hip_yaw: float = 0.0
	if hspd > 0.35:
		tgt_hip_yaw = clampf(atan2(-local_vel.x, maxf(absf(local_vel.z), 0.45)), -0.52, 0.52) * run_factor
		if local_vel.z > 0.35:
			tgt_hip_yaw = -tgt_hip_yaw * 0.65
	_hip_yaw_cur = lerpf(_hip_yaw_cur, tgt_hip_yaw, 1.0 - exp(-7.5 * maxf(delta, 0.001)))

	var backpedal: float = -1.0 if local_vel.z > 0.35 else 1.0
	var used_embedded_anim: bool = false
	if is_instance_valid(_anim_player):
		var want: String = choose_locomotion_animation(hspd, _walk_anim, _run_anim, _idle_anim)
		if not want.is_empty():
			used_embedded_anim = true
			if _cur_anim != want:
				_anim_player.play(want, 0.16)
				_cur_anim = want
			var anim_speed: float = 1.0 if want == _idle_anim else clampf(hspd / 4.2, 0.55, 1.38)
			_anim_player.advance(delta * anim_speed)
		elif not _cur_anim.is_empty():
			_anim_player.stop()
			_cur_anim = ""
			_skeleton.reset_bone_poses()

	var bounce: float = 0.0
	var lat_shift: float = 0.0
	var hip_twist: float = 0.0
	var hip_roll: float = 0.0
	if not used_embedded_anim:
		if hspd > 0.25:
			_gait += delta * clampf(hspd * 2.55, 3.0, 12.2) * backpedal
			var stride_amp: float = clampf(hspd / 4.3, 0.24, 1.0) * (1.0 - _crouch_blend * 0.46)
			bounce = absf(sin(_gait)) * 0.044 * stride_amp
			lat_shift = cos(_gait) * 0.022 * stride_amp
			hip_twist = sin(_gait) * deg_to_rad(9.5) * stride_amp
			hip_roll = cos(_gait) * deg_to_rad(4.5) * stride_amp
			_pose_stride_leg("LeftUpLeg", "LeftLeg", "LeftFoot", _gait, 1.0, stride_amp)
			_pose_stride_leg("RightUpLeg", "RightLeg", "RightFoot", _gait + PI, -1.0, stride_amp)
		else:
			# Alive athletic idle stance (unlocked knees + subtle breathing weight shift)
			var idle_sway: float = sin(_breath_phase * 0.65) * 0.012 * (1.0 - _crouch_blend)
			bounce = sin(_breath_phase) * 0.008 * (1.0 - _crouch_blend)
			lat_shift = idle_sway
			_pose_idle_leg("LeftUpLeg", "LeftLeg", "LeftFoot", 1.0)
			_pose_idle_leg("RightUpLeg", "RightLeg", "RightFoot", -1.0)

	# Drive grounded Hips translation so crouched boots remain planted on floor
	if _bone_ids.has("Hips"):
		var h_idx: int = int(_bone_ids["Hips"])
		_skeleton.set_bone_pose_position(h_idx, _hips_rest_pos + Vector3(lat_shift, -0.34 * _crouch_blend + bounce, 0.0))
		_pose_bone("Hips", Quaternion(Vector3.UP, _hip_yaw_cur + hip_twist) * Quaternion(Vector3.FORWARD, hip_roll))

	# Multi-bone spine counter-rotation, sprint lean, crouch hunch, breathing, recoil & hit flinch
	var fwd_lean: float = deg_to_rad(10.0) * run_factor * (1.0 - _aim_blend * 0.48) + deg_to_rad(16.0) * _crouch_blend
	var breath_pitch: float = sin(_breath_phase) * deg_to_rad(1.4)
	var rec_pitch: float = deg_to_rad(-2.8 * _shot_recoil)
	var fl_pitch: float = deg_to_rad(-9.5 * _flinch_impulse)
	var fl_twist: float = deg_to_rad(10.0 * _flinch_impulse * _flinch_dir_x)
	var counter_yaw: float = -_hip_yaw_cur - hip_twist * 0.65
	_pose_bone("Spine02", Quaternion(Vector3.UP, counter_yaw * 0.30) * Quaternion(Vector3.RIGHT, fwd_lean * 0.25 + fl_pitch * 0.25))
	_pose_bone("Spine01", Quaternion(Vector3.UP, counter_yaw * 0.30 + fl_twist * 0.5) * Quaternion(Vector3.RIGHT, fwd_lean * 0.25 + rec_pitch * 0.45 + fl_pitch * 0.35))
	_pose_bone("Spine03", Quaternion(Vector3.UP, counter_yaw * 0.20 + fl_twist * 0.5) * Quaternion(Vector3.RIGHT, fwd_lean * 0.25 + breath_pitch + fl_pitch * 0.25))
	_pose_bone("Spine", Quaternion(Vector3.UP, counter_yaw * 0.20) * Quaternion(Vector3.RIGHT, fwd_lean * 0.25 + rec_pitch * 0.55 + fl_pitch * 0.15))

	# Keep _visual_root grounded (only subtle strafe banking when alive!)
	if is_instance_valid(_visual_root) and _alive:
		var strafe_lean: float = clampf(-local_vel.x * 0.015, -0.068, 0.068)
		_visual_root.rotation.z = lerpf(_visual_root.rotation.z, strafe_lean, 1.0 - exp(-9.0 * maxf(delta, 0.001)))
		_visual_root.rotation.x = lerpf(_visual_root.rotation.x, 0.0, 1.0 - exp(-8.0 * maxf(delta, 0.001)))
		_visual_root.position.y = 0.0
	if _alive and is_instance_valid(_cap_shape) and is_instance_valid(_col_shape):
		var force_h_crouch: bool = (_traverse_crouch_timer > 0.0) or _ceiling_blocked or (_crouch_jump_timer > 0.0)
		var target_h: float = BOT_CROUCH_HEIGHT if force_h_crouch else lerpf(BOT_STAND_HEIGHT, BOT_CROUCH_HEIGHT, _crouch_blend)
		if absf(_cap_shape.height - target_h) > 0.005:
			_cap_shape.height = target_h
			_col_shape.position.y = target_h * 0.5

	# Compute head look & aim pitch
	var head_yaw: float = 0.0
	var head_pitch: float = 0.0
	if has_look_pos:
		var to_target: Vector3 = global_basis.inverse() * (look_pos - global_position).normalized()
		head_yaw = clampf(atan2(-to_target.x, -to_target.z), -0.45, 0.45)
		head_pitch = clampf(atan2(to_target.y, Vector2(to_target.x, to_target.z).length()), -0.28, 0.28)
	if _is_defusing:
		_pose_bone("Head", Quaternion(Vector3.RIGHT, deg_to_rad(28.0)))
	elif _bone_ids.has("Head"):
		_pose_bone("Head", Quaternion(Vector3.UP, head_yaw) * Quaternion(Vector3.RIGHT, head_pitch))

	# Dynamic weapon mount anchored to animated Spine bone (sprint carry <-> shoulder aim)
	if is_instance_valid(_weapon_node) and _bone_ids.has("Spine"):
		# Single global-pose read pass for Spine and both shoulders before either arm writes poses
		var sp_g: Transform3D = _skeleton.get_bone_global_pose(int(_bone_ids["Spine"]))
		var has_r_ik: bool = _bone_ids.has("RightArm") and _arm_parent_ids.has("RightArm") and int(_arm_parent_ids["RightArm"]) >= 0
		var has_l_ik: bool = _bone_ids.has("LeftArm") and _arm_parent_ids.has("LeftArm") and int(_arm_parent_ids["LeftArm"]) >= 0
		var r_p_rot: Quaternion = Quaternion.IDENTITY
		var r_sh_pos: Vector3 = Vector3.ZERO
		var l_p_rot: Quaternion = Quaternion.IDENTITY
		var l_sh_pos: Vector3 = Vector3.ZERO
		if has_r_ik:
			r_p_rot = _skeleton.get_bone_global_pose(int(_arm_parent_ids["RightArm"])).basis.get_rotation_quaternion().normalized()
			r_sh_pos = _skeleton.get_bone_global_pose(int(_bone_ids["RightArm"])).origin
		if has_l_ik:
			l_p_rot = _skeleton.get_bone_global_pose(int(_arm_parent_ids["LeftArm"])).basis.get_rotation_quaternion().normalized()
			l_sh_pos = _skeleton.get_bone_global_pose(int(_bone_ids["LeftArm"])).origin

		var sp_vis := Vector3(-sp_g.origin.x * 0.90, sp_g.origin.y * 0.90, -sp_g.origin.z * 0.90)
		var is_pistol: bool = weapon_id in ["usp_s", "glock_18", "desert_eagle"]
		var is_knife: bool = weapon_id == "knife"
		var aim_off: Vector3 = Vector3(0.08, 0.06, -0.38) if is_pistol else (Vector3(0.14, -0.02, -0.30) if is_knife else Vector3(0.08, 0.04, -0.35))
		var carry_off: Vector3 = Vector3(0.06, -0.04, -0.32) if is_pistol else Vector3(0.04, -0.06, -0.32)
		var w_bob: Vector3 = Vector3(cos(_gait) * 0.014, absf(sin(_gait)) * 0.018, 0.0) * run_factor
		var rec_kick: Vector3 = Vector3(0.0, 0.012 * _shot_recoil, 0.065 * _shot_recoil)
		var cur_off: Vector3 = carry_off.lerp(aim_off, _aim_blend) + w_bob + rec_kick
		if _is_defusing:
			cur_off += Vector3(0.0, -0.18, 0.06)
		var aim_rot := Vector3(head_pitch * _aim_blend + 0.06 * _shot_recoil, 0.04, 0.0)
		var carry_rot := Vector3(-0.24, 0.56, -0.16)
		var cur_rot: Vector3 = carry_rot.lerp(aim_rot, _aim_blend)
		_weapon_node.position = sp_vis + cur_off
		_weapon_node.rotation = cur_rot
		_weapon_node.scale = Vector3.ONE * 0.90

		# Solve palm-oriented twist-safe 2-bone IK onto exact weapon grip empties
		var grip_spec: Dictionary = HandPoseIK.get_weapon_grip_spec(weapon_id)
		var r_off_w: Vector3 = grip_spec.get("r_offset", Vector3.ZERO) as Vector3
		var l_off_w: Vector3 = grip_spec.get("l_offset", Vector3.ZERO) as Vector3
		var r_tgt_skel: Vector3 = _wpn_child_to_skel(_w_r_grip_node, r_off_w) if is_instance_valid(_w_r_grip_node) else Vector3(-0.08, sp_g.origin.y - 0.04, sp_g.origin.z + 0.30)
		var r_fwd_skel: Vector3 = _wpn_dir_to_skel(grip_spec.get("r_fwd", Vector3(-0.24, -0.22, -0.94)) as Vector3)
		var r_palm_skel: Vector3 = _wpn_dir_to_skel(grip_spec.get("r_palm", Vector3(-0.94, 0.08, -0.32)) as Vector3)
		var r_want_rot: Quaternion = HandPoseIK.compute_hand_global_rot(true, r_fwd_skel, r_palm_skel)
		var r_wrist_skel: Vector3 = HandPoseIK.compute_wrist_target(true, r_tgt_skel, r_want_rot)

		var l_want_rot: Quaternion
		var l_wrist_skel: Vector3
		if is_knife or not bool(grip_spec.get("two_hand", true)):
			l_want_rot = HandPoseIK.compute_hand_global_rot(false, Vector3(0.08, -0.96, 0.24), Vector3(-0.96, -0.10, 0.24))
			l_wrist_skel = Vector3(0.26, sp_g.origin.y - 0.16, sp_g.origin.z + 0.14)
		else:
			var l_tgt_skel: Vector3 = _wpn_child_to_skel(_w_l_grip_node, l_off_w) if is_instance_valid(_w_l_grip_node) else Vector3(0.08, sp_g.origin.y - 0.06, sp_g.origin.z + 0.38)
			var l_fwd_skel: Vector3 = _wpn_dir_to_skel(grip_spec.get("l_fwd", Vector3(0.58, 0.14, -0.80)) as Vector3)
			var l_palm_skel: Vector3 = _wpn_dir_to_skel(grip_spec.get("l_palm", Vector3(0.46, 0.86, 0.22)) as Vector3)
			l_want_rot = HandPoseIK.compute_hand_global_rot(false, l_fwd_skel, l_palm_skel)
			l_wrist_skel = HandPoseIK.compute_wrist_target(false, l_tgt_skel, l_want_rot)

		if has_r_ik and _bone_ids.has("RightForeArm") and _bone_ids.has("RightHand"):
			HandPoseIK.solve_arm_and_hand_ik(
				_skeleton, int(_bone_ids["RightArm"]), int(_bone_ids["RightForeArm"]), int(_bone_ids["RightHand"]),
				r_p_rot, r_sh_pos, float(_arm_lengths.get("R1", 0.29)), float(_arm_lengths.get("R2", 0.29)),
				_bone_rest_rots["RightArm"] as Quaternion, _bone_rest_rots["RightForeArm"] as Quaternion,
				_arm_child_dirs.get("RightArm", Vector3.UP) as Vector3, _arm_child_dirs.get("RightForeArm", Vector3.UP) as Vector3,
				r_wrist_skel, Vector3(-0.74, -0.62, -0.28), r_want_rot
			)
		if has_l_ik and _bone_ids.has("LeftForeArm") and _bone_ids.has("LeftHand"):
			HandPoseIK.solve_arm_and_hand_ik(
				_skeleton, int(_bone_ids["LeftArm"]), int(_bone_ids["LeftForeArm"]), int(_bone_ids["LeftHand"]),
				l_p_rot, l_sh_pos, float(_arm_lengths.get("L1", 0.29)), float(_arm_lengths.get("L2", 0.29)),
				_bone_rest_rots["LeftArm"] as Quaternion, _bone_rest_rots["LeftForeArm"] as Quaternion,
				_arm_child_dirs.get("LeftArm", Vector3.UP) as Vector3, _arm_child_dirs.get("LeftForeArm", Vector3.UP) as Vector3,
				l_wrist_skel, Vector3(0.68, -0.64, -0.22), l_want_rot
			)

		if is_instance_valid(_muzzle_flash) and is_instance_valid(_w_muzzle_node):
			_muzzle_flash.position = _weapon_node.transform * _w_muzzle_node.position
	else:
		var def_drop: float = -0.24 if _is_defusing else 0.0
		_aim_arm_chain("RightArm", "RightForeArm", Vector3(-0.14, -0.92 + def_drop * 0.4, 0.36), Vector3(0.55, 0.04 + def_drop, 0.83))
		_aim_arm_chain("LeftArm", "LeftForeArm", Vector3(-0.26, -0.52 + def_drop * 0.4, 0.81), Vector3(-0.62, -0.14 + def_drop, 0.77))

func _physics_process(delta: float) -> void:
	if not _alive:
		return
	var mm := get_tree().get_first_node_in_group("match_manager") as MatchManager
	var frozen := is_instance_valid(mm) and mm.is_buy_frozen()
	_fire_zone_refresh_timer -= delta
	if _fire_zone_refresh_timer <= 0.0:
		_fire_zone_refresh_timer = 0.25
		_cached_fire_zones.clear()
		for fire_node in get_tree().get_nodes_in_group("fire_zones"):
			if is_instance_valid(fire_node) and fire_node is Node3D:
				_cached_fire_zones.append(fire_node as Node3D)

	if not is_on_floor():
		velocity.y -= 20.0 * delta

	_blind_timer = maxf(_blind_timer - delta, 0.0)
	_spawn_protection_timer = maxf(_spawn_protection_timer - delta, 0.0)
	_shot_timer = maxf(_shot_timer - delta, 0.0)

	if frozen or stationary_target:
		velocity.x = 0.0
		velocity.z = 0.0
		_move_and_step(delta, 0.48)
		return

	# Training range passive strafing target (never shoots back!)
	if passive_target:
		_strafe_timer -= delta
		if _strafe_timer <= 0.0 or is_on_wall():
			_strafe_dir *= -1.0
			_strafe_timer = randf_range(1.6, 3.0)
		var p_side := Vector3(0.0, 0.0, _strafe_dir * 2.2)
		if test_move(global_transform, p_side.normalized() * 0.65):
			_strafe_dir *= -1.0
			p_side = Vector3(0.0, 0.0, _strafe_dir * 2.2)
		velocity.x = move_toward(velocity.x, 0.0, 12.0 * delta)
		velocity.z = move_toward(velocity.z, p_side.z, 12.0 * delta)
		_move_and_step(delta, 0.48)
		return

	_round_live_time += delta
	_order_lock_timer = maxf(_order_lock_timer - delta, 0.0)
	_rally_timer = maxf(_rally_timer - delta, 0.0)
	_alert_timer = maxf(_alert_timer - delta, 0.0)
	if _alert_timer <= 0.0:
		_alert_target = null
	_cover_retry_timer = maxf(_cover_retry_timer - delta, 0.0)
	if _cover_goal_valid and _cover_phase == COVER_APPROACH:
		_cover_travel_timer += delta
		if _cover_travel_timer >= 7.0:
			_clear_combat_cover()
			_cover_retry_timer = 0.0
	else:
		_cover_travel_timer = 0.0
	_relay_cooldown = maxf(_relay_cooldown - delta, 0.0)
	_scavenge_check_timer = maxf(_scavenge_check_timer - delta, 0.0)

	_retarget_timer -= delta
	if not is_instance_valid(_target) or not _target.is_alive():
		_target = null
	if _retarget_timer <= 0.0:
		_target = _find_target()
		_retarget_timer = get_retarget_interval(team, squad_slot)

	var diff: int = GameSettings.bot_difficulty if is_instance_valid(GameSettings) else 1
	var move_spd: float = 3.85 if diff == 0 else (4.45 if diff == 1 else 4.95)
	var on_plant_site: bool = _is_carrier_on_site(mm)
	var has_enemy_los: bool = false
	if is_instance_valid(_target):
		_target_los_timer -= delta
		if _blind_timer > 0.0:
			_target_los_cached = false
			_target_los_timer = 0.0
		else:
			var target_changed: bool = _target != _los_cached_target
			if should_refresh_los(target_changed, _target_los_timer):
				_los_cached_target = _target
				_target_los_cached = _has_los(_target)
				_target_los_timer = 0.12
			has_enemy_los = _target_los_cached
	else:
		_los_cached_target = null
		_target_los_cached = false
		_target_los_timer = 0.0
	var enemy_dist: float = global_position.distance_to(_target.global_position) if has_enemy_los and is_instance_valid(_target) else 999.0

	# Reliable C4 planting on site even if a far enemy peeks (>13m)!
	if on_plant_site and (not has_enemy_los or enemy_dist > 13.0):
		_clear_combat_cover()
		_last_seen_target = null
		_last_seen_target_valid = false
		_combat_crouch = true
		velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
		_plant_timer += delta
		if _plant_timer >= 1.2:
			_plant_timer = 0.0
			mm.plant_bomb(team, global_position, self)
			_combat_crouch = false
	elif has_enemy_los:
		_plant_timer = 0.0
		mark_spotted(1.6)
		if is_instance_valid(_target) and _target is CombatBot:
			(_target as CombatBot).mark_spotted(2.2)
		var tpos: Vector3 = _target.global_position
		_last_seen_target_pos = tpos
		_last_seen_target_valid = true
		var carries_c4: bool = is_instance_valid(mm) and mm.bomb_carrier == self
		if should_seek_combat_cover(health, enemy_dist, carries_c4, _is_defusing) and not _cover_goal_valid and _cover_retry_timer <= 0.0:
			_pick_combat_cover(tpos)
			_cover_retry_timer = 2.0
		elif not should_seek_combat_cover(health, enemy_dist, carries_c4, _is_defusing):
			_cover_goal_valid = false
			_cover_arrived = false
		if _relay_cooldown <= 0.0 and is_instance_valid(mm):
			_relay_cooldown = 1.8
			for ally in mm.bots:
				if is_instance_valid(ally) and ally != self and ally.is_alive() and ally.team == team:
					if global_position.distance_to(ally.global_position) <= 22.0:
						ally.notify_ally_callout(tpos, _target)
		if _is_defusing and enemy_dist < 12.0 and is_instance_valid(mm):
			mm.cancel_defuse(team)
			_is_defusing = false
		if not _is_defusing:
			if _target != _last_seen_target:
				_last_seen_target = _target
				var react: float = 0.42 if diff == 0 else (0.25 if diff == 1 else 0.13)
				_shot_timer = maxf(_shot_timer, react)
			var turn_spd: float = 6.0 if diff == 0 else (9.0 if diff == 1 else 12.5)
			var aim_err: float = _turn_toward(tpos, turn_spd, delta)
			var is_cqc_wpn: bool = weapon_id in ["nova", "mp9", "mac10", "p90"]
			var is_sniper: bool = weapon_id in ["awp", "ssg08"]
			if diff >= 1 and enemy_dist >= 7.0 and enemy_dist <= 22.0 and not is_cqc_wpn:
				_crouch_timer -= delta
				if _crouch_timer <= 0.0:
					_combat_crouch = (randf() < 0.30)
					_crouch_timer = randf_range(1.3, 2.4)
			else:
				_combat_crouch = false
			var cover_handled: bool = false
			if _cover_goal_valid and weapon_id != "knife":
				cover_handled = _tick_combat_cover(tpos, true, true, move_spd, delta)
			if not cover_handled:
				var fwd_to_t: Vector3 = tpos - global_position
				fwd_to_t.y = 0.0
				fwd_to_t = fwd_to_t.normalized() if fwd_to_t.length_squared() > 0.001 else -global_basis.z
				_strafe_timer -= delta
				if _strafe_timer <= 0.0:
					_strafe_dir *= -1.0
					_strafe_timer = randf_range(0.65, 1.45)
				var side_dir: Vector3 = global_basis.x * _strafe_dir
				if is_on_wall() or test_move(global_transform, side_dir * 0.55):
					_strafe_dir *= -1.0
					side_dir = global_basis.x * _strafe_dir
				if weapon_id == "knife" and enemy_dist > 1.8:
					_clear_combat_cover()
					_combat_crouch = false
					_move_toward_point(tpos, 5.6, delta)
				elif is_sniper and _shot_timer <= 0.10:
					_combat_crouch = true
					velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
					velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
				elif should_flank_enemy(squad_slot, enemy_dist, diff, health, carries_c4, _is_defusing, _cover_goal_valid):
					var flank_goal: Vector3 = compute_flank_goal(tpos, global_position, squad_slot)
					_move_toward_point(flank_goal, move_spd * 1.04, delta)
					aim_err = _turn_toward(tpos, turn_spd, delta)
				elif _combat_crouch:
					velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
					velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
				elif is_cqc_wpn and enemy_dist > 9.5:
					var push_dir: Vector3 = (fwd_to_t * 0.65 + side_dir * 0.62).normalized()
					velocity.x = move_toward(velocity.x, push_dir.x * move_spd * 0.96, 16.0 * delta)
					velocity.z = move_toward(velocity.z, push_dir.z * move_spd * 0.96, 16.0 * delta)
				elif is_sniper and enemy_dist < 11.0:
					var retreat_dir: Vector3 = (-fwd_to_t * 0.48 + side_dir * 0.72).normalized()
					velocity.x = move_toward(velocity.x, retreat_dir.x * move_spd * 0.78, 16.0 * delta)
					velocity.z = move_toward(velocity.z, retreat_dir.z * move_spd * 0.78, 16.0 * delta)
				elif enemy_dist < 19.0:
					var side: Vector3 = side_dir * move_spd * 0.56
					velocity.x = move_toward(velocity.x, side.x, 16.0 * delta)
					velocity.z = move_toward(velocity.z, side.z, 16.0 * delta)
				else:
					var press_dir: Vector3 = (fwd_to_t * 0.62 + side_dir * 0.54).normalized()
					velocity.x = move_toward(velocity.x, press_dir.x * move_spd * 0.76, 16.0 * delta)
					velocity.z = move_toward(velocity.z, press_dir.z * move_spd * 0.76, 16.0 * delta)

			if _shot_timer <= 0.0 and enemy_dist < 44.0 and aim_err < 0.38:
				_fire_at_target(_target, enemy_dist, diff)
		else:
			_combat_crouch = false
			velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
	elif _is_defusing:
		_clear_combat_cover()
		_last_seen_target = null
		_last_seen_target_valid = false
		_plant_timer = 0.0
		_combat_crouch = false
		velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
		if is_instance_valid(mm) and not mm.bomb_planted:
			_is_defusing = false
	else:
		# Search the last confirmed position, not the target's live position through walls.
		if _last_seen_target_valid:
			_alert_pos = _last_seen_target_pos
			_alert_timer = maxf(_alert_timer, 2.2)
			_last_seen_target_valid = false
		_last_seen_target = null
		_plant_timer = 0.0
		_combat_crouch = false
		var goal: Vector3 = _get_objective_pos(mm, delta)
		var alert_distance: float = Vector2(_alert_pos.x - global_position.x, _alert_pos.z - global_position.z).length()
		var investigating: bool = should_investigate_alert(_alert_timer, alert_distance)
		var cover_handled: bool = false
		if _cover_goal_valid and weapon_id != "knife":
			cover_handled = _tick_combat_cover(_alert_pos, false, _alert_timer > 0.15, move_spd, delta)
		if not cover_handled:
			if investigating:
				goal = _alert_pos
			_move_toward_point(goal, move_spd * (0.88 if investigating else 1.0), delta)
		if _scavenge_check_timer <= 0.0:
			_scavenge_check_timer = 0.45
			var dw_up: DroppedWeapon = _find_upgrade_weapon()
			if dw_up != null and global_position.distance_to(dw_up.global_position) < 2.1:
				dw_up.pickup_by_bot(self)
		var goal_xz_dist: float = Vector2(goal.x - global_position.x, goal.z - global_position.z).length()
		if _alert_timer > 0.0:
			_turn_toward(_alert_pos, 7.5, delta)
		elif goal_xz_dist < 1.85:
			var look_ref: Vector3 = global_position - global_basis.z * 4.0
			if is_instance_valid(mm) and mm.bomb_planted:
				if team == mm.attacking_team:
					look_ref = mm.bomb_pos
				else:
					look_ref = global_position + (global_position - mm.bomb_pos)
			else:
				var map_s: MapBuilder = get_tree().get_first_node_in_group("tactical_map") as MapBuilder
				if is_instance_valid(map_s):
					var e_spawns: Array[Vector3] = map_s.bravo_spawns if team == 0 else map_s.alpha_spawns
					if not e_spawns.is_empty():
						look_ref = e_spawns[0]
			_update_tactical_scan(delta, look_ref)
		_handle_bomb_objective(mm)

	# Escape active Molotov fire pools swiftly BEFORE stepping motion!
	for fz in _cached_fire_zones:
		if is_instance_valid(fz):
			var fp: Vector3 = fz.global_position
			var diff_f: Vector3 = global_position - fp
			diff_f.y = 0.0
			if diff_f.length() < 4.1 and absf(global_position.y - fp.y) < 1.35:
				_combat_crouch = false
				var away: Vector3 = diff_f.normalized() if diff_f.length_squared() > 0.01 else Vector3(1, 0, 0)
				velocity.x = move_toward(velocity.x, away.x * move_spd * 1.15, 22.0 * delta)
				velocity.z = move_toward(velocity.z, away.z * move_spd * 1.15, 22.0 * delta)

	_sync_crouch_state(delta, on_plant_site)
	_move_and_step(delta, 0.48)

func _is_carrier_on_site(mm: MatchManager) -> bool:
	if not is_instance_valid(mm) or (mm.mode != "5v5" and mm.mode != "2v2"):
		return false
	if team != mm.attacking_team or mm.bomb_planted or mm.bomb_carrier != self:
		return false
	var map := get_tree().get_first_node_in_group("tactical_map") as MapBuilder
	if not is_instance_valid(map):
		return false
	for s in map.get_bombsite_positions().values():
		var sv: Vector3 = s as Vector3
		if Vector2(global_position.x - sv.x, global_position.z - sv.z).length() < 4.6 and absf(global_position.y - sv.y) < 1.8:
			return true
	return false

func _has_standing_clearance() -> bool:
	if not is_inside_tree() or get_world_3d() == null:
		return true
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var offsets: Array[Vector2] = [
		Vector2.ZERO,
		Vector2(0.23, 0.0),
		Vector2(-0.23, 0.0),
		Vector2(0.0, 0.23),
		Vector2(0.0, -0.23),
	]
	for off in offsets:
		var from_p: Vector3 = global_position + Vector3(off.x, 0.50, off.y)
		var to_p: Vector3 = global_position + Vector3(off.x, 1.82, off.y)
		var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from_p, to_p)
		q.collision_mask = 1
		q.exclude = [get_rid()]
		if not space.intersect_ray(q).is_empty():
			return false
	return true

func _sync_crouch_state(delta: float, on_plant_site: bool) -> void:
	_traverse_crouch_timer = maxf(_traverse_crouch_timer - delta, 0.0)
	_crouch_jump_timer = maxf(_crouch_jump_timer - delta, 0.0)
	_jump_cooldown = maxf(_jump_cooldown - delta, 0.0)
	if _crouch_jump_timer > 0.0 and not is_on_floor() and _vault_dir.length_squared() > 0.01:
		velocity.x = move_toward(velocity.x, _vault_dir.x * 4.5, 24.0 * delta)
		velocity.z = move_toward(velocity.z, _vault_dir.z * 4.5, 24.0 * delta)
	elif _crouch_jump_timer <= 0.0 or (is_on_floor() and velocity.y <= 0.25):
		_vault_dir = Vector3.ZERO
	_clearance_probe_timer -= delta
	if _clearance_probe_timer <= 0.0:
		_clearance_probe_timer = 0.12
		if _crouch_blend > 0.10 or _ceiling_blocked:
			_cached_standing_clearance = _has_standing_clearance()
		else:
			_cached_standing_clearance = true
	_ceiling_blocked = not _cached_standing_clearance
	var hspd: float = Vector2(velocity.x, velocity.z).length()
	var force_crouch: bool = _is_defusing or on_plant_site or (_traverse_crouch_timer > 0.0) or _ceiling_blocked or (_crouch_jump_timer > 0.0)
	var want_crouch: bool = force_crouch or (_combat_crouch and hspd < 1.35)
	var blend_rate: float = 20.0 if force_crouch else 10.0
	_crouch_blend = lerpf(_crouch_blend, 1.0 if want_crouch else 0.0, 1.0 - exp(-blend_rate * maxf(delta, 0.001)))
	var target_h: float = BOT_CROUCH_HEIGHT if ((_traverse_crouch_timer > 0.0) or _ceiling_blocked or (_crouch_jump_timer > 0.0)) else lerpf(BOT_STAND_HEIGHT, BOT_CROUCH_HEIGHT, _crouch_blend)
	if is_instance_valid(_cap_shape) and is_instance_valid(_col_shape) and absf(_cap_shape.height - target_h) > 0.005:
		_cap_shape.height = target_h
		_col_shape.position.y = target_h * 0.5

func _probe_traversal_obstacles(move_dir: Vector3, spd: float) -> void:
	if move_dir.length_squared() <= 0.01 or not is_inside_tree() or get_world_3d() == null:
		return
	var dir: Vector3 = Vector3(move_dir.x, 0.0, move_dir.z)
	if dir.length_squared() <= 0.001:
		return
	dir = dir.normalized()
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var excl: Array[RID] = [get_rid()]

	# Low-ceiling / vent / overhang crouch probe
	var upper_blocked: bool = false
	for h_val in [1.18, 1.66]:
		var o_u: Vector3 = global_position + Vector3.UP * float(h_val)
		var qu: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(o_u, o_u + dir * 1.05)
		qu.collision_mask = 1
		qu.exclude = excl
		var hu: Dictionary = space.intersect_ray(qu)
		if not hu.is_empty():
			var hn_u: Vector3 = hu.get("normal", Vector3.ZERO) as Vector3
			if hn_u.y < 0.78:
				upper_blocked = true
				break
	var lower_blocked: bool = false
	for h_val in [0.55, 0.92]:
		var o_l: Vector3 = global_position + Vector3.UP * float(h_val)
		var ql: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(o_l, o_l + dir * 0.95)
		ql.collision_mask = 1
		ql.exclude = excl
		var hl: Dictionary = space.intersect_ray(ql)
		if not hl.is_empty():
			var hn_l: Vector3 = hl.get("normal", Vector3.ZERO) as Vector3
			if absf(hn_l.y) < 0.58:
				lower_blocked = true
				break
	if should_crouch_for_passage(upper_blocked, lower_blocked):
		_traverse_crouch_timer = maxf(_traverse_crouch_timer, 0.90)
		if is_instance_valid(_cap_shape) and is_instance_valid(_col_shape):
			_cap_shape.height = BOT_CROUCH_HEIGHT
			_col_shape.position.y = BOT_CROUCH_HEIGHT * 0.5
		return

	# Obstacle / crate / railing / elevated drop-lip crouch-jump probe
	if not (is_on_floor() and _jump_cooldown <= 0.0 and (is_on_wall() or _blocked_time >= 0.10 or _stuck_strikes >= 1)):
		return
	var map: MapBuilder = get_tree().get_first_node_in_group("tactical_map") as MapBuilder
	var has_bounds: bool = is_instance_valid(map) and map.map_bounds.size.x > 2.0 and map.map_bounds.size.y > 2.0
	var inner_bounds: Rect2 = map.map_bounds.grow(-0.6) if has_bounds else Rect2()
	var qc: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.88, global_position + Vector3.UP * 2.12)
	qc.collision_mask = 1
	qc.exclude = excl
	var ceiling_clear: bool = space.intersect_ray(qc).is_empty()
	if not ceiling_clear:
		return

	for ang_v in [0.0, 0.40, -0.40]:
		var cand_dir: Vector3 = dir.rotated(Vector3.UP, float(ang_v)).normalized()
		var obs_low: bool = false
		for h_val in [0.56, 0.84]:
			var o_low: Vector3 = global_position + Vector3.UP * float(h_val)
			var qlow: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(o_low, o_low + cand_dir * 0.92)
			qlow.collision_mask = 1
			qlow.exclude = excl
			var hlow: Dictionary = space.intersect_ray(qlow)
			if not hlow.is_empty():
				var hn_low: Vector3 = hlow.get("normal", Vector3.ZERO) as Vector3
				if absf(hn_low.y) < 0.65:
					obs_low = true
					break
		if not obs_low:
			continue
		var upper_clear: bool = true
		for h_val in [1.38, 1.80]:
			var o_hi: Vector3 = global_position + Vector3.UP * float(h_val)
			var qhi: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(o_hi, o_hi + cand_dir * 1.12)
			qhi.collision_mask = 1
			qhi.exclude = excl
			if not space.intersect_ray(qhi).is_empty():
				upper_clear = false
				break
		if not upper_clear:
			continue
		var probe_xz: Vector3 = global_position + cand_dir * 1.25
		if has_bounds and not inner_bounds.has_point(Vector2(probe_xz.x, probe_xz.z)):
			continue
		var qland: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(probe_xz + Vector3.UP * 1.45, probe_xz + Vector3.DOWN * 3.8)
		qland.collision_mask = 1
		qland.exclude = excl
		var hland: Dictionary = space.intersect_ray(qland)
		var has_valid_landing: bool = false
		if not hland.is_empty():
			var ln: Vector3 = hland.get("normal", Vector3.ZERO) as Vector3
			var lp: Vector3 = hland.get("position", global_position) as Vector3
			if ln.y >= 0.58 and lp.y >= global_position.y - 3.6 and lp.y <= global_position.y + 1.26:
				has_valid_landing = true
		if should_jump_for_obstacle(is_on_floor(), _jump_cooldown, obs_low, upper_clear, ceiling_clear, has_valid_landing):
			velocity.y = BOT_JUMP_VEL
			var launch_spd: float = maxf(spd, 4.4)
			velocity.x = cand_dir.x * launch_spd
			velocity.z = cand_dir.z * launch_spd
			_crouch_jump_timer = 0.48
			_vault_dir = cand_dir
			_jump_cooldown = 0.82
			_blocked_time = 0.0
			_stuck_timer = 0.0
			_nav_refresh_timer = 0.0
			if is_instance_valid(_cap_shape) and is_instance_valid(_col_shape):
				_cap_shape.height = BOT_CROUCH_HEIGHT
				_col_shape.position.y = BOT_CROUCH_HEIGHT * 0.5
			return

func _compute_ally_separation() -> Vector3:
	if not is_inside_tree():
		return Vector3.ZERO
	var mm: MatchManager = get_tree().get_first_node_in_group("match_manager") as MatchManager
	if not is_instance_valid(mm):
		return Vector3.ZERO
	var push := Vector3.ZERO
	if is_instance_valid(mm.player) and mm.player.is_alive() and mm.player.team == team:
		var dp: Vector3 = global_position - mm.player.global_position
		if absf(dp.y) < 1.25:
			dp.y = 0.0
			var dist_p: float = dp.length()
			if dist_p > 0.01 and dist_p < 1.38:
				push += (dp / dist_p) * ((1.38 - dist_p) / 1.38) * 0.85
	for ally in mm.bots:
		if not is_instance_valid(ally) or ally == self or not ally.is_alive() or ally.team != team:
			continue
		var da: Vector3 = global_position - ally.global_position
		if absf(da.y) < 1.25:
			da.y = 0.0
			var dist_a: float = da.length()
			if dist_a > 0.01 and dist_a < 1.38:
				push += (da / dist_a) * ((1.38 - dist_a) / 1.38) * 0.60
	return push

func _force_replan_goal() -> void:
	_clear_combat_cover()
	_has_cached_scavenge = false
	_rally_timer = 0.0
	_alert_timer = 0.0
	_alert_target = null
	_roam_phase += 2
	_roam_goal_valid = false
	_roam_hold_timer = 0.0
	_roam_travel_timer = 0.0
	_post_plant_goal_valid = false
	_nav_refresh_timer = 0.0
	_stuck_strikes = 0

func _move_and_step(delta: float, max_step_h: float = 0.48) -> float:
	var was_on_floor: bool = is_on_floor()
	var start_xf: Transform3D = global_transform
	var want_xz := Vector3(velocity.x, 0.0, velocity.z) * delta
	var want_len: float = Vector2(want_xz.x, want_xz.z).length()
	if was_on_floor and velocity.y <= 0.25:
		velocity.y = minf(velocity.y, -0.5)
	move_and_slide()
	if is_on_floor():
		if _was_airborne:
			_nav_refresh_timer = 0.0
		_was_airborne = false
		var last_col: KinematicCollision3D = get_last_slide_collision()
		if last_col != null and last_col.get_collision_count() > 0 and last_col.get_normal(0).y > 0.55:
			_last_floor_surface = FXPool.detect_surface(last_col.get_collider(0) as Node)
	else:
		_was_airborne = true
	if not was_on_floor or velocity.y > 0.25 or want_len < 0.002:
		return 0.0
	var slid_xz: float = Vector2(global_position.x - start_xf.origin.x, global_position.z - start_xf.origin.z).length()
	if not is_on_wall() and slid_xz >= want_len * 0.72:
		return 0.0

	var rid: RID = get_rid()
	if _step_params == null:
		_step_params = PhysicsTestMotionParameters3D.new()
		_step_params.exclude_bodies = [rid]
		_step_params.margin = 0.015
	if _step_result == null:
		_step_result = PhysicsTestMotionResult3D.new()
	var p: PhysicsTestMotionParameters3D = _step_params
	var res: PhysicsTestMotionResult3D = _step_result

	p.from = start_xf
	p.motion = Vector3.UP * max_step_h
	var hit_up: bool = PhysicsServer3D.body_test_motion(rid, p, res)
	var up_d: float = res.get_travel().y if hit_up else max_step_h
	if up_d < 0.04:
		return 0.0

	var fwd_dir := want_xz.normalized()
	var probe_dist: float = maxf(want_len, 0.16)
	var fwd_xf := start_xf.translated(Vector3.UP * up_d)
	p.from = fwd_xf
	p.motion = fwd_dir * probe_dist
	var hit_fwd: bool = PhysicsServer3D.body_test_motion(rid, p, res)
	var moved_v: Vector3 = res.get_travel() if hit_fwd else p.motion
	if hit_fwd and res.get_collision_count() > 0:
		var wn: Vector3 = res.get_collision_normal(0)
		if absf(wn.y) < 0.35:
			var rem: Vector3 = p.motion - moved_v
			var slid_rem: Vector3 = rem.slide(Vector3(wn.x, 0.0, wn.z).normalized())
			p.from = fwd_xf.translated(moved_v)
			p.motion = slid_rem
			var hit_slide: bool = PhysicsServer3D.body_test_motion(rid, p, res)
			moved_v += res.get_travel() if hit_slide else p.motion
	var horiz_prog: float = Vector2(moved_v.x, moved_v.z).length()
	if horiz_prog <= slid_xz + 0.012:
		return 0.0
	var max_adv: float = maxf(want_len * 1.15, 0.13)
	if horiz_prog > max_adv:
		moved_v *= (max_adv / horiz_prog)
	fwd_xf = fwd_xf.translated(moved_v)

	p.from = fwd_xf
	p.motion = Vector3.DOWN * (up_d + 0.08)
	var hit_down: bool = PhysicsServer3D.body_test_motion(rid, p, res)
	if not hit_down or res.get_collision_count() == 0:
		return 0.0
	if res.get_collision_normal(0).y < 0.62:
		return 0.0
	var landed: Vector3 = fwd_xf.origin + res.get_travel()
	var dy: float = landed.y - start_xf.origin.y
	if dy <= 0.015 or dy > max_step_h + 0.02:
		return 0.0
	global_position = landed
	velocity.y = 0.0
	apply_floor_snap()
	return dy

func _update_whiskers(fwd_dir: Vector3) -> void:
	_whisker_frame += 1
	if (_whisker_frame + squad_slot) % 4 != 0:
		return
	var steer := Vector3.ZERO
	var space := get_world_3d().direct_space_state
	var origin: Vector3 = global_position + Vector3.UP * 0.75
	for ang_deg in [0.0, 38.0, -38.0]:
		var ray_dir: Vector3 = fwd_dir.rotated(Vector3.UP, deg_to_rad(float(ang_deg)))
		var q := PhysicsRayQueryParameters3D.create(origin, origin + ray_dir * 0.95)
		q.collision_mask = 1
		q.exclude = [get_rid()]
		var hit: Dictionary = space.intersect_ray(q)
		if not hit.is_empty():
			var hp: Vector3 = hit.get("position", origin) as Vector3
			var hn: Vector3 = hit.get("normal", Vector3.ZERO) as Vector3
			var dist_w: float = origin.distance_to(hp)
			var w: float = clampf((0.95 - dist_w) / 0.95, 0.0, 1.0)
			if absf(hn.y) < 0.45:
				var push := Vector3(hn.x, 0.0, hn.z)
				if push.length_squared() > 0.01:
					steer += push.normalized() * w
				if float(ang_deg) == 0.0:
					steer += fwd_dir.cross(Vector3.UP).normalized() * _strafe_dir * 0.65 * w
	_whisker_steer = steer

func _move_toward_point(pt: Vector3, spd: float, delta: float) -> void:
	_nav_refresh_timer -= delta
	var nav_map: RID = get_world_3d().navigation_map if get_world_3d() != null else RID()
	var safe_pt: Vector3 = _nav_last_goal
	if should_refresh_nav_goal(pt, _nav_last_raw_goal, _nav_refresh_timer):
		safe_pt = NavigationServer3D.map_get_closest_point(nav_map, pt) if nav_map.is_valid() else pt
		_nav.target_position = safe_pt
		_nav_last_goal = safe_pt
		_nav_last_raw_goal = pt
		_nav_refresh_timer = 0.35

	_blocked_time = (_blocked_time + delta) if (is_on_wall() and spd > 1.2) else maxf(_blocked_time - delta * 2.0, 0.0)
	var eff_spd: float = spd * (0.76 if (_crouch_blend > 0.55 and is_on_floor()) else 1.0)
	var accel_rate: float = 22.0 if (not is_on_floor() and _crouch_jump_timer > 0.0) else 14.0

	# Unstick lateral / diagonal escape slide if blocked while attempting to navigate
	if _unstick_timer > 0.0:
		_unstick_timer -= delta
		velocity.x = move_toward(velocity.x, _unstick_dir.x * eff_spd * 0.88, 16.0 * delta)
		velocity.z = move_toward(velocity.z, _unstick_dir.z * eff_spd * 0.88, 16.0 * delta)
		return

	var nxt: Vector3 = _nav.get_next_path_position()
	var d: Vector3 = nxt - global_position
	d.y = 0.0
	var goal_delta: Vector3 = safe_pt - global_position
	goal_delta.y = 0.0
	var floor_diff: float = absf(safe_pt.y - global_position.y)
	# Multi-floor guard: query explicit server path before straight-line fallback so elevated bots take stairs/ramps.
	if floor_diff > 1.35 and (_nav.is_navigation_finished() or d.length_squared() <= 0.04):
		if nav_map.is_valid() and NavigationServer3D.map_get_iteration_id(nav_map) > 0:
			var full_path: PackedVector3Array = NavigationServer3D.map_get_path(nav_map, global_position, safe_pt, true)
			for wp in full_path:
				var wp_d: Vector3 = wp - global_position
				wp_d.y = 0.0
				if wp_d.length_squared() >= 0.3025:
					d = wp_d
					break
	elif should_fallback_to_direct_goal(d.length_squared(), _nav.is_navigation_finished(), goal_delta.length_squared()):
		d = goal_delta

	if d.length_squared() > 0.16:
		var dir: Vector3 = d.normalized()
		_traverse_probe_frame += 1
		if is_on_wall() or _blocked_time >= 0.10 or ((_traverse_probe_frame + squad_slot) % 2 == 0):
			_probe_traversal_obstacles(dir, spd)
			if velocity.y > 0.25:
				return
		_update_whiskers(dir)
		var sep: Vector3 = _compute_ally_separation()
		var blended: Vector3 = dir + _whisker_steer * 0.72 + sep
		blended.y = 0.0
		if blended.length_squared() > 0.01:
			dir = blended.normalized()
		velocity.x = move_toward(velocity.x, dir.x * eff_spd, accel_rate * delta)
		velocity.z = move_toward(velocity.z, dir.z * eff_spd, accel_rate * delta)
		var yaw: float = atan2(-dir.x, -dir.z)
		rotation.y = lerp_angle(rotation.y, yaw, 1.0 - exp(-9.0 * delta))

		# Check real horizontal progress for 4-stage escalating unstick (crouch/jump -> lateral -> back-out -> replan)
		_stuck_timer += delta
		if _stuck_timer >= 0.55:
			var moved_d: float = Vector2(global_position.x - _last_pos_chk.x, global_position.z - _last_pos_chk.z).length()
			_last_pos_chk = global_position
			_stuck_timer = 0.0
			if moved_d >= 0.45:
				_stuck_strikes = 0
			elif moved_d < 0.34:
				_stuck_strikes += 1
				_probe_traversal_obstacles(dir, spd)
				if velocity.y <= 0.25:
					var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
					var o_s: Vector3 = global_position + Vector3.UP * 0.75
					var left_dir: Vector3 = dir.rotated(Vector3.UP, 1.35).normalized()
					var right_dir: Vector3 = dir.rotated(Vector3.UP, -1.35).normalized()
					var ql_s: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(o_s, o_s + left_dir * 1.8)
					var qr_s: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(o_s, o_s + right_dir * 1.8)
					ql_s.collision_mask = 1
					qr_s.collision_mask = 1
					ql_s.exclude = [get_rid()]
					qr_s.exclude = [get_rid()]
					var hl_s: Dictionary = space.intersect_ray(ql_s)
					var hr_s: Dictionary = space.intersect_ray(qr_s)
					var d_left: float = 1.8 if hl_s.is_empty() else o_s.distance_to(hl_s.get("position", o_s) as Vector3)
					var d_right: float = 1.8 if hr_s.is_empty() else o_s.distance_to(hr_s.get("position", o_s) as Vector3)
					var open_side: Vector3 = left_dir if d_left >= d_right else right_dir
					_strafe_dir = 1.0 if d_left >= d_right else -1.0
					if _stuck_strikes == 1:
						_unstick_dir = open_side
						_unstick_timer = 0.45
					elif _stuck_strikes == 2:
						_unstick_dir = (-dir * 0.42 + open_side * 0.90).normalized()
						_unstick_timer = 0.55
					else:
						_force_replan_goal()
						return
					_nav_refresh_timer = 0.0
	else:
		velocity.x = move_toward(velocity.x, 0.0, accel_rate * delta)
		velocity.z = move_toward(velocity.z, 0.0, accel_rate * delta)
		_stuck_timer = 0.0
		_last_pos_chk = global_position

func _has_friendly_bomb_carrier(mm: MatchManager) -> bool:
	if not is_instance_valid(mm) or mm.bomb_planted or mm.bomb_dropped:
		return false
	if not is_instance_valid(mm.bomb_carrier) or mm.bomb_carrier == self or not (mm.bomb_carrier is Node3D):
		return false
	var carrier_node: Node3D = mm.bomb_carrier as Node3D
	var carrier_team: Variant = carrier_node.get("team")
	return carrier_team != null and int(carrier_team) == team

func assign_tactical_order(site_key: String, lock_duration: float = 26.0, rally_pos: Vector3 = Vector3.INF) -> void:
	assigned_site = site_key
	_order_lock_timer = maxf(lock_duration, 0.0)
	_roam_goal_valid = false
	_roam_site_visits = 0
	_roam_hold_timer = 0.0
	_roam_travel_timer = 0.0
	_roam_last_site = site_key
	_nav_refresh_timer = 0.0
	if rally_pos.is_finite():
		var off: Vector3 = compute_tactical_ring_offset(squad_slot, true) * 0.65
		var target_rally: Vector3 = rally_pos + off
		if is_inside_tree() and get_world_3d() != null:
			var nav_map: RID = get_world_3d().navigation_map
			if nav_map.is_valid() and NavigationServer3D.map_get_iteration_id(nav_map) > 0:
				var snapped: Vector3 = NavigationServer3D.map_get_closest_point(nav_map, target_rally)
				if absf(snapped.y - rally_pos.y) <= 2.2:
					target_rally = snapped
		_rally_goal = target_rally
		_rally_timer = 14.0
	else:
		_rally_timer = 0.0

func _build_reachable_roam_goal(map: MapBuilder, is_attacker: bool, wide_roam: bool) -> Vector3:
	var sites: Dictionary = map.get_bombsite_positions()
	var sk: String = assigned_site if sites.has(assigned_site) else (str(sites.keys()[0]) if not sites.is_empty() else "")
	var map_center := Vector3(map.map_bounds.get_center().x, global_position.y, map.map_bounds.get_center().y)
	var enemy_spawns: Array[Vector3] = map.bravo_spawns if team == 0 else map.alpha_spawns
	var enemy_center: Vector3 = map_center
	if not enemy_spawns.is_empty():
		var acc := Vector3.ZERO
		for sp in enemy_spawns:
			acc += sp
		enemy_center = acc / float(enemy_spawns.size())
	var site_pt: Vector3 = (sites.get(sk, map_center) as Vector3) if not sk.is_empty() else map_center
	var other_site_pt: Vector3 = site_pt
	for raw_key in sites.keys():
		if str(raw_key) != sk:
			other_site_pt = sites[raw_key] as Vector3
			break
	var mid_approach: Vector3 = site_pt.lerp(enemy_center, 0.40)

	var bases: Array[Vector3] = []
	if wide_roam:
		bases.append(enemy_center)
		bases.append(map_center)
		for raw_s in sites.values():
			bases.append(raw_s as Vector3)
		for sp in enemy_spawns:
			bases.append(sp)
	else:
		bases.append(site_pt)
		bases.append(mid_approach)
		if is_attacker:
			if _roam_site_visits >= 2:
				if other_site_pt.distance_to(site_pt) > 4.0:
					bases.append(other_site_pt)
				bases.append(enemy_center)
		else:
			if _round_live_time >= 18.0 and _roam_site_visits >= 2 and _order_lock_timer <= 0.0:
				bases.append(map_center)
				if other_site_pt.distance_to(site_pt) > 4.0:
					bases.append(other_site_pt)
				bases.append(enemy_center)
	if bases.is_empty():
		bases.append(map_center)

	var nav_map: RID = RID()
	var nav_ready: bool = false
	if is_inside_tree() and get_world_3d() != null:
		nav_map = get_world_3d().navigation_map
		nav_ready = nav_map.is_valid() and NavigationServer3D.map_get_iteration_id(nav_map) > 0
	var inner_bounds: Rect2 = map.map_bounds.grow(-1.0)
	var has_bounds: bool = inner_bounds.size.x > 2.0 and inner_bounds.size.y > 2.0

	for attempt in range(10):
		var cand_phase: int = _roam_phase + attempt
		var anchor_base: Vector3 = bases[posmod(cand_phase + squad_slot, bases.size())]
		var off: Vector3 = compute_patrol_anchor_offset(squad_slot, cand_phase, wide_roam)
		var raw: Vector3 = anchor_base + off
		if has_bounds:
			raw.x = clampf(raw.x, inner_bounds.position.x, inner_bounds.position.x + inner_bounds.size.x)
			raw.z = clampf(raw.z, inner_bounds.position.y, inner_bounds.position.y + inner_bounds.size.y)
		var snapped: Vector3 = raw
		if nav_ready:
			snapped = NavigationServer3D.map_get_closest_point(nav_map, raw)
			if not NavigationServer3D.map_get_closest_point_owner(nav_map, snapped).is_valid():
				continue
			if Vector2(snapped.x - raw.x, snapped.z - raw.z).length() > 4.5:
				continue
			var path: PackedVector3Array = NavigationServer3D.map_get_path(nav_map, global_position, snapped, true)
			if path.is_empty() or path[path.size() - 1].distance_to(snapped) > 1.8:
				continue
		if snapped.distance_to(global_position) < 3.0:
			continue
		if _roam_goal_valid and snapped.distance_to(_roam_goal) < 3.0:
			continue
		_roam_phase = cand_phase
		return snapped

	_roam_phase += 1
	return NavigationServer3D.map_get_closest_point(nav_map, site_pt) if nav_ready else site_pt

func _get_active_roam_goal(mm: MatchManager, map: MapBuilder, is_attacker: bool, wide_roam: bool, delta: float) -> Vector3:
	if _roam_last_site != assigned_site:
		_roam_last_site = assigned_site
		_roam_site_visits = 0
		_roam_goal_valid = false
		_roam_hold_timer = 0.0
		_roam_travel_timer = 0.0
	if not _roam_goal_valid:
		_roam_goal = _build_reachable_roam_goal(map, is_attacker, wide_roam)
		_roam_goal_valid = true
		_roam_hold_timer = 0.0
		_roam_travel_timer = 0.0
		_nav_refresh_timer = 0.0
		return _roam_goal

	var arrival_r: float = 2.2 if wide_roam else 1.8
	var goal_xz: float = Vector2(_roam_goal.x - global_position.x, _roam_goal.z - global_position.z).length()
	var same_floor: bool = absf(_roam_goal.y - global_position.y) <= 2.2
	if goal_xz <= arrival_r and same_floor:
		_roam_travel_timer = 0.0
		if wide_roam:
			_roam_site_visits += 1
			_roam_phase += 1
			_roam_goal = _build_reachable_roam_goal(map, is_attacker, true)
			_nav_refresh_timer = 0.0
		else:
			if _roam_hold_timer <= 0.0:
				_roam_hold_timer = randf_range(1.4, 2.5)
			else:
				_roam_hold_timer -= delta
				if _roam_hold_timer <= 0.0:
					_roam_site_visits += 1
					if is_attacker and _order_lock_timer <= 0.0 and _roam_site_visits >= 2 and is_instance_valid(mm) and mm.bomb_carrier == mm.player and is_instance_valid(mm.player):
						var sites: Dictionary = map.get_bombsite_positions()
						if sites.size() >= 2:
							var carrier_site: String = select_nearest_site(sites, mm.player.global_position, assigned_site)
							if not carrier_site.is_empty() and carrier_site != assigned_site:
								assigned_site = carrier_site
								_roam_last_site = carrier_site
								_roam_site_visits = 0
					_roam_phase += 1
					_roam_goal = _build_reachable_roam_goal(map, is_attacker, false)
					_nav_refresh_timer = 0.0
	else:
		_roam_hold_timer = 0.0
		_roam_travel_timer += delta
		var travel_cap: float = 7.5 if wide_roam else 9.0
		if _roam_travel_timer >= travel_cap:
			_roam_travel_timer = 0.0
			_roam_phase += 1
			_roam_goal = _build_reachable_roam_goal(map, is_attacker, wide_roam)
			_nav_refresh_timer = 0.0
	return _roam_goal

func _update_tactical_scan(delta: float, look_ref: Vector3) -> void:
	_scan_timer -= delta
	if _scan_timer <= 0.0:
		_scan_timer = randf_range(1.1, 1.8)
		var roll: int = posmod(int(Time.get_ticks_msec() / 400) + squad_slot + _roam_phase, 3)
		_scan_yaw_offset = 0.0 if roll == 0 else (0.80 if roll == 1 else -0.80)
	var to_ref: Vector3 = look_ref - global_position
	to_ref.y = 0.0
	if to_ref.length_squared() < 0.04:
		to_ref = -global_basis.z
		to_ref.y = 0.0
	if to_ref.length_squared() > 0.001:
		var scan_dir: Vector3 = to_ref.normalized().rotated(Vector3.UP, _scan_yaw_offset)
		_turn_toward(global_position + scan_dir * 4.0, 5.2, delta)

func _get_objective_pos(mm: MatchManager, delta: float = 0.0) -> Vector3:
	var map: MapBuilder = get_tree().get_first_node_in_group("tactical_map") as MapBuilder
	if not is_instance_valid(map):
		return global_position
	var is_defuse_mode: bool = is_instance_valid(mm) and (mm.mode == "5v5" or mm.mode == "2v2") and map.has_bombsites
	if not is_defuse_mode:
		return _get_active_roam_goal(mm, map, false, true, delta)

	var sites: Dictionary = map.get_bombsite_positions()
	if mm.bomb_planted:
		if team == mm.attacking_team:
			if mm.defusing:
				var pusher: CombatBot = self
				var best_pd: float = global_position.distance_to(mm.bomb_pos)
				for b in mm.bots:
					if is_instance_valid(b) and b.is_alive() and b.team == team:
						var bd: float = b.global_position.distance_to(mm.bomb_pos)
						if bd < best_pd:
							best_pd = bd
							pusher = b
				if pusher == self:
					return mm.bomb_pos
			return _get_post_plant_anchor(mm.bomb_pos, true, delta)
		else:
			if (not mm.defusing) and _pick_designated_defuser(mm) == self:
				return mm.bomb_pos
			return _get_post_plant_anchor(mm.bomb_pos, false, delta)

	if _rally_timer > 0.0:
		if global_position.distance_to(_rally_goal) <= 2.2:
			_rally_timer = 0.0
		else:
			return _rally_goal

	if mm.bomb_dropped and team == mm.attacking_team:
		var best_bot: CombatBot = self
		var best_d: float = global_position.distance_to(mm.dropped_bomb_pos)
		for b in mm.bots:
			if is_instance_valid(b) and b.is_alive() and b.team == team:
				var bd: float = b.global_position.distance_to(mm.dropped_bomb_pos)
				if bd < best_d:
					best_d = bd
					best_bot = b
		if best_bot == self:
			return mm.dropped_bomb_pos

	if mm.bomb_carrier != self and not _has_friendly_bomb_carrier(mm):
		if _scavenge_check_timer <= 0.0:
			var dw_scav: DroppedWeapon = _find_upgrade_weapon()
			if dw_scav != null and global_position.distance_to(dw_scav.global_position) <= 11.5 and absf(dw_scav.global_position.y - global_position.y) <= 1.8:
				_cached_scavenge_pos = dw_scav.global_position
				_has_cached_scavenge = true
			else:
				_has_cached_scavenge = false
		if _has_cached_scavenge:
			return _cached_scavenge_pos

	if sites.is_empty():
		return _get_active_roam_goal(mm, map, team == mm.attacking_team, true, delta)

	var sk: String = assigned_site if sites.has(assigned_site) else str(sites.keys()[0])
	var site_pt: Vector3 = sites.get(sk, Vector3.ZERO) as Vector3
	if team == mm.attacking_team:
		if mm.bomb_carrier == self:
			return site_pt
		if not mm.bomb_planted and not mm.bomb_dropped and is_instance_valid(mm.bomb_carrier) and mm.bomb_carrier != self:
			var carrier: Node3D = mm.bomb_carrier as Node3D
			var carrier_team: Variant = carrier.get("team")
			if carrier_team != null and int(carrier_team) == team:
				var carrier_is_player: bool = (carrier == mm.player) or not (carrier is CombatBot)
				var carrier_slot: int = (carrier as CombatBot).squad_slot if carrier is CombatBot else -1
				var carrier_site: String = (carrier as CombatBot).assigned_site if carrier is CombatBot else select_nearest_site(sites, carrier.global_position, sk)
				var carrier_site_pt: Vector3 = sites.get(carrier_site, site_pt) as Vector3
				var dist_to_site: float = carrier.global_position.distance_to(carrier_site_pt)
				if should_follow_bomb_carrier(carrier_is_player, squad_slot, carrier_slot, assigned_site, carrier_site, dist_to_site):
					_support_goal_timer -= delta
					if _support_goal_timer <= 0.0 or not _has_cached_support:
						_support_goal_timer = 0.35
						var route_forward: Vector3 = carrier_site_pt - carrier.global_position
						var support_goal: Vector3 = carrier.global_position + compute_carrier_support_offset(squad_slot, route_forward)
						var nav_map: RID = get_world_3d().navigation_map
						if nav_map.is_valid() and NavigationServer3D.map_get_iteration_id(nav_map) > 0:
							var snapped_support: Vector3 = NavigationServer3D.map_get_closest_point(nav_map, support_goal)
							if support_goal.distance_to(snapped_support) <= 2.5 and absf(snapped_support.y - carrier.global_position.y) <= 1.8:
								support_goal = snapped_support
						_cached_support_goal = support_goal
						_has_cached_support = true
					return _cached_support_goal
		return _get_active_roam_goal(mm, map, true, false, delta)

	return _get_active_roam_goal(mm, map, false, false, delta)

func _handle_bomb_objective(mm: MatchManager) -> void:
	if not is_instance_valid(mm) or (mm.mode != "5v5" and mm.mode != "2v2"):
		return
	if team != mm.attacking_team and mm.bomb_planted and not _is_defusing and not mm.defusing:
		if global_position.distance_to(mm.bomb_pos) < 3.4 and has_enough_defuse_time(mm.bomb_timer):
			var allow_defuse: bool = (_pick_designated_defuser(mm) == self)
			if not allow_defuse:
				allow_defuse = true
				for b in mm.bots:
					if is_instance_valid(b) and b != self and b.is_alive() and b.team == team:
						if b.global_position.distance_to(mm.bomb_pos) < 4.5:
							allow_defuse = false
							break
			if allow_defuse:
				_is_defusing = mm.begin_defuse(team, has_defuse_kit, self)

func _find_target() -> Node3D:
	var best: Node3D = null
	var best_score: float = INF
	var mm := get_tree().get_first_node_in_group("match_manager") as MatchManager
	var forward: Vector3 = -global_basis.z
	forward.y = 0.0
	forward = forward.normalized()
	for c in get_tree().get_nodes_in_group("combatants"):
		if not is_instance_valid(c) or c == self or not (c is Node3D):
			continue
		if c.get("team") == null or int(c.team) == team:
			continue
		if not c.has_method("is_alive") or not c.is_alive():
			continue
		var candidate: Node3D = c as Node3D
		var d: float = global_position.distance_to(candidate.global_position)
		if d >= 48.0 or not _is_in_vision_cone(candidate.global_position, d, candidate) or not _has_los(candidate):
			continue
		var to_target: Vector3 = candidate.global_position - global_position
		to_target.y = 0.0
		var alignment: float = forward.dot(to_target.normalized()) if to_target.length_squared() > 0.001 else 1.0
		var carries_bomb: bool = is_instance_valid(mm) and mm.bomb_carrier == candidate
		var is_objective_actor: bool = carries_bomb or (candidate.get("_is_defusing") == true) or (candidate.get("_defusing") == true) or (candidate.get("_planting") == true)
		var focus_count: int = 0
		if is_instance_valid(mm):
			for ally in mm.bots:
				if is_instance_valid(ally) and ally != self and ally.team == team and ally._target == candidate:
					focus_count += 1
					if focus_count >= 2:
						break
		var score: float = compute_target_score(d, alignment, candidate == _target, is_objective_actor, focus_count)
		if score < best_score:
			best_score = score
			best = candidate
	return best

func _pick_combat_cover(enemy_pos: Vector3) -> void:
	_clear_combat_cover()
	if not is_inside_tree() or get_world_3d() == null:
		return
	var nav_map: RID = get_world_3d().navigation_map
	if not nav_map.is_valid() or NavigationServer3D.map_get_iteration_id(nav_map) <= 0:
		return
	var away: Vector3 = global_position - enemy_pos
	away.y = 0.0
	if away.length_squared() < 0.01:
		return
	away = away.normalized()
	var angles: Array[float] = [0.0, -0.65, 0.65, -1.25, 1.25, PI]
	var radii: Array[float] = [3.2, 5.4]
	var best_score: float = INF
	var best_goal: Vector3 = Vector3.ZERO
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	for radius in radii:
		for angle in angles:
			var raw: Vector3 = global_position + away.rotated(Vector3.UP, angle) * radius
			var snapped: Vector3 = NavigationServer3D.map_get_closest_point(nav_map, raw)
			if raw.distance_to(snapped) > 1.25 or absf(snapped.y - global_position.y) > 1.8:
				continue
			var travel_distance: float = global_position.distance_to(snapped)
			if travel_distance < 2.2 or travel_distance > 7.0:
				continue
			# A candidate counts as cover only when world geometry blocks the enemy's eye ray.
			var q := PhysicsRayQueryParameters3D.create(enemy_pos + Vector3.UP * 1.40, snapped + Vector3.UP * 1.15)
			q.collision_mask = 1
			q.exclude = [get_rid()]
			if space.intersect_ray(q).is_empty():
				continue
			var score: float = travel_distance + absf(angle) * 0.32
			if score < best_score:
				best_score = score
				best_goal = snapped
			if travel_distance <= 4.0:
				break
		if best_score < INF and global_position.distance_to(best_goal) <= 4.0:
			break
	if best_score < INF:
		_cover_goal = best_goal
		_cover_goal_valid = true
		_cover_arrived = false
		_cover_phase = COVER_APPROACH
		_cover_phase_timer = 0.0
		_cover_peek_goal = Vector3.ZERO
		_cover_peek_goal_valid = false
		_cover_hold_timer = 0.0
		_cover_travel_timer = 0.0

func _clear_combat_cover() -> void:
	_cover_goal_valid = false
	_cover_arrived = false
	_cover_peek_goal_valid = false
	_cover_peek_goal = Vector3.ZERO
	_cover_phase = COVER_APPROACH
	_cover_phase_timer = 0.0
	_cover_hold_timer = 0.0
	_cover_travel_timer = 0.0

func _build_combat_peek_goal(enemy_pos: Vector3) -> bool:
	if not _cover_goal_valid or not is_inside_tree() or get_world_3d() == null:
		return false
	var to_enemy: Vector3 = enemy_pos - _cover_goal
	to_enemy.y = 0.0
	if to_enemy.length_squared() < 0.01:
		return false
	to_enemy = to_enemy.normalized()
	var nav_map: RID = get_world_3d().navigation_map
	if not nav_map.is_valid() or NavigationServer3D.map_get_iteration_id(nav_map) <= 0:
		return false
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var best_score: float = INF
	var best_goal: Vector3 = Vector3.ZERO
	var preferred_side: float = -1.0 if posmod(squad_slot, 2) == 0 else 1.0
	for side_variant in [-preferred_side, preferred_side]:
		var side: float = float(side_variant)
		for radius_variant in [1.25, 1.7, 2.1]:
			var peek_radius: float = float(radius_variant)
			var raw: Vector3 = _cover_goal + compute_cover_peek_offset(to_enemy, side, peek_radius)
			var snapped: Vector3 = NavigationServer3D.map_get_closest_point(nav_map, raw)
			var cover_distance: float = Vector2(snapped.x - _cover_goal.x, snapped.z - _cover_goal.z).length()
			if raw.distance_to(snapped) > 1.1 or absf(snapped.y - _cover_goal.y) > 1.4 or cover_distance < 0.85 or cover_distance > 2.8:
				continue
			var sight_query := PhysicsRayQueryParameters3D.create(enemy_pos + Vector3.UP * 1.35, snapped + Vector3.UP * 1.25)
			sight_query.collision_mask = 1
			sight_query.exclude = [get_rid()]
			if not space.intersect_ray(sight_query).is_empty():
				continue
			var score: float = cover_distance + absf(side - preferred_side) * 0.28
			if score < best_score:
				best_score = score
				best_goal = snapped
	if best_score >= INF:
		return false
	_cover_peek_goal = best_goal
	_cover_peek_goal_valid = true
	return true

func _tick_combat_cover(enemy_pos: Vector3, has_enemy_los: bool, has_enemy_memory: bool, move_speed: float, delta: float) -> bool:
	if not _cover_goal_valid:
		return false
	if not has_enemy_los and not has_enemy_memory:
		if _cover_phase == COVER_HOLD:
			_clear_combat_cover()
			return false
		if _cover_phase == COVER_PEEK_MOVE or _cover_phase == COVER_PEEK_HOLD:
			_cover_phase = COVER_RETURN

	match _cover_phase:
		COVER_APPROACH:
			var cover_distance: float = Vector2(_cover_goal.x - global_position.x, _cover_goal.z - global_position.z).length()
			if cover_distance > 1.35:
				_combat_crouch = false
				_move_toward_point(_cover_goal, move_speed * 0.92, delta)
			else:
				_cover_arrived = true
				_cover_phase = COVER_HOLD
				_cover_phase_timer = randf_range(0.9, 1.35)
				_cover_hold_timer = 0.0
				_combat_crouch = true
				velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
				velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
			return true
		COVER_HOLD:
			_cover_phase_timer = maxf(_cover_phase_timer - delta, 0.0)
			_cover_hold_timer += delta
			if _cover_hold_timer >= 2.0:
				_clear_combat_cover()
				_cover_retry_timer = 2.4
				_combat_crouch = false
				return false
			if should_start_cover_peek(_cover_phase_timer, has_enemy_memory):
				if _build_combat_peek_goal(enemy_pos):
					_cover_phase = COVER_PEEK_MOVE
					_cover_hold_timer = 0.0
					_combat_crouch = false
					_move_toward_point(_cover_peek_goal, move_speed * 0.90, delta)
				else:
					_clear_combat_cover()
					_cover_retry_timer = 2.4
					_combat_crouch = false
					return false
			else:
				_combat_crouch = true
				velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
				velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
			return true
		COVER_PEEK_MOVE:
			var peek_distance: float = Vector2(_cover_peek_goal.x - global_position.x, _cover_peek_goal.z - global_position.z).length()
			if peek_distance > 1.05:
				_combat_crouch = false
				_move_toward_point(_cover_peek_goal, move_speed * 0.90, delta)
			else:
				_cover_phase = COVER_PEEK_HOLD
				_cover_phase_timer = randf_range(0.85, 1.25)
				_retarget_timer = 0.0
				_combat_crouch = false
				velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
				velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
			return true
		COVER_PEEK_HOLD:
			_combat_crouch = has_enemy_los
			velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
			_cover_phase_timer = maxf(_cover_phase_timer - delta, 0.0)
			if _cover_phase_timer <= 0.0:
				_cover_phase = COVER_RETURN
			return true
		COVER_RETURN:
			var return_distance: float = Vector2(_cover_goal.x - global_position.x, _cover_goal.z - global_position.z).length()
			if return_distance > 1.35:
				_combat_crouch = false
				_move_toward_point(_cover_goal, move_speed * 0.92, delta)
			else:
				_cover_phase = COVER_HOLD
				_cover_phase_timer = randf_range(0.85, 1.25)
				_cover_hold_timer = 0.0
				_cover_peek_goal_valid = false
				_cover_arrived = true
				_combat_crouch = true
				velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
				velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
			return true
	return false

static func segment_intersects_smoke(from_p: Vector3, to_p: Vector3, center: Vector3, radius: float) -> bool:
	var segment: Vector3 = to_p - from_p
	var length_sq: float = segment.length_squared()
	if length_sq <= 0.001:
		return from_p.distance_to(center) < maxf(radius, 0.0)
	var t: float = clampf((center - from_p).dot(segment) / length_sq, 0.0, 1.0)
	return center.distance_to(from_p + segment * t) < maxf(radius, 0.0)

func _has_los(target: Node3D) -> bool:
	var eye_h: float = 1.45 - 0.42 * _crouch_blend
	var from_p: Vector3 = global_position + Vector3.UP * eye_h
	var tgt_hs_h: float = float(target.get_headshot_height()) if target.has_method("get_headshot_height") else 1.36
	var torso_p: Vector3 = target.global_position + Vector3.UP * (tgt_hs_h * 0.84)
	var head_p: Vector3 = target.global_position + Vector3.UP * maxf(tgt_hs_h - 0.04, 0.75)
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	# Görüş hattı aktif duman bulutlarının içinden geçemez.
	var smoke_nodes: Array[Node] = get_tree().get_nodes_in_group("smoke_clouds")
	for aim_pt in [torso_p, head_p]:
		var blocked_by_smoke: bool = false
		for sc in smoke_nodes:
			if not is_instance_valid(sc) or not (sc is Node3D):
				continue
			if float(sc.get_meta("opacity", 1.0)) < 0.35:
				continue
			var center: Vector3 = (sc as Node3D).global_position + Vector3.UP * float(sc.get_meta("center_y_offset", 1.65))
			var radius: float = float(sc.get_meta("radius", 4.6))
			if segment_intersects_smoke(from_p, aim_pt, center, radius):
				blocked_by_smoke = true
				break
		if blocked_by_smoke:
			continue
		var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from_p, aim_pt)
		q.collision_mask = 1
		q.exclude = [get_rid()]
		if space.intersect_ray(q).is_empty():
			return true
	return false

func _throw_tactical_grenade(target_pos: Vector3) -> void:
	var g := GrenadeEntity.new()
	var start_p: Vector3 = global_position + Vector3.UP * 1.45 - global_basis.z * 0.5
	var to_t: Vector3 = target_pos - start_p
	var target_distance: float = Vector2(to_t.x, to_t.z).length()
	var d: float = clampf(to_t.length(), 8.0, 22.0)
	# Set grenade kind before add_child so GrenadeEntity._ready sees the selected tactic.
	g.kind = choose_tactical_grenade(target_distance)
	g.owner_actor = self
	g.owner_team = team
	get_tree().current_scene.add_child(g)
	g.global_position = start_p
	g.linear_velocity = to_t.normalized() * (d * 0.72) + Vector3.UP * 4.2
	AudioManager.play_3d("grenade_pin", start_p, -6.0, 0.06, 26.0)

func _fire_at_target(target: Node3D, dist: float, diff: int) -> void:
	if weapon_id == "knife":
		_shot_timer = 0.58 if diff == 0 else (0.46 if diff == 1 else 0.36)
		if dist <= 2.45 and is_instance_valid(target) and target.has_method("apply_damage"):
			AudioManager.play_3d("knife_swing", global_position + Vector3.UP * 1.2, -4.0, 0.08, 22.0)
			AudioManager.play_3d("knife_hit", target.global_position + Vector3.UP * 1.1, -2.5, 0.06, 22.0)
			target.apply_damage(55, team, self, false, "knife")
		return
	var w: Dictionary = WeaponDB.get_weapon(weapon_id)
	var base_int: float = float(w.get("fire_rate", 0.14))
	_shot_timer = maxf(base_int * (2.6 if diff == 0 else (1.75 if diff == 1 else 1.25)), 0.14)
	if _burst_left <= 0:
		_burst_left = 3
		_shot_timer += (0.55 if diff == 0 else (0.32 if diff == 1 else 0.18))
	_burst_left -= 1

	var nearest_ally_distance: float = INF
	var mm_grenade: MatchManager = get_tree().get_first_node_in_group("match_manager") as MatchManager
	if is_instance_valid(mm_grenade):
		for ally in mm_grenade.bots:
			if is_instance_valid(ally) and ally != self and ally.is_alive() and ally.team == team:
				nearest_ally_distance = minf(nearest_ally_distance, ally.global_position.distance_to(target.global_position))
	if _has_nade and should_throw_tactical_grenade(diff, dist, randf(), nearest_ally_distance, true):
		_has_nade = false
		_throw_tactical_grenade(target.global_position)
		_shot_timer = 0.85
		return

	_shot_recoil = minf(_shot_recoil + 0.72, 1.0)
	var muzzle: Vector3 = global_position + Vector3.UP * (1.24 - 0.32 * _crouch_blend) - global_basis.z * 0.72
	var tgt_hs_h: float = float(target.get_headshot_height()) if target.has_method("get_headshot_height") else 1.36
	var aim_h: float = clampf(tgt_hs_h * randf_range(0.68, 1.02), 0.55, tgt_hs_h + 0.03)
	var aim_pt: Vector3 = target.global_position + Vector3.UP * aim_h
	var move_speed: float = Vector2(velocity.x, velocity.z).length()
	var spread: float = compute_bot_shot_spread(diff, dist, move_speed, _crouch_blend)
	var aim_dir: Vector3 = (aim_pt - muzzle).normalized()
	# Apply recoil in the target-relative plane, not world X/Y/Z. This keeps
	# the shot cone consistent regardless of which direction the bot is facing.
	var right: Vector3 = aim_dir.cross(Vector3.UP)
	if right.length_squared() < 0.001:
		right = Vector3.RIGHT
	else:
		right = right.normalized()
	var up: Vector3 = right.cross(aim_dir).normalized()
	var shot_dir: Vector3 = (aim_dir + right * randf_range(-spread, spread) + up * randf_range(-spread * 0.7, spread * 0.7)).normalized()
	var dest: Vector3 = muzzle + shot_dir * 55.0

	if is_instance_valid(_muzzle_flash):
		_muzzle_flash.visible = true
		_muzzle_flash.scale = Vector3.ONE * randf_range(0.85, 1.25)
		_flash_timer = 0.045
	AudioManager.play_3d(str(w.get("sfx", "ak47")), muzzle, -4.5, 0.06, 56.0)
	if is_instance_valid(mm_grenade):
		var is_suppressed: bool = bool(w.get("suppressed", false))
		var snd_r: float = 18.0 if is_suppressed else 36.0
		mm_grenade.broadcast_sound(muzzle, snd_r, team, self)
		if not is_suppressed:
			mark_spotted(1.75)
			_radar_fire_ping_timer = 0.65

	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(muzzle, dest)
	q.collision_mask = 1 | 2
	q.exclude = [get_rid()]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
	var fx := get_tree().get_first_node_in_group("fx_pool") as FXPool
	if hit.is_empty():
		if is_instance_valid(fx):
			fx.spawn_tracer(muzzle, dest)
		return
	var hpos: Vector3 = hit.get("position", dest)
	var hnrm: Vector3 = hit.get("normal", Vector3.UP)
	if is_instance_valid(fx):
		fx.spawn_tracer(muzzle, hpos)
	var col_node := hit.get("collider") as Node
	if is_instance_valid(col_node) and col_node.has_method("apply_damage"):
		var dmg := mini(int(w.get("damage", 24)), 24 if diff == 0 else 32)
		var target_hs_h: float = float(col_node.get_headshot_height()) if col_node.has_method("get_headshot_height") else 1.38
		var is_hs: bool = (col_node as Node3D).to_local(hpos).y >= target_hs_h and diff == 2 and randf() < 0.22
		col_node.apply_damage(dmg * (2 if is_hs else 1), team, self, is_hs, weapon_id)
		if is_instance_valid(fx):
			fx.spawn_impact_sparks(hpos, hnrm, true, is_hs)
	else:
		var surf: String = FXPool.detect_surface(col_node)
		if is_instance_valid(fx):
			fx.spawn_bullet_hole(hpos, hnrm)
			fx.spawn_impact_sparks(hpos, hnrm, false, false, surf)
		AudioManager.play_surface_impact(hpos, surf)

func grant_spawn_protection(seconds: float = 1.2) -> void:
	_spawn_protection_timer = maxf(_spawn_protection_timer, clampf(seconds, 0.0, 2.5))

func apply_damage(amount: int, attacker_team: int = -1, attacker: Node = null, is_headshot: bool = false, w_id: String = "ak47", hit_tags: Array[String] = []) -> void:
	if amount <= 0 or not _alive or attacker_team == team or _spawn_protection_timer > 0.0:
		return
	if hs_only_target and not is_headshot:
		if is_inside_tree():
			AudioManager.play_3d("impact_metal", global_position + Vector3.UP * 1.1, -9.0, 0.05, 18.0)
		return
	mark_spotted(2.5)
	var fall_back: bool = true
	_flinch_dir_x = randf_range(-0.6, 0.6)
	if is_instance_valid(attacker) and attacker is Node3D:
		var att_n := attacker as Node3D
		var to_att: Vector3 = att_n.global_position - global_position
		if to_att.length_squared() > 0.1:
			var att_norm: Vector3 = to_att.normalized()
			fall_back = (-global_basis.z).dot(att_norm) >= -0.15
			var loc_att: Vector3 = global_basis.inverse() * att_norm
			_flinch_dir_x = clampf(loc_att.x, -1.0, 1.0)
		_alert_pos = att_n.global_position
		_alert_target = att_n
		_alert_timer = 3.5
		if not _is_defusing:
			_target = att_n
			_retarget_timer = 0.25
	var dmg_res: Vector2i = WeaponDB.calc_armored_damage(amount, armor, has_helmet, is_headshot, w_id)
	var incoming: int = dmg_res.x
	armor = maxi(armor - dmg_res.y, 0)
	health = maxi(health - incoming, 0)
	var mm_dmg := get_tree().get_first_node_in_group("match_manager") as MatchManager
	if is_instance_valid(mm_dmg):
		mm_dmg.record_damage(attacker, self, incoming)
	if health > 0:
		_flinch_impulse = 1.0 if is_headshot else 0.62
		if is_instance_valid(_visual_root):
			if is_instance_valid(_flinch_tween):
				_flinch_tween.kill()
			_visual_root.rotation.x = deg_to_rad(-7.0 if is_headshot else -3.5)
			_flinch_tween = create_tween().set_ease(Tween.EASE_OUT)
			_flinch_tween.tween_property(_visual_root, "rotation:x", 0.0, 0.16)
	if health == 0:
		_alive = false
		collision_layer = 0
		velocity = Vector3.ZERO
		if is_instance_valid(_muzzle_flash):
			_muzzle_flash.visible = false
		if is_instance_valid(_weapon_node):
			_weapon_node.visible = false
		var mm := get_tree().get_first_node_in_group("match_manager") as MatchManager
		if _is_defusing:
			_is_defusing = false
			if is_instance_valid(mm):
				mm.cancel_defuse(team)
		if is_instance_valid(_flinch_tween):
			_flinch_tween.kill()
		if is_instance_valid(_anim_player):
			_anim_player.stop()
			_cur_anim = ""
		if is_instance_valid(_skeleton):
			_skeleton.reset_bone_poses()
			if _bone_ids.has("Hips"):
				_skeleton.set_bone_pose_position(int(_bone_ids["Hips"]), _hips_rest_pos + Vector3(0.0, -0.06, 0.0))
			var slump_sign: float = -1.0 if fall_back else 1.0
			_pose_bone("Spine02", Quaternion(Vector3.RIGHT, deg_to_rad(10.0 * slump_sign)))
			_pose_bone("Spine01", Quaternion(Vector3.RIGHT, deg_to_rad(12.0 * slump_sign)))
			_pose_bone("Spine", Quaternion(Vector3.UP, deg_to_rad(randf_range(-16.0, 16.0))))
			_aim_arm_chain("RightArm", "RightForeArm", Vector3(-0.78, -0.45, 0.42), Vector3(-0.52, -0.22, 0.82))
			_aim_arm_chain("LeftArm", "LeftForeArm", Vector3(0.74, -0.48, 0.46), Vector3(0.46, -0.24, 0.86))
			_aim_arm_chain("LeftUpLeg", "LeftLeg", Vector3(0.22, -0.84, 0.48), Vector3(0.14, -0.82, -0.54))
			_aim_arm_chain("RightUpLeg", "RightLeg", Vector3(-0.18, -0.92, 0.30), Vector3(-0.12, -0.90, -0.38))
			if _bone_ids.has("Head"):
				_pose_bone("Head", Quaternion(Vector3.UP, deg_to_rad(randf_range(-28.0, 28.0))) * Quaternion(Vector3.RIGHT, deg_to_rad(16.0 * slump_sign)))
		if is_instance_valid(_visual_root):
			if is_instance_valid(_death_tween):
				_death_tween.kill()
			var tgt_rot := Vector3(deg_to_rad(84.0 if fall_back else -86.0), 0.0, deg_to_rad(randf_range(-14.0, 14.0)))
			_death_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
			_death_tween.tween_property(_visual_root, "rotation", tgt_rot, 0.28)
			_death_tween.parallel().tween_property(_visual_root, "position:y", 0.15, 0.28)
		if is_instance_valid(mm):
			if (mm.mode == "5v5" or mm.mode == "2v2") and str(WeaponDB.get_weapon(weapon_id).get("slot", "")) == "primary":
				var dw := DroppedWeapon.new()
				dw.weapon_id = weapon_id
				dw.position = mm.snap_to_floor(global_position) + Vector3(0.0, 0.03, 0.0)
				get_tree().current_scene.add_child(dw)
			mm.on_elimination(attacker, self, is_headshot, w_id, hit_tags)
		bot_died.emit(self)
