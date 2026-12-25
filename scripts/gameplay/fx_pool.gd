extends Node3D
class_name FXPool
## Mobile-safe pooled VFX manager: tracers, bullet holes, sparks, brass casings, hit bursts, explosions.

const MAX_HOLES := 48
const MAX_TRACERS := 16
const MAX_CASINGS := 14

var _holes: Array[MeshInstance3D] = []
var _hole_idx := 0
var _hole_mat: StandardMaterial3D
var _hole_mesh: QuadMesh
var _tracer_mat: StandardMaterial3D
var _spark_mat: StandardMaterial3D
var _blood_mat: StandardMaterial3D
var _smoke_mat: StandardMaterial3D
var _casing_mesh: CylinderMesh
var _casing_mat: StandardMaterial3D
var _casings: Array[Dictionary] = []

func _ready() -> void:
	add_to_group("fx_pool")
	_hole_mesh = QuadMesh.new()
	_hole_mesh.size = Vector2(0.085, 0.085)
	_hole_mat = StandardMaterial3D.new()
	_hole_mat.albedo_color = Color(0.06, 0.055, 0.05, 0.92)
	_hole_mat.roughness = 0.95
	_hole_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_hole_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	_tracer_mat = StandardMaterial3D.new()
	_tracer_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_tracer_mat.albedo_color = Color(1.0, 0.85, 0.45, 0.85)
	_tracer_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_tracer_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD

	_spark_mat = StandardMaterial3D.new()
	_spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_spark_mat.albedo_color = Color(1.0, 0.72, 0.25, 1.0)
	_spark_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD

	_blood_mat = StandardMaterial3D.new()
	_blood_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_blood_mat.albedo_color = Color(0.85, 0.14, 0.12, 0.9)
	_blood_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	_smoke_mat = StandardMaterial3D.new()
	_smoke_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	_smoke_mat.albedo_color = Color(0.76, 0.79, 0.82, 0.90)
	_smoke_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_smoke_mat.roughness = 1.0

	_casing_mesh = CylinderMesh.new()
	_casing_mesh.top_radius = 0.0045
	_casing_mesh.bottom_radius = 0.0048
	_casing_mesh.height = 0.026
	_casing_mesh.radial_segments = 6
	_casing_mat = StandardMaterial3D.new()
	_casing_mat.albedo_color = Color("#e0b24c")
	_casing_mat.metallic = 0.92
	_casing_mat.roughness = 0.24

	for i in range(MAX_HOLES):
		var h := MeshInstance3D.new()
		h.mesh = _hole_mesh
		h.material_override = _hole_mat
		h.visible = false
		h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(h)
		_holes.append(h)

	for i in range(MAX_CASINGS):
		var c := MeshInstance3D.new()
		c.mesh = _casing_mesh
		c.material_override = _casing_mat
		c.visible = false
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(c)
		_casings.append({"node": c, "vel": Vector3.ZERO, "rot": Vector3.ZERO, "life": 0.0})

func _process(delta: float) -> void:
	for c in _casings:
		var life: float = c["life"]
		if life <= 0.0:
			continue
		life -= delta
		c["life"] = life
		var node: MeshInstance3D = c["node"]
		if life <= 0.0:
			node.visible = false
			continue
		var vel: Vector3 = c["vel"]
		vel.y -= 15.0 * delta
		node.global_position += vel * delta
		if node.global_position.y < 0.02 and vel.y < 0.0:
			node.global_position.y = 0.02
			vel.y *= -0.35
			vel.x *= 0.65
			vel.z *= 0.65
		c["vel"] = vel
		var r: Vector3 = c["rot"]
		node.rotation += r * delta

func spawn_tracer(from_pos: Vector3, to_pos: Vector3) -> void:
	var dist := from_pos.distance_to(to_pos)
	if dist < 0.8:
		return
	var mesh_inst := MeshInstance3D.new()
	var box := BoxMesh.new()
	var seg_len := minf(dist * 0.45, 7.5)
	box.size = Vector3(0.016, 0.016, seg_len)
	mesh_inst.mesh = box
	mesh_inst.material_override = _tracer_mat
	mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh_inst)
	mesh_inst.global_position = from_pos.lerp(to_pos, 0.15)
	mesh_inst.look_at(to_pos, Vector3.UP)
	var tw := create_tween()
	tw.tween_property(mesh_inst, "global_position", to_pos, clampf(dist / 130.0, 0.04, 0.12))
	tw.parallel().tween_property(mesh_inst, "scale", Vector3(0.4, 0.4, 0.6), clampf(dist / 130.0, 0.04, 0.12))
	tw.tween_callback(mesh_inst.queue_free)

func spawn_bullet_hole(pos: Vector3, normal: Vector3) -> void:
	var h := _holes[_hole_idx]
	_hole_idx = (_hole_idx + 1) % _holes.size()
	var n := normal.normalized()
	h.global_position = pos + n * 0.014
	if absf(n.dot(Vector3.UP)) > 0.98:
		h.look_at(h.global_position + n, Vector3.FORWARD)
	else:
		h.look_at(h.global_position + n, Vector3.UP)
	h.rotate_object_local(Vector3.FORWARD, randf() * TAU)
	h.scale = Vector3.ONE * randf_range(0.85, 1.35)
	h.visible = true

func spawn_impact_sparks(pos: Vector3, normal: Vector3, is_flesh: bool = false, is_headshot: bool = false) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 14 if is_headshot else (9 if is_flesh else 7)
	p.lifetime = 0.28 if is_headshot else 0.22
	p.direction = normal.normalized()
	p.spread = 55.0 if is_headshot else 42.0
	p.initial_velocity_min = 3.2 if is_headshot else 2.2
	p.initial_velocity_max = 7.5 if is_headshot else 5.2
	p.gravity = Vector3(0, -14.0, 0)
	var m := BoxMesh.new()
	m.size = Vector3.ONE * (0.065 if is_headshot else 0.045)
	p.mesh = m
	p.material_override = _spark_mat if (is_headshot or not is_flesh) else _blood_mat
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.global_position = pos
	p.emitting = true
	get_tree().create_timer(0.5).timeout.connect(p.queue_free)

func spawn_shell_casing(world_pos: Vector3, right_dir: Vector3, up_dir: Vector3) -> void:
	for c in _casings:
		if float(c["life"]) <= 0.0:
			var n: MeshInstance3D = c["node"]
			n.global_position = world_pos
			n.rotation = Vector3(randf() * TAU, randf() * TAU, 0.0)
			n.visible = true
			c["vel"] = right_dir * randf_range(1.9, 3.2) + up_dir * randf_range(1.6, 2.5)
			c["rot"] = Vector3(randf_range(-16, 16), randf_range(-14, 14), randf_range(-12, 12))
			c["life"] = 1.35
			return

func spawn_explosion(pos: Vector3, radius: float = 4.5) -> void:
	var ball := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.65
	sph.height = 1.3
	ball.mesh = sph
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.62, 0.18, 0.95)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	ball.material_override = mat
	add_child(ball)
	ball.global_position = pos + Vector3.UP * 0.4
	var tw := create_tween()
	tw.tween_property(ball, "scale", Vector3.ONE * (radius * 0.85), 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.38)
	tw.tween_callback(ball.queue_free)

	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 24
	p.lifetime = 0.65
	p.spread = 180.0
	p.initial_velocity_min = 4.5
	p.initial_velocity_max = 12.0
	p.gravity = Vector3(0, -12, 0)
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE * 0.18
	p.mesh = bm
	p.material_override = _spark_mat
	add_child(p)
	p.global_position = pos + Vector3.UP * 0.35
	p.emitting = true
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)

func clear_holes() -> void:
	for h in _holes:
		h.visible = false
