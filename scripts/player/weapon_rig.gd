extends Node3D
class_name WeaponRig
## Manages the active first-person Blender GLB weapon viewmodel:
## - Uses Godot 4.5 z_clip_scale to prevent wall clipping without an extra SubViewport!
## - Applies equipped skins cleanly to weapon metal/receiver materials.
## - Procedural idle breathing, walk bob, strafe roll, look sway, recoil kick, slide/bolt cycle, mag reload, draw & inspect.

var weapon_id := "glock_18"
var skin_id := "default"
var model_root: Node3D
var slide_node: Node3D
var mag_node: Node3D
var muzzle_node: Node3D
var flash_root: Node3D
var flash_light: OmniLight3D

var _base_pos := Vector3(0.22, -0.20, -0.40)
var _slide_base := Vector3.ZERO
var _mag_base := Vector3.ZERO
var _sway := Vector2.ZERO
var _bob_phase := 0.0
var _breath_phase := 0.0
var _recoil_kick := 0.0
var _recoil_roll := 0.0
var _slide_kick := 0.0
var _dip_y := 0.0
var _flash_timer := 0.0
var _anim_tween: Tween
var _inspecting := false
var _drawing := false
var _reloading := false
var _model_cache: Dictionary = {}
var _anim_offset_pos := Vector3.ZERO
var _anim_offset_rot := Vector3.ZERO
var _ads_factor: float = 0.0
var _ads_target: float = 0.0

func _ready() -> void:
	_build_muzzle_flash()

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

func equip(new_weapon_id: String, new_skin_id: String = "") -> void:
	weapon_id = new_weapon_id
	if new_skin_id.is_empty():
		skin_id = ProfileData.get_equipped_skin(weapon_id) if is_instance_valid(ProfileData) else "default"
	else:
		skin_id = new_skin_id
	_cancel_anim()
	_reloading = false
	_inspecting = false
	_ads_target = 0.0
	if is_instance_valid(flash_root) and flash_root.get_parent() != self:
		flash_root.reparent(self, false)
		flash_root.visible = false
	if is_instance_valid(model_root):
		model_root.queue_free()
		model_root = null
	slide_node = null
	mag_node = null
	muzzle_node = null

	var data := WeaponDB.get_weapon(weapon_id)
	if data.is_empty():
		return
	_base_pos = data.get("vm_pos", Vector3(0.24, -0.22, -0.42))
	var path: String = data.get("model", "")
	if not ResourceLoader.exists(path):
		return
	if not _model_cache.has(path):
		_model_cache[path] = ResourceLoader.load(path)
	var packed: PackedScene = _model_cache[path]
	if packed == null:
		return
	model_root = packed.instantiate() as Node3D
	model_root.name = "Model_" + weapon_id
	model_root.scale = Vector3.ONE * float(data.get("vm_scale", 1.0))
	add_child(model_root)

	# Prevent wall clipping natively in Godot 4.5 (zero SubViewport cost on mobile!)
	_apply_viewmodel_materials(model_root, skin_id)

	slide_node = model_root.find_child("Slide", true, false) as Node3D
	mag_node = model_root.find_child("Magazine", true, false) as Node3D
	muzzle_node = model_root.find_child("MuzzlePoint", true, false) as Node3D
	if is_instance_valid(slide_node):
		_slide_base = slide_node.position
	if is_instance_valid(mag_node):
		_mag_base = mag_node.position
	if is_instance_valid(muzzle_node) and is_instance_valid(flash_root):
		flash_root.reparent(muzzle_node, false)
		flash_root.position = Vector3.ZERO
	elif is_instance_valid(flash_root):
		flash_root.reparent(self, false)
		flash_root.position = Vector3(0, 0.04, -0.75)

	play_draw()

func _apply_viewmodel_materials(root: Node3D, s_id: String) -> void:
	var use_skin := s_id != "default"
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var n: String = mi.name.to_lower()
		var is_hand: bool = (not n.contains("handguard")) and (n.contains("hand") or n.contains("finger") or n.contains("wrist") or n.contains("forearm") or n.contains("thumb") or n.contains("glove") or n.contains("sleeve") or n.contains("knuckle") or n.contains("cuff"))
		var is_body: bool = n.contains("receiver") or n.contains("dustcover") or n.contains("handguard") or n.contains("stock") or n.contains("chassis") or n.contains("frame") or n.contains("slide") or n.contains("blade")
		var is_accent: bool = n.contains("mag") or n.contains("suppressor") or n.contains("grip") or n.contains("scope")
		for si in range(mi.mesh.get_surface_count()):
			var src := mi.mesh.surface_get_material(si)
			var mat: StandardMaterial3D
			if src is StandardMaterial3D:
				mat = (src as StandardMaterial3D).duplicate() as StandardMaterial3D
			else:
				mat = StandardMaterial3D.new()
			# Godot 4.5 Z-clip prevents weapons & tactical arms from poking through walls
			mat.use_z_clip_scale = true
			mat.z_clip_scale = 0.08
			if is_hand:
				if mat.albedo_texture == null:
					SkinVisuals.apply_surface_detail(mat, "glove", 4.5)
			elif use_skin:
				if is_body:
					SkinVisuals.apply_to_material(mat, s_id, false)
				elif is_accent:
					SkinVisuals.apply_to_material(mat, s_id, true)
			elif mat.albedo_texture == null:
				var ac: Color = mat.albedo_color
				var is_brown_wood: bool = n.contains("wood") or ((n.contains("stock") or n.contains("handguard") or n.contains("grip")) and ac.r > ac.b + 0.12 and ac.r > 0.25 and ac.g > 0.14)
				if is_brown_wood:
					SkinVisuals.apply_surface_detail(mat, "wood", 3.0)
				elif n.contains("receiver") or n.contains("slide") or n.contains("barrel") or n.contains("blade") or n.contains("bolt") or n.contains("scope") or n.contains("suppressor"):
					SkinVisuals.apply_surface_detail(mat, "gunmetal", 3.6)
				else:
					SkinVisuals.apply_surface_detail(mat, "polymer", 4.2)
			mi.set_surface_override_material(si, mat)

func _build_muzzle_flash() -> void:
	flash_root = Node3D.new()
	flash_root.name = "MuzzleFlashRoot"
	flash_root.visible = false
	add_child(flash_root)

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = FXPool.get_muzzle_flash_texture()
	mat.albedo_color = Color(1.0, 0.92, 0.78, 0.98)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	# Crossed fiery radial star muzzle flare
	for i in range(2):
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.32, 0.32)
		q.mesh = qm
		q.material_override = mat
		q.rotation_degrees = Vector3(0, 0, i * 45.0)
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flash_root.add_child(q)

	flash_light = OmniLight3D.new()
	flash_light.light_color = Color(1.0, 0.72, 0.30)
	flash_light.light_energy = 4.2
	flash_light.omni_range = 7.0
	flash_light.shadow_enabled = false
	flash_root.add_child(flash_light)

func get_muzzle_world_pos() -> Vector3:
	if is_instance_valid(muzzle_node):
		return muzzle_node.global_position
	return global_position - global_basis.z * 0.65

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
	_slide_kick = 0.055
	if not suppressed and is_instance_valid(flash_root):
		flash_root.rotation.z = randf() * TAU
		flash_root.scale = Vector3.ONE * randf_range(0.8, 1.35)
		flash_root.visible = true
		_flash_timer = 0.042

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
	_anim_offset_pos = Vector3(0.0, -0.22, 0.08)
	_anim_offset_rot = Vector3(0.45, -0.18, -0.22)
	_anim_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_anim_tween.tween_property(self, "_anim_offset_pos", Vector3.ZERO, 0.24)
	_anim_tween.parallel().tween_property(self, "_anim_offset_rot", Vector3.ZERO, 0.26)
	_anim_tween.tween_callback(func(): _drawing = false)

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

func play_reload(duration: float, w_id: String, missing_rounds: int = -1, was_empty: bool = true) -> void:
	_cancel_anim()
	_reloading = true
	_inspecting = false
	var prof: Dictionary = get_reload_sound_profile(w_id)
	_anim_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if str(prof["style"]) == "shell":
		# Nova is tube-fed: keep the weapon shouldered and insert shells individually.
		_anim_tween.tween_property(self, "_anim_offset_pos", Vector3(-0.035, -0.105, 0.035), duration * 0.14)
		_anim_tween.parallel().tween_property(self, "_anim_offset_rot", Vector3(-0.10, 0.12, 0.24), duration * 0.14)
		var shell_count: int = get_shell_reload_count(missing_rounds, duration)
		var shell_step: float = (duration * 0.56) / float(shell_count)
		var shell_sfx: String = str(prof["shell_in"])
		for _shell_i in range(shell_count):
			_anim_tween.tween_callback(func(): AudioManager.play_2d(shell_sfx, -2.5, 0.03))
			_anim_tween.tween_property(self, "_anim_offset_pos", Vector3(-0.025, -0.075, 0.02), shell_step * 0.5)
			_anim_tween.tween_property(self, "_anim_offset_pos", Vector3(-0.035, -0.105, 0.035), shell_step * 0.5)
		var pump_sfx: String = str(prof["rack"])
		_anim_tween.tween_callback(func(): AudioManager.play_2d(pump_sfx, -2.0, 0.03))
		if is_instance_valid(slide_node):
			_anim_tween.tween_property(slide_node, "position", _slide_base + Vector3(0, 0, 0.065), duration * 0.07)
			_anim_tween.tween_property(slide_node, "position", _slide_base, duration * 0.07)
		_anim_tween.tween_property(self, "_anim_offset_pos", Vector3.ZERO, duration * 0.16)
		_anim_tween.parallel().tween_property(self, "_anim_offset_rot", Vector3.ZERO, duration * 0.16)
	else:
		# Magazine-fed weapons: family-matched detach, seat, and empty bolt/slide vs tactical ready cue.
		var out_sfx: String = str(prof["mag_out"])
		var in_sfx: String = str(prof["mag_in"])
		var rack_sfx: String = str(prof["rack"])
		_anim_tween.tween_callback(func(): AudioManager.play_2d(out_sfx, -2.5, 0.035))
		_anim_tween.tween_property(self, "_anim_offset_pos", Vector3(-0.05, -0.09, 0.04), duration * 0.22)
		_anim_tween.parallel().tween_property(self, "_anim_offset_rot", Vector3(-0.18, 0.16, 0.34), duration * 0.22)
		if is_instance_valid(mag_node):
			_anim_tween.parallel().tween_property(mag_node, "position", _mag_base + Vector3(0, -0.26, 0.04), duration * 0.22)
		_anim_tween.tween_interval(duration * 0.16)
		_anim_tween.tween_callback(func(): AudioManager.play_2d(in_sfx, -2.0, 0.035))
		if is_instance_valid(mag_node):
			_anim_tween.tween_property(mag_node, "position", _mag_base, duration * 0.18)
		_anim_tween.tween_interval(duration * 0.12)
		if was_empty:
			_anim_tween.tween_callback(func(): AudioManager.play_2d(rack_sfx, -2.0, 0.025))
		else:
			_anim_tween.tween_callback(func(): AudioManager.play_2d("weapon_draw", -7.0, 0.03))
		if is_instance_valid(slide_node) and was_empty:
			_anim_tween.tween_property(slide_node, "position", _slide_base + Vector3(0, 0, 0.065), duration * 0.09)
			_anim_tween.tween_property(slide_node, "position", _slide_base, duration * 0.09)
		_anim_tween.tween_property(self, "_anim_offset_pos", Vector3.ZERO, duration * 0.18)
		_anim_tween.parallel().tween_property(self, "_anim_offset_rot", Vector3.ZERO, duration * 0.18)
	_anim_tween.tween_callback(func(): _reloading = false)

func cancel_reload() -> void:
	_cancel_anim()
	_reloading = false
	_inspecting = false
	if is_instance_valid(mag_node):
		mag_node.position = _mag_base
	if is_instance_valid(slide_node):
		slide_node.position = _slide_base

func _cancel_anim() -> void:
	if _anim_tween and _anim_tween.is_running():
		_anim_tween.kill()
	_anim_tween = null
	_anim_offset_pos = Vector3.ZERO
	_anim_offset_rot = Vector3.ZERO

func update_motion(delta: float, horiz_speed: float, strafe_input: float, grounded: bool, scoped: bool, walking: bool = false, crouched: bool = false) -> void:
	if is_instance_valid(model_root):
		model_root.visible = not scoped
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0 and is_instance_valid(flash_root):
			flash_root.visible = false

	# Smooth spring decay
	var decay: float = 1.0 - exp(-14.0 * delta)
	_sway = _sway.lerp(Vector2.ZERO, 1.0 - exp(-10.0 * delta))
	_recoil_kick = lerpf(_recoil_kick, 0.0, decay)
	_recoil_roll = lerpf(_recoil_roll, 0.0, decay)
	_slide_kick = lerpf(_slide_kick, 0.0, 1.0 - exp(-22.0 * delta))
	_dip_y = lerpf(_dip_y, 0.0, 1.0 - exp(-9.0 * delta))
	_ads_factor = lerpf(_ads_factor, _ads_target, 1.0 - exp(-14.0 * delta))

	# Blowback slide / bolt kick on every shot!
	if is_instance_valid(slide_node) and not _reloading:
		slide_node.position = _slide_base + Vector3(0.0, 0.0, _slide_kick)

	# Idle breathing, stance-aware walk bob and a compact lowered sprint-ready pose.
	var stance_mult: float = 0.54 if crouched else (0.78 if walking else 1.0)
	var bob_mult: float = lerpf(stance_mult, 0.34, _ads_factor)
	var move_amt: float = (clampf(horiz_speed / 6.2, 0.0, 1.0) if grounded else 0.1) * bob_mult
	_bob_phase += delta * lerpf(1.6, 11.2, move_amt)
	_breath_phase += delta * 1.35
	var bob_x: float = sin(_bob_phase * 0.5) * lerpf(0.0015 * bob_mult, 0.012, move_amt)
	var bob_y: float = absf(cos(_bob_phase * 0.5)) * lerpf(0.0025 * bob_mult, 0.010, move_amt)
	var breath_weight: float = 1.0 - _ads_factor
	var breath_offset := Vector3(sin(_breath_phase) * 0.0018, cos(_breath_phase * 0.8) * 0.0022, 0.0) * breath_weight
	var sprint_factor: float = compute_sprint_factor(horiz_speed, scoped, _ads_target > 0.5, crouched, walking)
	var sprint_offset := Vector3(0.0, -0.052, -0.026) * sprint_factor
	var ads_off := Vector3(-0.075, 0.035, 0.03) * _ads_factor

	position = _base_pos + ads_off + sprint_offset + breath_offset + _anim_offset_pos + Vector3(
		bob_x - _sway.x * 0.55 * bob_mult,
		bob_y - _sway.y * 0.45 * bob_mult + _dip_y,
		_recoil_kick
	)
	rotation = _anim_offset_rot + Vector3(
		_recoil_kick * 1.45 - _sway.y * 0.85 * bob_mult - 0.035 * sprint_factor,
		-_sway.x * 0.95 * bob_mult,
		-strafe_input * 0.042 * bob_mult + _recoil_roll + 0.055 * sprint_factor
	)
