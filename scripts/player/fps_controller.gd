extends CharacterBody3D
class_name FPSController

signal health_changed(current: int, maximum: int)
signal damage_feedback(world_direction: Vector3, damage_amount: int, headshot: bool)
signal player_died

@export var walk_speed := 2.45
@export var acceleration := 12.0
@export var air_control := 0.35
@export var jump_velocity := 5.0
@export var look_sensitivity := 0.0022
@export var max_health := 100
@export var crouch_speed_multiplier := 0.58
@export var crouch_height := 0.98
@export var standing_height := 1.55

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var weapon: WeaponBase = $Head/Camera3D/WeaponViewModel
@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var body_visual: OperatorVisual = $BodyVisual

var health := 100
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _is_crouching := false
var _jump_buffer_remaining := 0.0
var _jump_request_pending := false
var _coyote_time_remaining := 0.0
const COYOTE_TIME_SECONDS := 0.12
const JUMP_BUFFER_SECONDS := 0.16
const CAMERA_RECOIL_RECOVERY_DEGREES_PER_SECOND := 8.5
const MAX_CAMERA_RECOIL_DEGREES := 9.0
var _look_pitch := 0.0
var _camera_recoil_offset := 0.0
var _camera_tween: Tween
var _weapon_switch_tween: Tween
var _is_switching_weapon := false
var _is_spectating := false
var _spectator_target: Node3D
var _pistol: WeaponBase
var _active_weapon: WeaponBase
var _owned_weapon_ids := {"primary":"ak47", "secondary":"glock_18"}
var armor_points := 0
var has_helmet := false
var has_defuse_kit := false
var _is_defusing := false
var utility_inventory := {"flashbang":0, "smoke_grenade":0, "he_grenade":0, "molotov":0, "decoy":0, "zeus":0}
var _selected_grenade := "he_grenade"
const GRENADE_ORDER := ["he_grenade", "flashbang", "smoke_grenade", "molotov", "decoy"]

func _ready() -> void:
	add_to_group("local_player")
	add_to_group("team_alpha")
	health = max_health
	_look_pitch = head.rotation.x
	body_visual.set_team(0)
	body_visual.set_weapon_key("ak47")
	body_visual.visible = false
	_sync_operator_equipment()
	var settings := get_node_or_null("/root/GameSettings")
	if is_instance_valid(settings):
		camera.fov = clampf(float(settings.get("camera_fov")), 70.0, 110.0)
	_active_weapon = weapon
	weapon.shot_fired.connect(_on_weapon_shot_fired)
	weapon.ammo_changed.connect(_on_ammo_changed)
	weapon.hit_confirmed.connect(_on_weapon_hit_confirmed)
	weapon.headshot_confirmed.connect(_on_weapon_headshot_confirmed)
	_create_pistol()
	_apply_catalog_weapon(weapon, "ak47")
	_apply_catalog_weapon(_pistol, "glock_18")
	_active_weapon = _pistol
	weapon.visible = false
	_pistol.visible = true
	_on_ammo_changed(_active_weapon.magazine_ammo, _active_weapon.reserve_ammo)
	if not InputMap.has_action("weapon_switch"):
		InputMap.add_action("weapon_switch")
	if not InputMap.has_action("use"):
		InputMap.add_action("use")
	if not InputMap.has_action("grenade_throw"):
		InputMap.add_action("grenade_throw")
	if not InputMap.has_action("grenade_cycle"):
		InputMap.add_action("grenade_cycle")
	if not InputMap.has_action("aim"):
		InputMap.add_action("aim")
	if not InputMap.has_action("sprint"):
		InputMap.add_action("sprint")
	call_deferred("_update_utility_hud")
	player_died.connect(_on_player_died)
	call_deferred("_connect_round_reset")
	if not OS.has_feature("mobile"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	health_changed.emit(health, max_health)
	call_deferred("_place_at_alpha_spawn")

func _place_at_alpha_spawn() -> void:
	# Dust II player placement must wait for its asynchronous Recast bake so
	# the spawn resolver can choose a real polygon, not a disconnected ray hit.
	var map := get_tree().get_first_node_in_group("tactical_map") as TacticalMap
	if is_instance_valid(map) and map.selected_map == "Dust II" and bool(map.get_meta("using_production_map", false)):
		var navigation_setup := get_tree().get_first_node_in_group("navigation_setup")
		for _bake_frame in range(240):
			if is_instance_valid(navigation_setup) and bool(navigation_setup.get_meta("navigation_bake_complete", false)):
				break
			await get_tree().physics_frame
		if not is_instance_valid(navigation_setup) or not bool(navigation_setup.get_meta("production_navigation_baked", false)):
			push_error("Player spawn cancelled: Dust II production navigation did not bake.")
			return
	await get_tree().physics_frame
	_place_local_player_at_team_spawn()

func _place_local_player_at_team_spawn() -> void:
	var map := get_tree().get_first_node_in_group("tactical_map") as TacticalMap
	var director := get_tree().get_first_node_in_group("match_director") as MatchDirector
	if not is_instance_valid(map) or not is_instance_valid(director):
		return
	director.register_combatant(self, MatchDirector.Team.ALPHA)
	# The local player is always Alpha. After the half-time side swap Alpha
	# must move from T spawn to CT spawn rather than remaining at the old end.
	var spawn_side := 0 if director.alpha_attacks else 1
	var points := map.get_team_spawn_points(spawn_side, 1)
	if points.is_empty():
		return
	# TacticalMap resolves production-map positions against walkable GLB
	# collision and deliberately excludes its invisible catch floor.
	global_position = points[0]
	velocity = Vector3.ZERO
	rotation.y = 0.0 if spawn_side == 0 else PI

func _connect_round_reset() -> void:
	await get_tree().process_frame
	var director := get_tree().get_first_node_in_group("match_director") as MatchDirector
	if is_instance_valid(director) and not director.round_started.is_connected(_on_round_started):
		director.round_started.connect(_on_round_started)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if _is_spectating:
			_apply_spectator_look(event.relative)
		else:
			_apply_look(event.relative)
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not OS.has_feature("mobile"):
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func request_jump() -> void:
	if _is_spectating or health <= 0:
		return
	# Touch callbacks can arrive between physics ticks. Queue the request here;
	# capsule overlap checks and crouch-jump transitions run in _physics_process.
	_jump_request_pending = true

func apply_touch_look(relative_motion: Vector2) -> void:
	if _is_spectating:
		_apply_spectator_look(relative_motion)
	else:
		_apply_look(relative_motion)

func apply_gyro_look(angular_velocity: Vector3, delta: float, sensitivity: float, vertical_sensitivity: float = 1.0, invert_vertical: bool = false) -> void:
	if _is_spectating or delta <= 0.0:
		return
	# Android reports angular velocity in radians/second. Y drives yaw and X
	# drives pitch in landscape mode; both axes have independent sensitivity.
	var yaw_delta := angular_velocity.y * delta * sensitivity
	var pitch_delta := angular_velocity.x * delta * sensitivity * vertical_sensitivity
	var pitch_direction := 1.0 if invert_vertical else -1.0
	rotate_y(-yaw_delta)
	_look_pitch = clampf(_look_pitch + pitch_delta * pitch_direction, deg_to_rad(-85), deg_to_rad(85))
	_sync_view_pitch()

func _apply_spectator_look(delta: Vector2) -> void:
	camera.rotate_y(-delta.x * look_sensitivity)
	camera.rotation.x = clampf(camera.rotation.x - delta.y * look_sensitivity, deg_to_rad(-75), deg_to_rad(75))

func _apply_look(delta: Vector2) -> void:
	rotate_y(-delta.x * look_sensitivity)
	_look_pitch = clampf(_look_pitch - delta.y * look_sensitivity, deg_to_rad(-85), deg_to_rad(85))
	_sync_view_pitch()

func _sync_view_pitch() -> void:
	# Keep player input and weapon recoil separate so recoil can settle without
	# pulling the player's intentional aim back toward the horizon.
	head.rotation.x = clampf(_look_pitch - _camera_recoil_offset, deg_to_rad(-85), deg_to_rad(85))

func _process(delta: float) -> void:
	if is_instance_valid(body_visual):
		var body_local_velocity := global_transform.basis.inverse() * velocity
		body_visual.set_motion(body_local_velocity, _is_crouching, Input.is_action_pressed("sprint"), Input.is_action_pressed("aim"))
	if _camera_recoil_offset > 0.0:
		_camera_recoil_offset = move_toward(
			_camera_recoil_offset,
			0.0,
			deg_to_rad(CAMERA_RECOIL_RECOVERY_DEGREES_PER_SECOND) * delta
		)
		if not _is_spectating:
			_sync_view_pitch()
	if _is_spectating:
		_update_spectator_camera()
		return
	_update_aim_zoom(delta)
	if Input.is_action_pressed("fire") and not _is_switching_weapon:
		_active_weapon.try_fire()
	if Input.is_action_just_pressed("reload"):
		_active_weapon.reload_weapon()
	if Input.is_action_just_pressed("weapon_switch"):
		_switch_weapon()
	if Input.is_action_just_pressed("use"):
		_try_bomb_interaction()
	if Input.is_action_just_pressed("grenade_throw"):
		_throw_selected_grenade()
	if Input.is_action_just_pressed("grenade_cycle"):
		_cycle_grenade()
	if Input.is_action_just_released("use") and _is_defusing:
		var director := get_tree().get_first_node_in_group("match_director") as MatchDirector
		if is_instance_valid(director):
			director.cancel_defuse(MatchDirector.Team.ALPHA)
		_is_defusing = false

func _sync_operator_equipment() -> void:
	if is_instance_valid(body_visual):
		body_visual.set_equipment(armor_points, has_helmet, has_defuse_kit)


func _update_aim_zoom(delta: float) -> void:
	var settings := get_node_or_null("/root/GameSettings")
	var base_fov := 85.0
	if is_instance_valid(settings):
		base_fov = clampf(float(settings.get("camera_fov")), 70.0, 110.0)
	var target_fov := maxf(52.0, base_fov * 0.72) if Input.is_action_pressed("aim") else base_fov
	camera.fov = lerpf(camera.fov, target_fov, 1.0 - exp(-14.0 * delta))

func _physics_process(delta: float) -> void:
	# Shape overlap queries must run during the physics tick.
	if Input.is_action_just_pressed("crouch"):
		_toggle_crouch()
	if Input.is_action_just_pressed("jump"):
		request_jump()
	if _jump_request_pending:
		_jump_request_pending = false
		if _is_crouching:
			# Crouch-jump stands only when the full capsule fits. A low ceiling
			# consumes the request without leaving a stale buffered jump.
			if _has_standing_clearance():
				_toggle_crouch()
				_jump_buffer_remaining = JUMP_BUFFER_SECONDS
			else:
				_jump_buffer_remaining = 0.0
		else:
			_jump_buffer_remaining = JUMP_BUFFER_SECONDS
	if is_on_floor():
		_coyote_time_remaining = COYOTE_TIME_SECONDS
	else:
		_coyote_time_remaining = maxf(0.0, _coyote_time_remaining - delta)
		velocity.y -= gravity * delta
	if _jump_buffer_remaining > 0.0 and _coyote_time_remaining > 0.0 and not _is_crouching:
		velocity.y = jump_velocity
		_jump_buffer_remaining = 0.0
		_coyote_time_remaining = 0.0
	else:
		_jump_buffer_remaining = maxf(0.0, _jump_buffer_remaining - delta)
	var input_2d := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (global_transform.basis * Vector3(input_2d.x, 0, input_2d.y)).normalized()
	var sprinting := Input.is_action_pressed("sprint") and input_2d.length() > 0.15 and not _is_crouching
	var speed_multiplier := 1.18 if sprinting else 1.0
	var speed := walk_speed * speed_multiplier * (crouch_speed_multiplier if _is_crouching else 1.0)
	var control := 1.0 if is_on_floor() else air_control
	var target := direction * speed
	velocity.x = move_toward(velocity.x, target.x, acceleration * control * delta)
	velocity.z = move_toward(velocity.z, target.z, acceleration * control * delta)
	move_and_slide()

func _create_pistol() -> void:
	_pistol = WeaponBase.new()
	_pistol.name = "SecondaryWeaponViewModel"
	_pistol.position = Vector3(0.25, -0.22, -0.42)
	_pistol.scale = Vector3(0.72, 0.72, 0.72)
	camera.add_child(_pistol)
	var metal := _weapon_material(Color("#303a43"), 0.42, 0.65)
	var grip := _weapon_material(Color("#11171c"), 0.9, 0.0)
	_add_weapon_box(_pistol, "Slide", Vector3(0.0, 0.035, -0.23), Vector3(0.13, 0.12, 0.43), metal)
	_add_weapon_box(_pistol, "Frame", Vector3(0.0, -0.045, -0.18), Vector3(0.12, 0.08, 0.31), metal)
	_add_weapon_box(_pistol, "Grip", Vector3(0.0, -0.17, -0.02), Vector3(0.115, 0.25, 0.14), grip)
	_add_weapon_box(_pistol, "Muzzle", Vector3(0.0, 0.035, -0.47), Vector3(0.075, 0.07, 0.12), grip)
	_pistol.shot_fired.connect(_on_weapon_shot_fired)
	_pistol.ammo_changed.connect(_on_ammo_changed)
	_pistol.hit_confirmed.connect(_on_weapon_hit_confirmed)
	_pistol.headshot_confirmed.connect(_on_weapon_headshot_confirmed)
	_pistol.visible = false
	# Pistol geometry is added after its Node3D _ready callback creates the
	# motion pivot, so move those late-added meshes beneath the pivot as well.
	_pistol.call_deferred("_adopt_visual_children")

func _weapon_material(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material

func _add_weapon_box(parent: Node3D, node_name: String, at: Vector3, dimensions: Vector3, material: Material) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	mesh_instance.mesh = mesh
	mesh_instance.material_override = material
	mesh_instance.position = at
	parent.add_child(mesh_instance)

func _apply_catalog_weapon(target: WeaponBase, weapon_id: String) -> void:
	var data := WeaponCatalog.get_weapon(weapon_id)
	if data.is_empty():
		return
	target.set_weapon_identity(weapon_id, str(data.name))
	target.magazine_size = int(data.mag)
	target.magazine_ammo = target.magazine_size
	target.reserve_ammo = int(data.reserve)
	target.fire_rate = float(data.rate)
	target.damage = int(data.damage)
	target.reload_seconds = float(data.reload)
	target.max_range = float(data.range)
	target.recoil_degrees = float(data.recoil)
	var profile := WeaponCatalog.get_accuracy_profile(weapon_id)
	target.base_spread_degrees = float(profile.base)
	target.movement_spread_degrees = float(profile.move)
	target.airborne_spread_degrees = float(profile.air)
	target.shot_spread_increment = float(profile.shot)
	target.max_shot_spread_degrees = float(profile.max)
	target.spread_recovery_degrees_per_second = float(profile.recovery)
	target.aiming_spread_multiplier = 0.56
	target.crouch_spread_multiplier = 0.72
	target._shot_spread_accumulation = 0.0

func get_weapon_motion_state() -> Dictionary:
	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	var crouched := _is_crouching
	var sprinting := Input.is_action_pressed("sprint") and horizontal_speed > 0.15 and not crouched
	var maximum_speed := maxf(walk_speed * (1.18 if sprinting else 1.0), 0.01)
	return {
		"move_ratio": clampf(horizontal_speed / maximum_speed, 0.0, 1.0) if health > 0 and not _is_spectating else 0.0,
		"grounded": is_on_floor(),
		"crouched": crouched,
		"sprinting": sprinting,
		"aiming": Input.is_action_pressed("aim"),
		"local_velocity": global_transform.basis.inverse() * velocity
	}


func get_current_weapon_spread_degrees() -> float:
	return _active_weapon.get_current_spread_degrees() if is_instance_valid(_active_weapon) else 0.0


func can_buy_at_spawn() -> bool:
	var director := get_tree().get_first_node_in_group("match_director") as MatchDirector
	if not is_instance_valid(director) or not director.can_buy() or _is_spectating:
		return false
	var map := get_tree().get_first_node_in_group("tactical_map") as TacticalMap
	if not is_instance_valid(map):
		return false
	# Alpha changes from the T side to the CT side at half-time.
	var spawn_side := 0 if director.alpha_attacks else 1
	var spawns := map.get_team_spawn_points(spawn_side, 5)
	for spawn in spawns:
		if global_position.distance_to(spawn) <= 12.0:
			return true
	return false

func purchase_weapon(weapon_id: String) -> bool:
	if not can_buy_at_spawn():
		return false
	var data := WeaponCatalog.get_weapon(weapon_id)
	if data.is_empty():
		return false
	var director := get_tree().get_first_node_in_group("match_director") as MatchDirector
	if not is_instance_valid(director):
		return false
	var slot := str(data.slot)
	if slot == "primary" and director.is_pistol_round():
		return false
	if slot == "gear":
		if not _can_purchase_gear(weapon_id):
			return false
		if not director.spend(MatchDirector.Team.ALPHA, int(data.price)):
			return false
		_apply_purchased_gear(weapon_id)
		return true
	if slot != "primary" and slot != "secondary":
		return false
	if not director.spend(MatchDirector.Team.ALPHA, int(data.price)):
		return false
	var target := weapon if slot == "primary" else _pistol
	_apply_catalog_weapon(target, weapon_id)
	_owned_weapon_ids[slot] = weapon_id
	_active_weapon = target
	weapon.visible = target == weapon
	_pistol.visible = target == _pistol
	_on_ammo_changed(target.magazine_ammo, target.reserve_ammo)
	return true

func _can_purchase_gear(gear_id: String) -> bool:
	match gear_id:
		"kevlar":
			return armor_points < 100
		"vesthelm":
			return armor_points < 100 or not has_helmet
		"defusekit":
			return not has_defuse_kit
		"zeus":
			return int(utility_inventory.get("zeus", 0)) < 1
		_:
			return int(utility_inventory.get(gear_id, 0)) < 1

func _apply_purchased_gear(gear_id: String) -> void:
	match gear_id:
		"kevlar":
			armor_points = 100
		"vesthelm":
			armor_points = 100
			has_helmet = true
		"defusekit":
			has_defuse_kit = true
		_:
			utility_inventory[gear_id] = int(utility_inventory.get(gear_id, 0)) + 1
			if GRENADE_ORDER.has(gear_id):
				_selected_grenade = gear_id
	_update_utility_hud()
	_sync_operator_equipment()

func _switch_weapon() -> void:
	if not is_instance_valid(_pistol) or _is_spectating or _is_switching_weapon:
		return
	var previous_weapon := _active_weapon
	var next_weapon: WeaponBase = _pistol if previous_weapon == weapon else weapon
	if not is_instance_valid(previous_weapon) or not is_instance_valid(next_weapon):
		return
	if previous_weapon.reloading:
		previous_weapon.cancel_reload()
	previous_weapon.play_holster_pose()
	next_weapon.play_equip_pose()
	_is_switching_weapon = true
	_active_weapon = next_weapon
	var previous_position := previous_weapon.position
	var next_position := next_weapon.position
	previous_weapon.visible = true
	next_weapon.visible = true
	next_weapon.position = next_position + Vector3(0.0, -0.24, 0.08)
	next_weapon.rotation = next_weapon._base_rotation + Vector3(deg_to_rad(8.0), 0.0, 0.0)
	if _weapon_switch_tween and _weapon_switch_tween.is_running():
		_weapon_switch_tween.kill()
	_weapon_switch_tween = create_tween()
	_weapon_switch_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_weapon_switch_tween.tween_property(previous_weapon, "position", previous_position + Vector3(0.0, -0.28, 0.10), 0.11)
	_weapon_switch_tween.parallel().tween_property(previous_weapon, "rotation:x", previous_weapon.rotation.x - deg_to_rad(9.0), 0.11)
	_weapon_switch_tween.tween_property(next_weapon, "position", next_position, 0.16)
	_weapon_switch_tween.parallel().tween_property(next_weapon, "rotation", next_weapon._base_rotation, 0.16)
	_weapon_switch_tween.tween_callback(_finish_weapon_switch.bind(previous_weapon, previous_position))
	_on_ammo_changed(_active_weapon.magazine_ammo, _active_weapon.reserve_ammo)


func _finish_weapon_switch(previous_weapon: WeaponBase, previous_position: Vector3) -> void:
	if is_instance_valid(previous_weapon):
		previous_weapon.position = previous_position
		previous_weapon.rotation = previous_weapon._base_rotation
		previous_weapon.visible = false
	_is_switching_weapon = false


func get_utility_status() -> Dictionary:
	return {"selected": _selected_grenade, "inventory": utility_inventory.duplicate()}

func _update_utility_hud() -> void:
	var hud := get_tree().get_first_node_in_group("game_hud")
	if is_instance_valid(hud) and hud.has_method("set_utility_info"):
		hud.set_utility_info(_selected_grenade, utility_inventory)

func _next_owned_grenade() -> String:
	var current_index := GRENADE_ORDER.find(_selected_grenade)
	for offset in range(1, GRENADE_ORDER.size() + 1):
		var candidate: String = GRENADE_ORDER[(current_index + offset) % GRENADE_ORDER.size()]
		if int(utility_inventory.get(candidate, 0)) > 0:
			return candidate
	return ""

func _cycle_grenade() -> void:
	if _is_spectating:
		return
	var next_grenade := _next_owned_grenade()
	if next_grenade.is_empty():
		_show_interaction_hint("EL BOMBASI YOK")
		return
	_selected_grenade = next_grenade
	_update_utility_hud()
	_show_interaction_hint("SEÇİLDİ: " + _selected_grenade.to_upper().replace("_", " "))

func _throw_selected_grenade() -> void:
	if _is_spectating:
		return
	if int(utility_inventory.get(_selected_grenade, 0)) <= 0:
		_selected_grenade = _next_owned_grenade()
	var grenade_id := _selected_grenade
	if grenade_id.is_empty() or int(utility_inventory.get(grenade_id, 0)) <= 0:
		_show_interaction_hint("EL BOMBASI YOK")
		_update_utility_hud()
		return
	var grenade_script := load("res://scripts/weapons/grenade_projectile.gd") as Script
	if grenade_script == null:
		_show_interaction_hint("EL BOMBASI YÜKLENEMEDİ")
		return
	var grenade := RigidBody3D.new()
	grenade.set_script(grenade_script)
	grenade.set("grenade_kind", grenade_id)
	grenade.set("throwing_team", 0)
	grenade.set("throwing_actor", self)
	get_tree().current_scene.add_child(grenade)
	grenade.global_position = camera.global_position - camera.global_transform.basis.z * 0.65
	grenade.linear_velocity = -camera.global_transform.basis.z * 13.0 + Vector3.UP * 4.2
	utility_inventory[grenade_id] = maxi(int(utility_inventory.get(grenade_id, 0)) - 1, 0)
	if int(utility_inventory.get(grenade_id, 0)) == 0:
		_selected_grenade = _next_owned_grenade()
	_update_utility_hud()
	_show_interaction_hint(grenade_id.to_upper().replace("_", " ") + " ATILDI")

func _try_bomb_interaction() -> void:
	var director := get_tree().get_first_node_in_group("match_director") as MatchDirector
	var map := get_tree().get_first_node_in_group("tactical_map") as TacticalMap
	if not is_instance_valid(director) or not is_instance_valid(map) or director.state != MatchDirector.MatchState.LIVE:
		return
	if director.get_attacking_team() == MatchDirector.Team.ALPHA and not director.bomb_planted:
		var sites := map.get_bombsite_positions()
		var nearest_site := Vector3.ZERO
		var nearest_distance := INF
		for site_name in sites:
			var site_position: Vector3 = sites[site_name]
			var distance := global_position.distance_to(site_position)
			if distance < nearest_distance:
				nearest_distance = distance
				nearest_site = site_position
		if nearest_distance <= 5.5 and director.plant_bomb(MatchDirector.Team.ALPHA, nearest_site):
			_show_interaction_hint("BOMBA KURULDU")
	elif director.get_defending_team() == MatchDirector.Team.ALPHA and director.bomb_planted:
		if global_position.distance_to(director.bomb_position) <= 5.0:
			_is_defusing = director.begin_defuse(MatchDirector.Team.ALPHA, has_defuse_kit)
			if _is_defusing:
				_show_interaction_hint("İMHA EDİLİYOR — BIRAKMA")

func _show_interaction_hint(message: String) -> void:
	var hud := get_tree().get_first_node_in_group("game_hud")
	if is_instance_valid(hud) and hud.has_method("set_interaction_hint"):
		hud.set_interaction_hint(message)

func _toggle_crouch() -> void:
	# Never expand the capsule into a ceiling or low doorway. This is checked
	# against the standing-sized capsule before changing either collision or view.
	if _is_crouching and not _has_standing_clearance():
		return
	_is_crouching = not _is_crouching
	var shape := collision_shape.shape as CapsuleShape3D
	if shape:
		shape.height = crouch_height if _is_crouching else standing_height
		collision_shape.position.y = shape.height * 0.5
	var target_head_y := 0.88 if _is_crouching else 1.38
	if _camera_tween and _camera_tween.is_running():
		_camera_tween.kill()
	_camera_tween = create_tween()
	_camera_tween.tween_property(head, "position:y", target_head_y, 0.12)

func _has_standing_clearance() -> bool:
	var current_shape := collision_shape.shape as CapsuleShape3D
	if current_shape == null:
		return true
	var standing_shape := current_shape.duplicate() as CapsuleShape3D
	standing_shape.height = maxf(standing_height, standing_shape.radius * 2.0)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = standing_shape
	query.transform = collision_shape.global_transform.translated(
		Vector3.UP * ((standing_shape.height - current_shape.height) * 0.5)
	)
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	query.collide_with_areas = false
	query.margin = 0.02
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

func _on_weapon_shot_fired() -> void:
	if is_instance_valid(body_visual):
		body_visual.play_action("fire")
	# Camera kick follows the equipped weapon's recoil stat instead of using
	# one identical impulse for every pistol, SMG, rifle and sniper.
	var weapon_recoil := 1.4
	if is_instance_valid(_active_weapon):
		weapon_recoil = _active_weapon.recoil_degrees
	var camera_kick := deg_to_rad(clampf(weapon_recoil * 0.55, 0.35, 3.8))
	_camera_recoil_offset = minf(
		_camera_recoil_offset + camera_kick,
		deg_to_rad(MAX_CAMERA_RECOIL_DEGREES)
	)
	_sync_view_pitch()

func _on_ammo_changed(current: int, reserve: int) -> void:
	var hud := get_tree().get_first_node_in_group("game_hud")
	if is_instance_valid(hud) and hud.has_method("set_weapon_info"):
		hud.set_weapon_info(_active_weapon.weapon_name, current, reserve)
	elif is_instance_valid(hud) and hud.has_method("set_ammo"):
		hud.set_ammo(current, reserve)

func _on_weapon_hit_confirmed(_target: Node) -> void:
	var hud := get_tree().get_first_node_in_group("game_hud")
	if is_instance_valid(hud) and hud.has_method("show_hit_marker"):
		hud.show_hit_marker()


func _on_weapon_headshot_confirmed(_target: Node, dealt_damage: int) -> void:
	var hud := get_tree().get_first_node_in_group("game_hud")
	if not is_instance_valid(hud):
		return
	if hud.has_method("show_headshot_marker"):
		hud.show_headshot_marker(dealt_damage)
	elif hud.has_method("set_interaction_hint"):
		hud.set_interaction_hint("KAFA VURUŞU  ·  %d HASAR" % dealt_damage)

func is_alive() -> bool:
	return health > 0

func _on_player_died() -> void:
	var director := get_tree().get_first_node_in_group("match_director") as MatchDirector
	if is_instance_valid(director):
		director.register_player_eliminated(MatchDirector.Team.ALPHA)

func apply_damage(amount: int, attacker_team: int = -1, attacker: Node = null, is_headshot: bool = false) -> void:
	if amount <= 0 or health <= 0:
		return
	var incoming_damage := amount
	if armor_points > 0:
		# Body armor reduces torso damage; a purchased helmet adds stronger
		# protection against headshots. Armor points are the finite absorption pool.
		var armor_ratio := 0.65 if is_headshot and has_helmet else 0.50
		var absorbed := mini(armor_points, int(ceil(float(amount) * armor_ratio)))
		armor_points -= absorbed
		incoming_damage = maxi(amount - absorbed, 1)
	_sync_operator_equipment()
	health = maxi(health - incoming_damage, 0)
	health_changed.emit(health, max_health)
	var incoming_direction := Vector3.ZERO
	if attacker is Node3D:
		incoming_direction = global_position.direction_to((attacker as Node3D).global_position)
	damage_feedback.emit(incoming_direction, incoming_damage, is_headshot)
	if health == 0:
		_jump_request_pending = false
		_jump_buffer_remaining = 0.0
		if is_instance_valid(weapon):
			weapon.cancel_reload()
		weapon.play_hit_reaction()
		if is_instance_valid(_pistol):
			_pistol.cancel_reload()
			_pistol.play_hit_reaction()
		var director := get_tree().get_first_node_in_group("match_director") as MatchDirector
		if is_instance_valid(director):
			director.record_elimination(attacker_team, MatchDirector.Team.ALPHA, attacker, self)
		_is_spectating = true
		_spectator_target = _find_spectator_target()
		velocity = Vector3.ZERO
		body_visual.visible = true
		body_visual.play_action("death")
		camera.top_level = true
		camera.current = true
		weapon.visible = false
		if is_instance_valid(_pistol):
			_pistol.visible = false
		set_physics_process(false)
		set_process(true)
		_update_spectator_camera()
		player_died.emit()

func _get_spectator_candidates() -> Array[Node3D]:
	# Follow living teammates first. Only fall back to opponents when the
	# local team has no survivors, which also supports 1v1 duels.
	var candidates: Array[Node3D] = []
	for group_name in ["team_alpha", "team_bravo"]:
		candidates.clear()
		for candidate in get_tree().get_nodes_in_group(group_name):
			if candidate == self or not candidate is Node3D:
				continue
			if not candidate.has_method("is_alive") or not candidate.is_alive():
				continue
			candidates.append(candidate as Node3D)
		if not candidates.is_empty():
			break
	candidates.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return global_position.distance_squared_to(a.global_position) < global_position.distance_squared_to(b.global_position)
	)
	return candidates

func _find_spectator_target() -> Node3D:
	var candidates := _get_spectator_candidates()
	return candidates[0] if not candidates.is_empty() else null

func is_spectating() -> bool:
	return _is_spectating

func has_spectator_targets() -> bool:
	return not _get_spectator_candidates().is_empty()

func can_cycle_spectator_target() -> bool:
	return _get_spectator_candidates().size() > 1

func get_spectator_target_name() -> String:
	return str(_spectator_target.name) if is_instance_valid(_spectator_target) else "OYUNCU YOK"

func cycle_spectator_target() -> bool:
	if not _is_spectating:
		return false
	var candidates := _get_spectator_candidates()
	if candidates.size() <= 1:
		_spectator_target = candidates[0] if not candidates.is_empty() else null
		_update_spectator_camera()
		return false
	var current_index := candidates.find(_spectator_target)
	var next_index := 0 if current_index < 0 else (current_index + 1) % candidates.size()
	_spectator_target = candidates[next_index]
	_update_spectator_camera()
	return true

func _update_spectator_camera() -> void:
	if not is_instance_valid(_spectator_target):
		_spectator_target = _find_spectator_target()
	if is_instance_valid(_spectator_target):
		var behind := _spectator_target.global_transform.basis.z.normalized()
		camera.global_position = _spectator_target.global_position + behind * 4.2 + Vector3.UP * 2.2
		camera.look_at(_spectator_target.global_position + Vector3.UP * 1.15, Vector3.UP)

func _on_round_started(_round_number: int) -> void:
	if is_instance_valid(weapon):
		weapon.cancel_reload()
	if is_instance_valid(_pistol):
		_pistol.cancel_reload()
	_is_spectating = false
	_spectator_target = null
	health = max_health
	body_visual.visible = false
	body_visual.play_action("respawn")
	armor_points = 0
	has_helmet = false
	has_defuse_kit = false
	_is_defusing = false
	_jump_request_pending = false
	_jump_buffer_remaining = 0.0
	_coyote_time_remaining = 0.0
	utility_inventory = {"flashbang":0, "smoke_grenade":0, "he_grenade":0, "molotov":0, "decoy":0, "zeus":0}
	_selected_grenade = "he_grenade"
	_update_utility_hud()
	_sync_operator_equipment()
	_look_pitch = 0.0
	_camera_recoil_offset = 0.0
	head.rotation = Vector3.ZERO
	velocity = Vector3.ZERO
	_is_crouching = false
	_place_local_player_at_team_spawn()
	var shape := collision_shape.shape as CapsuleShape3D
	if shape:
		shape.height = standing_height
	collision_shape.position.y = standing_height * 0.5
	head.position.y = 1.58
	camera.top_level = false
	camera.position = Vector3.ZERO
	camera.rotation = Vector3.ZERO
	camera.current = true
	weapon.visible = _active_weapon == weapon
	if is_instance_valid(_pistol):
		_pistol.visible = _active_weapon == _pistol
	set_physics_process(true)
	set_process(true)
	health_changed.emit(health, max_health)
