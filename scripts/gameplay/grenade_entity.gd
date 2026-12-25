extends RigidBody3D
class_name GrenadeEntity
## Physical bouncing tactical grenade: HE, Flashbang, or Smoke (smoke blocks bot LOS!).

@export var kind := "he_grenade" # "he_grenade", "flashbang", "smoke_grenade"
var owner_actor: Node = null
var owner_team := 0
var _fuse := 1.65
var _detonated := false
var _bounced_recently := 0.0

func _ready() -> void:
	mass = 0.45
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 2
	body_entered.connect(_on_bounce)
	var pm := PhysicsMaterial.new()
	pm.bounce = 0.52
	pm.friction = 0.65
	physics_material_override = pm

	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.09
	col.shape = sph
	add_child(col)

	var path := "res://assets/weapons/grenade.glb"
	if ResourceLoader.exists(path):
		var m := (ResourceLoader.load(path) as PackedScene).instantiate() as Node3D
		if m:
			m.scale = Vector3.ONE * 1.45
			var tint := Color("#4f5e36") if kind == "he_grenade" else (Color("#d2d7dc") if kind == "flashbang" else Color("#537d8c"))
			for mi in m.find_children("*", "MeshInstance3D", true, false):
				var mat := StandardMaterial3D.new()
				mat.albedo_color = tint
				mat.roughness = 0.45
				mat.metallic = 0.35
				(mi as MeshInstance3D).material_override = mat
			add_child(m)

func _physics_process(delta: float) -> void:
	_bounced_recently = maxf(_bounced_recently - delta, 0.0)
	if _detonated:
		return
	_fuse -= delta
	if _fuse <= 0.0:
		_detonate()

func _on_bounce(_body: Node) -> void:
	if _bounced_recently <= 0.0 and linear_velocity.length() > 1.8:
		_bounced_recently = 0.14
		AudioManager.play_3d("grenade_bounce", global_position, -8.0, 0.12, 24.0)

func _detonate() -> void:
	_detonated = true
	visible = false
	freeze = true
	var pos := global_position
	var fx := get_tree().get_first_node_in_group("fx_pool") as FXPool

	match kind:
		"he_grenade":
			AudioManager.play_3d("explosion", pos, 3.0, 0.05, 78.0)
			if is_instance_valid(fx):
				fx.spawn_explosion(pos, 5.2)
			for c in get_tree().get_nodes_in_group("combatants"):
				if not is_instance_valid(c) or not (c is Node3D):
					continue
				if not c.has_method("apply_damage"):
					continue
				var dist := pos.distance_to((c as Node3D).global_position + Vector3.UP * 0.9)
				if dist < 8.5:
					var falloff := 1.0 - (dist / 8.5)
					var dmg := int(round(92.0 * falloff * falloff))
					if dmg > 2:
						c.apply_damage(dmg, owner_team, owner_actor, false, "he_grenade")
			queue_free()

		"flashbang":
			AudioManager.play_3d("flashbang", pos, 2.0, 0.04, 65.0)
			if is_instance_valid(fx):
				fx.spawn_explosion(pos, 1.8)
			var player := get_tree().get_first_node_in_group("local_player")
			if is_instance_valid(player) and player.has_method("apply_flash"):
				var dist_p := pos.distance_to(player.global_position + Vector3.UP * 1.4)
				if dist_p < 22.0:
					var strength := clampf(1.0 - (dist_p / 22.0), 0.18, 1.0)
					player.apply_flash(strength * 2.6)
			for b in get_tree().get_nodes_in_group("bots"):
				if is_instance_valid(b) and b.has_method("apply_flash"):
					if pos.distance_to(b.global_position + Vector3.UP * 1.4) < 16.0:
						b.apply_flash(2.8)
			queue_free()

		"smoke_grenade":
			AudioManager.play_3d("smoke_pop", pos, 0.0, 0.04, 48.0)
			_spawn_smoke_cloud(pos)
			queue_free()

func _spawn_smoke_cloud(pos: Vector3) -> void:
	var cloud := Node3D.new()
	cloud.name = "ActiveSmokeCloud"
	cloud.add_to_group("smoke_clouds")
	cloud.set_meta("radius", 4.1)
	get_tree().current_scene.add_child(cloud)
	cloud.global_position = pos + Vector3.UP * 1.2

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	mat.albedo_color = Color(0.76, 0.80, 0.83, 0.90)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 1.0
	var offsets := [
		Vector3.ZERO, Vector3(1.5, -0.1, 1.0), Vector3(-1.4, -0.2, 0.9),
		Vector3(0.9, 0.2, -1.5), Vector3(-1.2, 0.1, -1.2), Vector3(0.0, 1.35, 0.0),
	]
	for off in offsets:
		var m := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = randf_range(1.65, 2.25)
		s.height = s.radius * 1.75
		s.radial_segments = 12
		s.rings = 7
		m.mesh = s
		m.material_override = mat
		m.position = off
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cloud.add_child(m)

	cloud.scale = Vector3.ONE * 0.15
	var tw := cloud.create_tween()
	tw.tween_property(cloud, "scale", Vector3.ONE, 0.75).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_interval(12.0)
	tw.tween_property(mat, "albedo_color:a", 0.0, 1.8)
	tw.tween_callback(cloud.queue_free)
