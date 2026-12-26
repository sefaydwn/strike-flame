extends RigidBody3D
class_name GrenadeEntity
## Physical bouncing tactical grenade: HE, Flashbang, or CS2-style volumetric billboard Smoke
## (uses soft layered billboard quads for authentic dense smoke with minimal mobile GPU cost).

@export var kind: String = "he_grenade" # "he_grenade", "flashbang", "smoke_grenade", "molotov"
var owner_actor: Node = null
var owner_team: int = 0
var _fuse: float = 1.65
var _age: float = 0.0
var _detonated: bool = false
var _bounced_recently: float = 0.0

func _ready() -> void:
	mass = 0.45
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 2
	body_entered.connect(_on_bounce)
	var pm := PhysicsMaterial.new()
	pm.bounce = 0.12 if kind == "molotov" else 0.50
	pm.friction = 0.65
	physics_material_override = pm

	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.09
	col.shape = sph
	add_child(col)

	if kind == "molotov":
		_fuse = 2.6 # Safety air-burst fuse if thrown sky-high
		var bottle := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.032
		cyl.bottom_radius = 0.055
		cyl.height = 0.24
		cyl.radial_segments = 10
		bottle.mesh = cyl
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = Color("#b85c18")
		bmat.roughness = 0.18
		bmat.metallic = 0.15
		bmat.emission_enabled = true
		bmat.emission = Color("#ff6a1a")
		bmat.emission_energy_multiplier = 0.55
		bottle.material_override = bmat
		add_child(bottle)
		var wick := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.18, 0.22)
		wick.mesh = qm
		var wmat := StandardMaterial3D.new()
		wmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		wmat.albedo_texture = FXPool.get_muzzle_flash_texture()
		wmat.albedo_color = Color(1.0, 0.72, 0.18, 0.95)
		wmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		wmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		wmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		wick.material_override = wmat
		wick.position = Vector3(0.0, 0.16, 0.0)
		add_child(wick)
	else:
		var path: String = "res://assets/weapons/grenade.glb"
		if ResourceLoader.exists(path):
			var m := (ResourceLoader.load(path) as PackedScene).instantiate() as Node3D
			if m:
				m.scale = Vector3.ONE * 1.45
				var tint: Color = Color("#4f5e36") if kind == "he_grenade" else (Color("#d2d7dc") if kind == "flashbang" else Color("#4b7b8e"))
				for mi in m.find_children("*", "MeshInstance3D", true, false):
					var mat := StandardMaterial3D.new()
					mat.albedo_color = tint
					mat.roughness = 0.45
					mat.metallic = 0.35
					(mi as MeshInstance3D).material_override = mat
				add_child(m)

func _physics_process(delta: float) -> void:
	_bounced_recently = maxf(_bounced_recently - delta, 0.0)
	_age += delta
	if _detonated:
		return
	_fuse -= delta
	if _fuse <= 0.0:
		_detonate()

func _on_bounce(_body: Node) -> void:
	if _detonated:
		return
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
	var cloud := Node3D.new()
	cloud.name = "ActiveSmokeCloud"
	cloud.add_to_group("smoke_clouds")
	cloud.set_meta("radius", 4.35)
	get_tree().current_scene.add_child(cloud)
	cloud.global_position = pos + Vector3.UP * 1.05
	# CS2 signature: popping smoke instantly extinguishes overlapping Molotov fire!
	for fz in get_tree().get_nodes_in_group("fire_zones"):
		if is_instance_valid(fz) and fz is Node3D and fz.has_method("extinguish"):
			if pos.distance_to((fz as Node3D).global_position) < 5.2:
				fz.extinguish()

	var puff_tex: ImageTexture = FXPool.get_soft_puff_texture()

	# Two shared tint palettes (cool CS2 upper highlight + softer lower shadow) for depth & fast rendering
	var upper_mat := StandardMaterial3D.new()
	upper_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	upper_mat.albedo_texture = puff_tex
	upper_mat.albedo_color = Color(0.84, 0.88, 0.90, 0.94)
	upper_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	upper_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	upper_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	var lower_mat := StandardMaterial3D.new()
	lower_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lower_mat.albedo_texture = puff_tex
	lower_mat.albedo_color = Color(0.56, 0.62, 0.67, 0.92)
	lower_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lower_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	lower_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	# Overlapping soft volumetric billboard puffs arranged in a natural billowing dome
	var lv: int = GameSettings.effect_detail if is_instance_valid(GameSettings) else 2
	var puff_count: int = 10 if lv == 0 else (13 if lv == 1 else 16)
	var sz_mult: float = 1.18 if lv == 0 else (1.08 if lv == 1 else 1.0)
	for i in range(puff_count):
		var angle: float = float(i) * (TAU / float(puff_count)) + randf_range(-0.22, 0.22)
		var ring_r: float = randf_range(0.0, 2.35) if i < int(puff_count * 0.7) else randf_range(0.4, 1.35)
		var y_off: float = randf_range(-0.35, 1.15) if i < int(puff_count * 0.7) else randf_range(1.15, 2.15)
		var sz: float = randf_range(3.6, 5.1) * sz_mult
		var qm := QuadMesh.new()
		qm.size = Vector2(sz, sz)
		var m := MeshInstance3D.new()
		m.mesh = qm
		m.material_override = upper_mat if y_off > 0.45 else lower_mat
		m.position = Vector3(cos(angle) * ring_r, y_off, sin(angle) * ring_r)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cloud.add_child(m)

	# Authentic ~15.2s CS2 smoke lifecycle: fast 0.85s bloom, 12.2s hold, 2.2s smooth dissolve
	cloud.scale = Vector3.ONE * 0.16
	var rot_tw: Tween = cloud.create_tween()
	rot_tw.tween_property(cloud, "rotation:y", randf_range(0.45, 0.85), 15.2)

	var life_tw: Tween = cloud.create_tween()
	life_tw.tween_property(cloud, "scale", Vector3.ONE, 0.85).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	life_tw.tween_interval(12.15)
	life_tw.tween_property(upper_mat, "albedo_color:a", 0.0, 2.2)
	life_tw.parallel().tween_property(lower_mat, "albedo_color:a", 0.0, 2.2)
	life_tw.tween_callback(cloud.queue_free)
