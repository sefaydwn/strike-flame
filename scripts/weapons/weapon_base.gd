extends Node3D
class_name WeaponBase

signal ammo_changed(current: int, reserve: int)
signal shot_fired
signal hit_confirmed(target: Node)
signal headshot_confirmed(target: Node, dealt_damage: int)

@export var weapon_name := "RIFLE"
@export var weapon_asset_key := ""
@export_range(1, 100) var magazine_size := 30
@export_range(0, 500) var reserve_ammo := 90
@export_range(0.04, 1.0) var fire_rate := 0.095
@export_range(1, 100) var damage := 27
@export_range(0.0, 150.0, 0.5) var damage_falloff_start := 18.0
@export_range(0.1, 1.0, 0.01) var minimum_damage_multiplier := 0.55
@export_range(0.4, 6.0) var reload_seconds := 2.2
@export_range(10.0, 500.0) var max_range := 180.0
@export_range(0.0, 8.0) var recoil_degrees := 2.2
@export_range(0.0, 2.0, 0.01) var base_spread_degrees := 0.12
@export_range(0.0, 4.0, 0.05) var movement_spread_degrees := 1.0
@export_range(0.0, 5.0, 0.05) var airborne_spread_degrees := 1.65
@export_range(0.0, 0.5, 0.01) var shot_spread_increment := 0.11
@export_range(0.0, 3.0, 0.05) var max_shot_spread_degrees := 1.05
@export_range(0.1, 8.0, 0.1) var spread_recovery_degrees_per_second := 2.6
@export_range(0.1, 1.0, 0.01) var aiming_spread_multiplier := 0.56
@export_range(0.1, 1.0, 0.01) var crouch_spread_multiplier := 0.72

var magazine_ammo := 30
var cooldown := 0.0
var reloading := false
var _camera: Camera3D
var _base_position := Vector3.ZERO
var _base_rotation := Vector3.ZERO
var _fire_tween: Tween
var _reload_tween: Tween
var _reload_generation := 0
var _reload_magazine: Node3D
var _reload_magazine_position := Vector3.ZERO
var _reload_magazine_rotation := Vector3.ZERO
var _reload_magazine_scale := Vector3.ONE
var _reload_magazine_was_visible := true
var _muzzle_flash: MeshInstance3D
var _motion_pivot: Node3D
var _hands_rig: WeaponHandsRig
var _bob_phase := 0.0
var _aim_blend := 0.0
var _shot_spread_accumulation := 0.0
var _authored_model_instance: Node3D
var _fallback_model_instance: Node3D

func _ready() -> void:
	magazine_ammo = magazine_size
	_camera = get_parent() as Camera3D
	_base_position = position
	_base_rotation = rotation
	_motion_pivot = Node3D.new()
	_motion_pivot.name = "ViewModelMotion"
	add_child(_motion_pivot)
	_adopt_visual_children()
	_attach_authored_weapon_model()
	_hands_rig = WeaponHandsRig.new()
	_hands_rig.name = "WeaponHandsRig"
	_hands_rig.set_weapon_key(weapon_asset_key)
	_motion_pivot.add_child(_hands_rig)
	_create_muzzle_flash()
	ammo_changed.emit(magazine_ammo, reserve_ammo)


func _adopt_visual_children() -> void:
	# Keep procedural sway on a child pivot. Root transforms remain available
	# to fire, reload and weapon-switch tweens without fighting the bob cycle.
	if not is_instance_valid(_motion_pivot):
		return
	for child in get_children():
		if child != _motion_pivot:
			child.reparent(_motion_pivot)
	# Runtime-created pistol meshes are appended after _ready. Once adopted,
	# hide those generic primitives whenever a catalog-specific model exists.
	if is_instance_valid(_authored_model_instance) or is_instance_valid(_fallback_model_instance):
		_hide_default_weapon_meshes()


func set_weapon_identity(asset_key: String, display_name: String) -> void:
	weapon_asset_key = asset_key.strip_edges().to_lower()
	weapon_name = display_name
	_refresh_authored_weapon_model()
	if is_instance_valid(_hands_rig):
		_hands_rig.set_weapon_key(weapon_asset_key)


func play_equip_pose() -> void:
	if is_instance_valid(_hands_rig):
		_hands_rig.play_equip()


func play_holster_pose() -> void:
	if is_instance_valid(_hands_rig):
		_hands_rig.play_holster()


func play_hit_reaction() -> void:
	if is_instance_valid(_hands_rig):
		_hands_rig.play_hit_reaction()


func _attach_authored_weapon_model() -> void:
	_refresh_authored_weapon_model()

func _refresh_authored_weapon_model() -> void:
	if reloading:
		cancel_reload()
	if is_instance_valid(_authored_model_instance):
		_authored_model_instance.queue_free()
		_authored_model_instance = null
	if is_instance_valid(_fallback_model_instance):
		_fallback_model_instance.queue_free()
		_fallback_model_instance = null
	var authored_model: Node3D
	var asset_pipeline := get_node_or_null("/root/AssetPipeline")
	if not weapon_asset_key.is_empty() and asset_pipeline != null:
		authored_model = asset_pipeline.call("instantiate_weapon", weapon_asset_key) as Node3D
	if authored_model != null:
		authored_model.name = "AuthoredWeaponModel"
		_hide_default_weapon_meshes()
		_authored_model_instance = authored_model
		_motion_pivot.add_child(_authored_model_instance)
		return
	if not weapon_asset_key.is_empty():
		_build_weapon_fallback()

func _hide_default_weapon_meshes() -> void:
	if not is_instance_valid(_motion_pivot):
		return
	# Only hide the original direct primitive meshes. Authored/fallback models
	# are nested Node3D roots and their child meshes (magazines, optics, etc.)
	# must remain visible.
	for child in _motion_pivot.get_children():
		if child is MeshInstance3D and child != _muzzle_flash:
			child.visible = false

func _build_weapon_fallback() -> void:
	_hide_default_weapon_meshes()
	var model := Node3D.new()
	model.name = "WeaponSpecificFallback_" + weapon_asset_key
	_fallback_model_instance = model
	_motion_pivot.add_child(model)
	var dark := _weapon_material(Color("#11171b"), 0.82, 0.08)
	var polymer := _weapon_material(Color("#252d31"), 0.78, 0.04)
	var metal := _weapon_material(Color("#515b60"), 0.36, 0.72)
	var accent := _weapon_material(Color("#8c795b"), 0.58, 0.22)
	var is_pistol := weapon_asset_key in ["glock_18", "usp_s", "p2000", "dual_berettas", "p250", "five_seven", "tec9", "cz75", "desert_eagle", "r8_revolver"]
	var is_shotgun := weapon_asset_key in ["nova", "xm1014", "mag7", "sawed_off"]
	var is_sniper := weapon_asset_key in ["ssg08", "awp", "scar20", "g3sg1"]
	var is_lmg := weapon_asset_key in ["m249", "negev"]
	var barrel_length := 0.58 if is_pistol else (1.02 if is_sniper else (0.72 if is_shotgun else 0.82))
	var receiver_length := 0.34 if is_pistol else (0.48 if is_lmg else 0.43)
	var mag_height := 0.17 if is_pistol else (0.34 if weapon_asset_key == "pp_bizon" else (0.28 if is_lmg else 0.22))
	_add_model_box(model, "Receiver", Vector3(0, 0, -0.12), Vector3(0.15, 0.14, receiver_length), metal)
	_add_model_box(model, "TopRail", Vector3(0, 0.105, -0.15), Vector3(0.10, 0.035, receiver_length + 0.12), dark)
	_add_model_cylinder(model, "Barrel", Vector3(0, 0.005, -0.28 - barrel_length * 0.5), 0.025 if not is_pistol else 0.021, barrel_length, metal)
	_add_model_box(model, "MuzzleDevice", Vector3(0, 0.005, -0.30 - barrel_length), Vector3(0.065, 0.065, 0.09), dark)
	_add_model_box(model, "Grip", Vector3(0, -0.17, 0.055), Vector3(0.115, 0.25, 0.14), polymer)
	if not is_pistol:
		_add_model_box(model, "Handguard", Vector3(0, 0.005, -0.37), Vector3(0.145, 0.13, 0.34 if not is_sniper else 0.46), polymer)
		_add_model_box(model, "Stock", Vector3(0, 0.005, 0.30), Vector3(0.13, 0.12, 0.34 if not is_shotgun else 0.25), dark)
		_add_model_box(model, "Magazine", Vector3(0, -0.18, -0.055), Vector3(0.105, mag_height, 0.13), polymer)
		_add_model_box(model, "MagazineBase", Vector3(0, -0.18 - mag_height * 0.5, -0.055), Vector3(0.12, 0.035, 0.15), dark)
		if is_shotgun:
			_add_model_cylinder(model, "TubeMagazine", Vector3(0, -0.105, -0.45), 0.035, 0.54, metal)
			_add_model_box(model, "PumpGrip", Vector3(0, -0.11, -0.40), Vector3(0.17, 0.09, 0.22), accent)
		if is_sniper:
			_add_model_box(model, "ScopeBody", Vector3(0, 0.19, -0.12), Vector3(0.085, 0.09, 0.34), dark)
			_add_model_cylinder(model, "ScopeObjective", Vector3(0, 0.19, -0.31), 0.075, 0.055, metal)
			_add_model_box(model, "ScopeMount", Vector3(0, 0.14, -0.12), Vector3(0.12, 0.06, 0.13), metal)
		if is_lmg:
			_add_model_box(model, "AmmoBox", Vector3(0, -0.20, -0.08), Vector3(0.18, 0.22, 0.22), accent)
	else:
		_add_model_box(model, "Slide", Vector3(0, 0.09, -0.16), Vector3(0.13, 0.09, receiver_length + 0.12), metal)
		_add_model_box(model, "Magazine", Vector3(0, -0.285, 0.045), Vector3(0.075, 0.15, 0.09), dark)
		if weapon_asset_key == "r8_revolver":
			_add_model_cylinder(model, "RevolverCylinder", Vector3(0, -0.01, -0.04), 0.075, 0.15, accent)
		if weapon_asset_key == "desert_eagle":
			_add_model_box(model, "DeagleSlideTop", Vector3(0, 0.15, -0.15), Vector3(0.14, 0.035, 0.36), dark)
	_add_model_box(model, "EjectionPort", Vector3(0.078, 0.045, -0.13), Vector3(0.012, 0.045, 0.13), dark)
	if weapon_asset_key in ["ak47", "galil_ar", "famas", "m4a4", "m4a1_s", "aug", "sg553"]:
		_add_model_box(model, "Optic", Vector3(0, 0.17, -0.13), Vector3(0.09, 0.085, 0.13), dark)
	if is_instance_valid(_muzzle_flash):
		_muzzle_flash.position.z = -0.34 - barrel_length - 0.08

func _weapon_material(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material

func _add_model_box(parent: Node3D, label: String, at: Vector3, dimensions: Vector3, material: Material) -> void:
	var instance := MeshInstance3D.new()
	instance.name = label
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	parent.add_child(instance)

func _add_model_cylinder(parent: Node3D, label: String, at: Vector3, radius: float, length: float, material: Material) -> void:
	var instance := MeshInstance3D.new()
	instance.name = label
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 16
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	instance.rotation.x = deg_to_rad(90.0)
	parent.add_child(instance)

func _process(delta: float) -> void:
	cooldown = maxf(cooldown - delta, 0.0)
	_shot_spread_accumulation = move_toward(
		_shot_spread_accumulation,
		0.0,
		spread_recovery_degrees_per_second * delta
	)
	_update_viewmodel_motion(delta)


func _get_shooter_motion_state() -> Dictionary:
	var shooter := _find_shooter_rig()
	if is_instance_valid(shooter) and shooter.has_method("get_weapon_motion_state"):
		var state: Variant = shooter.call("get_weapon_motion_state")
		if state is Dictionary:
			return state
	return {
		"move_ratio": 0.0,
		"grounded": true,
		"crouched": false,
		"sprinting": false,
		"aiming": false,
		"local_velocity": Vector3.ZERO
	}


func get_current_spread_degrees() -> float:
	var state := _get_shooter_motion_state()
	var move_ratio := clampf(float(state.get("move_ratio", 0.0)), 0.0, 1.0)
	var spread := base_spread_degrees + _shot_spread_accumulation
	spread += move_ratio * movement_spread_degrees
	if not bool(state.get("grounded", true)):
		spread += airborne_spread_degrees
	if bool(state.get("sprinting", false)):
		spread += movement_spread_degrees * 0.35
	if bool(state.get("crouched", false)):
		spread *= crouch_spread_multiplier
	if bool(state.get("aiming", false)):
		spread *= aiming_spread_multiplier
	return maxf(spread, 0.0)


func _register_shot_spread() -> void:
	_shot_spread_accumulation = minf(
		_shot_spread_accumulation + shot_spread_increment,
		max_shot_spread_degrees
	)


func _update_viewmodel_motion(delta: float) -> void:
	if not is_instance_valid(_motion_pivot):
		return
	var state := _get_shooter_motion_state()
	if is_instance_valid(_hands_rig):
		_hands_rig.set_motion_state(state)
	var move_ratio := clampf(float(state.get("move_ratio", 0.0)), 0.0, 1.0)
	var grounded := bool(state.get("grounded", true))
	var crouched := bool(state.get("crouched", false))
	var sprinting := bool(state.get("sprinting", false))
	var aiming := bool(state.get("aiming", false))
	var local_velocity: Vector3 = state.get("local_velocity", Vector3.ZERO)
	_aim_blend = move_toward(_aim_blend, 1.0 if aiming else 0.0, delta * 9.0)

	var bob_weight := move_ratio
	if crouched:
		bob_weight *= 0.48
	if not grounded:
		bob_weight *= 0.22
	bob_weight *= lerpf(1.0, 0.28, _aim_blend)
	if move_ratio > 0.015:
		_bob_phase = fposmod(_bob_phase + delta * (7.5 if not sprinting else 10.5) * (0.55 + move_ratio), TAU)
	var bob_offset := Vector3(
		sin(_bob_phase) * 0.012,
		absf(sin(_bob_phase * 2.0)) * 0.018,
		0.0
	) * bob_weight
	var lateral_ratio := clampf(local_velocity.x / 2.8, -1.0, 1.0)
	var forward_ratio := clampf(local_velocity.z / 3.0, -1.0, 1.0)
	var movement_offset := Vector3(-lateral_ratio * 0.012, 0.0, forward_ratio * 0.008)
	var sprint_offset := Vector3(0.0, -0.045, 0.018) if sprinting else Vector3.ZERO
	var aim_offset := Vector3(-0.105, 0.065, 0.135)
	if weapon_asset_key in ["glock_18", "usp_s", "p2000", "dual_berettas", "p250", "five_seven", "tec9", "cz75", "desert_eagle", "r8_revolver"]:
		aim_offset = Vector3(-0.075, 0.052, 0.095)
	var target_position := bob_offset + movement_offset + sprint_offset * (1.0 - _aim_blend) + aim_offset * _aim_blend
	var target_rotation := Vector3(
		deg_to_rad(-1.4) * move_ratio * (1.0 - _aim_blend),
		deg_to_rad(-0.7) * lateral_ratio * (1.0 - _aim_blend),
		deg_to_rad(-1.25) * lateral_ratio * (1.0 - _aim_blend)
	)
	if sprinting:
		target_rotation.x -= deg_to_rad(1.2) * (1.0 - _aim_blend)
	_motion_pivot.position = _motion_pivot.position.lerp(target_position, 1.0 - exp(-12.0 * delta))
	_motion_pivot.rotation = _motion_pivot.rotation.lerp(target_rotation, 1.0 - exp(-12.0 * delta))


func try_fire() -> bool:
	if reloading or cooldown > 0.0 or magazine_ammo <= 0:
		return false
	magazine_ammo -= 1
	cooldown = fire_rate
	_register_shot_spread()
	_trace_shot()
	_play_fire_feedback()
	ammo_changed.emit(magazine_ammo, reserve_ammo)
	shot_fired.emit()
	return true

func get_damage_at_distance(distance: float, headshot: bool = false) -> int:
	var safe_distance := maxf(distance, 0.0)
	var falloff_span := maxf(max_range - damage_falloff_start, 0.001)
	var falloff_progress := clampf((safe_distance - damage_falloff_start) / falloff_span, 0.0, 1.0)
	var multiplier := lerpf(1.0, minimum_damage_multiplier, falloff_progress)
	var result := maxi(roundi(float(damage) * multiplier), 1)
	return result * 4 if headshot else result


func _trace_shot() -> void:
	if not is_instance_valid(_camera):
		return
	var origin := _camera.global_position
	var spread_radius := tan(deg_to_rad(get_current_spread_degrees())) * sqrt(randf())
	var spread_angle := randf() * TAU
	var shot_direction := (
		-_camera.global_basis.z
		+ _camera.global_basis.x * cos(spread_angle) * spread_radius
		+ _camera.global_basis.y * sin(spread_angle) * spread_radius
	).normalized()
	var destination := origin + shot_direction * max_range
	var query := PhysicsRayQueryParameters3D.create(origin, destination)
	query.collide_with_areas = true
	var shooter := _find_shooter_rig()
	# Exclude the complete shooter rig, not only its root CharacterBody3D.
	# Resolve it through the team actor first, then fall back to the nearest
	# CharacterBody3D so harmless scene-hierarchy changes cannot break firing.
	if is_instance_valid(shooter):
		var excluded_rids: Array[RID] = []
		if shooter is CollisionObject3D:
			excluded_rids.append(shooter.get_rid())
		for child in shooter.find_children("*", "CollisionObject3D", true, false):
			if child is CollisionObject3D:
				excluded_rids.append(child.get_rid())
		query.exclude = excluded_rids
	var hit := _camera.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var collider: Object = hit.get("collider")
	var damage_target: Node = collider as Node
	var shooter_team := _get_shooter_team()
	while is_instance_valid(damage_target):
		if damage_target.has_method("apply_damage"):
			var target_team := _get_node_team(damage_target)
			# Competitive matches do not allow hitscan friendly fire.
			if shooter_team >= 0 and target_team == shooter_team:
				return
			var hit_position: Vector3 = hit.get("position", origin)
			var is_headshot := _is_headshot(damage_target, hit_position)
			var dealt_damage := get_damage_at_distance(origin.distance_to(hit_position), is_headshot)
			damage_target.apply_damage(dealt_damage, shooter_team, _get_shooter_node(), is_headshot)
			hit_confirmed.emit(damage_target)
			if is_headshot:
				headshot_confirmed.emit(damage_target, dealt_damage)
			return
		damage_target = damage_target.get_parent()


func _find_shooter_rig() -> Node:
	var team_actor := _get_shooter_node()
	if is_instance_valid(team_actor):
		return team_actor
	var ancestor := get_parent() as Node
	while is_instance_valid(ancestor):
		if ancestor is CharacterBody3D:
			return ancestor
		ancestor = ancestor.get_parent()
	return null


func _is_headshot(target: Node, world_hit_position: Vector3) -> bool:
	if not target is Node3D:
		return false
	# Player and bot origins are at floor level; their modeled head sits above 1.45m.
	var local_hit := (target as Node3D).to_local(world_hit_position)
	return local_hit.y >= 1.45


func _get_shooter_node() -> Node:
	var shooter := get_parent() as Node
	while is_instance_valid(shooter):
		if shooter.is_in_group("team_alpha") or shooter.is_in_group("team_bravo"):
			return shooter
		shooter = shooter.get_parent()
	return null


func _get_shooter_team() -> int:
	var shooter := get_parent() as Node
	while is_instance_valid(shooter):
		var team := _get_node_team(shooter)
		if team >= 0:
			return team
		shooter = shooter.get_parent()
	return -1


func _get_node_team(node: Node) -> int:
	if node.is_in_group("team_alpha"):
		return int(MatchDirector.Team.ALPHA)
	if node.is_in_group("team_bravo"):
		return int(MatchDirector.Team.BRAVO)
	return -1

func _play_fire_feedback() -> void:
	if _fire_tween and _fire_tween.is_running():
		_fire_tween.kill()
	position = _base_position
	rotation = _base_rotation
	if is_instance_valid(_hands_rig):
		_hands_rig.play_fire_impulse()
	_fire_tween = create_tween()
	_fire_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_fire_tween.tween_property(self, "position", _base_position + Vector3(0.0, 0.012, 0.075), 0.045)
	_fire_tween.parallel().tween_property(self, "rotation", _base_rotation + Vector3(-deg_to_rad(recoil_degrees), 0.0, 0.0), 0.045)
	_fire_tween.set_ease(Tween.EASE_OUT)
	_fire_tween.tween_property(self, "position", _base_position, 0.13)
	_fire_tween.parallel().tween_property(self, "rotation", _base_rotation, 0.16)
	if is_instance_valid(_muzzle_flash):
		_muzzle_flash.visible = true
		get_tree().create_timer(0.045).timeout.connect(_hide_muzzle_flash)

func _create_muzzle_flash() -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.07
	mesh.height = 0.14
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(1.0, 0.58, 0.12, 1.0)
	material.emission_enabled = true
	material.emission = Color(1.0, 0.28, 0.035, 1.0)
	material.emission_energy_multiplier = 3.0
	_muzzle_flash = MeshInstance3D.new()
	_muzzle_flash.name = "MuzzleFlash"
	_muzzle_flash.mesh = mesh
	_muzzle_flash.material_override = material
	_muzzle_flash.position = Vector3(0.0, 0.0, -0.84)
	_muzzle_flash.scale = Vector3.ONE
	_motion_pivot.add_child(_muzzle_flash)
	_muzzle_flash.visible = false

func _hide_muzzle_flash() -> void:
	if is_instance_valid(_muzzle_flash):
		_muzzle_flash.visible = false

func _find_reload_magazine() -> Node3D:
	# Authored viewmodels should name their detachable magazine "Magazine".
	# The same convention is used by the generated fallback models.
	var model_roots: Array[Node] = []
	if is_instance_valid(_authored_model_instance):
		model_roots.append(_authored_model_instance)
	if is_instance_valid(_fallback_model_instance):
		model_roots.append(_fallback_model_instance)
	for model_root in model_roots:
		var candidate := model_root.find_child("Magazine", true, false)
		if candidate is Node3D:
			return candidate as Node3D
	return null


func _restore_reload_magazine(magazine: Node3D, start_position: Vector3, start_rotation: Vector3, start_scale: Vector3, was_visible: bool) -> void:
	if not is_instance_valid(magazine):
		return
	magazine.position = start_position
	magazine.rotation = start_rotation
	magazine.scale = start_scale
	magazine.visible = was_visible


func cancel_reload() -> void:
	if not reloading:
		return
	if is_instance_valid(_hands_rig):
		_hands_rig.cancel_reload()
	# Switching weapons interrupts the reload. The coroutine checks this
	# generation token after its timer so it cannot refill the magazine later.
	_reload_generation += 1
	if _reload_tween and _reload_tween.is_running():
		_reload_tween.kill()
	position = _base_position
	rotation = _base_rotation
	_restore_reload_magazine(
		_reload_magazine,
		_reload_magazine_position,
		_reload_magazine_rotation,
		_reload_magazine_scale,
		_reload_magazine_was_visible
	)
	_reload_tween = null
	_reload_magazine = null
	reloading = false


func reload_weapon() -> void:
	if reloading or magazine_ammo == magazine_size or reserve_ammo <= 0:
		return

	reloading = true
	_reload_generation += 1
	var reload_generation := _reload_generation
	var duration := maxf(reload_seconds, 0.25)
	if is_instance_valid(_hands_rig):
		_hands_rig.play_reload(duration)
	# Do not let a shot's recoil tween fight the reload pose.
	if _fire_tween and _fire_tween.is_running():
		_fire_tween.kill()
	position = _base_position
	rotation = _base_rotation

	_reload_magazine = _find_reload_magazine()
	_reload_magazine_position = _reload_magazine.position if is_instance_valid(_reload_magazine) else Vector3.ZERO
	_reload_magazine_rotation = _reload_magazine.rotation if is_instance_valid(_reload_magazine) else Vector3.ZERO
	_reload_magazine_scale = _reload_magazine.scale if is_instance_valid(_reload_magazine) else Vector3.ONE
	_reload_magazine_was_visible = _reload_magazine.visible if is_instance_valid(_reload_magazine) else false

	_reload_tween = create_tween()
	_reload_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# Lower and cant the weapon while the magazine is pulled free.
	_reload_tween.tween_property(self, "position", _base_position + Vector3(0.0, -0.065, 0.035), duration * 0.18)
	_reload_tween.parallel().tween_property(self, "rotation", _base_rotation + Vector3(-deg_to_rad(10.0), 0.0, deg_to_rad(2.0)), duration * 0.18)
	if is_instance_valid(_reload_magazine):
		_reload_tween.parallel().tween_property(_reload_magazine, "position", _reload_magazine_position + Vector3(0.0, -0.32, 0.10), duration * 0.18)
		# Shrink the detached magazine below the sightline, then restore it on insertion.
		_reload_tween.parallel().tween_property(_reload_magazine, "scale", _reload_magazine_scale * 0.02, duration * 0.18)
	_reload_tween.tween_interval(duration * 0.08)
	if is_instance_valid(_reload_magazine):
		_reload_tween.tween_property(_reload_magazine, "position", _reload_magazine_position, duration * 0.20)
		_reload_tween.parallel().tween_property(_reload_magazine, "scale", _reload_magazine_scale, duration * 0.20)
	# Keep the weapon lowered briefly for the hand/chambering beat, then settle.
	_reload_tween.tween_interval(duration * 0.32)
	_reload_tween.tween_property(self, "position", _base_position, duration * 0.22)
	_reload_tween.parallel().tween_property(self, "rotation", _base_rotation, duration * 0.22)

	await get_tree().create_timer(duration).timeout
	if not is_inside_tree() or reload_generation != _reload_generation:
		return
	if _reload_tween and _reload_tween.is_running():
		_reload_tween.kill()
	position = _base_position
	rotation = _base_rotation
	_restore_reload_magazine(
		_reload_magazine,
		_reload_magazine_position,
		_reload_magazine_rotation,
		_reload_magazine_scale,
		_reload_magazine_was_visible
	)
	_reload_magazine = null

	var needed := magazine_size - magazine_ammo
	var loaded: int = mini(needed, reserve_ammo)
	magazine_ammo += loaded
	reserve_ammo -= loaded
	reloading = false
	_reload_tween = null
	ammo_changed.emit(magazine_ammo, reserve_ammo)
