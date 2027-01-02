extends Node3D
class_name WeaponRig
## First-person weapon viewmodel rig with real CS2 PBR rigged FPS arms:
## - Loads team-matched fps_arms_ct.glb (SAS) / fps_arms_t.glb (Phoenix) with original PBR textures intact.
## - Binds shared 512px PBR weapon textures (Albedo/Normal/Roughness) via SkinVisuals.
## - Uses Godot 4.5 z_clip_scale to prevent wall clipping without a second SubViewport.
## - Analytic twist-safe 2-bone IK + 5-finger grip pose + animated left-hand mag/bolt/shell reloads & sniper bolt cycle.

const ARMS_CT_PATH: String = "res://assets/characters/fps_arms_ct.glb"
const ARMS_T_PATH: String = "res://assets/characters/fps_arms_t.glb"
const GRENADE_MODEL_PATH: String = "res://assets/weapons/grenade.glb"
const C4_MODEL_PATH: String = "res://assets/weapons/c4.glb"

var weapon_id: String = "glock_18"
var skin_id: String = "default"
var team: int = 0
var model_root: Node3D
var slide_node: Node3D
var mag_node: Node3D
var muzzle_node: Node3D
var eject_node: Node3D
var r_grip_node: Node3D
var l_grip_node: Node3D
var bolt_grab_node: Node3D
var suppressor_nodes: Array[Node3D] = []
var flash_root: Node3D
var flash_light: OmniLight3D

var _base_pos := Vector3(0.22, -0.20, -0.40)
var _slide_base := Vector3.ZERO
var _mag_base := Vector3.ZERO
var _sway := Vector2.ZERO
var _bob_phase: float = 0.0
var _breath_phase: float = 0.0
var _recoil_kick: float = 0.0
var _recoil_roll: float = 0.0
var _slide_kick: float = 0.0
var _dip_y: float = 0.0
var _flash_timer: float = 0.0
var _anim_tween: Tween
var _bolt_tween: Tween
var _inspecting: bool = false
var _drawing: bool = false
var _reloading: bool = false
var _model_cache: Dictionary = {}
var _arms_cache: Dictionary = {}
var _anim_offset_pos := Vector3.ZERO
var _anim_offset_rot := Vector3.ZERO
var _ads_factor: float = 0.0
var _ads_target: float = 0.0
var _utility_mode: String = ""
var _utility_root: Node3D = null
var _molotov_wick: MeshInstance3D = null
var _grenade_pullback: bool = false
var _grenade_underhand: bool = false
var _utility_throw_token: int = 0
var _utility_phase: float = 0.0
var _utility_base_pos: Vector3 = Vector3.ZERO
var _utility_base_rot: Vector3 = Vector3.ZERO

# Rigged CS2 FPS arms state
var _arms_root: Node3D = null
var _arms_skel: Skeleton3D = null
var _arms_team_loaded: int = -1
var _arm_bones: Dictionary = {}
var _arm_rest_rots: Dictionary = {}
var _arm_lengths: Dictionary = {}
var _arm_child_dirs: Dictionary = {}
var _fingers_l: Dictionary = {}
var _fingers_r: Dictionary = {}
var _left_hand_mode: String = "grip"
var _left_hand_shell_offset := Vector3.ZERO
var _right_hand_bolt_blend: float = 0.0
var _pouch_blend: float = 0.0
var _mag_mesh_center_local := Vector3.ZERO
var _mag_base_rot := Vector3.ZERO
var _reload_shell_node: Node3D = null
var _left_hand_cur := Vector3.ZERO
var _right_hand_cur := Vector3.ZERO
var _right_hand_rot_cur := Quaternion.IDENTITY
var _left_hand_rot_cur := Quaternion.IDENTITY
var _hands_primed: bool = false
var _arms_base_local := Vector3(-0.04, -1.36, 0.22)

static func get_utility_visual_spec(utility_id: String) -> Dictionary:
	match utility_id:
		"he_grenade":
			return {"model": GRENADE_MODEL_PATH, "tint": Color("#5c7046"), "scale": 1.35, "pos": Vector3(0.02, -0.02, -0.04), "rot_deg": Vector3(-12.0, 20.0, -8.0), "base_pos": Vector3(0.20, -0.18, -0.36)}
		"flashbang":
			return {"model": GRENADE_MODEL_PATH, "tint": Color("#b9d2e6"), "scale": 1.32, "pos": Vector3(0.02, -0.02, -0.04), "rot_deg": Vector3(-12.0, 20.0, -8.0), "base_pos": Vector3(0.20, -0.18, -0.36)}
		"smoke_grenade":
			return {"model": GRENADE_MODEL_PATH, "tint": Color("#758391"), "scale": 1.35, "pos": Vector3(0.02, -0.02, -0.04), "rot_deg": Vector3(-12.0, 20.0, -8.0), "base_pos": Vector3(0.20, -0.18, -0.36)}
		"molotov":
			return {"model": GRENADE_MODEL_PATH, "procedural_molotov": true, "tint": Color.WHITE, "scale": 1.0, "pos": Vector3(0.02, -0.04, -0.04), "rot_deg": Vector3(-14.0, 12.0, -10.0), "base_pos": Vector3(0.21, -0.18, -0.37)}
		"c4_plant", "c4_defuse":
			return {"model": C4_MODEL_PATH, "tint": Color.WHITE, "scale": 1.08, "pos": Vector3(0.0, -0.03, -0.02), "rot_deg": Vector3(-24.0, 180.0, 0.0), "base_pos": Vector3(0.02, -0.20, -0.38)}
	return {}

func _build_molotov_viewmodel() -> Node3D:
	var root_n := Node3D.new()
	var body_mesh := CylinderMesh.new()
	body_mesh.top_radius = 0.030
	body_mesh.bottom_radius = 0.048
	body_mesh.height = 0.17
	body_mesh.radial_segments = 12
	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color("#b85c18")
	glass_mat.roughness = 0.18
	glass_mat.metallic = 0.15
	glass_mat.emission_enabled = true
	glass_mat.emission = Color("#ff6a1a")
	glass_mat.emission_energy_multiplier = 0.45
	var body := MeshInstance3D.new()
	body.mesh = body_mesh
	body.material_override = glass_mat
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root_n.add_child(body)

	var neck_mesh := CylinderMesh.new()
	neck_mesh.top_radius = 0.014
	neck_mesh.bottom_radius = 0.024
	neck_mesh.height = 0.075
	neck_mesh.radial_segments = 10
	var neck := MeshInstance3D.new()
	neck.mesh = neck_mesh
	neck.material_override = glass_mat
	neck.position = Vector3(0.0, 0.115, 0.0)
	neck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root_n.add_child(neck)

	var rag_mesh := CylinderMesh.new()
	rag_mesh.top_radius = 0.020
	rag_mesh.bottom_radius = 0.017
	rag_mesh.height = 0.042
	rag_mesh.radial_segments = 10
	var rag_mat := StandardMaterial3D.new()
	rag_mat.albedo_color = Color("#d8cbb8")
	rag_mat.roughness = 0.92
	var rag := MeshInstance3D.new()
	rag.mesh = rag_mesh
	rag.material_override = rag_mat
	rag.position = Vector3(0.0, 0.155, 0.0)
	rag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root_n.add_child(rag)

	var wick_mesh := QuadMesh.new()
	wick_mesh.size = Vector2(0.14, 0.18)
	var wick_mat := StandardMaterial3D.new()
	wick_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var flame_tex: Texture2D = FXPool.get_muzzle_flash_texture()
	if flame_tex != null:
		wick_mat.albedo_texture = flame_tex
	wick_mat.albedo_color = Color(1.0, 0.72, 0.20, 0.94)
	wick_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wick_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	wick_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_molotov_wick = MeshInstance3D.new()
	_molotov_wick.mesh = wick_mesh
	_molotov_wick.material_override = wick_mat
	_molotov_wick.position = Vector3(0.0, 0.21, 0.0)
	_molotov_wick.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root_n.add_child(_molotov_wick)
	return root_n

func is_showing_utility() -> bool:
	return not _utility_mode.is_empty()

func get_utility_mode() -> String:
	return _utility_mode

func show_utility(utility_id: String) -> void:
	var spec: Dictionary = get_utility_visual_spec(utility_id)
	if spec.is_empty():
		return
	if _utility_mode == utility_id and is_instance_valid(_utility_root):
		return
	_molotov_wick = null
	if is_instance_valid(_utility_root):
		_utility_root.queue_free()
		_utility_root = null
	_cancel_anim()
	_reloading = false
	_inspecting = false
	_left_hand_mode = "grip"
	_left_hand_shell_offset = Vector3.ZERO
	_right_hand_bolt_blend = 0.0
	_ads_target = 0.0
	if bool(spec.get("procedural_molotov", false)):
		_utility_root = _build_molotov_viewmodel()
	else:
		var path: String = str(spec["model"])
		if not ResourceLoader.exists(path):
			return
		if not _model_cache.has(path):
			_model_cache[path] = ResourceLoader.load(path)
		var packed: PackedScene = _model_cache[path] as PackedScene
		if packed == null:
			return
		_utility_root = packed.instantiate() as Node3D
		if _utility_root == null:
			return
		var tint: Color = spec["tint"] as Color
		for mesh_node in _utility_root.find_children("*", "MeshInstance3D", true, false):
			var mi: MeshInstance3D = mesh_node as MeshInstance3D
			if not is_instance_valid(mi):
				continue
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if tint != Color.WHITE and mi.mesh != null:
				var scount: int = mi.mesh.get_surface_count()
				for si in range(scount):
					var base_mat: Material = mi.get_active_material(si)
					if base_mat is StandardMaterial3D:
						var dup: StandardMaterial3D = (base_mat as StandardMaterial3D).duplicate() as StandardMaterial3D
						dup.albedo_color = dup.albedo_color * tint
						mi.set_surface_override_material(si, dup)
	_utility_root.name = "Utility_" + utility_id
	_utility_root.position = spec["pos"] as Vector3
	_utility_root.rotation_degrees = spec["rot_deg"] as Vector3
	_utility_root.scale = Vector3.ONE * float(spec["scale"])
	add_child(_utility_root)
	if is_instance_valid(model_root):
		model_root.visible = false
	_utility_mode = utility_id
	_utility_phase = 0.0
	_utility_throw_token += 1
	_grenade_pullback = false
	_grenade_underhand = false
	_utility_base_pos = spec["base_pos"] as Vector3
	_utility_base_rot = Vector3.ZERO
	_hands_primed = false
	_anim_offset_pos = Vector3(0.0, -0.14, 0.08)
	_anim_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_anim_tween.tween_property(self, "_anim_offset_pos", Vector3.ZERO, 0.13)

func clear_utility(play_redraw: bool = false) -> void:
	_utility_throw_token += 1
	_grenade_pullback = false
	_grenade_underhand = false
	if _utility_mode.is_empty() and not is_instance_valid(_utility_root):
		return
	_utility_mode = ""
	_utility_phase = 0.0
	_molotov_wick = null
	if is_instance_valid(_utility_root):
		_utility_root.queue_free()
		_utility_root = null
	if is_instance_valid(model_root):
		model_root.visible = true
	_hands_primed = false
	if play_redraw:
		play_draw()

func set_suppressor_attached(attached: bool, animate: bool = false) -> void:
	for sn in suppressor_nodes:
		if is_instance_valid(sn):
			sn.visible = attached
	if animate:
		_cancel_anim()
		_anim_offset_rot = Vector3(0.08, -0.22, 0.24)
		_anim_offset_pos = Vector3(-0.04, -0.04, 0.05)
		_anim_tween = create_tween().set_parallel(true).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		_anim_tween.tween_property(self, "_anim_offset_rot", Vector3.ZERO, 0.36)
		_anim_tween.tween_property(self, "_anim_offset_pos", Vector3.ZERO, 0.36)

func set_grenade_pullback(active: bool, underhand: bool = false) -> void:
	_grenade_pullback = active
	_grenade_underhand = underhand
	if not is_showing_utility():
		return
	if _anim_tween and _anim_tween.is_running():
		_anim_tween.kill()
	if active:
		var target_pos: Vector3 = Vector3(0.05, -0.08, 0.11) if underhand else Vector3(0.09, 0.07, 0.14)
		var target_rot: Vector3 = Vector3(-0.22, 0.12, -0.10) if underhand else Vector3(0.28, -0.14, -0.22)
		_anim_tween = create_tween().set_parallel(true).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		_anim_tween.tween_property(self, "_anim_offset_pos", target_pos, 0.14)
		_anim_tween.tween_property(self, "_anim_offset_rot", target_rot, 0.14)
	else:
		_anim_tween = create_tween().set_parallel(true).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		_anim_tween.tween_property(self, "_anim_offset_pos", Vector3.ZERO, 0.10)
		_anim_tween.tween_property(self, "_anim_offset_rot", Vector3.ZERO, 0.10)

func play_utility_throw(underhand: bool = false) -> void:
	_utility_throw_token += 1
	var tok: int = _utility_throw_token
	_grenade_pullback = false
	_grenade_underhand = false
	if is_instance_valid(_utility_root):
		_utility_root.visible = false
	if _anim_tween and _anim_tween.is_running():
		_anim_tween.kill()
	if not is_inside_tree():
		clear_utility(false)
		return
	var flick_pos: Vector3 = Vector3(-0.02, 0.06, -0.14) if underhand else Vector3(-0.04, 0.02, -0.18)
	var flick_rot: Vector3 = Vector3(0.28, 0.05, 0.06) if underhand else Vector3(-0.42, 0.10, 0.14)
	_anim_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_anim_tween.set_parallel(true)
	_anim_tween.tween_property(self, "_anim_offset_pos", flick_pos, 0.14)
	_anim_tween.tween_property(self, "_anim_offset_rot", flick_rot, 0.14)
	_anim_tween.chain().tween_callback(func():
		if tok == _utility_throw_token:
			clear_utility(true)
	)

func _ready() -> void:
	_build_muzzle_flash()
	_build_reload_shell()
	set_team(team)

func _build_reload_shell() -> void:
	if is_instance_valid(_reload_shell_node):
		return
	var shell_root := Node3D.new()
	shell_root.name = "ReloadShell12G"
	var hull_mi := MeshInstance3D.new()
	var hull_mesh := CylinderMesh.new()
	hull_mesh.top_radius = 0.0095
	hull_mesh.bottom_radius = 0.0095
	hull_mesh.height = 0.048
	hull_mesh.radial_segments = 10
	hull_mi.mesh = hull_mesh
	hull_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var hull_mat := StandardMaterial3D.new()
	hull_mat.albedo_color = Color("#b82924")
	hull_mat.roughness = 0.36
	hull_mat.metallic = 0.05
	hull_mat.use_z_clip_scale = true
	hull_mat.z_clip_scale = 0.08
	hull_mi.material_override = hull_mat
	hull_mi.position = Vector3(0.0, 0.008, 0.0)
	shell_root.add_child(hull_mi)

	var brass_mi := MeshInstance3D.new()
	var brass_mesh := CylinderMesh.new()
	brass_mesh.top_radius = 0.010
	brass_mesh.bottom_radius = 0.010
	brass_mesh.height = 0.018
	brass_mesh.radial_segments = 10
	brass_mi.mesh = brass_mesh
	brass_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var brass_mat := StandardMaterial3D.new()
	brass_mat.albedo_color = Color("#d4ad55")
	brass_mat.roughness = 0.28
	brass_mat.metallic = 0.88
	brass_mat.use_z_clip_scale = true
	brass_mat.z_clip_scale = 0.08
	brass_mi.material_override = brass_mat
	brass_mi.position = Vector3(0.0, -0.025, 0.0)
	shell_root.add_child(brass_mi)

	shell_root.visible = false
	add_child(shell_root)
	_reload_shell_node = shell_root

func set_team(new_team: int) -> void:
	team = 0 if new_team == 0 else 1
	if _arms_team_loaded == team and is_instance_valid(_arms_root):
		return
	if is_instance_valid(_arms_root):
		_arms_root.queue_free()
		_arms_root = null
	_arms_skel = null
	_arm_bones.clear()
	_arm_rest_rots.clear()
	_arm_lengths.clear()
	_arm_child_dirs.clear()
	_fingers_l.clear()
	_fingers_r.clear()
	_hands_primed = false

	var path: String = ARMS_CT_PATH if team == 0 else ARMS_T_PATH
	if not ResourceLoader.exists(path):
		return
	if not _arms_cache.has(path):
		_arms_cache[path] = ResourceLoader.load(path)
	var packed: PackedScene = _arms_cache[path] as PackedScene
	if packed == null:
		return

	_arms_root = packed.instantiate() as Node3D
	if _arms_root == null:
		return
	_arms_root.name = "FPSArms_" + ("CT" if team == 0 else "T")
	_arms_root.scale = Vector3.ONE * 0.90
	_arms_root.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	_arms_root.position = _arms_base_local
	add_child(_arms_root)

	# Keep authentic CS2 BaseColor/Normal/ORM PBR textures intact; only apply z_clip & no-shadow.
	for node in _arms_root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for si in range(mi.mesh.get_surface_count()):
			var src: Material = mi.mesh.surface_get_material(si)
			if src is StandardMaterial3D:
				var mat: StandardMaterial3D = (src as StandardMaterial3D).duplicate() as StandardMaterial3D
				mat.use_z_clip_scale = true
				mat.z_clip_scale = 0.08
				mi.set_surface_override_material(si, mat)

	for ch in _arms_root.find_children("*", "Skeleton3D", true, false):
		_arms_skel = ch as Skeleton3D
		break
	if is_instance_valid(_arms_skel):
		_cache_arms_skeleton()
		_update_arms_anchor()
		_update_arms_ik(0.016)
	_arms_team_loaded = team

func _cache_arms_skeleton() -> void:
	for bn in ["LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand", "RightShoulder", "RightArm", "RightForeArm", "RightHand"]:
		var idx: int = _arms_skel.find_bone(bn)
		if idx >= 0:
			_arm_bones[bn] = idx
			_arm_rest_rots[bn] = _arms_skel.get_bone_rest(idx).basis.get_rotation_quaternion()
	for pair in [
		["L1", "LeftArm", "LeftForeArm"],
		["L2", "LeftForeArm", "LeftHand"],
		["R1", "RightArm", "RightForeArm"],
		["R2", "RightForeArm", "RightHand"],
	]:
		var key: String = str(pair[0])
		var b_a: String = str(pair[1])
		var b_b: String = str(pair[2])
		if _arm_bones.has(b_a) and _arm_bones.has(b_b):
			var p_b: Vector3 = _arms_skel.get_bone_rest(int(_arm_bones[b_b])).origin
			_arm_lengths[key] = maxf(p_b.length(), 0.08)
			if p_b.length_squared() > 0.0001:
				_arm_child_dirs[b_a] = p_b.normalized()
	if _arm_bones.has("LeftHand"):
		_fingers_l = HandPoseIK.collect_hand_fingers(_arms_skel, int(_arm_bones["LeftHand"]), false)
	if _arm_bones.has("RightHand"):
		_fingers_r = HandPoseIK.collect_hand_fingers(_arms_skel, int(_arm_bones["RightHand"]), true)

func set_ads(active: bool) -> void:
	_ads_target = 1.0 if active else 0.0

static func compute_sprint_factor(horiz_speed: float, scoped: bool, ads_active: bool, crouched: bool, walking: bool) -> float:
	if scoped or ads_active or crouched or walking:
		return 0.0
	return clampf((horiz_speed - 3.45) / 1.35, 0.0, 1.0)

static func compute_recoil_kick_scale(kick_pitch: float, suppressed: bool = false) -> float:
	var scale: float = clampf(0.82 + maxf(kick_pitch, 0.0) * 0.12, 0.82, 1.42)
	return scale * (0.88 if suppressed else 1.0)

static func get_reload_style(w_id: String) -> String:
	return "shell" if w_id == "nova" else "magazine"

static func get_shell_reload_count(missing_rounds: int, duration: float) -> int:
	var fallback_count: int = roundi(maxf(duration, 0.0) / 0.42)
	var requested_count: int = missing_rounds if missing_rounds > 0 else fallback_count
	return clampi(requested_count, 1, 8)

static func get_reload_sound_profile(w_id: String) -> Dictionary:
	if w_id == "nova":
		return {"style": "shell", "shell_in": "shell_insert", "rack": "shotgun_pump"}
	if w_id in ["glock_18", "usp_s", "desert_eagle"]:
		return {"style": "mag", "mag_out": "pistol_mag_out", "mag_in": "pistol_mag_in", "rack": "pistol_slide"}
	if w_id in ["mp9", "p90"]:
		return {"style": "mag", "mag_out": "smg_mag_out", "mag_in": "smg_mag_in", "rack": "smg_bolt"}
	if w_id in ["awp", "ssg08"]:
		return {"style": "mag", "mag_out": "sniper_mag_out", "mag_in": "sniper_mag_in", "rack": "awp_bolt"}
	return {"style": "mag", "mag_out": "mag_out", "mag_in": "mag_in", "rack": "bolt_rack"}

func equip(new_weapon_id: String, new_skin_id: String = "") -> void:
	clear_utility(false)
	weapon_id = new_weapon_id
	if new_skin_id.is_empty():
		skin_id = ProfileData.get_equipped_skin(weapon_id) if is_instance_valid(ProfileData) else "default"
	else:
		skin_id = new_skin_id
	_cancel_anim()
	_reloading = false
	_inspecting = false
	_ads_target = 0.0
	_left_hand_mode = "grip"
	_left_hand_shell_offset = Vector3.ZERO
	_right_hand_bolt_blend = 0.0
	_pouch_blend = 0.0
	_mag_mesh_center_local = Vector3.ZERO
	_mag_base_rot = Vector3.ZERO
	if is_instance_valid(_reload_shell_node):
		_reload_shell_node.visible = false
	_hands_primed = false
	if is_instance_valid(flash_root) and flash_root.get_parent() != self:
		flash_root.reparent(self, false)
		flash_root.visible = false
	if is_instance_valid(model_root):
		model_root.queue_free()
		model_root = null
	slide_node = null
	mag_node = null
	muzzle_node = null
	eject_node = null
	r_grip_node = null
	l_grip_node = null
	bolt_grab_node = null
	suppressor_nodes.clear()

	var data: Dictionary = WeaponDB.get_weapon(weapon_id)
	if data.is_empty():
		return
	var spec: Dictionary = HandPoseIK.get_weapon_grip_spec(weapon_id)
	_base_pos = data.get("vm_pos", Vector3(0.24, -0.22, -0.42)) as Vector3
	var path: String = str(data.get("model", ""))
	if not ResourceLoader.exists(path):
		return
	if not _model_cache.has(path):
		_model_cache[path] = ResourceLoader.load(path)
	var packed: PackedScene = _model_cache[path] as PackedScene
	if packed == null:
		return
	model_root = packed.instantiate() as Node3D
	model_root.name = "Model_" + weapon_id
	model_root.scale = Vector3.ONE * float(data.get("vm_scale", 1.0))
	model_root.rotation_degrees = spec.get("idle_rot_deg", Vector3.ZERO) as Vector3
	add_child(model_root)

	_apply_viewmodel_materials(model_root, skin_id)

	slide_node = model_root.find_child("SlideMesh", true, false) as Node3D
	if not is_instance_valid(slide_node):
		slide_node = model_root.find_child("Slide", true, false) as Node3D
	mag_node = model_root.find_child("MagMesh", true, false) as Node3D
	if not is_instance_valid(mag_node):
		mag_node = model_root.find_child("Magazine", true, false) as Node3D
	muzzle_node = model_root.find_child("MuzzlePoint", true, false) as Node3D
	eject_node = model_root.find_child("EjectionPoint", true, false) as Node3D
	r_grip_node = model_root.find_child("RightGripPoint", true, false) as Node3D
	l_grip_node = model_root.find_child("LeftGripPoint", true, false) as Node3D
	bolt_grab_node = model_root.find_child("BoltGrabPoint", true, false) as Node3D
	for child_n in model_root.find_children("Suppressor*", "Node3D", true, false):
		if child_n is Node3D:
			suppressor_nodes.append(child_n as Node3D)
	if is_instance_valid(slide_node):
		_slide_base = slide_node.position
	if is_instance_valid(mag_node):
		mag_node.visible = true
		_mag_base = mag_node.position
		_mag_base_rot = mag_node.rotation
		if mag_node is MeshInstance3D and (mag_node as MeshInstance3D).mesh != null:
			_mag_mesh_center_local = (mag_node as MeshInstance3D).mesh.get_aabb().get_center()
		else:
			_mag_mesh_center_local = Vector3.ZERO
	if is_instance_valid(muzzle_node) and is_instance_valid(flash_root):
		flash_root.reparent(muzzle_node, false)
		flash_root.position = Vector3.ZERO
	elif is_instance_valid(flash_root):
		flash_root.reparent(self, false)
		flash_root.position = Vector3(0.0, 0.04, -0.75)

	_update_arms_anchor()
	_update_arms_ik(0.016)
	play_draw()

func _apply_viewmodel_materials(root_node: Node3D, s_id: String) -> void:
	var use_skin: bool = s_id != "default"
	for node in root_node.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var n: String = mi.name.to_lower()
		var is_hand: bool = (not n.contains("handguard")) and (not n.contains("handle")) and (n.contains("hand") or n.contains("finger") or n.contains("wrist") or n.contains("forearm") or n.contains("thumb") or n.contains("glove") or n.contains("sleeve") or n.contains("knuckle") or n.contains("cuff"))
		if is_hand:
			mi.visible = false
			continue
		var is_body: bool = n.contains("receiver") or n.contains("dustcover") or n.contains("handguard") or n.contains("stock") or n.contains("chassis") or n.contains("frame") or n.contains("slide") or n.contains("blade")
		var is_accent: bool = n.contains("mag") or n.contains("suppressor") or n.contains("grip") or n.contains("scope")
		for si in range(mi.mesh.get_surface_count()):
			var src: Material = mi.mesh.surface_get_material(si)
			var mat: StandardMaterial3D
			var mat_name: String = ""
			if src is StandardMaterial3D:
				mat = (src as StandardMaterial3D).duplicate() as StandardMaterial3D
				mat_name = (src as StandardMaterial3D).resource_name.to_lower()
			else:
				mat = StandardMaterial3D.new()
			mat.use_z_clip_scale = true
			mat.z_clip_scale = 0.08
			# Preserve emissive dots, optic lenses, hollow bore, and translucent amber mag cleanly
			if mat_name.contains("reddot") or mat_name.contains("tritium") or mat_name.contains("lens") or mat_name.contains("bore") or mat_name.contains("amber"):
				mi.set_surface_override_material(si, mat)
				continue
			if use_skin and is_body:
				SkinVisuals.apply_to_material(mat, s_id, false)
			elif use_skin and is_accent:
				SkinVisuals.apply_to_material(mat, s_id, true)
			elif mat.albedo_texture == null:
				if mat_name.contains("walnutdark"):
					SkinVisuals.apply_surface_detail(mat, "wood", 2.8, Color(0.68, 0.56, 0.48))
				elif mat_name.contains("walnut") or n.contains("wood"):
					SkinVisuals.apply_surface_detail(mat, "wood", 2.6, Color.WHITE)
				elif mat_name.contains("olive"):
					SkinVisuals.apply_surface_detail(mat, "olive", 2.8, Color.WHITE)
				elif mat_name.contains("chrome") or mat_name.contains("blade"):
					SkinVisuals.apply_surface_detail(mat, "chrome", 3.6, Color.WHITE)
				elif mat_name.contains("darksteel"):
					SkinVisuals.apply_surface_detail(mat, "dark_steel", 3.2, Color.WHITE)
				elif mat_name.contains("steel"):
					SkinVisuals.apply_surface_detail(mat, "gunmetal", 3.2, Color.WHITE)
				elif mat_name.contains("grip") or mat_name.contains("polymer"):
					SkinVisuals.apply_surface_detail(mat, "polymer", 4.6, Color(0.76, 0.78, 0.82) if mat_name.contains("grip") else Color.WHITE)
			mi.set_surface_override_material(si, mat)

func _build_muzzle_flash() -> void:
	flash_root = Node3D.new()
	flash_root.name = "MuzzleFlashRoot"
	flash_root.visible = false
	add_child(flash_root)

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = FXPool.get_muzzle_flash_texture()
	mat.albedo_color = Color(1.0, 0.94, 0.82, 0.98)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	# Layer 1: Front radial multi-lobe star flash
	for i in range(2):
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.36, 0.36)
		q.mesh = qm
		q.material_override = mat
		q.rotation_degrees = Vector3(0.0, 0.0, i * 45.0)
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flash_root.add_child(q)

	# Layer 2: Side muzzle-brake flame plumes along -Z forward
	var side_qm := QuadMesh.new()
	side_qm.size = Vector2(0.28, 0.16)
	for sx in [-1.0, 1.0]:
		var pq := MeshInstance3D.new()
		pq.mesh = side_qm
		pq.material_override = mat
		pq.position = Vector3(sx * 0.06, 0.0, -0.09)
		pq.rotation_degrees = Vector3(0.0, sx * 75.0, 0.0)
		pq.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flash_root.add_child(pq)

	flash_light = OmniLight3D.new()
	flash_light.light_color = Color(1.0, 0.72, 0.30)
	flash_light.light_energy = 4.8
	flash_light.omni_range = 7.5
	flash_light.shadow_enabled = false
	flash_root.add_child(flash_light)

func _update_arms_anchor() -> void:
	if not is_instance_valid(_arms_root) or not is_instance_valid(_arms_skel):
		return
	var sx: float = -0.13
	var sy: float = -0.16
	var sz: float = 0.21
	if not _utility_mode.is_empty() or weapon_id == "knife":
		sx = -0.12; sy = -0.16; sz = 0.34
	elif weapon_id in ["glock_18", "usp_s", "desert_eagle"]:
		sx = -0.14; sy = -0.15; sz = 0.34
	elif weapon_id in ["mp9", "p90", "famas"]:
		sx = -0.13; sy = -0.15; sz = 0.27
	# Actual scaled (0.90) shoulder height is 1.410m, z-offset is 0.071m
	_arms_base_local = Vector3(sx, sy - 1.410, sz - 0.071)
	_arms_root.position = _arms_base_local

func _weapon_node_to_rig_local(node: Node3D) -> Vector3:
	return _weapon_point_to_rig_local(node, Vector3.ZERO)

func _weapon_point_to_rig_local(node: Node3D, local_pt: Vector3) -> Vector3:
	if not is_instance_valid(node):
		return local_pt
	var t: Vector3 = local_pt
	var cur: Node = node
	while cur != null and cur != self:
		if cur is Node3D:
			var n3 := cur as Node3D
			t = n3.transform * t
		cur = cur.get_parent()
	return t

func _weapon_dir_to_rig_local(dir_w: Vector3) -> Vector3:
	if not is_instance_valid(model_root):
		return dir_w.normalized()
	return (model_root.basis.orthonormalized() * dir_w).normalized()

func _rig_local_to_skel(p_rig: Vector3) -> Vector3:
	if not is_instance_valid(_arms_root):
		return p_rig
	return _arms_root.transform.affine_inverse() * p_rig

func _rig_dir_to_skel(dir_rig: Vector3) -> Vector3:
	if not is_instance_valid(_arms_root):
		return dir_rig.normalized()
	return (_arms_root.basis.orthonormalized().inverse() * dir_rig).normalized()

func _update_arms_ik(delta: float) -> void:
	if not is_instance_valid(_arms_skel) or not is_instance_valid(_arms_root):
		return
	if not (_arm_bones.has("RightArm") and _arm_bones.has("RightForeArm") and _arm_bones.has("RightHand")):
		return
	if not (_arm_bones.has("LeftArm") and _arm_bones.has("LeftForeArm") and _arm_bones.has("LeftHand")):
		return

	var spec: Dictionary = HandPoseIK.get_weapon_grip_spec(weapon_id)
	var r_target_rig := Vector3(0.01, -0.06, 0.05)
	var l_target_rig := Vector3(-0.02, -0.04, -0.18)
	var r_fwd_rig := Vector3(-0.24, -0.22, -0.94).normalized()
	var r_palm_rig := Vector3(-0.94, 0.08, -0.32).normalized()
	var l_fwd_rig := Vector3(0.58, 0.14, -0.80).normalized()
	var l_palm_rig := Vector3(0.46, 0.86, 0.22).normalized()
	var r_preset: String = str(spec.get("r_preset", "trigger_grip"))
	var l_preset: String = str(spec.get("l_preset", "cradle_grip"))

	var show_shell: bool = false
	if _utility_mode.begins_with("c4_"):
		r_target_rig = Vector3(0.055 + sin(_utility_phase * 9.5) * 0.026, -0.02 + cos(_utility_phase * 13.0) * 0.016, 0.01)
		l_target_rig = Vector3(-0.11, -0.04, 0.00)
		r_fwd_rig = Vector3(-0.22, -0.35, -0.91).normalized()
		r_palm_rig = Vector3(-0.45, -0.82, 0.35).normalized()
		l_fwd_rig = Vector3(0.32, 0.10, -0.94).normalized()
		l_palm_rig = Vector3(0.84, 0.48, 0.24).normalized()
		r_preset = "open_pinch"
		l_preset = "cradle_grip"
	elif not _utility_mode.is_empty():
		if _grenade_pullback:
			r_target_rig = Vector3(0.04, -0.08, 0.06) if _grenade_underhand else Vector3(0.07, 0.04, 0.08)
			l_target_rig = Vector3(-0.20, -0.02, -0.06)
			r_fwd_rig = Vector3(-0.20, 0.18, -0.96).normalized()
			r_palm_rig = Vector3(-0.92, 0.26, -0.28).normalized()
			l_fwd_rig = Vector3(0.38, 0.08, -0.92).normalized()
			l_palm_rig = Vector3(0.88, 0.30, 0.36).normalized()
			r_preset = "vertical_grip"
			l_preset = "open_pinch"
		else:
			r_target_rig = Vector3(0.02, -0.05, -0.01)
			l_target_rig = Vector3(-0.075, 0.015, -0.03 + sin(_utility_phase * 4.0) * 0.006)
			r_fwd_rig = Vector3(-0.20, 0.05, -0.98).normalized()
			r_palm_rig = Vector3(-0.94, 0.18, -0.28).normalized()
			l_fwd_rig = Vector3(0.45, 0.02, -0.89).normalized()
			l_palm_rig = Vector3(0.88, 0.24, 0.40).normalized()
			r_preset = "vertical_grip"
			l_preset = "open_pinch"
	else:
		var r_off_w: Vector3 = spec.get("r_offset", Vector3.ZERO) as Vector3
		var l_off_w: Vector3 = spec.get("l_offset", Vector3.ZERO) as Vector3
		r_fwd_rig = _weapon_dir_to_rig_local(spec.get("r_fwd", Vector3(-0.24, -0.22, -0.94)) as Vector3)
		r_palm_rig = _weapon_dir_to_rig_local(spec.get("r_palm", Vector3(-0.94, 0.08, -0.32)) as Vector3)
		l_fwd_rig = _weapon_dir_to_rig_local(spec.get("l_fwd", Vector3(0.58, 0.14, -0.80)) as Vector3)
		l_palm_rig = _weapon_dir_to_rig_local(spec.get("l_palm", Vector3(0.46, 0.86, 0.22)) as Vector3)

		if is_instance_valid(r_grip_node):
			r_target_rig = _weapon_point_to_rig_local(r_grip_node, r_off_w)
		if _right_hand_bolt_blend > 0.001 and is_instance_valid(bolt_grab_node):
			var slide_delta: Vector3 = (slide_node.position - _slide_base) if is_instance_valid(slide_node) else Vector3.ZERO
			var bolt_rig: Vector3 = _weapon_point_to_rig_local(bolt_grab_node, slide_delta + Vector3(0.012, 0.010, 0.015))
			r_target_rig = r_target_rig.lerp(bolt_rig, _right_hand_bolt_blend)
			var bolt_fwd: Vector3 = _weapon_dir_to_rig_local(Vector3(-0.42, -0.45, -0.79))
			var bolt_palm: Vector3 = _weapon_dir_to_rig_local(Vector3(-0.76, -0.58, 0.28))
			r_fwd_rig = r_fwd_rig.slerp(bolt_fwd, _right_hand_bolt_blend).normalized()
			r_palm_rig = r_palm_rig.slerp(bolt_palm, _right_hand_bolt_blend).normalized()
			if _right_hand_bolt_blend > 0.35:
				r_preset = "open_pinch"

		var two_hand: bool = bool(spec.get("two_hand", true))
		if not two_hand:
			l_target_rig = Vector3(-0.32, -0.30, 0.14)
			l_fwd_rig = Vector3(0.18, -0.78, -0.60).normalized()
			l_palm_rig = Vector3(0.92, 0.22, 0.32).normalized()
			l_preset = "relaxed"
		elif _left_hand_mode == "mag" and is_instance_valid(mag_node):
			var mag_pt: Vector3 = _weapon_point_to_rig_local(mag_node, _mag_mesh_center_local)
			var pouch_pt := Vector3(-0.16, -0.18, 0.04)
			l_target_rig = mag_pt.lerp(pouch_pt, _pouch_blend)
			if weapon_id == "p90":
				l_fwd_rig = _weapon_dir_to_rig_local(Vector3(0.32, -0.24, -0.92))
				l_palm_rig = _weapon_dir_to_rig_local(Vector3(0.32, -0.92, 0.22))
				l_preset = "open_pinch"
			else:
				l_fwd_rig = _weapon_dir_to_rig_local(Vector3(0.38, -0.10, -0.92))
				l_palm_rig = _weapon_dir_to_rig_local(Vector3(0.92, 0.14, 0.36))
				l_preset = "vertical_grip"
		elif _left_hand_mode == "bolt" and is_instance_valid(bolt_grab_node):
			var slide_delta_l: Vector3 = (slide_node.position - _slide_base) if is_instance_valid(slide_node) else Vector3.ZERO
			l_target_rig = _weapon_point_to_rig_local(bolt_grab_node, slide_delta_l + Vector3(-0.014, -0.008, 0.0))
			l_fwd_rig = _weapon_dir_to_rig_local(Vector3(0.45, -0.18, -0.87))
			l_palm_rig = _weapon_dir_to_rig_local(Vector3(0.88, -0.24, 0.40))
			l_preset = "open_pinch"
		elif _left_hand_mode == "shell":
			var port_base: Vector3 = _weapon_point_to_rig_local(mag_node, Vector3(-0.012, -0.020, 0.0)) if is_instance_valid(mag_node) else Vector3(-0.012, -0.040, -0.085)
			l_target_rig = port_base + _left_hand_shell_offset
			l_fwd_rig = _weapon_dir_to_rig_local(Vector3(0.42, 0.18, -0.89))
			l_palm_rig = _weapon_dir_to_rig_local(Vector3(0.55, 0.80, 0.24))
			l_preset = "open_pinch"
			show_shell = true
		elif weapon_id == "nova" and is_instance_valid(slide_node):
			l_target_rig = _weapon_point_to_rig_local(slide_node, Vector3(-0.016, -0.020, 0.0))
		elif is_instance_valid(l_grip_node):
			l_target_rig = _weapon_point_to_rig_local(l_grip_node, l_off_w)

	var r_want_rot: Quaternion = HandPoseIK.compute_hand_global_rot(true, _rig_dir_to_skel(r_fwd_rig), _rig_dir_to_skel(r_palm_rig))
	var l_want_rot: Quaternion = HandPoseIK.compute_hand_global_rot(false, _rig_dir_to_skel(l_fwd_rig), _rig_dir_to_skel(l_palm_rig))

	var blend: float = 1.0 if not _hands_primed else (1.0 - exp(-22.0 * maxf(delta, 0.001)))
	_right_hand_cur = _right_hand_cur.lerp(r_target_rig, blend)
	_left_hand_cur = _left_hand_cur.lerp(l_target_rig, blend)
	if not _hands_primed:
		_right_hand_rot_cur = r_want_rot
		_left_hand_rot_cur = l_want_rot
	else:
		if r_want_rot.is_finite():
			_right_hand_rot_cur = _right_hand_rot_cur.slerp(r_want_rot, blend).normalized()
		if l_want_rot.is_finite():
			_left_hand_rot_cur = _left_hand_rot_cur.slerp(l_want_rot, blend).normalized()
	_hands_primed = true

	if is_instance_valid(_reload_shell_node):
		if show_shell and _reload_shell_node.visible:
			_reload_shell_node.position = _left_hand_cur + Vector3(0.008, 0.018, -0.012)
			_reload_shell_node.rotation_degrees = Vector3(82.0, 0.0, 0.0)
		elif not show_shell:
			_reload_shell_node.visible = false

	var ru_idx: int = int(_arm_bones["RightArm"])
	var rf_idx: int = int(_arm_bones["RightForeArm"])
	var rh_idx: int = int(_arm_bones["RightHand"])
	var lu_idx: int = int(_arm_bones["LeftArm"])
	var lf_idx: int = int(_arm_bones["LeftForeArm"])
	var lh_idx: int = int(_arm_bones["LeftHand"])

	var rp_idx: int = _arms_skel.get_bone_parent(ru_idx)
	var lp_idx: int = _arms_skel.get_bone_parent(lu_idx)
	if rp_idx < 0 or lp_idx < 0:
		return

	# Read parent/shoulder poses before writing either arm
	var r_p_rot: Quaternion = _arms_skel.get_bone_global_pose(rp_idx).basis.get_rotation_quaternion().normalized()
	var r_sh_pos: Vector3 = _arms_skel.get_bone_global_pose(ru_idx).origin
	var l_p_rot: Quaternion = _arms_skel.get_bone_global_pose(lp_idx).basis.get_rotation_quaternion().normalized()
	var l_sh_pos: Vector3 = _arms_skel.get_bone_global_pose(lu_idx).origin

	var r_wrist_skel: Vector3 = HandPoseIK.compute_wrist_target(true, _rig_local_to_skel(_right_hand_cur), _right_hand_rot_cur)
	var l_wrist_skel: Vector3 = HandPoseIK.compute_wrist_target(false, _rig_local_to_skel(_left_hand_cur), _left_hand_rot_cur)

	var r_pole := Vector3(-0.74, -0.82, -0.16) if _right_hand_bolt_blend > 0.15 else Vector3(-0.74, -0.66, -0.26)
	var l_pole := Vector3(0.55, -0.98, -0.05) if (weapon_id == "p90" and _left_hand_mode == "mag") else Vector3(0.72, -0.66, -0.24)
	# Skeleton space: +X=Left, -X=Right, +Y=Up, +Z=Forward
	HandPoseIK.solve_arm_and_hand_ik(
		_arms_skel, ru_idx, rf_idx, rh_idx, r_p_rot, r_sh_pos,
		float(_arm_lengths.get("R1", 0.29)), float(_arm_lengths.get("R2", 0.29)),
		_arm_rest_rots["RightArm"] as Quaternion, _arm_rest_rots["RightForeArm"] as Quaternion,
		_arm_child_dirs.get("RightArm", Vector3.UP) as Vector3, _arm_child_dirs.get("RightForeArm", Vector3.UP) as Vector3,
		r_wrist_skel, r_pole, _right_hand_rot_cur
	)
	HandPoseIK.solve_arm_and_hand_ik(
		_arms_skel, lu_idx, lf_idx, lh_idx, l_p_rot, l_sh_pos,
		float(_arm_lengths.get("L1", 0.29)), float(_arm_lengths.get("L2", 0.29)),
		_arm_rest_rots["LeftArm"] as Quaternion, _arm_rest_rots["LeftForeArm"] as Quaternion,
		_arm_child_dirs.get("LeftArm", Vector3.UP) as Vector3, _arm_child_dirs.get("LeftForeArm", Vector3.UP) as Vector3,
		l_wrist_skel, l_pole, _left_hand_rot_cur
	)
	HandPoseIK.apply_hand_fingers(_arms_skel, _fingers_r, r_preset)
	HandPoseIK.apply_hand_fingers(_arms_skel, _fingers_l, l_preset)

func get_muzzle_world_pos() -> Vector3:
	if is_instance_valid(muzzle_node):
		return muzzle_node.global_position
	return global_position - global_basis.z * 0.65

func get_ejection_world_pos() -> Vector3:
	if is_instance_valid(eject_node):
		return eject_node.global_position
	var m_pos: Vector3 = get_muzzle_world_pos()
	return m_pos + global_basis.z * 0.45 + global_basis.x * 0.08

func add_sway(delta_look: Vector2) -> void:
	_sway.x = clampf(_sway.x + delta_look.x * 0.0022, -0.045, 0.045)
	_sway.y = clampf(_sway.y + delta_look.y * 0.0022, -0.035, 0.035)

func add_land_dip(amount: float) -> void:
	_dip_y = clampf(_dip_y - amount, -0.065, 0.03)

func play_fire(suppressed: bool = false, is_knife: bool = false) -> void:
	if _inspecting:
		_cancel_anim()
		_inspecting = false
	if is_knife:
		_play_knife_slash()
		return
	var weapon_data: Dictionary = WeaponDB.get_weapon(weapon_id)
	var pitch_kick: float = float(weapon_data.get("kick_pitch", 1.5))
	var recoil_scale: float = compute_recoil_kick_scale(pitch_kick, suppressed)
	_recoil_kick = minf(_recoil_kick + (0.042 if suppressed else 0.062) * recoil_scale, 0.13)
	_recoil_roll = randf_range(-0.045, 0.045)
	_slide_kick = 0.082 if weapon_id in ["glock_18", "usp_s", "desert_eagle"] else (0.070 if weapon_id in ["ak47", "m4a4", "m4a1_s", "famas"] else 0.055)
	if not suppressed and is_instance_valid(flash_root):
		flash_root.rotation.z = randf() * TAU
		flash_root.scale = Vector3.ONE * randf_range(0.85, 1.38)
		flash_root.visible = true
		_flash_timer = 0.045
		var fx := get_tree().get_first_node_in_group("fx_pool") as FXPool
		if is_instance_valid(fx):
			fx.spawn_muzzle_smoke(get_muzzle_world_pos(), -global_basis.z)

func play_bolt_cycle(duration: float = 0.42) -> void:
	if _reloading or not is_instance_valid(slide_node):
		return
	if _bolt_tween and _bolt_tween.is_running():
		_bolt_tween.kill()
	_bolt_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_bolt_tween.tween_property(self, "_right_hand_bolt_blend", 1.0, duration * 0.25)
	_bolt_tween.tween_property(slide_node, "position", _slide_base + Vector3(0.0, 0.0, 0.065), duration * 0.25)
	_bolt_tween.tween_property(slide_node, "position", _slide_base, duration * 0.25)
	_bolt_tween.tween_property(self, "_right_hand_bolt_blend", 0.0, duration * 0.25)

func _play_knife_slash() -> void:
	_cancel_anim()
	_anim_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_anim_tween.tween_property(self, "_anim_offset_pos", Vector3(-0.22, 0.04, -0.10), 0.08)
	_anim_tween.parallel().tween_property(self, "_anim_offset_rot", Vector3(-0.25, 0.85, 0.65), 0.08)
	_anim_tween.tween_property(self, "_anim_offset_pos", Vector3.ZERO, 0.24)
	_anim_tween.parallel().tween_property(self, "_anim_offset_rot", Vector3.ZERO, 0.24)

func play_draw() -> void:
	_cancel_anim()
	_drawing = true
	_left_hand_mode = "grip"
	_anim_offset_pos = Vector3(0.0, -0.22, 0.08)
	_anim_offset_rot = Vector3(0.45, -0.18, -0.22)
	_anim_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_anim_tween.tween_property(self, "_anim_offset_pos", Vector3.ZERO, 0.24)
	_anim_tween.parallel().tween_property(self, "_anim_offset_rot", Vector3.ZERO, 0.26)
	_anim_tween.tween_callback(func(): _drawing = false)

func play_inspect() -> void:
	if _reloading or _drawing or _inspecting:
		return
	_cancel_anim()
	_inspecting = true
	AudioManager.play_2d("weapon_draw", -9.0, 0.04)
	_anim_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_anim_tween.tween_property(self, "_anim_offset_pos", Vector3(-0.08, 0.04, 0.04), 0.42)
	_anim_tween.parallel().tween_property(self, "_anim_offset_rot", Vector3(0.18, 0.62, -0.35), 0.42)
	_anim_tween.tween_interval(0.55)
	_anim_tween.tween_property(self, "_anim_offset_rot", Vector3(0.12, -0.32, 0.25), 0.48)
	_anim_tween.tween_interval(0.35)
	_anim_tween.tween_property(self, "_anim_offset_pos", Vector3.ZERO, 0.34)
	_anim_tween.parallel().tween_property(self, "_anim_offset_rot", Vector3.ZERO, 0.34)
	_anim_tween.tween_callback(func(): _inspecting = false)

func _spawn_ejected_magazine() -> void:
	if not is_instance_valid(mag_node) or not mag_node.visible or not is_inside_tree():
		return
	var scene_root: Node = get_tree().current_scene
	if not is_instance_valid(scene_root):
		scene_root = get_parent()
	if not is_instance_valid(scene_root):
		return
	var ejected: Node = mag_node.duplicate()
	if not (ejected is Node3D):
		ejected.free()
		return
	var mag_visual: Node3D = ejected as Node3D
	scene_root.add_child(mag_visual)
	mag_visual.global_transform = mag_node.global_transform
	var start_pos: Vector3 = mag_visual.global_position
	var start_rot: Vector3 = mag_visual.global_rotation
	var fall_tween: Tween = create_tween()
	fall_tween.tween_property(mag_visual, "global_position", start_pos + global_basis * Vector3(-0.09, -0.66, 0.14), 0.46).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall_tween.parallel().tween_property(mag_visual, "global_rotation", start_rot + Vector3(0.75, 0.35, -0.52), 0.46)
	fall_tween.tween_callback(mag_visual.queue_free)

func _hide_mag_after_eject() -> void:
	_spawn_ejected_magazine()
	if is_instance_valid(mag_node):
		mag_node.visible = false

func play_reload(duration: float, w_id: String, missing_rounds: int = -1, was_empty: bool = true) -> void:
	_cancel_anim()
	_reloading = true
	_inspecting = false
	_pouch_blend = 0.0
	_right_hand_bolt_blend = 0.0
	if is_instance_valid(mag_node):
		mag_node.visible = true
		mag_node.position = _mag_base
		mag_node.rotation = _mag_base_rot
	var prof: Dictionary = get_reload_sound_profile(w_id)
	var spec: Dictionary = HandPoseIK.get_weapon_grip_spec(w_id)
	var style: String = str(spec.get("reload_style", "rifle"))
	var bolt_hand: String = str(spec.get("bolt_hand", "left"))
	var out_sfx: String = str(prof.get("mag_out", "mag_out"))
	var in_sfx: String = str(prof.get("mag_in", "mag_in"))
	var rack_sfx: String = str(prof.get("rack", "bolt_rack"))

	_anim_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if style == "shell":
		# Nova: cant right & lift exposing loading port, insert visible 12-gauge shells, pump forend
		_left_hand_mode = "shell"
		_left_hand_shell_offset = Vector3(-0.03, -0.085, 0.03)
		_anim_tween.tween_property(self, "_anim_offset_pos", Vector3(-0.07, 0.065, -0.11), duration * 0.14)
		_anim_tween.parallel().tween_property(self, "_anim_offset_rot", Vector3(0.20, 0.16, -0.44), duration * 0.14)
		var shell_count: int = get_shell_reload_count(missing_rounds, duration)
		var shell_step: float = (duration * 0.56) / float(shell_count)
		var shell_sfx: String = str(prof.get("shell_in", "shell_insert"))
		for _shell_i in range(shell_count):
			_anim_tween.tween_callback(func():
				if is_instance_valid(_reload_shell_node):
					_reload_shell_node.visible = true
				AudioManager.play_2d(shell_sfx, -2.5, 0.03)
			)
			_anim_tween.tween_property(self, "_left_hand_shell_offset", Vector3(-0.005, -0.010, 0.0), shell_step * 0.45)
			_anim_tween.parallel().tween_property(self, "_anim_offset_pos", Vector3(-0.062, 0.080, -0.105), shell_step * 0.45)
			_anim_tween.tween_callback(func():
				if is_instance_valid(_reload_shell_node):
					_reload_shell_node.visible = false
			)
			_anim_tween.tween_property(self, "_left_hand_shell_offset", Vector3(-0.03, -0.085, 0.03), shell_step * 0.55)
			_anim_tween.parallel().tween_property(self, "_anim_offset_pos", Vector3(-0.07, 0.065, -0.11), shell_step * 0.55)
		_anim_tween.tween_callback(func():
			if is_instance_valid(_reload_shell_node):
				_reload_shell_node.visible = false
			_left_hand_mode = "grip"
			AudioManager.play_2d(rack_sfx, -2.0, 0.03)
		)
		if is_instance_valid(slide_node):
			_anim_tween.tween_property(slide_node, "position", _slide_base + Vector3(0.0, 0.0, 0.072), duration * 0.07)
			_anim_tween.tween_property(slide_node, "position", _slide_base, duration * 0.07)
		_anim_tween.tween_property(self, "_anim_offset_pos", Vector3.ZERO, duration * 0.16)
		_anim_tween.parallel().tween_property(self, "_anim_offset_rot", Vector3.ZERO, duration * 0.16)
	elif style == "p90_top":
		# P90: keep forward & canted right so LeftHand lifts translucent top mag below eye level
		_left_hand_mode = "mag"
		_anim_tween.tween_property(self, "_anim_offset_pos", Vector3(-0.04, 0.015, -0.14), duration * 0.14)
		_anim_tween.parallel().tween_property(self, "_anim_offset_rot", Vector3(0.06, 0.10, -0.18), duration * 0.14)
		_anim_tween.tween_callback(func(): AudioManager.play_2d(out_sfx, -2.5, 0.035))
		if is_instance_valid(mag_node):
			_anim_tween.tween_property(mag_node, "position", _mag_base + Vector3(-0.025, 0.09, 0.015), duration * 0.18)
		_anim_tween.tween_callback(_hide_mag_after_eject)
		_anim_tween.tween_property(self, "_pouch_blend", 1.0, duration * 0.14)
		_anim_tween.tween_callback(func():
			if is_instance_valid(mag_node):
				mag_node.position = _mag_base + Vector3(-0.02, 0.12, 0.01)
				mag_node.rotation = _mag_base_rot
				mag_node.visible = true
			AudioManager.play_2d(in_sfx, -2.0, 0.035)
		)
		_anim_tween.tween_property(self, "_pouch_blend", 0.0, duration * 0.12)
		if is_instance_valid(mag_node):
			_anim_tween.parallel().tween_property(mag_node, "position", _mag_base, duration * 0.14)
		# Iconic top-slap bump
		_anim_tween.tween_property(self, "_anim_offset_pos", Vector3(-0.04, -0.010, -0.14), duration * 0.05)
		_anim_tween.tween_property(self, "_anim_offset_pos", Vector3(-0.04, 0.015, -0.14), duration * 0.06)
		if was_empty:
			_anim_tween.tween_callback(func():
				_left_hand_mode = "grip"
				AudioManager.play_2d(rack_sfx, -2.0, 0.025)
			)
			_anim_tween.tween_property(self, "_right_hand_bolt_blend", 1.0, duration * 0.06)
			if is_instance_valid(slide_node):
				_anim_tween.tween_property(slide_node, "position", _slide_base + Vector3(0.0, 0.0, 0.055), duration * 0.06)
				_anim_tween.tween_property(slide_node, "position", _slide_base, duration * 0.06)
			_anim_tween.tween_property(self, "_right_hand_bolt_blend", 0.0, duration * 0.05)
		_anim_tween.tween_callback(func(): _left_hand_mode = "grip")
		_anim_tween.tween_property(self, "_anim_offset_pos", Vector3.ZERO, duration * 0.14)
		_anim_tween.parallel().tween_property(self, "_anim_offset_rot", Vector3.ZERO, duration * 0.14)
	elif style == "pistol":
		# Pistols: lift & cant inward-up, drop spent mag, rise fresh mag inside frame, rack slide on empty
		_left_hand_mode = "mag"
		_anim_tween.tween_property(self, "_anim_offset_pos", Vector3(-0.06, 0.115, -0.11), duration * 0.14)
		_anim_tween.parallel().tween_property(self, "_anim_offset_rot", Vector3(0.32, 0.24, 0.42), duration * 0.14)
		_anim_tween.tween_callback(func():
			AudioManager.play_2d(out_sfx, -2.5, 0.035)
			_hide_mag_after_eject()
		)
		_anim_tween.tween_property(self, "_pouch_blend", 1.0, duration * 0.18)
		_anim_tween.tween_callback(func():
			if is_instance_valid(mag_node):
				mag_node.position = _mag_base + Vector3(0.0, -0.15, 0.04)
				mag_node.rotation = _mag_base_rot
				mag_node.visible = true
			AudioManager.play_2d(in_sfx, -2.0, 0.035)
		)
		_anim_tween.tween_property(self, "_pouch_blend", 0.0, duration * 0.14)
		if is_instance_valid(mag_node):
			_anim_tween.parallel().tween_property(mag_node, "position", _mag_base, duration * 0.16)
		# Crisp upward magazine seat bump
		_anim_tween.tween_property(self, "_anim_offset_pos", Vector3(-0.06, 0.135, -0.11), duration * 0.05)
		_anim_tween.tween_property(self, "_anim_offset_pos", Vector3(-0.06, 0.115, -0.11), duration * 0.06)
		if was_empty:
			_anim_tween.tween_callback(func():
				_left_hand_mode = "bolt"
				AudioManager.play_2d(rack_sfx, -2.0, 0.025)
			)
			if is_instance_valid(slide_node):
				_anim_tween.tween_property(slide_node, "position", _slide_base + Vector3(0.0, 0.0, 0.060), duration * 0.09)
				_anim_tween.tween_property(slide_node, "position", _slide_base, duration * 0.09)
		_anim_tween.tween_callback(func(): _left_hand_mode = "grip")
		_anim_tween.tween_property(self, "_anim_offset_pos", Vector3.ZERO, duration * 0.16)
		_anim_tween.parallel().tween_property(self, "_anim_offset_rot", Vector3.ZERO, duration * 0.16)
	else:
		# ak_rock / rifle / smg_grip
		var is_ak: bool = (style == "ak_rock")
		_left_hand_mode = "mag"
		_anim_tween.tween_property(self, "_anim_offset_pos", Vector3(-0.08, 0.075, -0.12), duration * 0.15)
		_anim_tween.parallel().tween_property(self, "_anim_offset_rot", Vector3(0.16, 0.24, 0.44 if is_ak else 0.36), duration * 0.15)
		_anim_tween.tween_callback(func(): AudioManager.play_2d(out_sfx, -2.5, 0.035))
		if is_instance_valid(mag_node):
			var pull_off: Vector3 = Vector3(0.0, -0.16, -0.03) if is_ak else Vector3(0.0, -0.17, 0.02)
			_anim_tween.tween_property(mag_node, "position", _mag_base + pull_off, duration * 0.16)
			if is_ak:
				_anim_tween.parallel().tween_property(mag_node, "rotation", _mag_base_rot + Vector3(-0.36, 0.0, 0.0), duration * 0.16)
		_anim_tween.tween_callback(_hide_mag_after_eject)
		_anim_tween.tween_property(self, "_pouch_blend", 1.0, duration * 0.14)
		_anim_tween.tween_callback(func():
			if is_instance_valid(mag_node):
				mag_node.position = _mag_base + (Vector3(0.0, -0.16, -0.03) if is_ak else Vector3(0.0, -0.17, 0.02))
				mag_node.rotation = _mag_base_rot + (Vector3(-0.30, 0.0, 0.0) if is_ak else Vector3.ZERO)
				mag_node.visible = true
			AudioManager.play_2d(in_sfx, -2.0, 0.035)
		)
		_anim_tween.tween_property(self, "_pouch_blend", 0.0, duration * 0.14)
		if is_instance_valid(mag_node):
			_anim_tween.parallel().tween_property(mag_node, "position", _mag_base, duration * 0.15)
			if is_ak:
				_anim_tween.parallel().tween_property(mag_node, "rotation", _mag_base_rot, duration * 0.15)
		# Crisp magazine seat bump
		_anim_tween.tween_property(self, "_anim_offset_pos", Vector3(-0.08, 0.095, -0.12), duration * 0.05)
		_anim_tween.tween_property(self, "_anim_offset_pos", Vector3(-0.08, 0.075, -0.12), duration * 0.05)
		if was_empty:
			if bolt_hand == "right":
				# Right-side charging handle / bolt (AK-47, AWP, SSG08, MP9): RightHand cycles bolt, LeftHand returns to handguard!
				_anim_tween.tween_callback(func():
					_left_hand_mode = "grip"
					AudioManager.play_2d(rack_sfx, -2.0, 0.025)
				)
				_anim_tween.tween_property(self, "_right_hand_bolt_blend", 1.0, duration * 0.07)
				if is_instance_valid(slide_node):
					_anim_tween.tween_property(slide_node, "position", _slide_base + Vector3(0.0, 0.0, 0.065), duration * 0.08)
					_anim_tween.tween_property(slide_node, "position", _slide_base, duration * 0.07)
				_anim_tween.tween_property(self, "_right_hand_bolt_blend", 0.0, duration * 0.06)
			else:
				# Left-side / rear charging handle (M4A4, M4A1-S, FAMAS)
				_anim_tween.tween_callback(func():
					_left_hand_mode = "bolt"
					AudioManager.play_2d(rack_sfx, -2.0, 0.025)
				)
				if is_instance_valid(slide_node):
					_anim_tween.tween_property(slide_node, "position", _slide_base + Vector3(0.0, 0.0, 0.065), duration * 0.08)
					_anim_tween.tween_property(slide_node, "position", _slide_base, duration * 0.08)
		else:
			_anim_tween.tween_callback(func():
				_left_hand_mode = "grip"
				AudioManager.play_2d("weapon_draw", -7.0, 0.03)
			)
		_anim_tween.tween_callback(func():
			_left_hand_mode = "grip"
			_right_hand_bolt_blend = 0.0
		)
		_anim_tween.tween_property(self, "_anim_offset_pos", Vector3.ZERO, duration * 0.16)
		_anim_tween.parallel().tween_property(self, "_anim_offset_rot", Vector3.ZERO, duration * 0.16)

	_anim_tween.tween_callback(func():
		_reloading = false
		_left_hand_mode = "grip"
		_right_hand_bolt_blend = 0.0
		_pouch_blend = 0.0
		if is_instance_valid(mag_node):
			mag_node.visible = true
			mag_node.position = _mag_base
			mag_node.rotation = _mag_base_rot
		if is_instance_valid(_reload_shell_node):
			_reload_shell_node.visible = false
	)

func cancel_reload() -> void:
	_cancel_anim()
	_reloading = false
	_inspecting = false
	_left_hand_mode = "grip"
	_left_hand_shell_offset = Vector3.ZERO
	_right_hand_bolt_blend = 0.0
	_pouch_blend = 0.0
	if is_instance_valid(mag_node):
		mag_node.visible = true
		mag_node.position = _mag_base
		mag_node.rotation = _mag_base_rot
	if is_instance_valid(slide_node):
		slide_node.position = _slide_base
	if is_instance_valid(_reload_shell_node):
		_reload_shell_node.visible = false

func _cancel_anim() -> void:
	if _anim_tween and _anim_tween.is_running():
		_anim_tween.kill()
	_anim_tween = null
	if _bolt_tween and _bolt_tween.is_running():
		_bolt_tween.kill()
	_bolt_tween = null
	_anim_offset_pos = Vector3.ZERO
	_anim_offset_rot = Vector3.ZERO
	_right_hand_bolt_blend = 0.0
	_pouch_blend = 0.0

func update_motion(delta: float, horiz_speed: float, strafe_input: float, grounded: bool, scoped: bool, walking: bool = false, crouched: bool = false) -> void:
	var showing_util: bool = not _utility_mode.is_empty()
	if is_instance_valid(model_root):
		model_root.visible = not scoped and not showing_util
	if is_instance_valid(_utility_root):
		_utility_root.visible = not scoped
	if is_instance_valid(_arms_root):
		_arms_root.visible = not scoped
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0 and is_instance_valid(flash_root):
			flash_root.visible = false

	var decay: float = 1.0 - exp(-14.0 * delta)
	_sway = _sway.lerp(Vector2.ZERO, 1.0 - exp(-10.0 * delta))
	_recoil_kick = lerpf(_recoil_kick, 0.0, decay)
	_recoil_roll = lerpf(_recoil_roll, 0.0, decay)
	_slide_kick = lerpf(_slide_kick, 0.0, 1.0 - exp(-22.0 * delta))
	_dip_y = lerpf(_dip_y, 0.0, 1.0 - exp(-9.0 * delta))
	_ads_factor = lerpf(_ads_factor, _ads_target, 1.0 - exp(-14.0 * delta))

	if is_instance_valid(slide_node) and not _reloading and not (_bolt_tween and _bolt_tween.is_running()):
		slide_node.position = _slide_base + Vector3(0.0, 0.0, _slide_kick)

	var util_bob_pos: Vector3 = Vector3.ZERO
	var util_bob_rot: Vector3 = Vector3.ZERO
	if showing_util:
		_utility_phase += delta
		if _utility_mode.begins_with("c4_"):
			util_bob_pos = Vector3(sin(_utility_phase * 3.0) * 0.004, cos(_utility_phase * 5.2) * 0.005, 0.0)
			util_bob_rot = Vector3(sin(_utility_phase * 4.2) * 0.035, cos(_utility_phase * 2.8) * 0.025, 0.0)
		else:
			util_bob_pos = Vector3(0.0, sin(_utility_phase * 4.0) * 0.008, 0.0)
			util_bob_rot = Vector3(sin(_utility_phase * 3.4) * 0.04, 0.0, cos(_utility_phase * 2.6) * 0.03)
		if is_instance_valid(_molotov_wick):
			var flk: float = 0.88 + sin(_utility_phase * 27.0) * 0.14 + cos(_utility_phase * 43.0) * 0.08
			_molotov_wick.scale = Vector3(0.92 + sin(_utility_phase * 19.0) * 0.10, flk, 1.0)

	var stance_mult: float = 0.54 if crouched else (0.78 if walking else 1.0)
	var bob_mult: float = lerpf(stance_mult, 0.34, _ads_factor)
	var move_amt: float = (clampf(horiz_speed / 6.2, 0.0, 1.0) if grounded else 0.1) * bob_mult
	_bob_phase += delta * lerpf(1.6, 11.2, move_amt)
	_breath_phase += delta * 1.35
	var bob_x: float = sin(_bob_phase * 0.5) * lerpf(0.0015 * bob_mult, 0.012, move_amt)
	var bob_y: float = absf(cos(_bob_phase * 0.5)) * lerpf(0.0025 * bob_mult, 0.010, move_amt)
	var breath_weight: float = 1.0 - _ads_factor
	var breath_offset := Vector3(sin(_breath_phase) * 0.0018, cos(_breath_phase * 0.8) * 0.0022, 0.0) * breath_weight
	var sprint_factor: float = 0.0 if showing_util else compute_sprint_factor(horiz_speed, scoped, _ads_target > 0.5, crouched, walking)
	var sprint_offset := Vector3(0.0, -0.052, -0.026) * sprint_factor
	var ads_off := Vector3(-0.075, 0.035, 0.03) * (_ads_factor if not showing_util else 0.0)
	var vm_off := Vector3.ZERO
	if not showing_util and is_instance_valid(GameSettings):
		var vp: int = GameSettings.viewmodel_preset
		if vp == 1:
			vm_off = Vector3(0.025, -0.022, -0.035)
		elif vp == 2:
			vm_off = Vector3(0.04, -0.032, 0.025)
	var active_base_pos: Vector3 = _utility_base_pos if showing_util else (_base_pos + vm_off)

	position = active_base_pos + ads_off + sprint_offset + breath_offset + _anim_offset_pos + util_bob_pos + Vector3(
		bob_x - _sway.x * 0.55 * bob_mult,
		bob_y - _sway.y * 0.45 * bob_mult + _dip_y,
		_recoil_kick
	)
	rotation = _anim_offset_rot + _utility_base_rot + util_bob_rot + Vector3(
		_recoil_kick * 1.45 - _sway.y * 0.85 * bob_mult - 0.035 * sprint_factor,
		-_sway.x * 0.95 * bob_mult,
		-strafe_input * 0.042 * bob_mult + _recoil_roll + 0.055 * sprint_factor
	)

	if not scoped:
		_update_arms_ik(delta)
