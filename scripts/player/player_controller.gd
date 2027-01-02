extends CharacterBody3D
class_name PlayerController
## Silky-smooth CS2 / Standoff 2 FPS controller:
## - Separate spring-damped viewpunch (no permanent skyward camera drag!)
## - Real spray patterns, movement/air inaccuracy, counter-strafe responsiveness
## - Dynamic crosshair bloom, AWP 2-stage scope, mobile aim assist, weapon inspect, knife combat
## - Footsteps, landing thud, coyote time + jump buffer, crouch clearance check, spectator orbit

signal health_changed(hp: int, armor: int, has_helmet: bool)
signal weapon_state_changed(weapon_id: String, ammo: int, reserve: int, scope_level: int, reloading: bool)
signal hit_event(is_headshot: bool, is_kill: bool, damage: int, victim_pos: Vector3)
signal damaged_event(attacker_pos: Vector3, amount: int)
signal crosshair_bloom_changed(bloom: float)
signal player_died

const STAND_HEIGHT := 1.72
const CROUCH_HEIGHT := 1.05
const STAND_EYE := 1.54
const CROUCH_EYE := 0.90
const GRAVITY := 20.0
const JUMP_VEL := 6.8
const COYOTE_TIME := 0.12
const JUMP_BUFFER := 0.14
const DEATH_CAMERA_REVEAL_DURATION: float = 0.62
const DEATH_CAMERA_HOLD_DURATION: float = 0.48
const SPECTATOR_CAMERA_BLEND_DURATION: float = 0.62

# The original weapon table was tuned for a much larger movement scale.
# Keep weapon-to-weapon speed differences, but bring traversal back to
# deliberate tactical-FPS pacing on the imported maps.
const MOVE_SPEED_SCALE := 0.74
const GROUND_ACCELERATION := 34.0
const AIR_ACCELERATION := 6.5

static func get_effective_move_speed(weapon_data: Dictionary, walking: bool = false, crouching: bool = false, scoped: bool = false) -> float:
	var speed := maxf(float(weapon_data.get("move_speed", 6.2)), 0.0) * MOVE_SPEED_SCALE
	if walking:
		speed *= 0.56
	if crouching:
		speed *= 0.52
	if scoped:
		speed *= 0.58
	return speed

static func get_death_camera_blend(progress: float) -> float:
	return smoothstep(0.0, 1.0, clampf(progress, 0.0, 1.0))

static func compute_crosshair_bloom(movement_bloom: float, shot_bloom: float) -> float:
	return clampf(maxf(movement_bloom, 0.0) + maxf(shot_bloom, 0.0), 0.0, 3.25)

static func compute_horizontal_velocity(current: Vector2, input_direction: Vector2, max_speed: float, acceleration: float, delta: float) -> Vector2:
	var direction: Vector2 = input_direction.normalized() if input_direction.length_squared() > 1.0 else input_direction
	var target_velocity: Vector2 = direction * maxf(max_speed, 0.0)
	return current.move_toward(target_velocity, maxf(acceleration, 0.0) * maxf(delta, 0.0))

var team := 0 # 0=Alpha (CT), 1=Bravo (T)
var health := 100
var armor := 0
var has_helmet := false
var has_defuse_kit := false
var grenades := {"he_grenade": 0, "flashbang": 0, "smoke_grenade": 0, "molotov": 0}
var selected_grenade := "he_grenade"

var owned_slots := {"primary": "", "secondary": "usp_s", "knife": "knife"}
var active_slot := "secondary"
var ammo_map := {} # weapon_id -> [mag, reserve]
var _cooldown := 0.0
var _reloading := false
var _reload_token := 0
var _reload_elapsed: float = 0.0
var _reload_duration: float = 0.0
var _scope_level := 0 # 0, 1 (2.2x), 2 (4.5x)
var _ads_active: bool = false
var _spray_index := 0
var _spray_reset_timer := 0.0
var _view_punch := Vector2.ZERO # x=pitch deg, y=yaw deg
var _shake_amount: float = 0.0
var _bloom := 0.0
var _shot_bloom: float = 0.0

var _crouching := false
var _coyote := 0.0
var _jump_buf := 0.0
var _jump_queued := false
var _was_grounded := true
var _step_timer := 0.0
var _spectating := false
var _spawn_protection_timer: float = 0.0
var _spec_target: Node3D
var _spec_first_person: bool = false
var _death_camera_active: bool = false
var _death_camera_elapsed: float = 0.0
var _death_camera_start: Transform3D = Transform3D.IDENTITY
var _death_camera_reveal: Transform3D = Transform3D.IDENTITY
var _spec_blend_from: Transform3D = Transform3D.IDENTITY
var _spec_blend_remaining: float = 0.0
var _spec_blend_duration: float = 0.0
var _death_visual_root: Node3D = null
var _death_visual_skeleton: Skeleton3D = null
var _death_body_tween: Tween = null
var _death_bone_rest_rots: Dictionary = {}
var _death_bone_global_rest_rots: Dictionary = {}
static var _death_character_cache: Dictionary = {}
var _flash_alpha := 0.0
var _defusing := false
var _planting: bool = false
var _prev_slot: String = "secondary"
var _cooking_grenade: bool = false
var _grenade_armed: bool = false
var _grenade_pullback: bool = false
var _grenade_underhand: bool = false
var _nade_arc_dots: Array[MeshInstance3D] = []
var _nade_arc_mat: StandardMaterial3D = null
var _can_plant_here := false
var _can_defuse_here := false
var _near_weapon_name: String = ""
var _trigger_held_last := false
var _touch_firing: bool = false
var _smooth_look_buf := Vector2.ZERO
var _stair_eye_offset: float = 0.0
var _eye_target_y: float = STAND_EYE
var _burst_modes: Dictionary = {}
var _suppressor_detached: Dictionary = {}
var _burst_remaining: int = 0
var _burst_timer: float = 0.0
var _burst_weapon_id: String = ""

static func compute_grenade_throw_velocity(cam_basis: Basis, player_vel: Vector3, underhand: bool = false) -> Vector3:
	var fwd: Vector3 = -cam_basis.z
	var speed: float = 11.2 if underhand else 21.8
	var up_boost: float = 3.6 if underhand else 5.2
	var vel_inherit: float = 0.30 if underhand else 0.45
	return fwd * speed + Vector3.UP * up_boost + player_vel * vel_inherit

func is_holding_grenade() -> bool:
	return _grenade_armed

func get_held_grenade_name() -> String:
	match selected_grenade:
		"he_grenade":
			return "EL BOMBASI"
		"flashbang":
			return "FLAŞ BOMBASI"
		"smoke_grenade":
			return "SİS BOMBASI"
		"molotov":
			return "MOLOTOV"
	return "BOMBA"

func is_weapon_suppressed(w_id: String = "") -> bool:
	var wid: String = active_weapon_id() if w_id.is_empty() else w_id
	var w: Dictionary = WeaponDB.get_weapon(wid)
	if not bool(w.get("suppressed", false)):
		return false
	if WeaponDB.has_detachable_suppressor(wid) and bool(_suppressor_detached.get(wid, false)):
		return false
	return true

func toggle_suppressor() -> bool:
	var w_id: String = active_weapon_id()
	if not WeaponDB.has_detachable_suppressor(w_id) or _reloading or _grenade_armed:
		return false
	var next_detached: bool = not bool(_suppressor_detached.get(w_id, false))
	_suppressor_detached[w_id] = next_detached
	var attached: bool = not next_detached
	if is_instance_valid(weapon_rig):
		weapon_rig.set_suppressor_attached(attached, true)
	_cooldown = 0.42
	AudioManager.play_2d("weapon_draw", -4.0, 0.06)
	var a: Array = ammo_map.get(w_id, [0, 0])
	weapon_state_changed.emit(w_id, int(a[0]), int(a[1]), _scope_level, _reloading)
	return attached

func is_burst_enabled(w_id: String = "") -> bool:
	var wid: String = active_weapon_id() if w_id.is_empty() else w_id
	return WeaponDB.supports_burst(wid) and bool(_burst_modes.get(wid, false))

func get_fire_mode_label(w_id: String = "") -> String:
	var wid: String = active_weapon_id() if w_id.is_empty() else w_id
	if WeaponDB.supports_burst(wid):
		if is_burst_enabled(wid):
			return "3'LÜ SERİ"
		var w: Dictionary = WeaponDB.get_weapon(wid)
		return "OTO" if bool(w.get("auto", false)) else "TEK"
	if WeaponDB.has_detachable_suppressor(wid):
		return "SUSTURUCULU" if is_weapon_suppressed(wid) else "SUSTURUCUSUZ"
	return ""

func toggle_burst_mode() -> bool:
	var w_id: String = active_weapon_id()
	if not WeaponDB.supports_burst(w_id) or _reloading:
		return false
	var next_state: bool = not bool(_burst_modes.get(w_id, false))
	_burst_modes[w_id] = next_state
	_burst_remaining = 0
	_burst_timer = 0.0
	AudioManager.play_2d("ui_switch", -4.0, 0.04)
	var a: Array = ammo_map.get(w_id, [0, 0])
	weapon_state_changed.emit(w_id, int(a[0]), int(a[1]), _scope_level, _reloading)
	return next_state

func set_touch_firing(active: bool) -> void:
	_touch_firing = active

var head: Node3D
var camera: Camera3D
var weapon_rig: WeaponRig
var col_shape: CollisionShape3D

func _ready() -> void:
	add_to_group("local_player")
	add_to_group("combatants")
	add_to_group("team_alpha" if team == 0 else "team_bravo")
	collision_layer = 2
	collision_mask = 1
	# Longer snap and walkable slope keep capsules attached to stair ramps and treads.
	floor_stop_on_slope = true
	floor_constant_speed = true
	floor_snap_length = 0.12
	floor_max_angle = deg_to_rad(55.0)
	max_slides = 5
	safe_margin = 0.015

	col_shape = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.34
	cap.height = STAND_HEIGHT
	col_shape.shape = cap
	col_shape.position = Vector3(0, STAND_HEIGHT * 0.5, 0)
	add_child(col_shape)

	head = Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, STAND_EYE, 0)
	add_child(head)

	camera = Camera3D.new()
	camera.name = "Camera3D"
	camera.near = 0.04
	camera.far = 180.0
	camera.fov = GameSettings.fov if is_instance_valid(GameSettings) else 82.0
	camera.current = true
	head.add_child(camera)

	weapon_rig = WeaponRig.new()
	weapon_rig.name = "WeaponRig"
	camera.add_child(weapon_rig)
	weapon_rig.set_team(team)

	_init_ammo("usp_s")
	_init_ammo("glock_18")
	_init_ammo("knife")
	_equip_slot("secondary")
	health_changed.emit(health, armor, has_helmet)

func _exit_tree() -> void:
	_set_spectator_target(null, false)
	_cleanup_death_visual()

func _init_ammo(w_id: String) -> void:
	var w := WeaponDB.get_weapon(w_id)
	if not w.is_empty():
		ammo_map[w_id] = [int(w.get("mag", 0)), int(w.get("reserve", 0))]

func active_weapon_id() -> String:
	return str(owned_slots.get(active_slot, "knife"))

func is_alive() -> bool:
	return health > 0 and not _spectating

func get_headshot_height() -> float:
	return 1.02 if _crouching else 1.36

func _find_nearest_dropped_weapon(max_dist: float = 2.6) -> DroppedWeapon:
	var best: DroppedWeapon = null
	var best_d: float = max_dist
	var cur_prim: String = str(owned_slots.get("primary", ""))
	for dw in get_tree().get_nodes_in_group("dropped_weapons"):
		if not is_instance_valid(dw) or not (dw is DroppedWeapon):
			continue
		var dnode := dw as DroppedWeapon
		if not dnode.can_be_picked_up() or dnode.weapon_id == cur_prim:
			continue
		var d: float = global_position.distance_to(dnode.global_position)
		if d < best_d:
			best_d = d
			best = dnode
	return best

func drop_primary_weapon() -> bool:
	if _spectating:
		return false
	var prim: String = str(owned_slots.get("primary", ""))
	if prim.is_empty():
		return false
	var mm := get_tree().get_first_node_in_group("match_manager") as MatchManager
	if is_instance_valid(mm) and (mm.mode == "training" or mm.state == "TEAM_SELECT"):
		return false
	if get_tree().current_scene != null:
		var dw := DroppedWeapon.new()
		dw.weapon_id = prim
		dw.pickup_lock = 0.85
		var raw_drop: Vector3 = global_position - global_basis.z * 0.85
		var drop_pos: Vector3 = mm.snap_to_floor(raw_drop) if is_instance_valid(mm) else raw_drop
		dw.position = drop_pos + Vector3(0.0, 0.03, 0.0)
		get_tree().current_scene.add_child(dw)
	owned_slots["primary"] = ""
	_cancel_reload()
	_scope_level = 0
	_ads_active = false
	weapon_rig.set_ads(false)
	var fallback_slot: String = "secondary" if not str(owned_slots.get("secondary", "")).is_empty() else "knife"
	_equip_slot(fallback_slot)
	AudioManager.play_2d("weapon_drop", -4.5, 0.05)
	return true

func set_team(new_team: int) -> void:
	team = new_team
	if is_in_group("team_alpha"):
		remove_from_group("team_alpha")
	if is_in_group("team_bravo"):
		remove_from_group("team_bravo")
	add_to_group("team_alpha" if team == 0 else "team_bravo")
	if is_instance_valid(weapon_rig):
		weapon_rig.set_team(team)

func reset_for_round(spawn_pos: Vector3, yaw: float, keep_gear: bool, starter_pistol: String = "usp_s", grant_rifle: String = "") -> void:
	_cleanup_death_visual()
	_death_camera_active = false
	_death_camera_elapsed = 0.0
	_death_camera_start = Transform3D.IDENTITY
	_death_camera_reveal = Transform3D.IDENTITY
	_spec_blend_from = Transform3D.IDENTITY
	_spec_blend_remaining = 0.0
	_spec_blend_duration = 0.0
	_set_spectator_target(null)
	_spec_first_person = false
	_cancel_reload()
	# A new round starts with fresh magazines for every retained or starter weapon.
	ammo_map.clear()
	_spawn_protection_timer = 0.0
	_spectating = false
	_spec_target = null
	_scope_level = 0
	_ads_active = false
	_spray_index = 0
	_view_punch = Vector2.ZERO
	_smooth_look_buf = Vector2.ZERO
	_stair_eye_offset = 0.0
	_eye_target_y = STAND_EYE
	_shake_amount = 0.0
	_bloom = 0.0
	_shot_bloom = 0.0
	_flash_alpha = 0.0
	_defusing = false
	_planting = false
	_burst_remaining = 0
	_burst_timer = 0.0
	_grenade_armed = false
	_grenade_pullback = false
	_grenade_underhand = false
	if is_instance_valid(weapon_rig):
		weapon_rig.clear_utility(false)
	_prev_slot = "secondary"
	_cooking_grenade = false
	_hide_nade_arc()
	_crouching = false
	_trigger_held_last = false
	_touch_firing = false
	_jump_queued = false
	_coyote = 0.0
	_jump_buf = 0.0
	health = 100
	if not keep_gear:
		armor = 0
		has_helmet = false
		has_defuse_kit = false
		owned_slots["primary"] = ""
		owned_slots["secondary"] = starter_pistol
		grenades = {"he_grenade": 0, "flashbang": 0, "smoke_grenade": 0, "molotov": 0}
	if not grant_rifle.is_empty():
		owned_slots["primary"] = grant_rifle
		_init_ammo(grant_rifle)
	_init_ammo(str(owned_slots["secondary"]))
	if str(owned_slots["primary"]) != "":
		_init_ammo(str(owned_slots["primary"]))
		_equip_slot("primary")
	else:
		_equip_slot("secondary")
	var cap := col_shape.shape as CapsuleShape3D
	cap.height = STAND_HEIGHT
	col_shape.position.y = STAND_HEIGHT * 0.5
	head.position.y = STAND_EYE
	camera.top_level = false
	camera.position = Vector3.ZERO
	camera.rotation = Vector3.ZERO
	camera.current = true
	weapon_rig.visible = true
	weapon_rig.set_ads(false)
	global_position = spawn_pos
	velocity = Vector3.ZERO
	rotation = Vector3(0, yaw, 0)
	head.rotation = Vector3.ZERO
	set_physics_process(true)
	health_changed.emit(health, armor, has_helmet)

func _equip_slot(slot: String) -> void:
	var w_id := str(owned_slots.get(slot, ""))
	if w_id.is_empty():
		return
	if active_slot != slot and not str(owned_slots.get(active_slot, "")).is_empty():
		_prev_slot = active_slot
	_cancel_reload()
	_burst_remaining = 0
	_burst_timer = 0.0
	_grenade_armed = false
	_grenade_pullback = false
	_grenade_underhand = false
	_cooking_grenade = false
	_hide_nade_arc()
	_scope_level = 0
	_ads_active = false
	_spray_index = 0
	active_slot = slot
	if not ammo_map.has(w_id):
		_init_ammo(w_id)
	weapon_rig.equip(w_id)
	weapon_rig.set_suppressor_attached(is_weapon_suppressed(w_id), false)
	weapon_rig.set_ads(false)
	var a: Array = ammo_map[w_id]
	weapon_state_changed.emit(w_id, int(a[0]), int(a[1]), _scope_level, false)

func switch_to_slot(slot: String) -> void:
	if _spectating:
		return
	if slot == active_slot:
		if _grenade_armed:
			disarm_grenade(true)
		return
	if str(owned_slots.get(slot, "")).is_empty():
		return
	_equip_slot(slot)
	if slot == "knife":
		AudioManager.play_2d("knife_swing", -9.0, 0.05)
	else:
		AudioManager.play_2d("weapon_draw", -5.0, 0.04)

func quick_switch() -> bool:
	if _spectating:
		return false
	if _grenade_armed:
		disarm_grenade(true)
		return true
	var target: String = ""
	if not _prev_slot.is_empty() and _prev_slot != active_slot and not str(owned_slots.get(_prev_slot, "")).is_empty():
		target = _prev_slot
	else:
		for cand in ["primary", "secondary", "knife"]:
			if cand != active_slot and not str(owned_slots.get(cand, "")).is_empty():
				target = cand
				break
	if target.is_empty():
		return false
	switch_to_slot(target)
	return true

static func is_knife_backstab(target_fwd: Vector3, attack_dir: Vector3) -> bool:
	var tf := Vector3(target_fwd.x, 0.0, target_fwd.z)
	var ad := Vector3(attack_dir.x, 0.0, attack_dir.z)
	if tf.length_squared() < 0.001 or ad.length_squared() < 0.001:
		return false
	return tf.normalized().dot(ad.normalized()) > 0.35

func _ensure_nade_arc() -> void:
	if not _nade_arc_dots.is_empty():
		return
	_nade_arc_mat = StandardMaterial3D.new()
	_nade_arc_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_nade_arc_mat.albedo_color = Color(0.24, 0.91, 0.60, 0.88)
	_nade_arc_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var sm := SphereMesh.new()
	sm.radius = 0.045
	sm.height = 0.09
	sm.radial_segments = 8
	sm.rings = 4
	for _i in range(20):
		var mi := MeshInstance3D.new()
		mi.mesh = sm
		mi.material_override = _nade_arc_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.top_level = true
		mi.visible = false
		add_child(mi)
		_nade_arc_dots.append(mi)

func _hide_nade_arc() -> void:
	for dot in _nade_arc_dots:
		if is_instance_valid(dot):
			dot.visible = false

func cancel_grenade_aim() -> void:
	if _grenade_pullback or _cooking_grenade:
		_grenade_pullback = false
		_cooking_grenade = false
		_grenade_underhand = false
		_hide_nade_arc()
		if is_instance_valid(weapon_rig):
			weapon_rig.set_grenade_pullback(false)

func set_grenade_aiming(active: bool) -> void:
	if active:
		if _spectating or _planting or _defusing:
			return
		var pick_id: String = selected_grenade
		if int(grenades.get(pick_id, 0)) <= 0:
			var avail: Array[String] = get_available_grenades()
			if avail.is_empty():
				return
			pick_id = avail[0]
		if arm_grenade(pick_id):
			begin_grenade_throw(false)
	else:
		release_grenade_throw()

func _update_grenade_arc() -> void:
	if not _cooking_grenade or not is_instance_valid(camera) or get_world_3d() == null:
		_hide_nade_arc()
		return
	_ensure_nade_arc()
	if _nade_arc_mat != null:
		_nade_arc_mat.albedo_color = Color(1.0, 0.80, 0.28, 0.88) if _grenade_underhand else Color(0.24, 0.91, 0.60, 0.88)
	var pos: Vector3 = camera.global_position - camera.global_basis.z * 0.55 - Vector3.UP * 0.05
	var vel: Vector3 = compute_grenade_throw_velocity(camera.global_basis, velocity, _grenade_underhand)
	var g: float = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
	var dt: float = 0.055
	var sp: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var hit_stopped: bool = false
	for i in range(_nade_arc_dots.size()):
		var dot: MeshInstance3D = _nade_arc_dots[i]
		if hit_stopped:
			dot.visible = false
			continue
		vel.y -= g * dt
		var nxt: Vector3 = pos + vel * dt
		var q := PhysicsRayQueryParameters3D.create(pos, nxt)
		q.collision_mask = 1
		q.exclude = [get_rid()]
		var hit: Dictionary = sp.intersect_ray(q)
		if not hit.is_empty():
			dot.global_position = hit["position"] as Vector3
			dot.visible = true
			hit_stopped = true
		else:
			pos = nxt
			dot.global_position = pos
			dot.visible = true

func grant_weapon(w_id: String, auto_equip: bool = true) -> void:
	var w := WeaponDB.get_weapon(w_id)
	if w.is_empty():
		return
	var slot := str(w.get("slot", "primary"))
	owned_slots[slot] = w_id
	_init_ammo(w_id)
	if auto_equip:
		_equip_slot(slot)
	else:
		var cur_id: String = active_weapon_id()
		var a: Array = ammo_map.get(cur_id, [0, 0])
		weapon_state_changed.emit(cur_id, int(a[0]), int(a[1]), _scope_level, _reloading)

func equip_arms_race_weapon(w_id: String) -> void:
	_cancel_reload()
	_scope_level = 0
	_ads_active = false
	owned_slots["knife"] = "knife"
	if w_id == "knife":
		owned_slots["primary"] = ""
		owned_slots["secondary"] = ""
		_equip_slot("knife")
		return
	var w: Dictionary = WeaponDB.get_weapon(w_id)
	if w.is_empty():
		return
	var slot: String = str(w.get("slot", "primary"))
	if slot == "secondary":
		owned_slots["primary"] = ""
		owned_slots["secondary"] = w_id
		_init_ammo(w_id)
		_equip_slot("secondary")
	else:
		owned_slots["primary"] = w_id
		owned_slots["secondary"] = ""
		_init_ammo(w_id)
		_equip_slot("primary")

func grant_gear(gear_id: String) -> bool:
	match gear_id:
		"kevlar":
			if armor >= 100: return false
			armor = 100
		"vesthelm":
			if armor >= 100 and has_helmet: return false
			armor = 100
			has_helmet = true
		"defusekit":
			if has_defuse_kit: return false
			has_defuse_kit = true
		"he_grenade", "flashbang", "smoke_grenade", "molotov":
			if int(grenades.get(gear_id, 0)) >= 1: return false
			grenades[gear_id] = 1
			selected_grenade = gear_id
		_:
			return false
	health_changed.emit(health, armor, has_helmet)
	return true

func total_grenades() -> int:
	return int(grenades["he_grenade"]) + int(grenades["flashbang"]) + int(grenades["smoke_grenade"]) + int(grenades["molotov"])

func request_jump() -> void:
	if not _spectating and health > 0:
		_jump_queued = true

func toggle_crouch() -> void:
	if _spectating or health <= 0:
		return
	if _crouching and not _has_standing_clearance():
		return
	_crouching = not _crouching
	var cap := col_shape.shape as CapsuleShape3D
	cap.height = CROUCH_HEIGHT if _crouching else STAND_HEIGHT
	col_shape.position.y = cap.height * 0.5
	_eye_target_y = CROUCH_EYE if _crouching else STAND_EYE

func _has_standing_clearance() -> bool:
	var cur := col_shape.shape as CapsuleShape3D
	var stand := CapsuleShape3D.new()
	stand.radius = cur.radius
	stand.height = STAND_HEIGHT
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = stand
	q.transform = Transform3D(Basis.IDENTITY, global_position + Vector3(0, STAND_HEIGHT * 0.5, 0))
	q.collision_mask = 1
	q.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()

func get_reload_progress() -> float:
	if not _reloading or _reload_duration <= 0.01:
		return 0.0
	return clampf(_reload_elapsed / _reload_duration, 0.0, 1.0)

func cycle_grenade() -> String:
	var avail: Array[String] = get_available_grenades()
	if avail.is_empty():
		return selected_grenade
	if not _grenade_armed:
		var pick: String = selected_grenade if int(grenades.get(selected_grenade, 0)) > 0 else avail[0]
		arm_grenade(pick)
		return selected_grenade
	if avail.size() == 1:
		disarm_grenade(true)
		return selected_grenade
	var order: Array[String] = ["he_grenade", "flashbang", "smoke_grenade", "molotov"]
	var cur_idx: int = order.find(selected_grenade)
	if cur_idx < 0:
		cur_idx = 0
	for i in range(1, order.size() + 1):
		var cand: String = order[(cur_idx + i) % order.size()]
		if int(grenades.get(cand, 0)) > 0:
			arm_grenade(cand)
			return selected_grenade
	return selected_grenade

func _try_knife_heavy() -> void:
	if _reloading or _cooldown > 0.0 or _planting or _defusing:
		return
	var mm := get_tree().get_first_node_in_group("match_manager") as MatchManager
	if is_instance_valid(mm) and mm.is_buy_frozen():
		return
	_try_fire(true)

func toggle_scope() -> void:
	if _grenade_armed:
		return
	var w_id: String = active_weapon_id()
	if _reloading:
		return
	if w_id == "knife":
		_try_knife_heavy()
		return
	if WeaponDB.supports_burst(w_id):
		toggle_burst_mode()
		return
	if WeaponDB.has_detachable_suppressor(w_id):
		toggle_suppressor()
		return
	var w := WeaponDB.get_weapon(w_id)
	if bool(w.get("scope", false)):
		_scope_level = (_scope_level + 1) % 3
		_ads_active = false
		weapon_rig.set_ads(false)
		AudioManager.play_2d("scope_zoom", -4.5, 0.03)
		var a: Array = ammo_map.get(w_id, [0, 0])
		weapon_state_changed.emit(w_id, int(a[0]), int(a[1]), _scope_level, _reloading)
	else:
		_ads_active = not _ads_active
		weapon_rig.set_ads(_ads_active)
		AudioManager.play_2d("scope_zoom", -7.5, 0.03)

func start_inspect() -> void:
	if not _spectating and not _reloading:
		_scope_level = 0
		_ads_active = false
		weapon_rig.set_ads(false)
		weapon_rig.play_inspect()

func start_reload() -> void:
	if _spectating or _reloading or active_slot == "knife":
		return
	if _grenade_armed:
		disarm_grenade(false)
	var w_id := active_weapon_id()
	var w := WeaponDB.get_weapon(w_id)
	var a: Array = ammo_map.get(w_id, [0, 0])
	var mag_size := int(w.get("mag", 0))
	var mm_tr := get_tree().get_first_node_in_group("match_manager") as MatchManager
	var is_training: bool = is_instance_valid(mm_tr) and mm_tr.mode == "training"
	if is_training and int(a[1]) <= mag_size:
		a[1] = int(w.get("reserve", mag_size * 4))
		ammo_map[w_id] = a
	if int(a[0]) >= mag_size or int(a[1]) <= 0:
		return
	_burst_remaining = 0
	_burst_timer = 0.0
	_scope_level = 0
	_ads_active = false
	weapon_rig.set_ads(false)
	_reloading = true
	_reload_elapsed = 0.0
	_reload_duration = float(w.get("reload", 2.2))
	_reload_token += 1
	var tok := _reload_token
	var dur := _reload_duration
	var missing_rounds: int = maxi(mag_size - int(a[0]), 1)
	var was_empty: bool = int(a[0]) <= 0
	weapon_rig.play_reload(dur, w_id, missing_rounds, was_empty)
	weapon_state_changed.emit(w_id, int(a[0]), int(a[1]), 0, true)
	await get_tree().create_timer(dur).timeout
	if not is_inside_tree() or tok != _reload_token or not _reloading:
		return
	var cur: Array = ammo_map[w_id]
	var need := mag_size - int(cur[0])
	var load_n := mini(need, int(cur[1]))
	ammo_map[w_id] = [int(cur[0]) + load_n, int(cur[1]) - load_n]
	_reloading = false
	_reload_elapsed = 0.0
	weapon_state_changed.emit(w_id, int(ammo_map[w_id][0]), int(ammo_map[w_id][1]), 0, false)

func _cancel_reload() -> void:
	_reload_token += 1
	_reloading = false
	_reload_elapsed = 0.0
	if is_instance_valid(weapon_rig):
		weapon_rig.cancel_reload()

func apply_look_delta(delta_px: Vector2, is_touch: bool = true) -> void:
	if health <= 0 and not _spectating:
		return
	var sens := GameSettings.look_sensitivity if is_instance_valid(GameSettings) else 1.0
	if _scope_level > 0:
		sens *= (GameSettings.scope_sensitivity if is_instance_valid(GameSettings) else 0.55) * (0.62 if _scope_level == 2 else 1.0)
	elif _ads_active:
		sens *= 0.78
	var mult := (0.0044 if is_touch else 0.0024) * sens
	var dy := delta_px.y * (-1.0 if (is_instance_valid(GameSettings) and GameSettings.invert_y) else 1.0)

	# Subtle Standoff 2-style touch aim slowdown when tracking across an enemy silhouette
	if is_touch and not _spectating and is_instance_valid(GameSettings) and GameSettings.aim_assist:
		var assist := _find_aim_assist_factor()
		mult *= assist.x
		if assist.y > 0.0:
			_apply_gentle_magnet(assist.y)

	if _spectating:
		camera.rotate_y(-delta_px.x * mult)
		camera.rotation.x = clampf(camera.rotation.x - dy * mult, deg_to_rad(-70), deg_to_rad(70))
		return

	var yaw_step: float = -delta_px.x * mult
	var pitch_step: float = -dy * mult
	var sm: float = clampf(GameSettings.aim_smoothing, 0.0, 1.0) if (is_touch and is_instance_valid(GameSettings)) else 0.0
	if sm <= 0.03:
		rotate_y(yaw_step)
		head.rotation.x = clampf(head.rotation.x + pitch_step, deg_to_rad(-84), deg_to_rad(84))
	else:
		var imm: float = lerpf(0.82, 0.28, sm)
		rotate_y(yaw_step * imm)
		var max_p: float = deg_to_rad(84)
		var raw_p: float = head.rotation.x + pitch_step * imm
		head.rotation.x = clampf(raw_p, -max_p, max_p)
		_smooth_look_buf.x += yaw_step * (1.0 - imm)
		if raw_p > -max_p and raw_p < max_p:
			_smooth_look_buf.y += pitch_step * (1.0 - imm)
		else:
			_smooth_look_buf.y = 0.0
	weapon_rig.add_sway(Vector2(delta_px.x * sens * 0.5, dy * sens * 0.5))

static func compute_gyro_look_delta(ang_vel: Vector3, sensitivity: float, scoped: bool = false) -> Vector2:
	# Android sensor rotation is opposite to the expected FPS look direction.
	var scale: float = maxf(sensitivity, 0.0) * (0.55 if scoped else 1.0)
	return Vector2(ang_vel.y * scale, ang_vel.x * scale)

static func compute_aim_assist_factor(dot: float, distance: float, has_line_of_sight: bool = true) -> Vector2:
	if not has_line_of_sight or distance < 1.0 or distance > 42.0 or dot < 0.965:
		return Vector2.ONE
	return Vector2(0.76 if dot > 0.975 else 0.88, 0.14 if dot > 0.991 else 0.0)

func _find_aim_assist_factor() -> Vector2:
	var cam_pos := camera.global_position
	var fwd := -camera.global_basis.z
	var best_dot: float = 0.0
	var best_dist: float = 9999.0
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	for b in get_tree().get_nodes_in_group("bots"):
		if not is_instance_valid(b) or not b.has_method("is_alive") or not b.is_alive() or b.team == team:
			continue
		var to_t: Vector3 = b.global_position + Vector3.UP * 1.25 - cam_pos
		var d: float = to_t.length()
		if d < 1.0 or d > 42.0:
			continue
		var dot: float = fwd.dot(to_t / d)
		if dot <= maxf(best_dot, 0.965):
			continue
		var q := PhysicsRayQueryParameters3D.create(cam_pos, b.global_position + Vector3.UP * 1.25)
		q.collision_mask = 1
		q.exclude = [get_rid()]
		if not space.intersect_ray(q).is_empty():
			continue
		best_dot = dot
		best_dist = d
	return compute_aim_assist_factor(best_dot, best_dist, best_dot > 0.0)

func _apply_gentle_magnet(strength: float) -> void:
	if strength <= 0.0 or _spectating or get_world_3d() == null:
		return
	var cam_pos: Vector3 = camera.global_position
	var fwd: Vector3 = -camera.global_basis.z
	var best: Node3D = null
	var best_dot: float = 0.991
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	for b in get_tree().get_nodes_in_group("bots"):
		if not is_instance_valid(b) or not b.has_method("is_alive") or not b.is_alive() or b.team == team:
			continue
		var target_pos: Vector3 = b.global_position + Vector3.UP * 1.25
		var to_t: Vector3 = target_pos - cam_pos
		var d: float = to_t.length()
		if d < 1.0 or d > 42.0:
			continue
		var dot: float = fwd.dot(to_t / d)
		if dot <= best_dot:
			continue
		var q := PhysicsRayQueryParameters3D.create(cam_pos, target_pos)
		q.collision_mask = 1
		q.exclude = [get_rid()]
		if not space.intersect_ray(q).is_empty():
			continue
		best_dot = dot
		best = b as Node3D
	if not is_instance_valid(best):
		return
	var local_dir: Vector3 = global_basis.inverse() * (best.global_position + Vector3.UP * 1.25 - cam_pos).normalized()
	var yaw_error: float = atan2(-local_dir.x, -local_dir.z)
	var pitch_error: float = atan2(local_dir.y, Vector2(local_dir.x, local_dir.z).length()) - head.rotation.x
	rotate_y(clampf(yaw_error, -0.045, 0.045) * strength)
	head.rotation.x = clampf(head.rotation.x + clampf(pitch_error, -0.035, 0.035) * strength, deg_to_rad(-84), deg_to_rad(84))

func apply_gyro(ang_vel: Vector3, delta: float) -> void:
	if _spectating or not is_instance_valid(GameSettings):
		return
	var g_mode: int = GameSettings.gyro_mode
	if g_mode == 0 or not GameSettings.gyro_enabled:
		return
	if g_mode == 2 and _scope_level <= 0 and not _ads_active:
		return
	var look_rate: Vector2 = compute_gyro_look_delta(ang_vel, GameSettings.gyro_sensitivity, _scope_level > 0)
	rotate_y(look_rate.x * delta)
	head.rotation.x = clampf(head.rotation.x + look_rate.y * delta, deg_to_rad(-84), deg_to_rad(84))

static func resolve_grenade_throw_id(preferred_id: String, grenade_counts: Dictionary) -> String:
	return preferred_id if int(grenade_counts.get(preferred_id, 0)) > 0 else ""

func get_available_grenades() -> Array[String]:
	var available: Array[String] = []
	for grenade_id in ["he_grenade", "flashbang", "smoke_grenade", "molotov"]:
		if int(grenades.get(grenade_id, 0)) > 0:
			available.append(grenade_id)
	return available

func arm_grenade(grenade_id: String) -> bool:
	if _spectating or _planting or _defusing or int(grenades.get(grenade_id, 0)) <= 0:
		return false
	_cancel_reload()
	_burst_remaining = 0
	_burst_timer = 0.0
	_scope_level = 0
	_ads_active = false
	_touch_firing = false
	selected_grenade = grenade_id
	_grenade_armed = true
	_cooking_grenade = false
	_grenade_pullback = false
	_grenade_underhand = false
	_hide_nade_arc()
	if is_instance_valid(weapon_rig):
		weapon_rig.set_ads(false)
		weapon_rig.show_utility(grenade_id)
	AudioManager.play_2d("weapon_draw", -5.0, 0.05)
	var w_id: String = active_weapon_id()
	var a: Array = ammo_map.get(w_id, [0, 0])
	weapon_state_changed.emit(w_id, int(a[0]), int(a[1]), _scope_level, _reloading)
	return true

func disarm_grenade(play_redraw: bool = true) -> void:
	if not _grenade_armed and not _cooking_grenade and not _grenade_pullback:
		return
	_grenade_armed = false
	_cooking_grenade = false
	_grenade_pullback = false
	_grenade_underhand = false
	_hide_nade_arc()
	if is_instance_valid(weapon_rig) and not _planting and not _defusing:
		weapon_rig.set_grenade_pullback(false)
		weapon_rig.clear_utility(play_redraw)
	var w_id: String = active_weapon_id()
	var a: Array = ammo_map.get(w_id, [0, 0])
	weapon_state_changed.emit(w_id, int(a[0]), int(a[1]), _scope_level, _reloading)

func begin_grenade_throw(underhand: bool = false) -> bool:
	if not _grenade_armed or _spectating or _planting or _defusing:
		return false
	var throw_id: String = resolve_grenade_throw_id(selected_grenade, grenades)
	if throw_id.is_empty():
		disarm_grenade(true)
		return false
	selected_grenade = throw_id
	_grenade_pullback = true
	_cooking_grenade = true
	_grenade_underhand = underhand
	_ensure_nade_arc()
	if is_instance_valid(weapon_rig):
		weapon_rig.set_grenade_pullback(true, underhand)
	AudioManager.play_2d("grenade_pin", -4.0, 0.04)
	return true

func release_grenade_throw() -> bool:
	if not _grenade_pullback:
		return false
	var under: bool = _grenade_underhand
	_grenade_pullback = false
	_cooking_grenade = false
	_grenade_underhand = false
	_hide_nade_arc()
	throw_grenade(under)
	return true

func throw_armed_grenade() -> bool:
	if not _grenade_armed:
		return false
	_grenade_pullback = false
	_cooking_grenade = false
	_grenade_underhand = false
	_hide_nade_arc()
	throw_grenade(false)
	return true

func throw_grenade(underhand: bool = false) -> void:
	if _spectating:
		return
	var throw_id: String = resolve_grenade_throw_id(selected_grenade, grenades)
	if throw_id.is_empty():
		disarm_grenade(true)
		return
	selected_grenade = throw_id
	_grenade_armed = false
	_grenade_pullback = false
	_cooking_grenade = false
	_grenade_underhand = false
	_hide_nade_arc()
	var g := GrenadeEntity.new()
	g.kind = throw_id
	g.owner_actor = self
	g.owner_team = team
	var spawn_parent: Node = get_tree().current_scene if get_tree().current_scene != null else get_tree().root
	spawn_parent.add_child(g)
	g.global_position = camera.global_position - camera.global_basis.z * 0.55 - Vector3.UP * 0.05
	g.linear_velocity = compute_grenade_throw_velocity(camera.global_basis, velocity, underhand)
	g.angular_velocity = camera.global_basis.x * (9.0 if not underhand else -5.5) + Vector3(0.0, 2.5, 0.0)
	grenades[throw_id] = maxi(int(grenades.get(throw_id, 0)) - 1, 0)
	if int(grenades.get(selected_grenade, 0)) <= 0:
		var rem: Array[String] = get_available_grenades()
		if not rem.is_empty():
			selected_grenade = rem[0]
	if is_instance_valid(weapon_rig):
		if is_inside_tree():
			weapon_rig.play_utility_throw(underhand)
		else:
			weapon_rig.clear_utility(false)
	AudioManager.play_2d("knife_swing", -5.0, 0.08)
	if is_instance_valid(GameSettings):
		GameSettings.trigger_haptic("fire", 25)
	health_changed.emit(health, armor, has_helmet)
	var w_id: String = active_weapon_id()
	var a: Array = ammo_map.get(w_id, [0, 0])
	weapon_state_changed.emit(w_id, int(a[0]), int(a[1]), _scope_level, _reloading)

func try_bomb_action(pressed: bool) -> void:
	var mm := get_tree().get_first_node_in_group("match_manager") as MatchManager
	if not is_instance_valid(mm):
		return
	if pressed:
		if mm.can_player_plant(global_position):
			_planting = mm.begin_plant(team, global_position, self)
			if _planting:
				_cancel_reload()
				cancel_grenade_aim()
				_scope_level = 0
				_ads_active = false
				if is_instance_valid(weapon_rig):
					weapon_rig.set_ads(false)
					weapon_rig.show_utility("c4_plant")
				return
		if mm.can_player_defuse(global_position):
			_defusing = mm.begin_defuse(team, has_defuse_kit, self)
			if _defusing:
				_cancel_reload()
				cancel_grenade_aim()
				_scope_level = 0
				_ads_active = false
				if is_instance_valid(weapon_rig):
					weapon_rig.set_ads(false)
					weapon_rig.show_utility("c4_defuse")
				return
		var dw_near: DroppedWeapon = _find_nearest_dropped_weapon(2.6)
		if dw_near != null:
			dw_near.pickup(self)
			return
	else:
		var cleared_util: bool = false
		if _planting:
			mm.cancel_plant(team)
			_planting = false
			cleared_util = true
		if _defusing:
			mm.cancel_defuse(team)
			_defusing = false
			cleared_util = true
		if cleared_util and is_instance_valid(weapon_rig):
			weapon_rig.clear_utility(is_alive())

func apply_flash(seconds: float) -> void:
	_flash_alpha = clampf(_flash_alpha + seconds * 0.72, 0.0, 1.0)

func add_camera_shake(intensity: float) -> void:
	_shake_amount = minf(_shake_amount + intensity, 6.0)

func _process(delta: float) -> void:
	if _death_camera_active:
		_shake_amount = 0.0
		_update_death_camera(delta)
		return
	if _spectating:
		_shake_amount = 0.0
		_update_spectator(delta)
		return
	_cooldown = maxf(_cooldown - delta, 0.0)
	if _reloading:
		_reload_elapsed += delta
	_spray_reset_timer = maxf(_spray_reset_timer - delta, 0.0)
	if _spray_reset_timer <= 0.0:
		_spray_index = maxi(_spray_index - 1, 0)
		_spray_reset_timer = 0.075

	# Drain buffered touch aim-smoothing remainder (zero lost swipe distance!)
	if _smooth_look_buf.length_squared() > 0.00000001:
		var sm_p: float = clampf(GameSettings.aim_smoothing, 0.0, 1.0) if is_instance_valid(GameSettings) else 0.0
		var drain: float = 1.0 if sm_p <= 0.03 else clampf(1.0 - exp(-lerpf(38.0, 14.0, sm_p) * delta), 0.0, 1.0)
		var step_v: Vector2 = _smooth_look_buf * drain
		_smooth_look_buf -= step_v
		rotate_y(step_v.x)
		var max_p_d: float = deg_to_rad(84)
		var raw_p_d: float = head.rotation.x + step_v.y
		head.rotation.x = clampf(raw_p_d, -max_p_d, max_p_d)
		if raw_p_d <= -max_p_d or raw_p_d >= max_p_d:
			_smooth_look_buf.y = 0.0

	# Smooth eye height across crouch transitions and automatic stair climbing
	_stair_eye_offset = lerpf(_stair_eye_offset, 0.0, 1.0 - exp(-22.0 * delta))
	head.position.y = lerpf(head.position.y, _eye_target_y, 1.0 - exp(-18.0 * delta)) + _stair_eye_offset * 0.25

	# Smooth spring-damped viewpunch recovery + damped explosion camera shake
	_view_punch = _view_punch.lerp(Vector2.ZERO, 1.0 - exp(-11.0 * delta))
	_shake_amount = maxf(_shake_amount - delta * 6.5, 0.0)
	var sp: float = randf_range(-_shake_amount, _shake_amount)
	var sy: float = randf_range(-_shake_amount, _shake_amount)
	var sr: float = randf_range(-_shake_amount * 0.55, _shake_amount * 0.55)
	camera.rotation = Vector3(deg_to_rad(_view_punch.x + sp), deg_to_rad(_view_punch.y + sy), deg_to_rad(sr))

	# Smooth FOV for sniper scope and tactical ADS
	var base_fov := GameSettings.fov if is_instance_valid(GameSettings) else 82.0
	var target_fov: float = base_fov if (_scope_level == 0 and not _ads_active) else (38.0 if _scope_level == 1 else (18.0 if _scope_level == 2 else base_fov * 0.78))
	camera.fov = lerpf(camera.fov, target_fov, 1.0 - exp(-16.0 * delta))

	# Flash decay
	_flash_alpha = maxf(_flash_alpha - delta * 0.42, 0.0)

	if _cooking_grenade:
		_update_grenade_arc()

	# Firing logic (supports tap semi-auto, 3-round burst, AND hold full-auto!)
	var mm := get_tree().get_first_node_in_group("match_manager") as MatchManager
	var buy_open := is_instance_valid(mm) and mm.is_buy_frozen()
	if _burst_remaining > 0:
		_burst_timer -= delta
		if _reloading or _planting or _defusing or _cooking_grenade or buy_open or active_weapon_id() != _burst_weapon_id:
			_burst_remaining = 0
		elif _burst_timer <= 0.0:
			_burst_remaining -= 1
			var w_b: Dictionary = WeaponDB.get_weapon(_burst_weapon_id)
			var b_int: float = float(w_b.get("burst_interval", 0.058))
			var b_cd: float = float(w_b.get("burst_cooldown", 0.36))
			var fired_b: bool = _try_fire(false, true)
			if not fired_b:
				_burst_remaining = 0
			elif _burst_remaining > 0:
				_burst_timer = b_int
				_cooldown = b_int
			else:
				_cooldown = b_cd
	var desktop_fire: bool = (not OS.has_feature("mobile")) and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED) and Input.is_action_pressed("fire")
	var fire_down: bool = (_touch_firing or desktop_fire) and not buy_open and not _planting and not _defusing and not _cooking_grenade and not _grenade_armed
	if fire_down:
		var cur_wid: String = active_weapon_id()
		var w := WeaponDB.get_weapon(cur_wid)
		if is_burst_enabled(cur_wid):
			if not _trigger_held_last and _burst_remaining == 0 and _cooldown <= 0.0:
				if _try_fire(false, true):
					var post_arr: Array = ammo_map.get(cur_wid, [0, 0])
					var extra: int = mini(int(w.get("burst_count", 3)) - 1, int(post_arr[0]))
					if extra > 0:
						_burst_remaining = extra
						_burst_weapon_id = cur_wid
						_burst_timer = float(w.get("burst_interval", 0.058))
						_cooldown = _burst_timer
					else:
						_cooldown = float(w.get("burst_cooldown", 0.36))
		elif bool(w.get("auto", false)) or not _trigger_held_last:
			_try_fire()
	_trigger_held_last = fire_down

	# Bloom calculation for dynamic crosshair
	var hspeed := Vector2(velocity.x, velocity.z).length()
	var move_bloom := clampf(hspeed / 6.2, 0.0, 1.0) * 1.15
	if not is_on_floor():
		move_bloom = 2.0
	elif _crouching:
		move_bloom *= 0.45
	_shot_bloom = maxf(_shot_bloom - delta * 2.6, 0.0)
	var desired_bloom: float = compute_crosshair_bloom(move_bloom, _shot_bloom)
	_bloom = lerpf(_bloom, desired_bloom, 1.0 - exp(-10.0 * delta))
	crosshair_bloom_changed.emit(_bloom)

	# Update procedural weapon motion using the actual movement stance.
	var strafe_in := Input.get_axis("move_left", "move_right")
	weapon_rig.update_motion(delta, hspeed, strafe_in, is_on_floor(), _scope_level > 0, Input.is_action_pressed("walk"), _crouching)

	# Objective hint & plant/defuse safety state
	if is_instance_valid(mm):
		_can_plant_here = mm.can_player_plant(global_position)
		_can_defuse_here = mm.can_player_defuse(global_position)
		_near_weapon_name = ""
		if not _can_plant_here and not _can_defuse_here:
			var dw_prompt: DroppedWeapon = _find_nearest_dropped_weapon(2.6)
			if dw_prompt != null:
				_near_weapon_name = str(WeaponDB.get_weapon(dw_prompt.weapon_id).get("name", ""))
		var cleared_util: bool = false
		if _planting and (mm.bomb_planted or not mm.planting or not mm.can_player_plant(global_position)):
			mm.cancel_plant(team)
			_planting = false
			cleared_util = true
		if _defusing and (not mm.bomb_planted or global_position.distance_to(mm.bomb_pos) > 4.2):
			mm.cancel_defuse(team)
			_defusing = false
			cleared_util = true
		if cleared_util and is_instance_valid(weapon_rig):
			weapon_rig.clear_utility(is_alive())

func _physics_process(delta: float) -> void:
	_spawn_protection_timer = maxf(_spawn_protection_timer - delta, 0.0)
	if _spectating:
		return
	var mm := get_tree().get_first_node_in_group("match_manager") as MatchManager
	var frozen := is_instance_valid(mm) and mm.is_buy_frozen()

	if Input.is_action_just_pressed("crouch"):
		toggle_crouch()
	if Input.is_action_just_pressed("jump"):
		request_jump()
	if Input.is_action_just_pressed("reload"):
		start_reload()
	if Input.is_action_just_pressed("inspect"):
		start_inspect()
	if Input.is_action_just_pressed("slot_primary"):
		switch_to_slot("primary")
	if Input.is_action_just_pressed("slot_secondary"):
		switch_to_slot("secondary")
	if Input.is_action_just_pressed("slot_knife"):
		switch_to_slot("knife")
	if Input.is_action_just_pressed("quick_switch"):
		quick_switch()
	if Input.is_action_just_pressed("drop_weapon"):
		drop_primary_weapon()
	if Input.is_action_just_pressed("grenade_throw"):
		set_grenade_aiming(true)
	if Input.is_action_just_released("grenade_throw"):
		set_grenade_aiming(false)
	if (not OS.has_feature("mobile")) and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED):
		if _grenade_armed:
			if Input.is_action_just_pressed("fire"):
				begin_grenade_throw(false)
			if Input.is_action_just_released("fire"):
				release_grenade_throw()
			if Input.is_action_just_pressed("aim"):
				begin_grenade_throw(true)
			if Input.is_action_just_released("aim"):
				release_grenade_throw()
		elif Input.is_action_just_pressed("aim"):
			toggle_scope()
	if Input.is_action_just_pressed("use"):
		try_bomb_action(true)
	if Input.is_action_just_released("use"):
		try_bomb_action(false)

	if _jump_queued:
		_jump_queued = false
		if _crouching and _has_standing_clearance():
			toggle_crouch()
		_jump_buf = JUMP_BUFFER

	var grounded := is_on_floor()
	if grounded and not _was_grounded:
		weapon_rig.add_land_dip(0.048)
		AudioManager.play_2d("land_thud", -9.0, 0.08)
	_was_grounded = grounded

	if grounded:
		_coyote = COYOTE_TIME
	else:
		_coyote = maxf(0.0, _coyote - delta)
		velocity.y -= GRAVITY * delta

	if _jump_buf > 0.0 and _coyote > 0.0 and not frozen:
		velocity.y = JUMP_VEL
		_jump_buf = 0.0
		_coyote = 0.0
	else:
		_jump_buf = maxf(0.0, _jump_buf - delta)

	var in_vec := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if frozen or _defusing or _planting:
		in_vec = Vector2.ZERO
	var dir := (global_basis * Vector3(in_vec.x, 0, in_vec.y)).normalized()
	var w := WeaponDB.get_weapon(active_weapon_id())
	var max_spd := get_effective_move_speed(w, Input.is_action_pressed("walk"), _crouching, _scope_level > 0)
	var accel: float = GROUND_ACCELERATION if grounded else AIR_ACCELERATION
	var horizontal_velocity: Vector2 = compute_horizontal_velocity(Vector2(velocity.x, velocity.z), Vector2(dir.x, dir.z), max_spd, accel, delta)
	velocity.x = horizontal_velocity.x
	velocity.z = horizontal_velocity.y
	var step_dy: float = _move_and_step(delta, 0.48)
	if step_dy > 0.015:
		_stair_eye_offset = clampf(_stair_eye_offset - step_dy, -0.45, 0.35)

	# Crisp surface-aware footsteps when moving on ground (silent when shift-walking or crouching!)
	var hspd := Vector2(velocity.x, velocity.z).length()
	if grounded and hspd > 2.2 and not Input.is_action_pressed("walk") and not _crouching:
		_step_timer -= delta
		if _step_timer <= 0.0:
			_step_timer = clampf(0.46 - hspd * 0.024, 0.28, 0.44)
			var surf: String = "concrete"
			var qs := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.25, global_position + Vector3.DOWN * 0.5)
			qs.collision_mask = 1
			var hs: Dictionary = get_world_3d().direct_space_state.intersect_ray(qs)
			if not hs.is_empty():
				surf = FXPool.detect_surface(hs.get("collider") as Node)
			AudioManager.play_footstep(global_position, true, _crouching, surf)
			if is_instance_valid(mm):
				mm.broadcast_sound(global_position, 14.0, team, self)
	else:
		_step_timer = 0.12

func _try_fire(heavy_knife: bool = false, from_burst: bool = false) -> bool:
	if _reloading or ((not from_burst) and _cooldown > 0.0) or _planting or _defusing:
		return false
	var w_id := active_weapon_id()
	var w := WeaponDB.get_weapon(w_id)
	if w.is_empty():
		return false
	var is_knife := w_id == "knife"
	var a: Array = ammo_map.get(w_id, [1, 0])
	if not is_knife and int(a[0]) <= 0:
		AudioManager.play_2d("dry_fire", -4.0, 0.04)
		_cooldown = 0.22
		if int(a[1]) > 0:
			start_reload()
		return false

	if not is_knife:
		ammo_map[w_id] = [int(a[0]) - 1, int(a[1])]
	_cooldown = 0.85 if (is_knife and heavy_knife) else float(w.get("fire_rate", 0.12))
	_spray_reset_timer = 0.34

	# Play distinct weapon sound + crisp animation
	var is_sup: bool = is_weapon_suppressed(w_id)
	var sfx_key: String = str(w.get("sfx", "ak47")) if is_sup else str(w.get("unsuppressed_sfx", w.get("sfx", "ak47")))
	AudioManager.play_2d(sfx_key, -1.5 if is_sup else 0.0, 0.032)
	var snd_r: float = 4.5 if is_knife else (12.0 if is_sup else 34.0)
	var mm_f := get_tree().get_first_node_in_group("match_manager") as MatchManager
	if is_instance_valid(mm_f):
		mm_f.broadcast_sound(global_position, snd_r, team, self)
	weapon_rig.play_fire(is_sup, is_knife)
	if not is_knife and is_instance_valid(GameSettings):
		var fire_hap: String = "fire_heavy" if (w_id in ["awp", "ssg08", "nova", "desert_eagle"]) else "fire"
		GameSettings.trigger_haptic(fire_hap, 55)

	var pellets := int(w.get("pellets", 1))
	var spray := WeaponDB.get_spray_offset(w_id, _spray_index)
	_spray_index += 1
	var hspeed := Vector2(velocity.x, velocity.z).length()
	var spread := float(w.get("scoped_spread", w.get("base_spread", 0.003))) if _scope_level > 0 else float(w.get("base_spread", 0.003))
	if not is_on_floor():
		spread += float(w.get("air_spread", 0.08))
	elif hspeed > 1.2:
		spread += float(w.get("move_spread", 0.04)) * clampf(hspeed / 6.0, 0.2, 1.0)
	if _crouching:
		spread *= float(w.get("crouch_spread_mult", 0.6))
	if _ads_active:
		spread *= 0.65
	if WeaponDB.has_detachable_suppressor(w_id) and not is_sup:
		spread *= 1.18
	if from_burst:
		if w_id == "famas":
			spread *= 0.82
		elif w_id == "glock_18":
			spread *= 1.12

	var fx := get_tree().get_first_node_in_group("fx_pool") as FXPool
	var muzzle_pos := weapon_rig.get_muzzle_world_pos()
	if not is_knife and is_instance_valid(fx):
		fx.spawn_shell_casing(weapon_rig.get_ejection_world_pos(), camera.global_basis.x, camera.global_basis.y, global_position.y + 0.02, w_id == "nova")

	for _p in range(pellets):
		_fire_ray(w_id, w, spray, spread, muzzle_pos, fx, is_knife, heavy_knife)

	# Snappy spring viewpunch + bloom
	_view_punch.x = clampf(_view_punch.x + float(w.get("kick_pitch", 1.5)), -8.0, 10.0)
	_view_punch.y = clampf(_view_punch.y + randf_range(-1.0, 1.0) * float(w.get("kick_yaw", 0.5)), -4.0, 4.0)
	_shot_bloom = minf(_shot_bloom + 0.72, 2.2)
	_bloom = maxf(_bloom, compute_crosshair_bloom(0.0, _shot_bloom))

	# AWP & SSG 08 auto-unscope briefly to play satisfying bolt cycle (skip when empty -> reload handles it)
	var post_a: Array = ammo_map.get(w_id, [1, 0])
	var has_round_left: bool = int(post_a[0]) > 0
	if w_id == "awp" or w_id == "ssg08":
		_scope_level = 0
		if has_round_left:
			var bolt_w: String = w_id
			get_tree().create_timer(0.28).timeout.connect(func():
				if is_instance_valid(self) and active_weapon_id() == bolt_w and is_alive() and not _reloading:
					AudioManager.play_2d("awp_bolt", -2.5, 0.025)
					if is_instance_valid(weapon_rig):
						weapon_rig.play_bolt_cycle(0.42)
			)
	elif w_id == "nova" and has_round_left:
		get_tree().create_timer(0.22).timeout.connect(func():
			if is_instance_valid(self) and active_weapon_id() == "nova" and is_alive() and not _reloading:
				AudioManager.play_2d("shotgun_pump", -2.5, 0.025)
		)

	var updated: Array = ammo_map.get(w_id, [1, 0])
	weapon_state_changed.emit(w_id, int(updated[0]), int(updated[1]), _scope_level, false)
	return true

func _fire_ray(w_id: String, w: Dictionary, spray_deg: Vector2, spread: float, muzzle_pos: Vector3, fx: FXPool, is_knife: bool, heavy_knife: bool = false) -> void:
	var origin := camera.global_position
	var basis := camera.global_basis
	var yaw_off := deg_to_rad(spray_deg.x * 0.45) + randf_range(-spread, spread)
	var pitch_off := deg_to_rad(spray_deg.y * 0.45) + randf_range(-spread, spread)
	var dir := (-basis.z + basis.x * tan(yaw_off) + basis.y * tan(pitch_off)).normalized()
	var max_r := float(w.get("range", 180.0))
	var dest := origin + dir * max_r

	var q := PhysicsRayQueryParameters3D.create(origin, dest)
	q.exclude = [get_rid()]
	q.collision_mask = 1 | 2
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		if not is_knife and is_instance_valid(fx):
			fx.spawn_tracer(muzzle_pos, dest)
		return

	var hit_pos: Vector3 = hit.get("position", dest)
	var hit_nrm: Vector3 = hit.get("normal", Vector3.UP)
	var collider: Node = hit.get("collider") as Node
	if not is_knife and is_instance_valid(fx):
		fx.spawn_tracer(muzzle_pos, hit_pos)

	var actor := _find_damageable(collider)
	if actor != null:
		if actor == self or (actor.get("team") != null and int(actor.team) == team):
			return
		var local_y := (actor as Node3D).to_local(hit_pos).y
		var hs_h: float = float(actor.get_headshot_height()) if actor.has_method("get_headshot_height") else 1.38
		var is_hs := local_y >= hs_h
		var dist := origin.distance_to(hit_pos)
		var dmg := _calc_damage(w, dist, is_hs)
		if is_knife:
			if heavy_knife:
				dmg = int(round(float(dmg) * 1.55))
			if is_knife_backstab(-(actor as Node3D).global_basis.z, dir):
				dmg = 150
		var was_alive: bool = actor.has_method("is_alive") and actor.is_alive()
		var hit_tags: Array[String] = []
		if not is_knife and bool(w.get("scope", false)) and _scope_level == 0:
			hit_tags.append("noscope")
		if _flash_alpha >= 0.35:
			hit_tags.append("blind")
		if not is_knife and _shot_passes_smoke(origin, hit_pos):
			hit_tags.append("smoke")
		actor.apply_damage(dmg, team, self, is_hs, w_id, hit_tags)
		var killed: bool = was_alive and actor.has_method("is_alive") and not actor.is_alive()
		if is_knife:
			AudioManager.play_2d("knife_hit", -1.0, 0.05)
		elif is_hs:
			AudioManager.play_2d("headshot_dink", 0.5, 0.03)
		else:
			AudioManager.play_2d("hit_body", -2.5, 0.05)
		if killed:
			AudioManager.play_2d("kill_confirm", -2.5, 0.02)
		if is_instance_valid(fx):
			fx.spawn_impact_sparks(hit_pos, hit_nrm, true, is_hs)
		if is_instance_valid(GameSettings):
			GameSettings.trigger_haptic("headshot" if is_hs else ("kill" if killed else "hit"), 38)
		hit_event.emit(is_hs, killed, dmg, hit_pos)
	else:
		var surf: String = FXPool.detect_surface(collider)
		if not is_knife and is_instance_valid(fx):
			fx.spawn_bullet_hole(hit_pos, hit_nrm)
			fx.spawn_impact_sparks(hit_pos, hit_nrm, false, false, surf)
			AudioManager.play_surface_impact(hit_pos, surf)
		# CS2-style Wallbang penetration through thin wood/metal cover for high-power guns!
		var can_pen: bool = (not is_knife) and (w_id in ["ak47", "m4a4", "m4a1_s", "famas", "awp", "ssg08", "desert_eagle"]) and (surf == "wood" or surf == "metal")
		if can_pen:
			var space_wb := get_world_3d().direct_space_state
			var max_thick: float = 1.15 if (w_id == "awp" or w_id == "ssg08") else 0.72
			var pen_start: Vector3 = hit_pos + dir * max_thick
			var q_exit := PhysicsRayQueryParameters3D.create(pen_start, hit_pos + dir * 0.04)
			q_exit.collision_mask = 1
			var ex_hit: Dictionary = space_wb.intersect_ray(q_exit)
			if not ex_hit.is_empty() and ex_hit.get("collider") == collider:
				var exit_pos: Vector3 = ex_hit.get("position", pen_start)
				var exit_nrm: Vector3 = ex_hit.get("normal", -dir)
				if is_instance_valid(fx):
					fx.spawn_bullet_hole(exit_pos, exit_nrm)
				var q_start: Vector3 = exit_pos + dir * 0.04
				if origin.distance_to(q_start) < max_r:
					var wb_excl: Array[RID] = [get_rid()]
					var ex_rid: Variant = ex_hit.get("rid")
					if ex_rid is RID:
						wb_excl.append(ex_rid as RID)
					var q_wb := PhysicsRayQueryParameters3D.create(q_start, dest)
					q_wb.collision_mask = 1 | 2
					q_wb.exclude = wb_excl
					var wb_hit: Dictionary = space_wb.intersect_ray(q_wb)
					if not wb_hit.is_empty():
						var wb_pos: Vector3 = wb_hit.get("position", dest)
						var wb_nrm: Vector3 = wb_hit.get("normal", Vector3.UP)
						var wb_col: Node = wb_hit.get("collider") as Node
						var wb_actor := _find_damageable(wb_col)
						if wb_actor != null and wb_actor != self and (wb_actor.get("team") == null or int(wb_actor.team) != team):
							var wb_ly: float = (wb_actor as Node3D).to_local(wb_pos).y
							var wb_hs_h: float = float(wb_actor.get_headshot_height()) if wb_actor.has_method("get_headshot_height") else 1.38
							var wb_hs: bool = wb_ly >= wb_hs_h
							var wb_mult: float = 0.62 if (w_id == "awp" or w_id == "ssg08") else (0.50 if surf == "wood" else 0.36)
							var wb_dmg: int = maxi(int(round(float(_calc_damage(w, origin.distance_to(wb_pos), wb_hs)) * wb_mult)), 1)
							var was_al: bool = wb_actor.has_method("is_alive") and wb_actor.is_alive()
							var wb_tags: Array[String] = ["wallbang"]
							if bool(w.get("scope", false)) and _scope_level == 0:
								wb_tags.append("noscope")
							if _flash_alpha >= 0.35:
								wb_tags.append("blind")
							if _shot_passes_smoke(origin, wb_pos):
								wb_tags.append("smoke")
							wb_actor.apply_damage(wb_dmg, team, self, wb_hs, w_id, wb_tags)
							var wb_kill: bool = was_al and wb_actor.has_method("is_alive") and not wb_actor.is_alive()
							AudioManager.play_2d("headshot_dink" if wb_hs else "hit_body", -1.5, 0.04)
							if wb_kill:
								AudioManager.play_2d("kill_confirm", -2.5, 0.02)
							if is_instance_valid(fx):
								fx.spawn_tracer(exit_pos, wb_pos)
								fx.spawn_impact_sparks(wb_pos, wb_nrm, true, wb_hs)
							if is_instance_valid(GameSettings):
								GameSettings.trigger_haptic("headshot" if wb_hs else ("kill" if wb_kill else "hit"), 38)
							hit_event.emit(wb_hs, wb_kill, wb_dmg, wb_pos)

func _shot_passes_smoke(a: Vector3, b: Vector3) -> bool:
	if not is_inside_tree():
		return false
	var ab: Vector3 = b - a
	var ab_len_sq: float = ab.length_squared()
	if ab_len_sq < 0.001:
		return false
	for sc in get_tree().get_nodes_in_group("smoke_clouds"):
		if not is_instance_valid(sc) or not (sc is Node3D):
			continue
		if float(sc.get_meta("opacity", 1.0)) < 0.35:
			continue
		var c: Vector3 = (sc as Node3D).global_position + Vector3.UP * float(sc.get_meta("center_y_offset", 1.65))
		var sr: float = float(sc.get_meta("radius", 4.6))
		var t: float = clampf((c - a).dot(ab) / ab_len_sq, 0.0, 1.0)
		if (a + ab * t).distance_to(c) < sr:
			return true
	return false

func _calc_damage(w: Dictionary, dist: float, is_hs: bool) -> int:
	var base := float(w.get("damage", 25))
	var fstart := float(w.get("falloff_start", 20.0))
	var rmax := float(w.get("range", 180.0))
	var min_m := float(w.get("min_falloff", 0.5))
	var t := clampf((dist - fstart) / maxf(rmax - fstart, 0.01), 0.0, 1.0)
	var d := base * lerpf(1.0, min_m, t)
	if is_hs:
		d *= float(w.get("headshot_mult", 3.5))
	return maxi(roundi(d), 1)

func _find_damageable(n: Node) -> Node:
	var cur := n
	while is_instance_valid(cur):
		if cur.has_method("apply_damage"):
			return cur
		cur = cur.get_parent()
	return null

func grant_spawn_protection(seconds: float = 1.2) -> void:
	_spawn_protection_timer = maxf(_spawn_protection_timer, clampf(seconds, 0.0, 2.5))

func apply_damage(amount: int, attacker_team: int = -1, attacker: Node = null, is_headshot: bool = false, w_id: String = "ak47", hit_tags: Array[String] = []) -> void:
	if amount <= 0 or not is_alive() or attacker_team == team or _spawn_protection_timer > 0.0:
		return
	var dmg_res: Vector2i = WeaponDB.calc_armored_damage(amount, armor, has_helmet, is_headshot, w_id)
	var incoming: int = dmg_res.x
	armor = maxi(armor - dmg_res.y, 0)
	health = maxi(health - incoming, 0)
	var mm_d := get_tree().get_first_node_in_group("match_manager") as MatchManager
	if is_instance_valid(mm_d):
		mm_d.record_damage(attacker, self, incoming)
	AudioManager.play_2d("player_hurt", -3.0, 0.06)
	if is_instance_valid(GameSettings):
		GameSettings.trigger_haptic("damage", 38)
	var apos: Vector3 = (attacker as Node3D).global_position if (is_instance_valid(attacker) and attacker is Node3D) else global_position
	damaged_event.emit(apos, incoming)
	_view_punch.x -= randf_range(0.8, 1.8)
	_view_punch.y += randf_range(-1.2, 1.2)
	health_changed.emit(health, armor, has_helmet)
	if health == 0:
		_cancel_reload()
		_burst_remaining = 0
		_burst_timer = 0.0
		_grenade_armed = false
		_grenade_pullback = false
		_grenade_underhand = false
		_cooking_grenade = false
		_hide_nade_arc()
		cancel_grenade_aim()
		if is_instance_valid(weapon_rig):
			weapon_rig.set_grenade_pullback(false)
			weapon_rig.clear_utility(false)
		_touch_firing = false
		_scope_level = 0
		_ads_active = false
		weapon_rig.set_ads(false)
		var mm := get_tree().get_first_node_in_group("match_manager") as MatchManager
		if _planting:
			_planting = false
			if is_instance_valid(mm):
				mm.cancel_plant(team)
		if _defusing:
			_defusing = false
			if is_instance_valid(mm):
				mm.cancel_defuse(team)
		if is_instance_valid(mm):
			if (mm.mode == "5v5" or mm.mode == "2v2") and not str(owned_slots.get("primary", "")).is_empty() and get_tree().current_scene != null:
				var dw := DroppedWeapon.new()
				dw.weapon_id = str(owned_slots["primary"])
				dw.pickup_lock = 0.5
				dw.position = mm.snap_to_floor(global_position) + Vector3(0.0, 0.03, 0.0)
				get_tree().current_scene.add_child(dw)
			mm.on_elimination(attacker, self, is_headshot, w_id, hit_tags)
		_enter_spectator(attacker)
		player_died.emit()

func _enter_spectator(attacker: Node = null) -> void:
	_spectating = true
	_touch_firing = false
	weapon_rig.visible = false
	var camera_start: Transform3D = camera.global_transform
	_create_death_visual(attacker)
	camera.top_level = true
	camera.global_transform = camera_start
	camera.current = true
	_spec_first_person = true
	_set_spectator_target(_pick_spectator_target(), false)
	_death_camera_start = camera.global_transform
	_death_camera_elapsed = 0.0
	_death_camera_active = true
	var body_focus: Vector3 = global_position + Vector3.UP * 0.84
	var orbit_position: Vector3 = global_position + global_basis.z.normalized() * 3.7 + Vector3.UP * 2.0 + global_basis.x * 0.42
	orbit_position = _resolve_camera_obstruction(body_focus, orbit_position)
	_death_camera_reveal = _make_camera_transform(orbit_position, body_focus)

func _create_death_visual(attacker: Node = null) -> void:
	_cleanup_death_visual()
	var parent_node: Node = get_parent()
	if not is_instance_valid(parent_node):
		return
	var character_path: String = "res://assets/characters/alpha_swat.glb" if team == 0 else "res://assets/characters/bravo_soldier.glb"
	if not _death_character_cache.has(character_path):
		_death_character_cache[character_path] = ResourceLoader.load(character_path) as PackedScene
	var packed: PackedScene = _death_character_cache.get(character_path) as PackedScene
	if packed == null:
		return

	_death_visual_root = Node3D.new()
	_death_visual_root.name = "LocalPlayerDeathBody"
	parent_node.add_child(_death_visual_root)
	_death_visual_root.global_position = global_position
	_death_visual_root.global_rotation = Vector3(0.0, rotation.y, 0.0)

	var character_model: Node3D = packed.instantiate() as Node3D
	if character_model == null:
		_death_visual_root.queue_free()
		_death_visual_root = null
		return
	character_model.name = "DeathCharacterModel"
	character_model.scale = Vector3.ONE * 0.90
	character_model.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	_death_visual_root.add_child(character_model)

	for mesh_node in character_model.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance: MeshInstance3D = mesh_node as MeshInstance3D
		if is_instance_valid(mesh_instance):
			mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	for anim_node in character_model.find_children("*", "AnimationPlayer", true, false):
		var death_anim: AnimationPlayer = anim_node as AnimationPlayer
		if is_instance_valid(death_anim):
			death_anim.stop()

	_death_visual_skeleton = null
	for skeleton_node in character_model.find_children("*", "Skeleton3D", true, false):
		_death_visual_skeleton = skeleton_node as Skeleton3D
		break
	_death_bone_rest_rots.clear()
	_death_bone_global_rest_rots.clear()
	if is_instance_valid(_death_visual_skeleton):
		for bone_name in ["Hips", "Spine02", "Spine01", "Spine", "Head", "LeftShoulder", "RightShoulder", "LeftArm", "RightArm", "LeftForeArm", "RightForeArm"]:
			var bone_index: int = _death_visual_skeleton.find_bone(bone_name)
			if bone_index >= 0:
				_death_bone_rest_rots[bone_name] = _death_visual_skeleton.get_bone_rest(bone_index).basis.get_rotation_quaternion()
				_death_bone_global_rest_rots[bone_name] = _death_visual_skeleton.get_bone_global_rest(bone_index).basis.get_rotation_quaternion()

	var fall_back: bool = true
	if is_instance_valid(attacker) and attacker is Node3D:
		var to_attacker: Vector3 = (attacker as Node3D).global_position - global_position
		if to_attacker.length_squared() > 0.01:
			fall_back = (-global_basis.z).dot(to_attacker.normalized()) >= -0.15
	if is_instance_valid(_death_visual_skeleton):
		_death_visual_skeleton.reset_bone_poses()
		var hips_index: int = _death_visual_skeleton.find_bone("Hips")
		if hips_index >= 0:
			var hips_rest: Transform3D = _death_visual_skeleton.get_bone_rest(hips_index)
			_death_visual_skeleton.set_bone_pose_position(hips_index, hips_rest.origin + Vector3(0.0, -0.06, 0.0))
		var slump_sign: float = -1.0 if fall_back else 1.0
		_pose_death_bone("Spine02", Quaternion(Vector3.RIGHT, deg_to_rad(10.0 * slump_sign)))
		_pose_death_bone("Spine01", Quaternion(Vector3.RIGHT, deg_to_rad(12.0 * slump_sign)))
		_pose_death_bone("Spine", Quaternion(Vector3.UP, deg_to_rad(randf_range(-16.0, 16.0))))
		_pose_death_bone("LeftShoulder", Quaternion(Vector3.FORWARD, deg_to_rad(-9.0)))
		_pose_death_bone("RightShoulder", Quaternion(Vector3.FORWARD, deg_to_rad(9.0)))
		_pose_death_bone("LeftForeArm", Quaternion(Vector3.RIGHT, deg_to_rad(28.0)))
		_pose_death_bone("RightForeArm", Quaternion(Vector3.RIGHT, deg_to_rad(28.0)))
		_pose_death_bone("Head", Quaternion(Vector3.UP, deg_to_rad(randf_range(-24.0, 24.0))) * Quaternion(Vector3.RIGHT, deg_to_rad(16.0 * slump_sign)))

	# Keep the weapon visible on the falling body, using the same compact mount as the bots.
	var weapon_data: Dictionary = WeaponDB.get_weapon(active_weapon_id())
	var weapon_path: String = str(weapon_data.get("model", ""))
	if not weapon_path.is_empty() and ResourceLoader.exists(weapon_path):
		var weapon_scene: PackedScene = ResourceLoader.load(weapon_path) as PackedScene
		if weapon_scene != null:
			var weapon_model: Node3D = weapon_scene.instantiate() as Node3D
			if weapon_model != null:
				weapon_model.name = "DeathWeapon"
				weapon_model.position = Vector3(0.08, 1.23, -0.28)
				weapon_model.rotation_degrees = Vector3(0.0, 4.0, 0.0)
				weapon_model.scale = Vector3.ONE * 0.90
				_death_visual_root.add_child(weapon_model)

	var disc: MeshInstance3D = MeshInstance3D.new()
	var shadow_mesh: CylinderMesh = CylinderMesh.new()
	shadow_mesh.top_radius = 0.40
	shadow_mesh.bottom_radius = 0.40
	shadow_mesh.height = 0.01
	disc.mesh = shadow_mesh
	var shadow_material: StandardMaterial3D = StandardMaterial3D.new()
	shadow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow_material.albedo_color = Color(0.0, 0.0, 0.0, 0.30)
	shadow_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	disc.material_override = shadow_material
	disc.position = Vector3(0.0, 0.02, 0.0)
	_death_visual_root.add_child(disc)

	var target_rotation: Vector3 = Vector3(deg_to_rad(84.0 if fall_back else -86.0), 0.0, deg_to_rad(randf_range(-14.0, 14.0)))
	if is_instance_valid(_death_body_tween):
		_death_body_tween.kill()
	_death_body_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_death_body_tween.tween_property(_death_visual_root, "rotation", target_rotation, 0.62)
	_death_body_tween.parallel().tween_property(_death_visual_root, "position:y", 0.15, 0.62)

func _pose_death_bone(bone_name: String, world_delta: Quaternion) -> void:
	if not is_instance_valid(_death_visual_skeleton):
		return
	if not _death_bone_rest_rots.has(bone_name) or not _death_bone_global_rest_rots.has(bone_name):
		return
	var bone_index: int = _death_visual_skeleton.find_bone(bone_name)
	if bone_index < 0:
		return
	var rest_rotation: Quaternion = _death_bone_rest_rots[bone_name] as Quaternion
	var global_rest_rotation: Quaternion = _death_bone_global_rest_rots[bone_name] as Quaternion
	var local_delta: Quaternion = global_rest_rotation.inverse() * world_delta * global_rest_rotation
	_death_visual_skeleton.set_bone_pose_rotation(bone_index, (rest_rotation * local_delta).normalized())

func _cleanup_death_visual() -> void:
	if is_instance_valid(_death_body_tween):
		_death_body_tween.kill()
		_death_body_tween = null
	if is_instance_valid(_death_visual_root):
		_death_visual_root.queue_free()
	_death_visual_root = null
	_death_visual_skeleton = null
	_death_bone_rest_rots.clear()
	_death_bone_global_rest_rots.clear()

func _make_camera_transform(world_position: Vector3, look_target: Vector3) -> Transform3D:
	var direction: Vector3 = look_target - world_position
	if direction.length_squared() < 0.0001:
		direction = Vector3.FORWARD
	return Transform3D(Basis.looking_at(direction.normalized(), Vector3.UP), world_position)

func _resolve_camera_obstruction(focus: Vector3, desired: Vector3) -> Vector3:
	if not is_inside_tree() or get_world_3d() == null:
		return desired
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(focus, desired, 1)
	query.exclude = [get_rid()]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var hit_position: Vector3 = hit["position"] as Vector3
		return hit_position + (focus - hit_position).normalized() * 0.28
	return desired

func _update_death_camera(delta: float) -> void:
	if not is_instance_valid(camera):
		_death_camera_active = false
		return
	_death_camera_elapsed += maxf(delta, 0.0)
	var reveal_progress: float = clampf(_death_camera_elapsed / DEATH_CAMERA_REVEAL_DURATION, 0.0, 1.0)
	var reveal_eased: float = get_death_camera_blend(reveal_progress)
	camera.global_transform = _death_camera_start.interpolate_with(_death_camera_reveal, reveal_eased)
	if _death_camera_elapsed >= DEATH_CAMERA_REVEAL_DURATION + DEATH_CAMERA_HOLD_DURATION:
		_death_camera_active = false
		if is_instance_valid(get_spectator_target()):
			_begin_spectator_transition(SPECTATOR_CAMERA_BLEND_DURATION)

func _begin_spectator_transition(duration: float) -> void:
	if not is_instance_valid(camera):
		return
	_sync_spectator_viewmodel()
	_spec_blend_from = camera.global_transform
	_spec_blend_duration = maxf(duration, 0.01)
	_spec_blend_remaining = _spec_blend_duration

func _set_spectator_target(next_target: Node3D, sync_viewmodel: bool = true) -> void:
	if _spec_target == next_target:
		if sync_viewmodel:
			_sync_spectator_viewmodel()
		return
	if is_instance_valid(_spec_target) and _spec_target is CombatBot:
		(_spec_target as CombatBot).set_spectator_first_person_view(false)
	_spec_target = next_target
	if sync_viewmodel:
		_sync_spectator_viewmodel()

func _sync_spectator_viewmodel() -> void:
	if not is_instance_valid(weapon_rig):
		return
	if _spec_first_person and is_instance_valid(_spec_target) and _spec_target is CombatBot:
		var watched_bot: CombatBot = _spec_target as CombatBot
		watched_bot.set_spectator_first_person_view(true)
		weapon_rig.set_team(watched_bot.team)
		if weapon_rig.weapon_id != watched_bot.weapon_id:
			weapon_rig.equip(watched_bot.weapon_id)
		weapon_rig.set_ads(false)
		weapon_rig.visible = true
	else:
		if is_instance_valid(_spec_target) and _spec_target is CombatBot:
			(_spec_target as CombatBot).set_spectator_first_person_view(false)
		weapon_rig.visible = false

func _get_spectator_camera_transform() -> Transform3D:
	if not is_instance_valid(_spec_target):
		return camera.global_transform
	if _spec_first_person:
		var forward: Vector3 = (-_spec_target.global_basis.z).normalized()
		if _spec_target is CombatBot:
			forward = (_spec_target as CombatBot).get_spectator_forward()
		var eye_position: Vector3 = _spec_target.global_position + Vector3.UP * 1.56 + forward * 0.24
		return _make_camera_transform(eye_position, eye_position + forward * 12.0)

	var back: Vector3 = _spec_target.global_basis.z.normalized()
	var focus: Vector3 = _spec_target.global_position + Vector3.UP * 1.55
	var desired: Vector3 = _spec_target.global_position + back * 3.6 + Vector3.UP * 2.05
	if is_inside_tree() and get_world_3d() != null:
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(focus, desired, 1)
		var exclusions: Array[RID] = [get_rid()]
		if _spec_target is CollisionObject3D:
			exclusions.append((_spec_target as CollisionObject3D).get_rid())
		query.exclude = exclusions
		var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			var hit_position: Vector3 = hit["position"] as Vector3
			desired = hit_position + (focus - hit_position).normalized() * 0.28
	return _make_camera_transform(desired, _spec_target.global_position + Vector3.UP * 1.25)

func _move_and_step(delta: float, max_step_h: float = 0.48) -> float:
	var was_on_floor: bool = is_on_floor()
	var start_xf: Transform3D = global_transform
	var want_xz := Vector3(velocity.x, 0.0, velocity.z) * delta
	var want_len: float = Vector2(want_xz.x, want_xz.z).length()
	move_and_slide()
	if not was_on_floor or velocity.y > 0.25 or want_len < 0.002:
		return 0.0
	var slid_xz: float = Vector2(global_position.x - start_xf.origin.x, global_position.z - start_xf.origin.z).length()
	if not is_on_wall() and slid_xz >= want_len * 0.72:
		return 0.0

	var rid: RID = get_rid()
	var p := PhysicsTestMotionParameters3D.new()
	var res := PhysicsTestMotionResult3D.new()
	p.exclude_bodies = [rid]
	p.margin = 0.015

	# 1. Probe UP
	p.from = start_xf
	p.motion = Vector3.UP * max_step_h
	var hit_up: bool = PhysicsServer3D.body_test_motion(rid, p, res)
	var up_d: float = res.get_travel().y if hit_up else max_step_h
	if up_d < 0.04:
		return 0.0

	# 2. Probe FORWARD (with single horizontal wall-slide for diagonal stair approaches)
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

	# 3. Probe DOWN onto walkable tread (probe past riser corner so capsule hemisphere lands cleanly)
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

func cycle_spectator(step: int = 1) -> void:
	if not _spectating:
		return
	var ally_grp: String = "team_alpha" if team == 0 else "team_bravo"
	var enemy_grp: String = "team_bravo" if team == 0 else "team_alpha"
	var alive_list: Array[Node3D] = []
	for grp in [ally_grp, enemy_grp]:
		for c in get_tree().get_nodes_in_group(grp):
			if c != self and c is Node3D and c.has_method("is_alive") and c.is_alive():
				alive_list.append(c as Node3D)
		if not alive_list.is_empty() and grp == ally_grp:
			break
	if alive_list.is_empty():
		return
	var idx: int = alive_list.find(_spec_target)
	if idx < 0:
		idx = 0
	else:
		idx = (idx + step + alive_list.size()) % alive_list.size()
	var next_target: Node3D = alive_list[idx]
	if next_target != _spec_target:
		_set_spectator_target(next_target)
		_begin_spectator_transition(0.32)
	AudioManager.play_ui("ui_select")

func toggle_spectator_pov() -> bool:
	_spec_first_person = not _spec_first_person
	_begin_spectator_transition(0.34)
	if is_inside_tree():
		AudioManager.play_ui("ui_switch")
	return _spec_first_person

func is_spectator_first_person() -> bool:
	return _spec_first_person

func get_spectator_target() -> Node3D:
	if is_instance_valid(_spec_target) and _spec_target.has_method("is_alive") and _spec_target.is_alive():
		return _spec_target
	return null

func get_spectator_name() -> String:
	if not is_instance_valid(_spec_target):
		return ""
	if _spec_target is CombatBot:
		return (_spec_target as CombatBot).bot_name
	return "TAKIM ARKADAŞI"

func get_spectator_info() -> Dictionary:
	if not _spectating:
		return {}
	if not is_instance_valid(get_spectator_target()):
		return {"first_person": _spec_first_person}
	if _spec_target is CombatBot:
		var bot := _spec_target as CombatBot
		var mm: MatchManager = (get_tree().get_first_node_in_group("match_manager") as MatchManager) if is_inside_tree() else null
		var k: int = 0
		var a: int = 0
		var d: int = 0
		var has_c4: bool = false
		var callout: String = ""
		if is_instance_valid(mm):
			if mm.stats.has(bot.bot_name):
				var st: Dictionary = mm.stats[bot.bot_name] as Dictionary
				k = int(st.get("kills", 0))
				a = int(st.get("assists", 0))
				d = int(st.get("deaths", 0))
			has_c4 = (not mm.bomb_planted and mm.bomb_carrier == bot)
			if is_instance_valid(mm.map_node) and bot.is_inside_tree():
				callout = mm.map_node.get_callout_name(bot.global_position)
		return {
			"name": bot.bot_name,
			"team": bot.team,
			"health": bot.health,
			"armor": bot.armor,
			"has_helmet": bot.has_helmet,
			"has_defuse_kit": bot.has_defuse_kit,
			"has_c4": has_c4,
			"weapon_id": bot.weapon_id,
			"money": bot.bot_money,
			"kills": k,
			"assists": a,
			"deaths": d,
			"callout": callout,
			"first_person": _spec_first_person,
		}
	return {}

static func compute_spectator_focus_score(nearest_enemy_distance: float, target_distance: float, spotted: bool) -> float:
	# Prefer a teammate already near an engagement, with a small bias toward
	# targets currently visible on the tactical radar. Keep the score bounded.
	var engagement_distance: float = clampf(nearest_enemy_distance, 0.0, 60.0)
	return absf(engagement_distance - 8.0) * 0.70 + maxf(target_distance, 0.0) * 0.06 - (3.0 if spotted else 0.0)

func _pick_spectator_target() -> Node3D:
	var ally_grp: String = "team_alpha" if team == 0 else "team_bravo"
	var enemy_grp: String = "team_bravo" if team == 0 else "team_alpha"
	for grp in [ally_grp, enemy_grp]:
		var opponents: Array = get_tree().get_nodes_in_group(enemy_grp if grp == ally_grp else ally_grp)
		var best_target: Node3D = null
		var best_score: float = INF
		for candidate in get_tree().get_nodes_in_group(grp):
			if candidate == self or not (candidate is Node3D) or not candidate.has_method("is_alive") or not candidate.is_alive():
				continue
			var target: Node3D = candidate as Node3D
			var nearest_enemy_distance: float = 60.0
			for opponent in opponents:
				if opponent == self or not (opponent is Node3D) or not opponent.has_method("is_alive") or not opponent.is_alive():
					continue
				nearest_enemy_distance = minf(nearest_enemy_distance, target.global_position.distance_to((opponent as Node3D).global_position))
			var spotted: bool = target.has_method("is_spotted") and bool(target.call("is_spotted"))
			var score: float = compute_spectator_focus_score(nearest_enemy_distance, global_position.distance_to(target.global_position), spotted)
			if score < best_score:
				best_score = score
				best_target = target
		if is_instance_valid(best_target):
			return best_target
	return null

func _update_spectator(delta: float) -> void:
	var current_target: Node3D = get_spectator_target()
	if not is_instance_valid(current_target):
		var next_target: Node3D = _pick_spectator_target()
		if next_target != _spec_target:
			_set_spectator_target(next_target)
			if is_instance_valid(_spec_target):
				_begin_spectator_transition(0.34)
	if not is_instance_valid(get_spectator_target()):
		return
	var desired: Transform3D = _get_spectator_camera_transform()
	if _spec_blend_remaining > 0.0:
		_spec_blend_remaining = maxf(_spec_blend_remaining - maxf(delta, 0.0), 0.0)
		var blend_progress: float = 1.0 - _spec_blend_remaining / maxf(_spec_blend_duration, 0.01)
		camera.global_transform = _spec_blend_from.interpolate_with(desired, get_death_camera_blend(blend_progress))
	else:
		var follow_alpha: float = 1.0 - exp(-15.0 * maxf(delta, 0.0))
		camera.global_transform = camera.global_transform.interpolate_with(desired, follow_alpha)
	if _spec_first_person and _spec_target is CombatBot and is_instance_valid(weapon_rig):
		var watched_bot: CombatBot = _spec_target as CombatBot
		var watched_speed: float = Vector2(watched_bot.velocity.x, watched_bot.velocity.z).length()
		weapon_rig.update_motion(delta, watched_speed, 0.0, watched_bot.is_on_floor(), false, false, false)
