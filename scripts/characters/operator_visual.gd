extends Node3D
class_name OperatorVisual

## Shared operator rig for bots, spectator bodies and the lobby showcase.
## Meshes are local procedural assets, so the offline build has no downloads.

@export_enum("ALPHA", "BRAVO") var team := 0
@export var weapon_key := "ak47"
@export_range(0.7, 1.15, 0.01) var visual_scale := 0.92
@export var enable_idle_breathing := true

var _materials: Dictionary = {}
var _mesh_nodes: Array[MeshInstance3D] = []
var _helmet_meshes: Array[MeshInstance3D] = []
var _armor_meshes: Array[MeshInstance3D] = []
var _defuse_kit_meshes: Array[MeshInstance3D] = []
var _low_detail_meshes: Array[MeshInstance3D] = []
var _armor_points := 0
var _has_helmet := false
var _has_defuse_kit := false
var _low_detail_enabled := true
var _left_arm: Node3D
var _right_arm: Node3D
var _left_leg: Node3D
var _right_leg: Node3D
var _torso: Node3D
var _head_pivot: Node3D
var _weapon_pivot: Node3D
var _local_velocity := Vector3.ZERO
var _move_blend := 0.0
var _gait_phase := 0.0
var _idle_phase := 0.0
var _fire_kick := 0.0
var _reload_time := 0.0
var _reload_duration := 0.0
var _crouched := false
var _sprinting := false
var _aiming := false
var _dead := false
var _built := false

const WALK_CYCLE_SPEED := 7.4
const RUN_CYCLE_SPEED := 10.2

func _ready() -> void:
	if not _built:
		_build_rig()
	add_to_group("operator_visuals")
	var settings := get_node_or_null("/root/GameSettings")
	if is_instance_valid(settings):
		set_quality_profile(str(settings.get("graphics_quality")))
	_apply_equipment_visibility()
	set_process(true)

func set_team(team_index: int) -> void:
	var next_team := clampi(team_index, 0, 1)
	if team == next_team:
		return
	team = next_team
	if _built:
		_rebuild_palette()

func set_weapon_key(value: String) -> void:
	var next_key := value.strip_edges().to_lower()
	if weapon_key == next_key:
		return
	weapon_key = next_key
	if _built:
		_rebuild_world_weapon()

func set_motion(local_velocity: Vector3, crouched: bool = false, sprinting: bool = false, aiming: bool = false) -> void:
	_local_velocity = local_velocity
	_crouched = crouched
	_sprinting = sprinting
	_aiming = aiming


func set_equipment(armor: int, helmet: bool, defuse_kit: bool) -> void:
	var next_armor := clampi(armor, 0, 100)
	if _armor_points == next_armor and _has_helmet == helmet and _has_defuse_kit == defuse_kit:
		return
	_armor_points = next_armor
	_has_helmet = helmet
	_has_defuse_kit = defuse_kit
	_apply_equipment_visibility()


func set_quality_profile(quality: String) -> void:
	var normalized := quality.strip_edges().to_lower()
	_low_detail_enabled = not (normalized.contains("düşük") or normalized.contains("low") or normalized.contains("performans"))
	_apply_equipment_visibility()


func get_equipment_state() -> Dictionary:
	return {
		"armor_points": _armor_points,
		"has_helmet": _has_helmet,
		"has_defuse_kit": _has_defuse_kit,
		"low_detail_enabled": _low_detail_enabled
	}


func is_helmet_visible() -> bool:
	return not _helmet_meshes.is_empty() and _helmet_meshes[0].visible


func is_armor_visible() -> bool:
	return not _armor_meshes.is_empty() and _armor_meshes[0].visible


func is_defuse_kit_visible() -> bool:
	return not _defuse_kit_meshes.is_empty() and _defuse_kit_meshes[0].visible


func _apply_equipment_visibility() -> void:
	for mesh in _helmet_meshes:
		if is_instance_valid(mesh):
			mesh.visible = _has_helmet
	for mesh in _armor_meshes:
		if is_instance_valid(mesh):
			mesh.visible = _armor_points > 0
	for mesh in _defuse_kit_meshes:
		if is_instance_valid(mesh):
			mesh.visible = _has_defuse_kit
	for mesh in _low_detail_meshes:
		if is_instance_valid(mesh):
			mesh.visible = _low_detail_enabled


func _track_mesh(mesh: MeshInstance3D, target: Array[MeshInstance3D]) -> MeshInstance3D:
	if is_instance_valid(mesh):
		target.append(mesh)
	return mesh


func play_action(action: String) -> void:
	match action.to_lower():
		"fire", "shoot":
			_fire_kick = minf(_fire_kick + 1.0, 2.2)
		"reload":
			_reload_duration = maxf(_reload_duration, 1.45)
			_reload_time = _reload_duration
		"death":
			_dead = true
		"respawn", "idle":
			_dead = false
			if is_instance_valid(_weapon_pivot):
				_weapon_pivot.visible = true

func is_built() -> bool:
	return _built

func get_mesh_count() -> int:
	return _mesh_nodes.size()

func get_motion_blend() -> float:
	return _move_blend

func _process(delta: float) -> void:
	if not _built:
		return
	_idle_phase += delta
	_fire_kick = move_toward(_fire_kick, 0.0, delta * 5.8)
	if _reload_time > 0.0:
		_reload_time = maxf(_reload_time - delta, 0.0)
	var horizontal := Vector2(_local_velocity.x, _local_velocity.z).length()
	var target_blend := clampf(horizontal / 3.8, 0.0, 1.0)
	if _dead:
		target_blend = 0.0
	_move_blend = move_toward(_move_blend, target_blend, delta * 5.5)
	if horizontal > 0.08 and not _dead:
		var cadence := RUN_CYCLE_SPEED if _sprinting else WALK_CYCLE_SPEED
		_gait_phase = fposmod(_gait_phase + delta * cadence * (0.55 + _move_blend), TAU)
	else:
		_gait_phase = lerpf(_gait_phase, 0.0, 1.0 - exp(-delta * 4.5))

	var stride := sin(_gait_phase) * _move_blend
	var counter_stride := cos(_gait_phase) * _move_blend
	var crouch_drop := -0.23 if _crouched else 0.0
	var bob := absf(sin(_gait_phase * 2.0)) * 0.035 * _move_blend
	if enable_idle_breathing and _move_blend < 0.02 and not _dead:
		bob += sin(_idle_phase * 1.7) * 0.006

	_left_leg.rotation.x = stride * (0.50 if not _crouched else 0.24)
	_right_leg.rotation.x = -stride * (0.50 if not _crouched else 0.24)
	_left_leg.rotation.z = counter_stride * 0.035
	_right_leg.rotation.z = -counter_stride * 0.035

	var aim_pose := 1.0 if _aiming else 0.0
	var arm_swing := stride * (0.25 if not _aiming else 0.07)
	_left_arm.rotation.x = -0.46 - arm_swing - aim_pose * 0.10
	_right_arm.rotation.x = -0.52 + arm_swing - aim_pose * 0.08
	_left_arm.rotation.z = 0.08 + counter_stride * 0.025
	_right_arm.rotation.z = -0.08 - counter_stride * 0.025
	_torso.rotation.z = clampf(_local_velocity.x / 4.0, -0.12, 0.12) * 0.55
	_torso.position.y = bob + crouch_drop
	_head_pivot.rotation.x = -0.025 if _aiming else 0.0
	_head_pivot.position.y = 1.60 + bob * 0.45 + crouch_drop
	_weapon_pivot.position.y = 1.18 + bob * 0.55 + crouch_drop
	_weapon_pivot.rotation.x = -0.06 - _fire_kick * 0.075
	_weapon_pivot.rotation.z = -0.10 if _sprinting else -0.035
	if _reload_time > 0.0:
		var progress := 1.0 - _reload_time / maxf(_reload_duration, 0.01)
		var reload_weight := sin(progress * PI)
		_left_arm.rotation.x -= reload_weight * 0.70
		_left_arm.rotation.z += reload_weight * 0.28
	if _dead:
		_torso.rotation.z = lerpf(_torso.rotation.z, deg_to_rad(72.0), delta * 2.0)
		_head_pivot.rotation.x = lerpf(_head_pivot.rotation.x, deg_to_rad(-25.0), delta * 2.0)
		_weapon_pivot.visible = false

func _build_rig() -> void:
	if _built:
		return
	scale = Vector3.ONE * visual_scale
	_create_palette()
	_torso = Node3D.new()
	_torso.name = "TorsoRig"
	add_child(_torso)

	_add_capsule(_torso, "Pelvis", Vector3(0.0, 0.79, 0.01), 0.235, 0.34, _mat("pants"))
	_add_capsule(_torso, "Torso", Vector3(0.0, 1.19, 0.0), 0.275, 0.62, _mat("uniform"))
	_add_capsule(_torso, "Neck", Vector3(0.0, 1.53, 0.0), 0.095, 0.17, _mat("skin"))
	_add_box(_torso, "CarrierBase", Vector3(0.0, 1.22, -0.155), Vector3(0.47, 0.48, 0.16), _mat("carrier"))
	_add_box(_torso, "CarrierChestPanel", Vector3(0.0, 1.35, -0.245), Vector3(0.34, 0.20, 0.035), _mat("accent"))
	_add_box(_torso, "CarrierLowerPanel", Vector3(0.0, 1.10, -0.245), Vector3(0.34, 0.16, 0.035), _mat("carrier"))
	_track_mesh(_add_box(_torso, "CeramicPlateLeft", Vector3(-0.105, 1.22, -0.285), Vector3(0.17, 0.32, 0.07), _mat("metal")), _armor_meshes)
	_track_mesh(_add_box(_torso, "CeramicPlateRight", Vector3(0.105, 1.22, -0.285), Vector3(0.17, 0.32, 0.07), _mat("metal")), _armor_meshes)
	_track_mesh(_add_box(_torso, "ShoulderArmorLeft", Vector3(-0.34, 1.42, -0.07), Vector3(0.22, 0.15, 0.19), _mat("carrier")), _armor_meshes)
	_track_mesh(_add_box(_torso, "ShoulderArmorRight", Vector3(0.34, 1.42, -0.07), Vector3(0.22, 0.15, 0.19), _mat("carrier")), _armor_meshes)
	_add_box(_torso, "CarrierShoulderStrapL", Vector3(-0.16, 1.45, -0.12), Vector3(0.075, 0.27, 0.045), _mat("carrier"))
	_add_box(_torso, "CarrierShoulderStrapR", Vector3(0.16, 1.45, -0.12), Vector3(0.075, 0.27, 0.045), _mat("carrier"))
	_add_box(_torso, "Belt", Vector3(0.0, 0.84, -0.015), Vector3(0.49, 0.075, 0.31), _mat("dark"))
	_add_box(_torso, "BeltBuckle", Vector3(0.0, 0.84, -0.18), Vector3(0.11, 0.09, 0.03), _mat("metal"))
	_add_box(_torso, "Backpack", Vector3(0.0, 1.18, 0.22), Vector3(0.37, 0.47, 0.20), _mat("pack"))
	_add_box(_torso, "BackpackTop", Vector3(0.0, 1.44, 0.20), Vector3(0.27, 0.11, 0.18), _mat("carrier"))
	_add_box(_torso, "Radio", Vector3(-0.25, 1.48, 0.08), Vector3(0.11, 0.19, 0.08), _mat("dark"))
	_track_mesh(_add_cylinder(_torso, "RadioAntenna", Vector3(-0.28, 1.61, 0.08), 0.009, 0.22, _mat("metal")), _low_detail_meshes)
	_add_box(_torso, "DefuseKitPouch", Vector3(0.255, 0.84, -0.015), Vector3(0.16, 0.22, 0.16), _mat("metal"))
	_track_mesh(_add_box(_torso, "DefuseKitHandle", Vector3(0.255, 0.965, -0.015), Vector3(0.13, 0.045, 0.11), _mat("accent")), _defuse_kit_meshes)
	_track_mesh(_add_box(_torso, "DefuseKitMarking", Vector3(0.255, 0.84, -0.105), Vector3(0.105, 0.08, 0.02), _mat("team")), _defuse_kit_meshes)
	_add_box(_torso, "UtilityPouchLeft", Vector3(-0.27, 0.87, -0.01), Vector3(0.12, 0.17, 0.15), _mat("carrier"))
	_add_box(_torso, "UtilityPouchRight", Vector3(0.27, 0.87, -0.01), Vector3(0.12, 0.17, 0.15), _mat("carrier"))
	for index in range(4):
		var x := -0.145 + float(index) * 0.097
		var pouch := _add_box(_torso, "MagazinePouch_%d" % index, Vector3(x, 1.16, -0.285), Vector3(0.075, 0.145, 0.09), _mat("carrier"))
		pouch.rotation.x = deg_to_rad(-8.0)
		_add_box(_torso, "PouchFlap_%d" % index, Vector3(x, 1.235, -0.335), Vector3(0.075, 0.035, 0.025), _mat("accent"))
	_add_box(_torso, "MedicalPatch", Vector3(0.0, 1.47, -0.19), Vector3(0.13, 0.075, 0.035), _mat("team"))
	_add_box(_torso, "LeftShoulderPad", Vector3(-0.34, 1.40, 0.0), Vector3(0.22, 0.16, 0.22), _mat("carrier"))
	_add_box(_torso, "RightShoulderPad", Vector3(0.34, 1.40, 0.0), Vector3(0.22, 0.16, 0.22), _mat("carrier"))
	for detail_index in range(3):
		var detail_x := -0.11 + float(detail_index) * 0.11
		_track_mesh(_add_box(_torso, "CarrierStitch_%d" % detail_index, Vector3(detail_x, 1.01, -0.276), Vector3(0.018, 0.085, 0.012), _mat("accent")), _low_detail_meshes)

	_head_pivot = Node3D.new()
	_head_pivot.name = "HeadRig"
	_head_pivot.position = Vector3(0.0, 1.60, 0.0)
	_torso.add_child(_head_pivot)
	_add_sphere(_head_pivot, "Head", Vector3(0.0, 0.17, 0.0), 0.17, _mat("skin"))
	_track_mesh(_add_sphere(_head_pivot, "HelmetShell", Vector3(0.0, 0.27, 0.01), 0.205, _mat("helmet")), _helmet_meshes)
	_track_mesh(_add_box(_head_pivot, "HelmetBrim", Vector3(0.0, 0.23, -0.17), Vector3(0.37, 0.055, 0.13), _mat("helmet")), _helmet_meshes)
	_track_mesh(_add_box(_head_pivot, "EyeShield", Vector3(0.0, 0.18, -0.154), Vector3(0.30, 0.075, 0.035), _mat("visor")), _helmet_meshes)
	_add_box(_head_pivot, "FaceCover", Vector3(0.0, 0.065, -0.145), Vector3(0.25, 0.13, 0.055), _mat("dark"))
	_track_mesh(_add_cylinder(_head_pivot, "HelmetSideCupL", Vector3(-0.19, 0.17, 0.0), 0.062, 0.10, _mat("carrier")), _helmet_meshes)
	_track_mesh(_add_cylinder(_head_pivot, "HelmetSideCupR", Vector3(0.19, 0.17, 0.0), 0.062, 0.10, _mat("carrier")), _helmet_meshes)
	_track_mesh(_add_box(_head_pivot, "HelmetNVGMount", Vector3(0.0, 0.24, -0.235), Vector3(0.11, 0.065, 0.06), _mat("metal")), _helmet_meshes)
	_add_box(_head_pivot, "TeamHeadMarker", Vector3(0.0, 0.36, 0.02), Vector3(0.12, 0.035, 0.13), _mat("team"))

	_left_arm = _make_arm("LeftArm", Vector3(-0.32, 1.40, 0.0), true)
	_right_arm = _make_arm("RightArm", Vector3(0.32, 1.40, 0.0), false)
	_left_leg = _make_leg("LeftLeg", Vector3(-0.14, 0.78, 0.0), true)
	_right_leg = _make_leg("RightLeg", Vector3(0.14, 0.78, 0.0), false)
	_weapon_pivot = Node3D.new()
	_weapon_pivot.name = "WorldWeaponRig"
	_weapon_pivot.position = Vector3(0.19, 1.18, -0.30)
	_torso.add_child(_weapon_pivot)
	_build_world_weapon()
	_built = true
	_apply_equipment_visibility()

func _make_arm(label: String, at: Vector3, left: bool) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = label
	pivot.position = at
	_torso.add_child(pivot)
	var sleeve := _add_capsule(pivot, "UpperSleeve", Vector3(0.0, -0.17, 0.0), 0.115, 0.40, _mat("uniform"))
	sleeve.rotation.z = deg_to_rad(8.0 if left else -8.0)
	_add_sphere(pivot, "ElbowJoint", Vector3(0.0, -0.37, -0.01), 0.105, _mat("uniform"))
	var forearm := _add_capsule(pivot, "ForearmGuard", Vector3(0.0, -0.53, -0.065), 0.092, 0.36, _mat("carrier"))
	forearm.rotation.x = deg_to_rad(-9.0)
	_add_box(pivot, "ForearmPlate", Vector3(0.0, -0.52, -0.145), Vector3(0.14, 0.19, 0.045), _mat("accent"))
	_add_cylinder(pivot, "WristCuff", Vector3(0.0, -0.70, -0.11), 0.092, 0.075, _mat("dark"))
	_add_box(pivot, "GlovePalm", Vector3(0.0, -0.80, -0.16), Vector3(0.17, 0.12, 0.19), _mat("glove"))
	for finger_index in range(4):
		var finger_x := -0.062 + float(finger_index) * 0.041
		var finger := _add_capsule(pivot, "GloveFinger_%d" % finger_index, Vector3(finger_x, -0.855, -0.235), 0.022, 0.105, _mat("glove"))
		finger.rotation.x = deg_to_rad(-12.0)
		_add_box(pivot, "FingerArmor_%d" % finger_index, Vector3(finger_x, -0.836, -0.252), Vector3(0.031, 0.026, 0.026), _mat("dark"))
	_add_capsule(pivot, "GloveThumb", Vector3(-0.105 if left else 0.105, -0.79, -0.18), 0.027, 0.11, _mat("glove"))
	_add_box(pivot, "KnuckleGuard", Vector3(0.0, -0.79, -0.22), Vector3(0.145, 0.035, 0.035), _mat("dark"))
	return pivot

func _make_leg(label: String, at: Vector3, left: bool) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = label
	pivot.position = at
	_torso.add_child(pivot)
	_add_capsule(pivot, "Thigh", Vector3(0.0, -0.18, 0.0), 0.135, 0.46, _mat("pants"))
	_add_box(pivot, "ThighPocket", Vector3(0.0, -0.21, -0.12), Vector3(0.18, 0.18, 0.055), _mat("carrier"))
	_add_box(pivot, "PocketFlap", Vector3(0.0, -0.13, -0.155), Vector3(0.17, 0.035, 0.025), _mat("accent"))
	_add_sphere(pivot, "KneePad", Vector3(0.0, -0.42, -0.085), 0.115, _mat("carrier"))
	_add_box(pivot, "KneePadPlate", Vector3(0.0, -0.42, -0.17), Vector3(0.16, 0.11, 0.045), _mat("accent"))
	_add_capsule(pivot, "Shin", Vector3(0.0, -0.59, 0.0), 0.092, 0.34, _mat("pants"))
	_add_box(pivot, "Boot", Vector3(0.0, -0.79, -0.075), Vector3(0.20, 0.16, 0.34), _mat("dark"))
	_add_box(pivot, "BootToe", Vector3(0.0, -0.82, -0.21), Vector3(0.19, 0.09, 0.12), _mat("metal"))
	_add_cylinder(pivot, "AnkleStrap", Vector3(0.0, -0.68, 0.0), 0.101, 0.045, _mat("carrier"))
	if not left:
		_add_box(pivot, "Holster", Vector3(0.105, -0.17, -0.04), Vector3(0.11, 0.20, 0.15), _mat("dark"))
	return pivot

func _create_palette() -> void:
	_materials.clear()
	if team == 0:
		_materials = {
			"uniform": _material(Color("#384b52"), 0.0, 0.93),
			"pants": _material(Color("#303d43"), 0.0, 0.96),
			"carrier": _material(Color("#1e3038"), 0.08, 0.86),
			"helmet": _material(Color("#425a60"), 0.05, 0.78),
			"accent": _material(Color("#85b2b6"), 0.12, 0.60),
			"team": _material(Color("#43c4d1"), 0.05, 0.64),
			"pack": _material(Color("#263a40"), 0.0, 0.95),
			"skin": _material(Color("#9d7359"), 0.0, 0.9),
			"visor": _material(Color("#15252e"), 0.45, 0.25),
			"glove": _material(Color("#202d30"), 0.0, 0.98),
			"dark": _material(Color("#10191d"), 0.08, 0.82),
			"metal": _material(Color("#65757a"), 0.68, 0.38)
		}
	else:
		_materials = {
			"uniform": _material(Color("#6a654b"), 0.0, 0.94),
			"pants": _material(Color("#4b4a38"), 0.0, 0.96),
			"carrier": _material(Color("#34392b"), 0.05, 0.88),
			"helmet": _material(Color("#77704f"), 0.04, 0.78),
			"accent": _material(Color("#c3ad77"), 0.10, 0.62),
			"team": _material(Color("#e1a34b"), 0.05, 0.64),
			"pack": _material(Color("#403f2d"), 0.0, 0.95),
			"skin": _material(Color("#b18462"), 0.0, 0.9),
			"visor": _material(Color("#24251d"), 0.45, 0.25),
			"glove": _material(Color("#343629"), 0.0, 0.98),
			"dark": _material(Color("#1d2119"), 0.08, 0.82),
			"metal": _material(Color("#85806b"), 0.68, 0.38)
		}

func _rebuild_palette() -> void:
	if not _built:
		return
	for child in get_children():
		child.free()
	_mesh_nodes.clear()
	_helmet_meshes.clear()
	_armor_meshes.clear()
	_defuse_kit_meshes.clear()
	_low_detail_meshes.clear()
	_built = false
	_build_rig()

func _rebuild_world_weapon() -> void:
	if not is_instance_valid(_weapon_pivot):
		return
	for child in _weapon_pivot.get_children():
		child.free()
	_build_world_weapon()

func _build_world_weapon() -> void:
	if not is_instance_valid(_weapon_pivot):
		return
	var is_pistol := weapon_key in ["glock_18", "usp_s", "p2000", "p250", "five_seven", "tec9", "cz75", "desert_eagle", "r8_revolver"]
	var barrel_length := 0.48 if is_pistol else (0.78 if weapon_key == "awp" else 0.65)
	var receiver_length := 0.34 if is_pistol else 0.48
	_add_box(_weapon_pivot, "WeaponReceiver", Vector3(0.0, 0.0, 0.0), Vector3(0.13, 0.13, receiver_length), _mat("dark"))
	_add_box(_weapon_pivot, "WeaponTopRail", Vector3(0.0, 0.085, -0.05), Vector3(0.095, 0.03, receiver_length + 0.12), _mat("metal"))
	var barrel := _add_cylinder(_weapon_pivot, "WeaponBarrel", Vector3(0.0, 0.0, -0.24 - barrel_length * 0.5), 0.024, barrel_length, _mat("metal"))
	barrel.rotation.x = deg_to_rad(90.0)
	_add_box(_weapon_pivot, "WeaponMuzzle", Vector3(0.0, 0.0, -0.24 - barrel_length), Vector3(0.07, 0.065, 0.08), _mat("dark"))
	_add_box(_weapon_pivot, "WeaponGrip", Vector3(0.0, -0.17, 0.07), Vector3(0.11, 0.23, 0.13), _mat("carrier"))
	_add_box(_weapon_pivot, "WeaponMagazine", Vector3(0.0, -0.16, -0.045), Vector3(0.10, 0.25 if not is_pistol else 0.14, 0.13), _mat("accent"))
	if not is_pistol:
		_add_box(_weapon_pivot, "WeaponHandguard", Vector3(0.0, 0.0, -0.34), Vector3(0.15, 0.12, 0.35), _mat("carrier"))
		_add_box(_weapon_pivot, "WeaponStock", Vector3(0.0, 0.0, 0.31), Vector3(0.14, 0.12, 0.28), _mat("accent"))
		if weapon_key in ["ak47", "m4a4", "m4a1_s", "aug", "sg553", "famas", "galil_ar"]:
			_add_box(_weapon_pivot, "WeaponOptic", Vector3(0.0, 0.14, -0.05), Vector3(0.09, 0.08, 0.13), _mat("metal"))
		if weapon_key in ["awp", "ssg08", "scar20", "g3sg1"]:
			_add_box(_weapon_pivot, "WeaponScopeBody", Vector3(0.0, 0.19, -0.10), Vector3(0.105, 0.12, 0.34), _mat("dark"))
			_add_cylinder(_weapon_pivot, "WeaponScopeObjective", Vector3(0.0, 0.19, -0.29), 0.073, 0.07, _mat("metal"))
			_add_box(_weapon_pivot, "WeaponScopeRail", Vector3(0.0, 0.13, -0.09), Vector3(0.13, 0.04, 0.20), _mat("metal"))
		if weapon_key in ["nova", "xm1014", "mag7", "sawed_off"]:
			_add_cylinder(_weapon_pivot, "WeaponTubeMagazine", Vector3(0.0, -0.10, -0.30), 0.035, 0.48, _mat("metal"))
			_add_box(_weapon_pivot, "WeaponPump", Vector3(0.0, -0.07, -0.34), Vector3(0.17, 0.10, 0.20), _mat("accent"))
		if weapon_key in ["m249", "negev"]:
			_add_box(_weapon_pivot, "WeaponAmmoBox", Vector3(0.0, -0.20, -0.06), Vector3(0.18, 0.22, 0.22), _mat("accent"))
		if weapon_key == "p90":
			_add_box(_weapon_pivot, "WeaponTopMagazine", Vector3(0.0, 0.12, -0.02), Vector3(0.12, 0.06, 0.35), _mat("accent"))

func _material(color: Color, metallic: float = 0.0, roughness: float = 0.85) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.metallic = metallic
	result.roughness = roughness
	return result

func _mat(key: String) -> Material:
	return _materials.get(key, _materials.get("dark")) as Material

func _add_capsule(parent: Node3D, label: String, at: Vector3, radius: float, height: float, material: Material) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 12
	mesh.rings = 6
	return _add_mesh(parent, label, at, mesh, material)

func _add_sphere(parent: Node3D, label: String, at: Vector3, radius: float, material: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 16
	mesh.rings = 8
	return _add_mesh(parent, label, at, mesh, material)

func _add_box(parent: Node3D, label: String, at: Vector3, dimensions: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	return _add_mesh(parent, label, at, mesh, material)

func _add_cylinder(parent: Node3D, label: String, at: Vector3, radius: float, height: float, material: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 12
	return _add_mesh(parent, label, at, mesh, material)

func _add_mesh(parent: Node3D, label: String, at: Vector3, mesh: Mesh, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = label
	instance.position = at
	instance.mesh = mesh
	instance.material_override = material
	parent.add_child(instance)
	_mesh_nodes.append(instance)
	return instance
