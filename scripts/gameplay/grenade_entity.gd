extends RigidBody3D
class_name GrenadeEntity
## Physical bouncing tactical grenade: HE, Flashbang, or CS2-style volumetric billboard Smoke
## (uses soft layered billboard quads for authentic dense smoke with minimal mobile GPU cost).

const MAX_ACTIVE_SMOKES: int = 3
const MAX_ACTIVE_FIRES: int = 2

static var _shared_sphere_shape: SphereShape3D = null
static var _shared_pm_std: PhysicsMaterial = null
static var _shared_pm_molotov: PhysicsMaterial = null
static var _shared_bottle_mesh: CylinderMesh = null
static var _shared_bottle_mat: StandardMaterial3D = null
static var _shared_wick_mesh: QuadMesh = null
static var _shared_wick_mat: StandardMaterial3D = null
static var _shared_nade_scene: PackedScene = null
static var _shared_nade_mats: Dictionary = {}
static var _shared_smoke_quad: QuadMesh = null
static var _shared_smoke_core_sphere: SphereMesh = null

@export var kind: String = "he_grenade" # "he_grenade", "flashbang", "smoke_grenade", "molotov"
var owner_actor: Node = null
var owner_team: int = 0
var _fuse: float = 1.65
var _age: float = 0.0
var _detonated: bool = false
var _has_bounced: bool = false
var _bounced_recently: float = 0.0

static func _ensure_shared_resources() -> void:
	if _shared_sphere_shape == null:
		_shared_sphere_shape = SphereShape3D.new()
		_shared_sphere_shape.radius = 0.09
	if _shared_pm_std == null:
		_shared_pm_std = PhysicsMaterial.new()
		_shared_pm_std.bounce = 0.50
		_shared_pm_std.friction = 0.65
	if _shared_pm_molotov == null:
		_shared_pm_molotov = PhysicsMaterial.new()
		_shared_pm_molotov.bounce = 0.12
		_shared_pm_molotov.friction = 0.65
	if _shared_bottle_mesh == null:
		_shared_bottle_mesh = CylinderMesh.new()
		_shared_bottle_mesh.top_radius = 0.032
		_shared_bottle_mesh.bottom_radius = 0.055
		_shared_bottle_mesh.height = 0.24
		_shared_bottle_mesh.radial_segments = 10
	if _shared_bottle_mat == null:
		_shared_bottle_mat = StandardMaterial3D.new()
		_shared_bottle_mat.albedo_color = Color("#b85c18")
		_shared_bottle_mat.roughness = 0.18
		_shared_bottle_mat.metallic = 0.15
		_shared_bottle_mat.emission_enabled = true
		_shared_bottle_mat.emission = Color("#ff6a1a")
		_shared_bottle_mat.emission_energy_multiplier = 0.55
	if _shared_wick_mesh == null:
		_shared_wick_mesh = QuadMesh.new()
		_shared_wick_mesh.size = Vector2(0.18, 0.22)
	if _shared_wick_mat == null:
		_shared_wick_mat = StandardMaterial3D.new()
		_shared_wick_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_shared_wick_mat.albedo_texture = FXPool.get_muzzle_flash_texture()
		_shared_wick_mat.albedo_color = Color(1.0, 0.72, 0.18, 0.95)
		_shared_wick_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_shared_wick_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_shared_wick_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	if _shared_smoke_quad == null:
		_shared_smoke_quad = QuadMesh.new()
		_shared_smoke_quad.size = Vector2(1.0, 1.0)
	if _shared_smoke_core_sphere == null:
		_shared_smoke_core_sphere = SphereMesh.new()
		_shared_smoke_core_sphere.radius = 1.0
		_shared_smoke_core_sphere.height = 2.0
		_shared_smoke_core_sphere.radial_segments = 14
		_shared_smoke_core_sphere.rings = 10
	if _shared_nade_scene == null:
		var path: String = "res://assets/weapons/grenade.glb"
		if ResourceLoader.exists(path):
			_shared_nade_scene = ResourceLoader.load(path) as PackedScene

func _ready() -> void:
	add_to_group("active_grenades")
	_ensure_shared_resources()
	mass = 0.45
	linear_damp = 0.0
	angular_damp = 0.4
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 2
	body_entered.connect(_on_bounce)
	physics_material_override = _shared_pm_molotov if kind == "molotov" else _shared_pm_std
	match kind:
		"he_grenade":
			_fuse = 1.75
		"flashbang":
			_fuse = 1.55
		"smoke_grenade":
			_fuse = 2.15
		"molotov":
			_fuse = 2.8

	var col := CollisionShape3D.new()
	col.shape = _shared_sphere_shape
	add_child(col)

	if kind == "molotov":
		_fuse = 2.8 # Safety air-burst fuse if thrown sky-high
		var bottle := MeshInstance3D.new()
		bottle.mesh = _shared_bottle_mesh
		bottle.material_override = _shared_bottle_mat
		add_child(bottle)
		var wick := MeshInstance3D.new()
		wick.mesh = _shared_wick_mesh
		wick.material_override = _shared_wick_mat
		wick.position = Vector3(0.0, 0.16, 0.0)
		add_child(wick)
	elif _shared_nade_scene != null:
		var m: Node3D = _shared_nade_scene.instantiate() as Node3D
		if m != null:
			m.scale = Vector3.ONE * 1.45
			if not _shared_nade_mats.has(kind):
				var tint: Color = Color("#4f5e36") if kind == "he_grenade" else (Color("#d2d7dc") if kind == "flashbang" else Color("#4b7b8e"))
				var nm_mat := StandardMaterial3D.new()
				nm_mat.albedo_color = tint
				nm_mat.roughness = 0.45
				nm_mat.metallic = 0.35
				_shared_nade_mats[kind] = nm_mat
			var shared_mat: StandardMaterial3D = _shared_nade_mats[kind] as StandardMaterial3D
			for mi in m.find_children("*", "MeshInstance3D", true, false):
				(mi as MeshInstance3D).material_override = shared_mat
			add_child(m)

func _physics_process(delta: float) -> void:
	_bounced_recently = maxf(_bounced_recently - delta, 0.0)
	_age += delta
	if _detonated:
		return
	_fuse -= delta
	if kind == "smoke_grenade" and _has_bounced and _age >= 0.55 and linear_velocity.length() < 1.35:
		_detonate()
		return
	if _fuse <= 0.0:
		_detonate()

func _on_bounce(_body: Node) -> void:
	if _detonated:
		return
	_has_bounced = true
	if kind == "molotov" and _age > 0.10:
		# Shatter instantly when striking a flat floor surface (CS2 authentic!)
		if absf(linear_velocity.y) < 3.5 or _age > 0.38:
			_detonate()
			return
	if _bounced_recently <= 0.0 and linear_velocity.length() > 1.8:
		_bounced_recently = 0.14
		AudioManager.play_3d("grenade_bounce", global_position, -8.0, 0.12, 24.0)

func _detonate() -> void:
	_detonated = true
	visible = false
	freeze = true
	var pos: Vector3 = global_position
	var fx := get_tree().get_first_node_in_group("fx_pool") as FXPool

	match kind:
		"he_grenade":
			AudioManager.play_3d("explosion", pos, 3.0, 0.05, 78.0)
			if is_instance_valid(fx):
				fx.spawn_explosion(pos, 5.4, false)
			var space_he := get_world_3d().direct_space_state
			for c in get_tree().get_nodes_in_group("combatants"):
				if not is_instance_valid(c) or not (c is Node3D):
					continue
				var cpos: Vector3 = (c as Node3D).global_position + Vector3.UP * 0.9
				var dist: float = pos.distance_to(cpos)
				if c.has_method("add_camera_shake") and dist < 16.0:
					c.add_camera_shake(clampf(1.0 - dist / 16.0, 0.1, 1.0) * 3.4)
				if not c.has_method("apply_damage"):
					continue
				if dist < 9.0:
					var falloff: float = 1.0 - (dist / 9.0)
					var dmg_f: float = 96.0 * falloff * falloff
					# Thick walls dampen HE blast significantly (authentic CS2 tactical play!)
					var q_he := PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 0.25, cpos)
					q_he.collision_mask = 1
					if not space_he.intersect_ray(q_he).is_empty():
						dmg_f *= 0.22
					var dmg: int = int(round(dmg_f))
					if dmg > 2:
						c.apply_damage(dmg, owner_team, owner_actor, false, "he_grenade")
			queue_free()

		"flashbang":
			AudioManager.play_3d("flashbang", pos, 2.0, 0.04, 65.0)
			if is_instance_valid(fx):
				fx.spawn_explosion(pos, 2.8, true)
			var space_fl := get_world_3d().direct_space_state
			var player := get_tree().get_first_node_in_group("local_player") as PlayerController
			if is_instance_valid(player) and is_instance_valid(player.camera):
				var eye: Vector3 = player.camera.global_position
				var dist_p: float = pos.distance_to(eye)
				if dist_p < 24.0:
					var q_fl := PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 0.15, eye)
					q_fl.collision_mask = 1
					if space_fl.intersect_ray(q_fl).is_empty():
						var to_flash: Vector3 = (pos - eye).normalized()
						var look_dot: float = (-player.camera.global_basis.z).dot(to_flash)
						var angle_mult: float = 1.0 if look_dot > 0.35 else (0.55 if look_dot > -0.2 else 0.22)
						var strength: float = clampf(1.0 - (dist_p / 24.0), 0.22, 1.0)
						player.apply_flash(strength * angle_mult * 2.8)
			for b in get_tree().get_nodes_in_group("bots"):
				if is_instance_valid(b) and b.has_method("apply_flash"):
					var b_eye: Vector3 = (b as Node3D).global_position + Vector3.UP * 1.4
					if pos.distance_to(b_eye) < 18.0:
						var q_bf := PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 0.15, b_eye)
						q_bf.collision_mask = 1
						if space_fl.intersect_ray(q_bf).is_empty():
							b.apply_flash(2.9)
			queue_free()

		"smoke_grenade":
			AudioManager.play_3d("smoke_pop", pos, 0.0, 0.04, 48.0)
			_spawn_smoke_cloud(pos)
			queue_free()

		"molotov":
			var existing_fires: Array[Node] = get_tree().get_nodes_in_group("fire_zones")
			while existing_fires.size() >= MAX_ACTIVE_FIRES:
				var oldest_f: Node = existing_fires.pop_front()
				if is_instance_valid(oldest_f):
					oldest_f.remove_from_group("fire_zones")
					oldest_f.queue_free()
			var fz := FireZone.new()
			fz.owner_actor = owner_actor
			fz.owner_team = owner_team
			# Snap down to the nearest floor directly below break point
			var space_m := get_world_3d().direct_space_state
			var q_down := PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 0.3, pos + Vector3.DOWN * 6.0)
			q_down.collision_mask = 1
			var hit_d: Dictionary = space_m.intersect_ray(q_down)
			var floor_pos: Vector3 = hit_d.get("position", Vector3(pos.x, maxf(pos.y, 0.0), pos.z))
			fz.position = floor_pos
			get_tree().current_scene.add_child(fz)
			queue_free()

func _spawn_smoke_cloud(pos: Vector3) -> void:
	_ensure_shared_resources()
	var existing_smokes: Array[Node] = get_tree().get_nodes_in_group("smoke_clouds")
	while existing_smokes.size() >= MAX_ACTIVE_SMOKES:
		var oldest_s: Node = existing_smokes.pop_front()
		if is_instance_valid(oldest_s):
			oldest_s.remove_from_group("smoke_clouds")
			oldest_s.queue_free()

	# Snap smoke base down to floor so there is never an open gap underneath.
	var floor_pos: Vector3 = pos
	if is_inside_tree() and get_world_3d() != null:
		var space_sm: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
		if space_sm != null:
			var q_floor := PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 0.45, pos + Vector3.DOWN * 5.0)
			q_floor.collision_mask = 1
			var hit_f: Dictionary = space_sm.intersect_ray(q_floor)
			if not hit_f.is_empty():
				floor_pos = hit_f.get("position", pos) as Vector3

	var parent_host: Node = get_tree().current_scene if get_tree().current_scene != null else get_tree().root
	var cloud := Node3D.new()
	cloud.name = "ActiveSmokeCloud"
	cloud.add_to_group("smoke_clouds")
	cloud.set_meta("radius", 4.6)
	cloud.set_meta("center_y_offset", 1.65)
	cloud.set_meta("opacity", 1.0)
	parent_host.add_child(cloud)
	cloud.global_position = floor_pos

	# CS2 signature: popping smoke instantly extinguishes overlapping Molotov fire!
	for fz in get_tree().get_nodes_in_group("fire_zones"):
		if is_instance_valid(fz) and fz is Node3D and fz.has_method("extinguish"):
			if floor_pos.distance_to((fz as Node3D).global_position) < 5.8:
				fz.extinguish()

	# Layer A — Opaque volumetric inner core cluster (prevents any see-through gap!)
	var core_mat := StandardMaterial3D.new()
	core_mat.albedo_color = Color(0.75, 0.79, 0.84, 0.99)
	core_mat.roughness = 0.96
	core_mat.metallic = 0.0
	core_mat.emission_enabled = true
	core_mat.emission = Color(0.58, 0.63, 0.69)
	core_mat.emission_energy_multiplier = 0.42
	core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	core_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var main_dome := MeshInstance3D.new()
	main_dome.mesh = _shared_smoke_core_sphere
	main_dome.position = Vector3(0.0, 1.45, 0.0)
	main_dome.scale = Vector3(2.65, 2.05, 2.65)
	main_dome.material_override = core_mat
	main_dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cloud.add_child(main_dome)
	for lobe_i in range(3):
		var la: float = float(lobe_i) * (TAU / 3.0) + randf_range(-0.18, 0.18)
		var lobe := MeshInstance3D.new()
		lobe.mesh = _shared_smoke_core_sphere
		lobe.position = Vector3(cos(la) * 1.55, 1.15, sin(la) * 1.55)
		lobe.scale = Vector3(2.15, 1.65, 2.15)
		lobe.material_override = core_mat
		lobe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cloud.add_child(lobe)

	# Layer B — Thick 3-tier billowing outer shell (BILLBOARD_ENABLED + billboard_keep_scale = true!)
	var dense_tex: ImageTexture = FXPool.get_dense_smoke_texture()
	var top_mat := StandardMaterial3D.new()
	top_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	top_mat.albedo_texture = dense_tex
	top_mat.albedo_color = Color(0.87, 0.90, 0.92, 0.98)
	top_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	top_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	top_mat.billboard_keep_scale = true
	top_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	var mid_mat := StandardMaterial3D.new()
	mid_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mid_mat.albedo_texture = dense_tex
	mid_mat.albedo_color = Color(0.72, 0.76, 0.80, 0.98)
	mid_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mid_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mid_mat.billboard_keep_scale = true
	mid_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	var low_mat := StandardMaterial3D.new()
	low_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	low_mat.albedo_texture = dense_tex
	low_mat.albedo_color = Color(0.55, 0.59, 0.64, 0.98)
	low_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	low_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	low_mat.billboard_keep_scale = true
	low_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	var lv: int = GameSettings.effect_detail if is_instance_valid(GameSettings) else 2
	var puff_count: int = 14 if lv == 0 else (18 if lv == 1 else 24)
	var sz_mult: float = 1.14 if lv == 0 else (1.06 if lv == 1 else 1.0)
	var skirt_end: int = int(round(float(puff_count) * 0.40))
	var mid_end: int = int(round(float(puff_count) * 0.80))
	var crown_count: int = maxi(puff_count - mid_end, 1)

	for i in range(puff_count):
		var angle: float = 0.0
		var ring_r: float = 0.0
		var y_off: float = 0.0
		var sz: float = 5.0
		var mat_use: StandardMaterial3D = mid_mat
		if i < skirt_end:
			angle = float(i) * (TAU / maxf(float(skirt_end), 1.0)) + randf_range(-0.18, 0.18)
			ring_r = randf_range(1.65, 3.25)
			y_off = randf_range(0.75, 1.35)
			sz = randf_range(4.8, 5.9) * sz_mult
			mat_use = low_mat
		elif i < mid_end:
			var mi: int = i - skirt_end
			var mcnt: int = maxi(mid_end - skirt_end, 1)
			angle = float(mi) * (TAU / float(mcnt)) + 0.35 + randf_range(-0.20, 0.20)
			ring_r = randf_range(0.85, 3.15)
			y_off = randf_range(1.65, 2.65)
			sz = randf_range(5.1, 6.4) * sz_mult
			mat_use = mid_mat
		else:
			var ci: int = i - mid_end
			angle = float(ci) * (TAU / float(crown_count)) + 0.72 + randf_range(-0.24, 0.24)
			ring_r = randf_range(0.0, 1.95)
			y_off = randf_range(2.75, 3.65)
			sz = randf_range(4.5, 5.7) * sz_mult
			mat_use = top_mat
		var m := MeshInstance3D.new()
		m.mesh = _shared_smoke_quad
		m.scale = Vector3(sz, sz, 1.0)
		m.material_override = mat_use
		m.position = Vector3(cos(angle) * ring_r, y_off, sin(angle) * ring_r)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cloud.add_child(m)

	# Authentic ~17.5s CS2 smoke lifecycle: fast 0.78s bloom, 14.1s hold, 2.6s smooth dissolve
	cloud.scale = Vector3.ONE * 0.14
	cloud.set_meta("opacity", 0.15)
	var rot_tw: Tween = cloud.create_tween()
	rot_tw.tween_property(cloud, "rotation:y", randf_range(0.36, 0.62), 17.5)

	var life_tw: Tween = cloud.create_tween()
	life_tw.tween_property(cloud, "scale", Vector3.ONE, 0.78).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	life_tw.parallel().tween_method(func(v: float):
		if is_instance_valid(cloud):
			cloud.set_meta("opacity", v)
	, 0.15, 1.0, 0.42)
	life_tw.tween_interval(14.1)
	life_tw.tween_property(core_mat, "albedo_color:a", 0.0, 2.6)
	life_tw.parallel().tween_property(top_mat, "albedo_color:a", 0.0, 2.6)
	life_tw.parallel().tween_property(mid_mat, "albedo_color:a", 0.0, 2.6)
	life_tw.parallel().tween_property(low_mat, "albedo_color:a", 0.0, 2.6)
	life_tw.parallel().tween_property(cloud, "position:y", floor_pos.y + 0.35, 2.6)
	life_tw.parallel().tween_method(func(v: float):
		if is_instance_valid(cloud):
			cloud.set_meta("opacity", v)
	, 1.0, 0.0, 2.6)
	life_tw.tween_callback(cloud.queue_free)
