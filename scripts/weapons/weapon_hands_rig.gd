extends Node3D
class_name WeaponHandsRig

## First-person tactical arms and gloves. The rig is parented to the weapon's
## motion pivot, so sprint, recoil, ADS and reload all move as one coherent pose.

@export var arm_color := Color("#414f4b")
@export var glove_color := Color("#1b2425")
@export var trim_color := Color("#7c8c7f")

var _left_arm: Node3D
var _right_arm: Node3D
var _base_left_position := Vector3(-0.34, -0.025, 0.04)
var _base_right_position := Vector3(0.23, -0.08, 0.10)
var _weapon_key := "ak47"
var _move_ratio := 0.0
var _sprinting := false
var _crouched := false
var _aiming := false
var _gait_phase := 0.0
var _fire_impulse := 0.0
var _reload_duration := 0.0
var _reload_elapsed := 0.0
var _equip_duration := 0.24
var _equip_elapsed := 0.24
var _holster_duration := 0.18
var _holster_elapsed := 0.18
var _damage_impulse := 0.0
var _mesh_count := 0

func _ready() -> void:
	_build_rig()
	set_process(true)

func set_weapon_key(value: String) -> void:
	_weapon_key = value.strip_edges().to_lower()
	if _is_pistol():
		_base_left_position = Vector3(-0.27, -0.04, -0.015)
		_base_right_position = Vector3(0.19, -0.10, 0.11)
	elif _is_sniper():
		_base_left_position = Vector3(-0.365, -0.035, 0.075)
		_base_right_position = Vector3(0.235, -0.075, 0.105)
	elif _is_shotgun():
		_base_left_position = Vector3(-0.37, -0.04, 0.075)
		_base_right_position = Vector3(0.245, -0.085, 0.105)
	elif _is_heavy():
		_base_left_position = Vector3(-0.38, -0.045, 0.105)
		_base_right_position = Vector3(0.255, -0.095, 0.12)
	else:
		_base_left_position = Vector3(-0.34, -0.025, 0.04)
		_base_right_position = Vector3(0.23, -0.08, 0.10)


func _is_sniper() -> bool:
	return _weapon_key in ["awp", "ssg08", "scar20", "g3sg1"]


func _is_shotgun() -> bool:
	return _weapon_key in ["nova", "xm1014", "mag7", "sawed_off"]


func _is_heavy() -> bool:
	return _weapon_key in ["m249", "negev", "p90", "pp_bizon"]

func _is_pistol() -> bool:
	return _weapon_key in ["glock_18", "usp_s", "p2000", "dual_berettas", "p250", "five_seven", "tec9", "cz75", "desert_eagle", "r8_revolver"]

func set_motion_state(state: Dictionary) -> void:
	_move_ratio = clampf(float(state.get("move_ratio", 0.0)), 0.0, 1.0)
	_sprinting = bool(state.get("sprinting", false))
	_crouched = bool(state.get("crouched", false))
	_aiming = bool(state.get("aiming", false))

func play_fire_impulse() -> void:
	_fire_impulse = minf(_fire_impulse + 1.0, 2.5)

func play_reload(duration: float) -> void:
	_reload_duration = maxf(duration, 0.25)
	_reload_elapsed = 0.0

func cancel_reload() -> void:
	_reload_elapsed = _reload_duration
	_reload_duration = 0.0


func play_equip() -> void:
	_holster_elapsed = _holster_duration
	_equip_elapsed = 0.0


func play_holster() -> void:
	_equip_elapsed = _equip_duration
	_holster_elapsed = 0.0


func play_hit_reaction() -> void:
	_damage_impulse = minf(_damage_impulse + 1.0, 2.0)


func get_reload_phase() -> String:
	if not is_reloading_pose():
		return "idle"
	var progress := clampf(_reload_elapsed / maxf(_reload_duration, 0.01), 0.0, 1.0)
	if progress < 0.18:
		return "reach"
	if progress < 0.38:
		return "remove"
	if progress < 0.56:
		return "hold"
	if progress < 0.80:
		return "insert"
	if progress < 0.94:
		return "chamber"
	return "settle"


func get_mesh_count() -> int:
	return _mesh_count

func is_reloading_pose() -> bool:
	return _reload_duration > 0.0 and _reload_elapsed < _reload_duration

func _process(delta: float) -> void:
	_fire_impulse = move_toward(_fire_impulse, 0.0, delta * 7.0)
	_damage_impulse = move_toward(_damage_impulse, 0.0, delta * 3.8)
	if _reload_duration > 0.0:
		_reload_elapsed = minf(_reload_elapsed + delta, _reload_duration)
		if _reload_elapsed >= _reload_duration:
			_reload_duration = 0.0
	_equip_elapsed = minf(_equip_elapsed + delta, _equip_duration)
	_holster_elapsed = minf(_holster_elapsed + delta, _holster_duration)

	if _move_ratio > 0.025:
		var cadence := 10.2 if _sprinting else 7.4
		_gait_phase = fposmod(_gait_phase + delta * cadence * (0.55 + _move_ratio), TAU)
	else:
		_gait_phase = lerpf(_gait_phase, 0.0, 1.0 - exp(-delta * 5.0))
	var stride := sin(_gait_phase) * _move_ratio * (0.30 if not _aiming else 0.08)
	var bob := absf(sin(_gait_phase * 2.0)) * _move_ratio * 0.018
	var sprint_drop := -0.045 if _sprinting else 0.0
	var aim_weight := 1.0 if _aiming else 0.0
	var target_left := _base_left_position + Vector3(-stride * 0.04, bob + sprint_drop, 0.0)
	var target_right := _base_right_position + Vector3(stride * 0.025, bob * 0.75 + sprint_drop, 0.0)
	var target_left_rotation := Vector3(-0.10 - stride * 0.22, 0.02, 0.08 + stride * 0.05)
	var target_right_rotation := Vector3(-0.12 + stride * 0.14, -0.02, -0.06 - stride * 0.03)
	if _crouched:
		target_left.y += 0.012
		target_right.y += 0.012
	if _sprinting:
		target_left_rotation.x -= 0.12
		target_right_rotation.x -= 0.14
	if aim_weight > 0.0:
		target_left += Vector3(0.055, 0.018, -0.035)
		target_right += Vector3(-0.018, 0.025, -0.025)

	# Reload uses separated reach, removal, hold, insertion and chamber phases.
	var reload_progress := clampf(_reload_elapsed / maxf(_reload_duration, 0.01), 0.0, 1.0) if _reload_duration > 0.0 else 0.0
	var reach := _phase_envelope(reload_progress, 0.0, 0.13, 0.20, 0.34)
	var remove_mag := _phase_envelope(reload_progress, 0.14, 0.30, 0.39, 0.52)
	var hold_mag := _phase_envelope(reload_progress, 0.35, 0.49, 0.54, 0.60)
	var insert_mag := _phase_envelope(reload_progress, 0.56, 0.70, 0.82, 0.90)
	var chamber := _phase_envelope(reload_progress, 0.82, 0.92, 0.97, 1.0)
	var reload_weight := maxf(maxf(reach, remove_mag), maxf(insert_mag, chamber))
	target_left += Vector3(0.055 * reach + 0.095 * remove_mag - 0.025 * insert_mag, -0.11 * reach - 0.22 * remove_mag - 0.20 * hold_mag - 0.12 * insert_mag + 0.02 * chamber, 0.08 * reach + 0.20 * remove_mag + 0.18 * hold_mag + 0.14 * insert_mag)
	target_left_rotation += Vector3(-0.22 * reach - 0.40 * remove_mag - 0.32 * hold_mag - 0.25 * insert_mag - 0.12 * chamber, 0.10 * remove_mag - 0.12 * insert_mag, -0.12 * reach - 0.26 * remove_mag + 0.24 * insert_mag)
	target_right += Vector3(0.015 * chamber, -0.035 * chamber, 0.018 * chamber)
	target_right_rotation.x -= 0.15 * chamber

	var equip_blend := 1.0 - _ease01(clampf(_equip_elapsed / maxf(_equip_duration, 0.01), 0.0, 1.0))
	var holster_blend := 1.0 - _ease01(clampf(_holster_elapsed / maxf(_holster_duration, 0.01), 0.0, 1.0))
	var transition_blend := maxf(equip_blend, holster_blend)
	var transition_offset := Vector3(0.0, -0.25 * transition_blend, 0.10 * transition_blend)
	target_left += transition_offset
	target_right += transition_offset
	target_left_rotation.x += deg_to_rad(10.0) * transition_blend
	target_right_rotation.x += deg_to_rad(9.0) * transition_blend
	target_left_rotation.x -= _fire_impulse * 0.035
	target_right_rotation.x -= _fire_impulse * 0.05
	target_left_rotation.x += _damage_impulse * 0.055
	target_right_rotation.x += _damage_impulse * 0.07

	var smoothing := 1.0 - exp(-delta * (15.0 if reload_weight <= 0.0 else 11.0))
	_left_arm.position = _left_arm.position.lerp(target_left, smoothing)
	_right_arm.position = _right_arm.position.lerp(target_right, smoothing)
	_left_arm.rotation = _left_arm.rotation.lerp(target_left_rotation, smoothing)
	_right_arm.rotation = _right_arm.rotation.lerp(target_right_rotation, smoothing)


func _phase_envelope(value: float, rise_start: float, rise_end: float, fall_start: float, fall_end: float) -> float:
	var rise := _ease01(clampf((value - rise_start) / maxf(rise_end - rise_start, 0.001), 0.0, 1.0))
	var fall := 1.0 - _ease01(clampf((value - fall_start) / maxf(fall_end - fall_start, 0.001), 0.0, 1.0))
	return rise * fall


func _ease01(value: float) -> float:
	return value * value * (3.0 - 2.0 * value)

func _build_rig() -> void:
	var sleeve_material := _material(arm_color, 0.0, 0.92)
	var cuff_material := _material(Color("#232d2d"), 0.05, 0.86)
	var glove_material := _material(glove_color, 0.0, 0.98)
	var hard_material := _material(trim_color, 0.18, 0.62)
	var seam_material := _material(Color("#151c1d"), 0.0, 0.9)
	_left_arm = Node3D.new()
	_left_arm.name = "LeftSupportArm"
	add_child(_left_arm)
	_right_arm = Node3D.new()
	_right_arm.name = "RightTriggerArm"
	add_child(_right_arm)
	_build_arm(_left_arm, true, sleeve_material, cuff_material, glove_material, hard_material, seam_material)
	_build_arm(_right_arm, false, sleeve_material, cuff_material, glove_material, hard_material, seam_material)
	set_weapon_key(_weapon_key)
	_left_arm.position = _base_left_position
	_right_arm.position = _base_right_position

func _build_arm(parent: Node3D, left: bool, sleeve: Material, cuff: Material, glove: Material, hard: Material, seam: Material) -> void:
	var sign_value := -1.0 if left else 1.0
	_add_capsule(parent, "UpperSleeve", Vector3(0.0, -0.02, 0.16), 0.125, 0.39, sleeve)
	_add_capsule(parent, "Forearm", Vector3(sign_value * 0.045, -0.17, -0.065), 0.104, 0.36, sleeve)
	_add_sphere(parent, "Elbow", Vector3(sign_value * 0.045, -0.325, -0.055), 0.105, cuff)
	_add_box(parent, "ForearmPlate", Vector3(sign_value * 0.04, -0.17, -0.155), Vector3(0.14, 0.19, 0.035), hard)
	_add_box(parent, "ForearmPanel", Vector3(sign_value * 0.04, -0.17, -0.178), Vector3(0.085, 0.12, 0.015), seam)
	_add_cylinder(parent, "WristCuff", Vector3(sign_value * 0.035, -0.36, -0.115), 0.096, 0.07, cuff)
	_add_box(parent, "Palm", Vector3(sign_value * 0.02, -0.43, -0.19), Vector3(0.17, 0.12, 0.18), glove)
	_add_box(parent, "PalmPanel", Vector3(sign_value * 0.02, -0.405, -0.235), Vector3(0.12, 0.045, 0.035), hard)
	for finger_index in range(4):
		var finger_x := sign_value * (-0.065 + float(finger_index) * 0.043)
		var finger := _add_capsule(parent, "Finger_%d" % finger_index, Vector3(finger_x, -0.468, -0.288), 0.023, 0.105, glove)
		finger.rotation.x = deg_to_rad(-17.0)
		_add_box(parent, "FingerGuard_%d" % finger_index, Vector3(finger_x, -0.448, -0.305), Vector3(0.031, 0.027, 0.025), seam)
	_add_capsule(parent, "Thumb", Vector3(-sign_value * 0.105, -0.425, -0.225), 0.029, 0.12, glove)
	_add_box(parent, "KnuckleBar", Vector3(0.0, -0.405, -0.245), Vector3(0.15, 0.025, 0.035), hard)
	_add_box(parent, "WristLabel", Vector3(0.0, -0.355, -0.155), Vector3(0.07, 0.025, 0.018), seam)

func _material(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.metallic = metallic
	result.roughness = roughness
	return result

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
	mesh.radial_segments = 14
	mesh.rings = 7
	return _add_mesh(parent, label, at, mesh, material)

func _add_box(parent: Node3D, label: String, at: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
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
	_mesh_count += 1
	return instance
