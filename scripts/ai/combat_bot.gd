extends CharacterBody3D
class_name CombatBot
## Tactical FPS bot powered by Quaternius CC0 rigged humanoids:
## - Auto-normalizes GLB scale to 1.78m eye/head height
## - Procedural Skeleton3D aiming, stride gait, hit flinch & death fall
## - Team color/visor differentiation for instant CS2/Standoff 2 readability
## - Visible 3D weapon prop + muzzle flash + tracers + spatial gunfire & footsteps
## - Smoke-aware LOS, site navigation, cover strafing, C4 plant/defuse, difficulty scaling

signal bot_died(bot: CombatBot)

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

var _alive := true
var _nav: NavigationAgent3D
var _visual_root: Node3D
var _skeleton: Skeleton3D
var _bone_ids: Dictionary = {}
var _bone_rest_rots: Dictionary = {}
var _bone_global_rest_rots: Dictionary = {}
var _weapon_node: Node3D
var _muzzle_flash: MeshInstance3D
var _flash_timer := 0.0
var _gait := 0.0
var _step_timer := 0.25
var _retarget_timer := 0.0
var _target: Node3D
var _shot_timer := 0.5
var _burst_left := 0
var _strafe_dir := 1.0
var _strafe_timer := 1.2
var _blind_timer: float = 0.0
var _is_defusing: bool = false
var _spotted_timer: float = 0.0 # for radar blip visibility
var _death_tween: Tween
var _flinch_tween: Tween
var _has_nade: bool = true

static var _shared_char_cache: Dictionary = {}
static var _shared_wpn_cache: Dictionary = {}

func _ready() -> void:
	add_to_group("bots")
	add_to_group("combatants")
	add_to_group("team_alpha" if team == 0 else "team_bravo")
	collision_layer = 2
	collision_mask = 1

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 1.76
	col.shape = cap
	col.position = Vector3(0, 0.88, 0)
	add_child(col)

	_nav = NavigationAgent3D.new()
	_nav.path_desired_distance = 0.65
	_nav.target_desired_distance = 1.4
	_nav.avoidance_enabled = false
	add_child(_nav)

	_build_character_visual()
	_equip_weapon_visual(weapon_id)
	_strafe_dir = -1.0 if (randi() % 2 == 0) else 1.0

func is_alive() -> bool:
	return _alive and health > 0

func is_spotted() -> bool:
	return _spotted_timer > 0.0

func apply_flash(seconds: float) -> void:
	_blind_timer = maxf(_blind_timer, seconds)

func reset_bot(spawn_pos: Vector3, yaw: float, new_weapon: String) -> void:
	_alive = true
	health = 100
	var is_pistol: bool = new_weapon in ["usp_s", "glock_18", "desert_eagle"]
	armor = 0 if is_pistol else 100
	has_helmet = new_weapon in ["ak47", "m4a4", "m4a1_s", "famas", "awp", "ssg08", "p90"]
	has_defuse_kit = (team == 0 and not is_pistol and randf() < 0.55)
	weapon_id = new_weapon
	_target = null
	_blind_timer = 0.0
	_is_defusing = false
	_spotted_timer = 0.0
	_shot_timer = randf_range(0.55, 1.1)
	_burst_left = 0
	_has_nade = true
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

	# Exact measured scale for Quaternius GLBs (height is along Z-axis in glTF * 100 armature = ~1.85m).
	# Previous AABB Y-axis check measured front-to-back thickness (~0.27m) and made bots 6.5x giant!
	inst.scale = Vector3.ONE * 0.96
	# Face -Z forward in Godot (Quaternius characters face +Z in glTF!)
	inst.rotation_degrees = Vector3(0, 180, 0)

	# Team contrast materials for instant Standoff 2/CS2 silhouette readability!
	var team_primary := Color("#2a4a63") if team == 0 else Color("#8f6942")
	var team_dark := Color("#16202a") if team == 0 else Color("#332319")
	var team_accent := Color("#3dd4eb") if team == 0 else Color("#ff8a2b")
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if m.mesh == null:
			continue
		for si in range(m.mesh.get_surface_count()):
			var src := m.mesh.surface_get_material(si)
			var mat := (src.duplicate() as StandardMaterial3D) if (src is StandardMaterial3D) else StandardMaterial3D.new()
			var mname := (src.resource_name if src else "").to_lower()
			if mname.contains("visor"):
				mat.albedo_color = team_accent
				mat.emission_enabled = true
				mat.emission = team_accent
				mat.emission_energy_multiplier = 0.85
				mat.roughness = 0.15
				mat.metallic = 0.6
			elif mname.contains("swat") and not mname.contains("black"):
				mat.albedo_color = team_primary
				mat.roughness = 0.78
			elif mname.contains("black") or mname.contains("grey"):
				mat.albedo_color = team_dark
				mat.roughness = 0.72
			m.set_surface_override_material(si, mat)

	# Subtle ground contact shadow disc (cheap & grounds characters brilliantly on mobile!)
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

	# Crisp team dot above head for quick ally recognition (only allies!)
	if team == 0:
		var marker := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.08
		sm.height = 0.16
		marker.mesh = sm
		var mm := StandardMaterial3D.new()
		mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mm.albedo_color = Color("#46e0f5")
		marker.material_override = mm
		marker.position = Vector3(0, 1.98, 0)
		_visual_root.add_child(marker)

	# Cache skeleton bones & rest rotations for axis-independent procedural animation
	for child in inst.find_children("*", "Skeleton3D", true, false):
		_skeleton = child as Skeleton3D
		break
	if is_instance_valid(_skeleton):
		for bname in ["UpperArm.R", "UpperArm.L", "LowerArm.R", "LowerArm.L", "UpperLeg.R", "UpperLeg.L", "LowerLeg.R", "LowerLeg.L", "Torso", "Head"]:
			var idx: int = _skeleton.find_bone(bname)
			if idx >= 0:
				_bone_ids[bname] = idx
				_bone_rest_rots[bname] = _skeleton.get_bone_rest(idx).basis.get_rotation_quaternion()
				_bone_global_rest_rots[bname] = _skeleton.get_bone_global_rest(idx).basis.get_rotation_quaternion()
		_animate_skeleton(0.0)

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
	# Hide FPS gloved hands & sleeves on third-person bot weapon
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var n: String = mi.name.to_lower()
		if n.contains("hand") or n.contains("finger") or n.contains("wrist") or n.contains("forearm") or n.contains("thumb") or n.contains("glove") or n.contains("sleeve") or n.contains("knuckle"):
			mi.visible = false
	inst.position = Vector3(0.10, 1.16, -0.42)
	inst.rotation_degrees = Vector3(0.0, 12.0, 0.0)
	inst.scale = Vector3.ONE * 0.94
	_visual_root.add_child(inst)
	_weapon_node = inst

	_muzzle_flash = MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.42, 0.42)
	_muzzle_flash.mesh = qm
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.albedo_texture = FXPool.get_muzzle_flash_texture()
	fm.albedo_color = Color(1.0, 0.92, 0.78, 0.98)
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_muzzle_flash.material_override = fm
	_muzzle_flash.position = Vector3(0.0, 1.20, -1.02)
	_muzzle_flash.visible = false
	_visual_root.add_child(_muzzle_flash)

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
	# Convert rotation in skeleton space (+X=Left, -Y=Forward, +Z=Up) into bone-local space
	var local_q: Quaternion = g_rest_q.inverse() * world_delta_q * g_rest_q
	_skeleton.set_bone_pose_rotation(idx, rest_q * local_q)

func _animate_skeleton(delta: float) -> void:
	if not is_instance_valid(_skeleton):
		return
	var hspd: float = Vector2(velocity.x, velocity.z).length()
	var m: float = clampf(hspd / 4.2, 0.0, 1.0)
	_gait += delta * lerpf(1.5, 9.5, m)
	var swing: float = sin(_gait) * m * 0.45
	var knee_l: float = maxf(-sin(_gait), 0.0) * m * 0.58
	var knee_r: float = maxf(sin(_gait), 0.0) * m * 0.58
	# Stride legs + natural backward knee bend around skeleton +X (cross(+X, -Z) = +Y back)
	_pose_bone("UpperLeg.L", Quaternion(Vector3(1.0, 0.0, 0.0), swing))
	_pose_bone("UpperLeg.R", Quaternion(Vector3(1.0, 0.0, 0.0), -swing))
	_pose_bone("LowerLeg.L", Quaternion(Vector3(1.0, 0.0, 0.0), knee_l))
	_pose_bone("LowerLeg.R", Quaternion(Vector3(1.0, 0.0, 0.0), knee_r))
	# Verified downward+forward tactical rifle-holding pose (hands at ~1.12m height, 0.35m forward)
	var q_arm_r: Quaternion = Quaternion(Vector3(0.0, 0.0, 1.0), 0.92) * Quaternion(Vector3(0.0, -1.0, 0.0), 0.85)
	var q_fore_r: Quaternion = Quaternion(Vector3(0.0, 0.0, 1.0), 0.65) * Quaternion(Vector3(1.0, 0.0, 0.0), -0.35)
	var q_arm_l: Quaternion = Quaternion(Vector3(0.0, 0.0, 1.0), -1.08) * Quaternion(Vector3(0.0, -1.0, 0.0), -0.78)
	var q_fore_l: Quaternion = Quaternion(Vector3(0.0, 0.0, 1.0), -0.58) * Quaternion(Vector3(1.0, 0.0, 0.0), -0.35)
	_pose_bone("UpperArm.R", q_arm_r)
	_pose_bone("LowerArm.R", q_fore_r)
	_pose_bone("UpperArm.L", q_arm_l)
	_pose_bone("LowerArm.L", q_fore_l)

	# Audible 3D spatial surface-aware bot footsteps (lets player read pushes like real CS2!)
	if is_on_floor() and hspd > 1.8:
		_step_timer -= delta
		if _step_timer <= 0.0:
			_step_timer = clampf(0.50 - hspd * 0.025, 0.30, 0.48)
			var surf: String = "concrete"
			var qs := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.25, global_position + Vector3.DOWN * 0.5)
			qs.collision_mask = 1
			var hs: Dictionary = get_world_3d().direct_space_state.intersect_ray(qs)
			if not hs.is_empty():
				surf = FXPool.detect_surface(hs.get("collider") as Node)
			AudioManager.play_footstep(global_position, false, false, surf)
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
	_shot_timer = maxf(_shot_timer - delta, 0.0)

	if frozen or stationary_target:
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		return

	_retarget_timer -= delta
	if _retarget_timer <= 0.0 or not is_instance_valid(_target) or not _target.is_alive():
		_target = _find_target()
		_retarget_timer = 0.32

	var diff := GameSettings.bot_difficulty if is_instance_valid(GameSettings) else 1
	var move_spd := 3.85 if diff == 0 else (4.45 if diff == 1 else 4.95)

	if is_instance_valid(_target) and _blind_timer <= 0.0 and _has_los(_target):
		_spotted_timer = 1.6
		var tpos: Vector3 = _target.global_position
		var dist: float = global_position.distance_to(tpos)
		if _is_defusing and dist < 12.0 and is_instance_valid(mm):
			mm.cancel_defuse(team)
			_is_defusing = false
		if not _is_defusing:
			look_at(Vector3(tpos.x, global_position.y, tpos.z), Vector3.UP)
			# Strafe smoothly in combat range, advance if far
			if dist < 24.0:
				_strafe_timer -= delta
				if _strafe_timer <= 0.0:
					_strafe_dir *= -1.0
					_strafe_timer = randf_range(0.65, 1.45)
				var side: Vector3 = global_basis.x * _strafe_dir * move_spd * 0.52
				velocity.x = move_toward(velocity.x, side.x, 16.0 * delta)
				velocity.z = move_toward(velocity.z, side.z, 16.0 * delta)
			else:
				_move_toward_point(tpos, move_spd, delta)

			if _shot_timer <= 0.0 and dist < 44.0:
				_fire_at_target(_target, dist, diff)
		else:
			velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
	elif _is_defusing:
		# Stand still on the bomb while defusing!
		velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
		if is_instance_valid(mm) and not mm.bomb_planted:
			_is_defusing = false
	else:
		# Objective / Patrol movement
		var goal: Vector3 = _get_objective_pos(mm)
		_move_toward_point(goal, move_spd, delta)
		_handle_bomb_objective(mm)

	move_and_slide()

	# Escape active Molotov fire pools swiftly instead of standing inside flames!
	for fz in get_tree().get_nodes_in_group("fire_zones"):
		if is_instance_valid(fz) and fz is Node3D:
			var fp: Vector3 = (fz as Node3D).global_position
			var diff_f := global_position - fp
			diff_f.y = 0.0
			if diff_f.length() < 4.1 and absf(global_position.y - fp.y) < 1.35:
				var away := diff_f.normalized() if diff_f.length_squared() > 0.01 else Vector3(1, 0, 0)
				velocity.x = move_toward(velocity.x, away.x * move_spd * 1.15, 22.0 * delta)
				velocity.z = move_toward(velocity.z, away.z * move_spd * 1.15, 22.0 * delta)

func _move_toward_point(pt: Vector3, spd: float, delta: float) -> void:
	_nav.target_position = pt
	var nxt := _nav.get_next_path_position()
	var d := nxt - global_position
	d.y = 0.0
	if d.length_squared() < 0.04:
		d = pt - global_position
		d.y = 0.0
	if d.length_squared() > 0.25:
		var dir := d.normalized()
		velocity.x = move_toward(velocity.x, dir.x * spd, 14.0 * delta)
		velocity.z = move_toward(velocity.z, dir.z * spd, 14.0 * delta)
		var yaw := atan2(-dir.x, -dir.z)
		rotation.y = lerp_angle(rotation.y, yaw, 1.0 - exp(-9.0 * delta))
	else:
		velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)

func _get_objective_pos(mm: MatchManager) -> Vector3:
	var map := get_tree().get_first_node_in_group("tactical_map") as MapBuilder
	if not is_instance_valid(map):
		return global_position
	var sites := map.get_bombsite_positions()
	if is_instance_valid(mm) and mm.bomb_planted:
		return mm.bomb_pos
	if is_instance_valid(mm) and mm.bomb_dropped and team == mm.attacking_team:
		return mm.dropped_bomb_pos
	var offset := Vector3(cos(squad_slot * 1.4) * 2.4, 0, sin(squad_slot * 1.4) * 2.4)
	return sites.get(assigned_site, Vector3.ZERO) + offset

func _handle_bomb_objective(mm: MatchManager) -> void:
	if not is_instance_valid(mm) or (mm.mode != "5v5" and mm.mode != "2v2"):
		return
	var map := get_tree().get_first_node_in_group("tactical_map") as MapBuilder
	if not is_instance_valid(map):
		return
	if team == mm.attacking_team and not mm.bomb_planted and mm.bomb_carrier == self:
		for s in map.get_bombsite_positions().values():
			var sv: Vector3 = s
			if Vector2(global_position.x - sv.x, global_position.z - sv.z).length() < 4.5 and absf(global_position.y - sv.y) < 1.6:
				mm.plant_bomb(team, global_position)
				return
	elif team != mm.attacking_team and mm.bomb_planted and not _is_defusing:
		if global_position.distance_to(mm.bomb_pos) < 3.4:
			_is_defusing = mm.begin_defuse(team, has_defuse_kit)

func _find_target() -> Node3D:
	var best: Node3D = null
	var best_d := 9999.0
	for c in get_tree().get_nodes_in_group("combatants"):
		if not is_instance_valid(c) or c == self or not (c is Node3D):
			continue
		if c.get("team") == null or int(c.team) == team:
			continue
		if not c.has_method("is_alive") or not c.is_alive():
			continue
		var d := global_position.distance_to((c as Node3D).global_position)
		if d < best_d and d < 48.0 and _has_los(c as Node3D):
			best_d = d
			best = c as Node3D
	return best

func _has_los(target: Node3D) -> bool:
	var from_p := global_position + Vector3.UP * 1.45
	var to_p := target.global_position + Vector3.UP * 1.25
	# Blocked by active Smoke grenades!
	for sc in get_tree().get_nodes_in_group("smoke_clouds"):
		if not is_instance_valid(sc) or not (sc is Node3D):
			continue
		var center := (sc as Node3D).global_position
		var r := float(sc.get_meta("radius", 4.0))
		var seg := to_p - from_p
		var l2 := seg.length_squared()
		if l2 > 0.001:
			var t := clampf((center - from_p).dot(seg) / l2, 0.0, 1.0)
			if center.distance_to(from_p + seg * t) < r:
				return false
	var q := PhysicsRayQueryParameters3D.create(from_p, to_p)
	q.collision_mask = 1
	q.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _throw_tactical_grenade(target_pos: Vector3) -> void:
	var g := GrenadeEntity.new()
	var roll: float = randf()
	g.kind = "smoke_grenade" if roll < 0.28 else ("flashbang" if roll < 0.56 else ("molotov" if roll < 0.78 else "he_grenade"))
	g.owner_actor = self
	g.owner_team = team
	get_tree().current_scene.add_child(g)
	var start_p: Vector3 = global_position + Vector3.UP * 1.45 - global_basis.z * 0.5
	var to_t: Vector3 = target_pos - start_p
	var d: float = clampf(to_t.length(), 8.0, 22.0)
	g.global_position = start_p
	g.linear_velocity = to_t.normalized() * (d * 0.72) + Vector3.UP * 4.2
	AudioManager.play_3d("grenade_pin", start_p, -6.0, 0.06, 26.0)

func _fire_at_target(target: Node3D, dist: float, diff: int) -> void:
	var w := WeaponDB.get_weapon(weapon_id)
	var base_int := float(w.get("fire_rate", 0.14))
	_shot_timer = maxf(base_int * (2.6 if diff == 0 else (1.75 if diff == 1 else 1.25)), 0.14)
	if _burst_left <= 0:
		_burst_left = 3
		_shot_timer += (0.55 if diff == 0 else (0.32 if diff == 1 else 0.18))
	_burst_left -= 1

	if _has_nade and diff >= 1 and dist > 12.0 and dist < 26.0 and randf() < 0.08:
		_has_nade = false
		_throw_tactical_grenade(target.global_position)
		_shot_timer = 0.85
		return

	var muzzle := global_position + Vector3.UP * 1.28 - global_basis.z * 0.72
	var aim_pt := target.global_position + Vector3.UP * randf_range(1.0, 1.5)
	var spread := (0.14 if diff == 0 else (0.085 if diff == 1 else 0.048)) * (1.0 + dist * 0.01)
	var dir := (aim_pt - muzzle).normalized() + Vector3(randf_range(-spread, spread), randf_range(-spread * 0.7, spread * 0.7), randf_range(-spread, spread))
	var dest := muzzle + dir.normalized() * 55.0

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
		var is_hs := (col_node as Node3D).to_local(hpos).y >= 1.42 and diff == 2 and randf() < 0.22
		col_node.apply_damage(dmg * (2 if is_hs else 1), team, self, is_hs, weapon_id)
		if is_instance_valid(fx):
			fx.spawn_impact_sparks(hpos, hnrm, true, is_hs)
	else:
		var surf: String = FXPool.detect_surface(col_node)
		if is_instance_valid(fx):
			fx.spawn_bullet_hole(hpos, hnrm)
			fx.spawn_impact_sparks(hpos, hnrm, false, false, surf)
		AudioManager.play_surface_impact(hpos, surf)

func apply_damage(amount: int, attacker_team: int = -1, attacker: Node = null, is_headshot: bool = false, w_id: String = "ak47") -> void:
	if amount <= 0 or not _alive or attacker_team == team:
		return
	_spotted_timer = 2.5
	if is_instance_valid(attacker) and attacker is Node3D and not _is_defusing:
		_target = attacker as Node3D
		_retarget_timer = 0.25
		var to_att: Vector3 = (attacker as Node3D).global_position - global_position
		if to_att.length_squared() > 0.1:
			rotation.y = atan2(-to_att.x, -to_att.z)
	var incoming := amount
	if armor > 0:
		var ratio := 0.60 if (is_headshot and has_helmet) else 0.45
		var abs_d := mini(armor, int(ceil(float(amount) * ratio)))
		armor -= abs_d
		incoming = maxi(amount - abs_d, 1)
	health = maxi(health - incoming, 0)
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
		var mm := get_tree().get_first_node_in_group("match_manager") as MatchManager
		if _is_defusing:
			_is_defusing = false
			if is_instance_valid(mm):
				mm.cancel_defuse(team)
		if is_instance_valid(_flinch_tween):
			_flinch_tween.kill()
		if is_instance_valid(_visual_root):
			if is_instance_valid(_death_tween):
				_death_tween.kill()
			_death_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
			_death_tween.tween_property(_visual_root, "rotation:x", deg_to_rad(-88.0), 0.32)
			_death_tween.parallel().tween_property(_visual_root, "position:y", 0.14, 0.32)
		if is_instance_valid(mm):
			if (mm.mode == "5v5" or mm.mode == "2v2") and str(WeaponDB.get_weapon(weapon_id).get("slot", "")) == "primary":
				var dw := DroppedWeapon.new()
				dw.weapon_id = weapon_id
				dw.position = Vector3(global_position.x, maxf(global_position.y, 0.0) + 0.02, global_position.z)
				get_tree().current_scene.add_child(dw)
			mm.on_elimination(attacker, self, is_headshot, w_id)
		bot_died.emit(self)
