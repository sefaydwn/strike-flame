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

static var _shared_char_cache: Dictionary = {}
static var _shared_wpn_cache: Dictionary = {}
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
	floor_snap_length = 0.0
	floor_max_angle = deg_to_rad(55.0)
	max_slides = 4
	safe_margin = 0.015
	_step_params = PhysicsTestMotionParameters3D.new()
	_step_params.exclude_bodies = [get_rid()]
	_step_params.margin = 0.015
	_step_result = PhysicsTestMotionResult3D.new()

	_col_shape = CollisionShape3D.new()
	_cap_shape = CapsuleShape3D.new()
	_cap_shape.radius = 0.36
	_cap_shape.height = 1.76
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

func is_spotted() -> bool:
	return _spotted_timer > 0.0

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
				if d_xz >= 3.2 and d_xz <= 12.0 and separated:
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

func _pick_designated_defuser(mm: MatchManager) -> CombatBot:
	if not is_instance_valid(mm):
		return self
	var best: CombatBot = null
	var best_score: float = 99999.0
	for b in mm.bots:
		if not is_instance_valid(b) or not b.is_alive() or b.team == mm.attacking_team:
			continue
		var d: float = b.global_position.distance_to(mm.bomb_pos)
		var sc: float = d - (8.0 if b.has_defuse_kit else 0.0)
		if best == null or sc < best_score - 0.01 or (absf(sc - best_score) <= 0.01 and b.squad_slot < best.squad_slot):
			best_score = sc
			best = b
	return best if best != null else self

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
	_shot_timer = randf_range(0.55, 1.1)
	_burst_left = 0
	_crouch_blend = 0.0
	_combat_crouch = false
	_crouch_timer = 0.0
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
	_relay_cooldown = 0.0
	_scavenge_check_timer = randf_range(0.2, 0.6)
	_last_pos_chk = spawn_pos
	if is_instance_valid(_cap_shape) and is_instance_valid(_col_shape):
		_cap_shape.height = 1.76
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
	if is_instance_valid(_skeleton):
		_skeleton.reset_bone_poses()
	_equip_weapon_visual(weapon_id)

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
		for bname in ["Hips", "Spine02", "Spine01", "Spine", "neck", "Head", "RightArm", "RightForeArm", "RightHand", "LeftArm", "LeftForeArm", "LeftHand", "LeftUpLeg", "LeftLeg", "LeftFoot", "RightUpLeg", "RightLeg", "RightFoot"]:
			var idx: int = _skeleton.find_bone(bname)
			if idx >= 0:
				_bone_ids[bname] = idx
				_bone_rest_rots[bname] = _skeleton.get_bone_rest(idx).basis.get_rotation_quaternion()
				_bone_global_rest_rots[bname] = _skeleton.get_bone_global_rest(idx).basis.get_rotation_quaternion()
		_cache_arm_dir("RightArm", "RightForeArm")
		_cache_arm_dir("RightForeArm", "RightHand")
		_cache_arm_dir("LeftArm", "LeftForeArm")
		_cache_arm_dir("LeftForeArm", "LeftHand")
		_cache_arm_dir("LeftUpLeg", "LeftLeg")
		_cache_arm_dir("LeftLeg", "LeftFoot")
		_cache_arm_dir("RightUpLeg", "RightLeg")
		_cache_arm_dir("RightLeg", "RightFoot")
		_animate_skeleton(0.0)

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
	# Hide FPS gloved hands & sleeves on third-person bot weapon (keep handguard!)
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var n: String = mi.name.to_lower()
		if (not n.contains("handguard")) and (n.contains("hand") or n.contains("finger") or n.contains("wrist") or n.contains("forearm") or n.contains("thumb") or n.contains("glove") or n.contains("sleeve") or n.contains("knuckle") or n.contains("cuff")):
			mi.visible = false
	inst.position = Vector3(0.08, 1.23, -0.28)
	inst.rotation_degrees = Vector3(0.0, 4.0, 0.0)
	inst.scale = Vector3.ONE * 0.90
	_visual_root.add_child(inst)
	_weapon_node = inst

	if _shared_muzzle_quad == null:
		_shared_muzzle_quad = QuadMesh.new()
		_shared_muzzle_quad.size = Vector2(0.42, 0.42)
	if _shared_muzzle_mat == null:
		_shared_muzzle_mat = StandardMaterial3D.new()
		_shared_muzzle_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_shared_muzzle_mat.albedo_texture = FXPool.get_muzzle_flash_texture()
		_shared_muzzle_mat.albedo_color = Color(1.0, 0.92, 0.78, 0.98)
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
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0 and is_instance_valid(_muzzle_flash):
			_muzzle_flash.visible = false
	if not _alive:
		return
	_animate_skeleton(delta)

func _pose_bone(bname: String, world_delta_q: Quaternion) -> void:
	if not _bone_ids.has(bname):
		return
	var idx: int = int(_bone_ids[bname])
	var rest_q: Quaternion = _bone_rest_rots[bname]
	var g_rest_q: Quaternion = _bone_global_rest_rots[bname]
	var local_q: Quaternion = g_rest_q.inverse() * world_delta_q * g_rest_q
	_skeleton.set_bone_pose_rotation(idx, rest_q * local_q)

func _aim_arm_chain(upper_b: String, fore_b: String, upper_target: Vector3, fore_target: Vector3) -> void:
	if not _arm_rest_dirs.has(upper_b) or not _arm_rest_dirs.has(fore_b):
		return
	var u_rest_dir: Vector3 = _arm_rest_dirs[upper_b]
	var f_rest_dir: Vector3 = _arm_rest_dirs[fore_b]
	var u_delta := Quaternion(u_rest_dir, upper_target.normalized())
	var f_delta := Quaternion(f_rest_dir, fore_target.normalized())
	var f_local_delta: Quaternion = u_delta.inverse() * f_delta
	_pose_bone(upper_b, u_delta)
	_pose_bone(fore_b, f_local_delta)

func _animate_skeleton(delta: float) -> void:
	if not is_instance_valid(_skeleton):
		return
	var hspd: float = Vector2(velocity.x, velocity.z).length()
	_shot_recoil = maxf(_shot_recoil - delta * 6.5, 0.0)
	var want_crouch: bool = _is_defusing or (_combat_crouch and hspd < 1.2)
	_crouch_blend = lerpf(_crouch_blend, 1.0 if want_crouch else 0.0, 1.0 - exp(-10.0 * delta))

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

	if not used_embedded_anim:
		if hspd > 0.25:
			_gait += delta * clampf(hspd * 2.35, 2.6, 11.2)
			var stride_amp: float = clampf(hspd / 4.8, 0.18, 0.62) * (1.0 - _crouch_blend * 0.5)
			for leg_spec in [["LeftUpLeg", "LeftLeg", _gait, 1.0], ["RightUpLeg", "RightLeg", _gait + PI, -1.0]]:
				var phase: float = float(leg_spec[2])
				var sx: float = float(leg_spec[3])
				var swing: float = sin(phase)
				var lift: float = maxf(cos(phase), 0.0)
				var thigh := Vector3(0.04 * sx, -1.0, swing * 0.58 * stride_amp + lift * 0.20 * stride_amp)
				var shin := Vector3(0.03 * sx, -1.0, swing * 0.40 * stride_amp - (lift * 0.72 + maxf(-swing, 0.0) * 0.22) * stride_amp)
				_aim_arm_chain(str(leg_spec[0]), str(leg_spec[1]), thigh, shin)
		else:
			for leg_spec in [["LeftUpLeg", "LeftLeg", 1.0], ["RightUpLeg", "RightLeg", -1.0]]:
				var sx: float = float(leg_spec[2])
				var thigh: Vector3 = Vector3(0.03 * sx, -1.0, 0.0).lerp(Vector3(0.10 * sx, -0.52, 0.85), _crouch_blend)
				var shin: Vector3 = Vector3(0.03 * sx, -1.0, 0.0).lerp(Vector3(0.04 * sx, -0.86, -0.50), _crouch_blend)
				_aim_arm_chain(str(leg_spec[0]), str(leg_spec[1]), thigh, shin)

	if is_instance_valid(_visual_root) and _alive:
		var bob: float = (absf(sin(_gait)) * 0.032 * clampf(hspd / 4.8, 0.0, 0.6)) if (not used_embedded_anim and hspd > 0.25) else 0.0
		var local_velocity: Vector3 = global_basis.inverse() * velocity
		var strafe_lean: float = clampf(-local_velocity.x * 0.018, -0.085, 0.085)
		var forward_lean: float = clampf(-local_velocity.z * 0.010, -0.045, 0.045)
		_visual_root.rotation.z = lerpf(_visual_root.rotation.z, strafe_lean, 1.0 - exp(-9.0 * delta))
		_visual_root.rotation.x = lerpf(_visual_root.rotation.x, forward_lean, 1.0 - exp(-8.0 * delta))
		_visual_root.position.y = -0.34 * _crouch_blend + bob
	if _alive and is_instance_valid(_cap_shape) and is_instance_valid(_col_shape):
		var target_h: float = 1.76 - 0.34 * _crouch_blend
		if absf(_cap_shape.height - target_h) > 0.005:
			_cap_shape.height = target_h
			_col_shape.position.y = target_h * 0.5

	# Layer exact forward tactical rifle-holding pose cleanly onto CS2 SAS / Phoenix arms
	# Skeleton space: +X=Left, -X=Right, +Y=Up, +Z=Forward
	var def_drop: float = -0.24 if _is_defusing else 0.0
	_aim_arm_chain("RightArm", "RightForeArm", Vector3(-0.14, -0.92 + def_drop * 0.4, 0.36), Vector3(0.55, 0.04 + def_drop, 0.83))
	_aim_arm_chain("LeftArm", "LeftForeArm", Vector3(-0.26, -0.52 + def_drop * 0.4, 0.81), Vector3(-0.62, -0.14 + def_drop, 0.77))
	if _shot_recoil > 0.001:
		_pose_bone("Spine", Quaternion(Vector3.RIGHT, deg_to_rad(-2.8 * _shot_recoil)))
		_pose_bone("Spine02", Quaternion(Vector3.RIGHT, deg_to_rad(-1.6 * _shot_recoil)))
	if _is_defusing:
		_pose_bone("Head", Quaternion(Vector3.RIGHT, deg_to_rad(28.0)))
	elif _bone_ids.has("Head"):
		var look_pos: Vector3 = Vector3.ZERO
		var has_look_pos: bool = false
		if _target_los_cached and is_instance_valid(_target) and _target.is_alive():
			look_pos = _target.global_position + Vector3.UP * 1.35
			has_look_pos = true
		elif _alert_timer > 0.0:
			look_pos = _alert_pos + Vector3.UP * 1.25
			has_look_pos = true
		var head_yaw: float = 0.0
		var head_pitch: float = 0.0
		if has_look_pos:
			var to_target: Vector3 = global_basis.inverse() * (look_pos - global_position).normalized()
			head_yaw = clampf(atan2(-to_target.x, -to_target.z), -0.42, 0.42)
			head_pitch = clampf(atan2(to_target.y, Vector2(to_target.x, to_target.z).length()), -0.24, 0.24)
		var head_pose: Quaternion = Quaternion(Vector3.UP, head_yaw) * Quaternion(Vector3.RIGHT, head_pitch)
		_pose_bone("Head", head_pose)

	# Audible 3D spatial surface-aware bot footsteps (surface cached in _physics_process)
	if is_on_floor() and hspd > 1.8:
		_step_timer -= delta
		if _step_timer <= 0.0:
			_step_timer = clampf(0.50 - hspd * 0.025, 0.30, 0.48)
			AudioManager.play_footstep(global_position, false, false, _last_floor_surface)
	else:
		_step_timer = 0.16

func _physics_process(delta: float) -> void:
	if not _alive:
		return
	var mm := get_tree().get_first_node_in_group("match_manager") as MatchManager
	var frozen := is_instance_valid(mm) and mm.is_buy_frozen()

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

	var diff := GameSettings.bot_difficulty if is_instance_valid(GameSettings) else 1
	var move_spd := 3.85 if diff == 0 else (4.45 if diff == 1 else 4.95)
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
		_spotted_timer = 1.6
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
			if diff >= 1 and enemy_dist >= 7.0 and enemy_dist <= 22.0:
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
				if weapon_id == "knife" and enemy_dist > 1.8:
					_clear_combat_cover()
					_combat_crouch = false
					_move_toward_point(tpos, 5.6, delta)
				elif should_flank_enemy(squad_slot, enemy_dist, diff, health, carries_c4, _is_defusing, _cover_goal_valid):
					var flank_goal: Vector3 = compute_flank_goal(tpos, global_position, squad_slot)
					_move_toward_point(flank_goal, move_spd * 1.04, delta)
					aim_err = _turn_toward(tpos, turn_spd, delta)
				elif _combat_crouch:
					velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
					velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
				elif enemy_dist < 24.0:
					_strafe_timer -= delta
					if _strafe_timer <= 0.0:
						_strafe_dir *= -1.0
						_strafe_timer = randf_range(0.65, 1.45)
					var side_dir: Vector3 = global_basis.x * _strafe_dir
					if is_on_wall() or test_move(global_transform, side_dir * 0.55):
						_strafe_dir *= -1.0
						side_dir = global_basis.x * _strafe_dir
					var side: Vector3 = side_dir * move_spd * 0.52
					velocity.x = move_toward(velocity.x, side.x, 16.0 * delta)
					velocity.z = move_toward(velocity.z, side.z, 16.0 * delta)
				else:
					_move_toward_point(tpos, move_spd, delta)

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
		if _alert_timer > 0.0:
			_turn_toward(_alert_pos, 7.5, delta)
		elif is_instance_valid(mm) and mm.bomb_planted and Vector2(goal.x - global_position.x, goal.z - global_position.z).length() < 1.8:
			if team == mm.attacking_team:
				_turn_toward(mm.bomb_pos, 6.0, delta)
			else:
				_turn_toward(global_position + (global_position - mm.bomb_pos), 6.0, delta)
		_handle_bomb_objective(mm)

	# Escape active Molotov fire pools swiftly BEFORE stepping motion!
	for fz in get_tree().get_nodes_in_group("fire_zones"):
		if is_instance_valid(fz) and fz is Node3D:
			var fp: Vector3 = (fz as Node3D).global_position
			var diff_f := global_position - fp
			diff_f.y = 0.0
			if diff_f.length() < 4.1 and absf(global_position.y - fp.y) < 1.35:
				_combat_crouch = false
				var away := diff_f.normalized() if diff_f.length_squared() > 0.01 else Vector3(1, 0, 0)
				velocity.x = move_toward(velocity.x, away.x * move_spd * 1.15, 22.0 * delta)
				velocity.z = move_toward(velocity.z, away.z * move_spd * 1.15, 22.0 * delta)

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

func _move_and_step(delta: float, max_step_h: float = 0.48) -> float:
	var was_on_floor: bool = is_on_floor()
	var start_xf: Transform3D = global_transform
	var want_xz := Vector3(velocity.x, 0.0, velocity.z) * delta
	var want_len: float = Vector2(want_xz.x, want_xz.z).length()
	if was_on_floor:
		velocity.y = minf(velocity.y, -0.5)
	move_and_slide()
	if is_on_floor():
		var last_col: KinematicCollision3D = get_last_slide_collision()
		if last_col != null and last_col.get_collision_count() > 0 and last_col.get_normal(0).y > 0.55:
			_last_floor_surface = FXPool.detect_surface(last_col.get_collider(0) as Node)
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
	var safe_pt: Vector3 = _nav_last_goal
	if should_refresh_nav_goal(pt, _nav_last_raw_goal, _nav_refresh_timer):
		var nav_map: RID = get_world_3d().navigation_map
		safe_pt = NavigationServer3D.map_get_closest_point(nav_map, pt) if nav_map.is_valid() else pt
		_nav.target_position = safe_pt
		_nav_last_goal = safe_pt
		_nav_last_raw_goal = pt
		_nav_refresh_timer = 0.35

	# Unstick lateral slide if blocked while attempting to navigate
	if _unstick_timer > 0.0:
		_unstick_timer -= delta
		velocity.x = move_toward(velocity.x, _unstick_dir.x * spd * 0.85, 16.0 * delta)
		velocity.z = move_toward(velocity.z, _unstick_dir.z * spd * 0.85, 16.0 * delta)
		return

	var nxt: Vector3 = _nav.get_next_path_position()
	var d: Vector3 = nxt - global_position
	d.y = 0.0
	var goal_delta: Vector3 = safe_pt - global_position
	goal_delta.y = 0.0
	# NavigationAgent can report a finished/empty path for disconnected or newly baked polygons.
	# Keep moving toward the snapped map goal; move_and_slide + whiskers still resolve collisions.
	if should_fallback_to_direct_goal(d.length_squared(), _nav.is_navigation_finished(), goal_delta.length_squared()):
		d = goal_delta

	if d.length_squared() > 0.16:
		var dir := d.normalized()
		_update_whiskers(dir)
		var blended := dir + _whisker_steer * 0.72
		blended.y = 0.0
		if blended.length_squared() > 0.01:
			dir = blended.normalized()
		velocity.x = move_toward(velocity.x, dir.x * spd, 14.0 * delta)
		velocity.z = move_toward(velocity.z, dir.z * spd, 14.0 * delta)
		var yaw: float = atan2(-dir.x, -dir.z)
		rotation.y = lerp_angle(rotation.y, yaw, 1.0 - exp(-9.0 * delta))

		# Check real horizontal progress to break wall/corner stalls cleanly
		_stuck_timer += delta
		if _stuck_timer >= 0.65:
			var moved_d: float = Vector2(global_position.x - _last_pos_chk.x, global_position.z - _last_pos_chk.z).length()
			_last_pos_chk = global_position
			_stuck_timer = 0.0
			if moved_d < 0.20:
				_strafe_dir *= -1.0
				_unstick_dir = dir.cross(Vector3.UP).normalized() * _strafe_dir
				_unstick_timer = 0.45
				_nav_refresh_timer = 0.0
	else:
		velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)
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

func _get_objective_pos(mm: MatchManager, delta: float = 0.0) -> Vector3:
	var map := get_tree().get_first_node_in_group("tactical_map") as MapBuilder
	if not is_instance_valid(map):
		return global_position
	var sites: Dictionary = map.get_bombsite_positions()
	if is_instance_valid(mm) and mm.bomb_planted:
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
	if is_instance_valid(mm) and mm.bomb_dropped and team == mm.attacking_team:
		# Nearest alive attacking bot rushes to recover dropped C4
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
	if not (is_instance_valid(mm) and mm.bomb_carrier == self) and not _has_friendly_bomb_carrier(mm):
		if _scavenge_check_timer <= 0.0:
			var dw_scav: DroppedWeapon = _find_upgrade_weapon()
			if dw_scav != null:
				_cached_scavenge_pos = dw_scav.global_position
				_has_cached_scavenge = true
			else:
				_has_cached_scavenge = false
		if _has_cached_scavenge:
			return _cached_scavenge_pos
	if sites.is_empty():
		return global_position
	var sk: String = assigned_site if sites.has(assigned_site) else str(sites.keys()[0])
	var site_pt: Vector3 = sites.get(sk, Vector3.ZERO) as Vector3
	if is_instance_valid(mm) and mm.bomb_carrier == self:
		return site_pt
	# When an ally holds C4, take a map-independent support lane around the carrier
	# instead of sending every teammate independently to the bombsite.
	if is_instance_valid(mm) and not mm.bomb_planted and not mm.bomb_dropped and is_instance_valid(mm.bomb_carrier) and mm.bomb_carrier != self:
		var carrier: Node3D = mm.bomb_carrier as Node3D
		var carrier_team: Variant = carrier.get("team")
		if carrier_team != null and int(carrier_team) == team:
			_support_goal_timer -= delta
			if _support_goal_timer <= 0.0 or not _has_cached_support:
				_support_goal_timer = 0.35
				var carrier_site: String = ""
				if carrier is CombatBot:
					carrier_site = (carrier as CombatBot).assigned_site
				else:
					carrier_site = select_nearest_site(sites, carrier.global_position, sk)
				var carrier_site_pt: Vector3 = sites.get(carrier_site, site_pt) as Vector3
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
	var offset := Vector3(cos(squad_slot * 1.4) * 2.0, 0.0, sin(squad_slot * 1.4) * 2.0)
	return site_pt + offset

func _handle_bomb_objective(mm: MatchManager) -> void:
	if not is_instance_valid(mm) or (mm.mode != "5v5" and mm.mode != "2v2"):
		return
	if team != mm.attacking_team and mm.bomb_planted and not _is_defusing and not mm.defusing:
		if global_position.distance_to(mm.bomb_pos) < 3.4:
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
				_combat_crouch = true
				velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
				velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
			return true
		COVER_HOLD:
			_cover_phase_timer = maxf(_cover_phase_timer - delta, 0.0)
			if should_start_cover_peek(_cover_phase_timer, has_enemy_memory) and _build_combat_peek_goal(enemy_pos):
				_cover_phase = COVER_PEEK_MOVE
				_combat_crouch = false
				_move_toward_point(_cover_peek_goal, move_speed * 0.90, delta)
			else:
				if _cover_phase_timer <= 0.0:
					_cover_phase_timer = 0.8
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
	var from_p := global_position + Vector3.UP * 1.45
	var to_p := target.global_position + Vector3.UP * 1.25
	# Görüş hattı aktif duman bulutlarının içinden geçemez.
	for sc in get_tree().get_nodes_in_group("smoke_clouds"):
		if not is_instance_valid(sc) or not (sc is Node3D):
			continue
		var center: Vector3 = (sc as Node3D).global_position
		var radius: float = float(sc.get_meta("radius", 4.0))
		if segment_intersects_smoke(from_p, to_p, center, radius):
			return false
	var q := PhysicsRayQueryParameters3D.create(from_p, to_p)
	q.collision_mask = 1
	q.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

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
	var w := WeaponDB.get_weapon(weapon_id)
	var base_int := float(w.get("fire_rate", 0.14))
	_shot_timer = maxf(base_int * (2.6 if diff == 0 else (1.75 if diff == 1 else 1.25)), 0.14)
	if _burst_left <= 0:
		_burst_left = 3
		_shot_timer += (0.55 if diff == 0 else (0.32 if diff == 1 else 0.18))
	_burst_left -= 1

	var nearest_ally_distance: float = INF
	var mm_grenade := get_tree().get_first_node_in_group("match_manager") as MatchManager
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
	var muzzle := global_position + Vector3.UP * (1.24 - 0.32 * _crouch_blend) - global_basis.z * 0.72
	var aim_pt := target.global_position + Vector3.UP * randf_range(1.0, 1.5)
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
	var dest := muzzle + shot_dir * 55.0

	if is_instance_valid(_muzzle_flash):
		_muzzle_flash.visible = true
		_muzzle_flash.scale = Vector3.ONE * randf_range(0.85, 1.25)
		_flash_timer = 0.045
	AudioManager.play_3d(str(w.get("sfx", "ak47")), muzzle, -4.5, 0.06, 56.0)

	var q := PhysicsRayQueryParameters3D.create(muzzle, dest)
	q.collision_mask = 1 | 2
	q.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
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

func apply_damage(amount: int, attacker_team: int = -1, attacker: Node = null, is_headshot: bool = false, w_id: String = "ak47") -> void:
	if amount <= 0 or not _alive or attacker_team == team or _spawn_protection_timer > 0.0:
		return
	if hs_only_target and not is_headshot:
		if is_inside_tree():
			AudioManager.play_3d("impact_metal", global_position + Vector3.UP * 1.1, -9.0, 0.05, 18.0)
		return
	_spotted_timer = 2.5
	var fall_back: bool = true
	if is_instance_valid(attacker) and attacker is Node3D:
		var att_n := attacker as Node3D
		var to_att: Vector3 = att_n.global_position - global_position
		if to_att.length_squared() > 0.1:
			fall_back = (-global_basis.z).dot(to_att.normalized()) >= -0.15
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
	if health > 0 and is_instance_valid(_visual_root):
		if is_instance_valid(_flinch_tween):
			_flinch_tween.kill()
		_visual_root.rotation.x = deg_to_rad(-8.0 if is_headshot else -4.0)
		_flinch_tween = create_tween().set_ease(Tween.EASE_OUT)
		_flinch_tween.tween_property(_visual_root, "rotation:x", 0.0, 0.14)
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
			_aim_arm_chain("RightArm", "RightForeArm", Vector3(-0.72, -0.52, 0.45), Vector3(-0.45, -0.25, 0.85))
			_aim_arm_chain("LeftArm", "LeftForeArm", Vector3(0.68, -0.55, 0.48), Vector3(0.38, -0.28, 0.88))
			_aim_arm_chain("LeftUpLeg", "LeftLeg", Vector3(0.18, -0.94, 0.28), Vector3(0.12, -0.92, -0.36))
			_aim_arm_chain("RightUpLeg", "RightLeg", Vector3(-0.14, -0.98, 0.12), Vector3(-0.10, -0.96, -0.24))
			if _bone_ids.has("Head"):
				_pose_bone("Head", Quaternion(Vector3.UP, deg_to_rad(randf_range(-26.0, 26.0))))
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
			mm.on_elimination(attacker, self, is_headshot, w_id)
		bot_died.emit(self)
