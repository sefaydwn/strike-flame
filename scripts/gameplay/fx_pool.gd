extends Node3D
class_name FXPool
## Mobile-safe pooled CS2-quality VFX manager:
## - Soft procedural radial puff texture (used for smoke, explosion fireballs, wall dust, flash pop)
## - Glowing tapered tracers, bullet holes, impact dust/sparks, headshot flare, brass casings
## - Multi-layer HE explosions (flash core + fireball puffs + shockwave ring + debris smoke + sparks)

const MAX_HOLES: int = 56
const MAX_CASINGS: int = 16
const MAX_TRACERS: int = 24
const MAX_ACTIVE_IMPACT_PARTICLES: int = 14

static var _soft_tex: ImageTexture = null
static var _ring_tex: ImageTexture = null
static var _muzzle_tex: ImageTexture = null

var _holes: Array[MeshInstance3D] = []
var _hole_idx: int = 0
var _hole_mat: StandardMaterial3D
var _hole_mesh: QuadMesh
var _tracer_mat: StandardMaterial3D
var _spark_mat: StandardMaterial3D
var _blood_mat: StandardMaterial3D
var _dust_mat: StandardMaterial3D
var _casing_mesh: CylinderMesh
var _casing_mat: StandardMaterial3D
var _casings: Array[Dictionary] = []
var _tracer_mesh: BoxMesh
var _tracers: Array[Dictionary] = []
var _tracer_idx: int = 0
var _active_impact_particles: int = 0

static func get_muzzle_flash_texture() -> ImageTexture:
	if _muzzle_tex != null:
		return _muzzle_tex
	var sz: int = 64
	var img: Image = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half: float = float(sz) * 0.5
	for y in range(sz):
		for x in range(sz):
			var dx: float = (float(x) - half + 0.5) / half
			var dy: float = (float(y) - half + 0.5) / half
			var r: float = sqrt(dx * dx + dy * dy)
			var ang: float = atan2(dy, dx)
			var spikes: float = pow(absf(cos(ang * 3.0)), 4.0) * 0.55 + pow(absf(sin(ang * 2.0 + 0.4)), 6.0) * 0.25
			var rad_lim: float = 0.36 + spikes * 0.62
			var core: float = clampf(1.0 - smoothstep(0.05, 0.42, r), 0.0, 1.0)
			var flame: float = clampf(1.0 - smoothstep(0.0, rad_lim, r), 0.0, 1.0)
			var a: float = clampf(core * 0.9 + flame * 0.88, 0.0, 1.0)
			var col := Color(1.0, lerpf(0.46, 0.98, core), lerpf(0.08, 0.85, core * core), a * a)
			img.set_pixel(x, y, col)
	_muzzle_tex = ImageTexture.create_from_image(img)
	return _muzzle_tex

static func get_soft_puff_texture() -> ImageTexture:
	if _soft_tex != null:
		return _soft_tex
	var sz: int = 64
	var img: Image = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half: float = float(sz) * 0.5
	for y in range(sz):
		for x in range(sz):
			var dx: float = (float(x) - half + 0.5) / half
			var dy: float = (float(y) - half + 0.5) / half
			var r: float = sqrt(dx * dx + dy * dy)
			var n: float = sin(float(x) * 0.34 + float(y) * 0.21) * 0.08 + cos(float(x) * 0.22 - float(y) * 0.38) * 0.06
			var a: float = clampf(1.0 - smoothstep(0.18, 0.96, r + n), 0.0, 1.0)
			a = a * a * (3.0 - 2.0 * a)
			var shade: float = clampf(0.92 - dy * 0.14 - r * 0.10, 0.68, 1.0)
			img.set_pixel(x, y, Color(shade, shade, shade, a))
	_soft_tex = ImageTexture.create_from_image(img)
	return _soft_tex

static func get_ring_texture() -> ImageTexture:
	if _ring_tex != null:
		return _ring_tex
	var sz: int = 64
	var img: Image = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half: float = float(sz) * 0.5
	for y in range(sz):
		for x in range(sz):
			var dx: float = (float(x) - half + 0.5) / half
			var dy: float = (float(y) - half + 0.5) / half
			var r: float = sqrt(dx * dx + dy * dy)
			var band: float = 1.0 - clampf(absf(r - 0.72) / 0.18, 0.0, 1.0)
			var a: float = band * band
			img.set_pixel(x, y, Color(1.0, 0.88, 0.66, a))
	_ring_tex = ImageTexture.create_from_image(img)
	return _ring_tex

func _ready() -> void:
	add_to_group("fx_pool")
	var puff: ImageTexture = get_soft_puff_texture()

	_hole_mesh = QuadMesh.new()
	_hole_mesh.size = Vector2(0.095, 0.095)
	_hole_mat = StandardMaterial3D.new()
	_hole_mat.albedo_texture = puff
	_hole_mat.albedo_color = Color(0.05, 0.045, 0.04, 0.94)
	_hole_mat.roughness = 0.95
	_hole_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_hole_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	_tracer_mat = StandardMaterial3D.new()
	_tracer_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_tracer_mat.albedo_color = Color(1.0, 0.86, 0.42, 0.92)
	_tracer_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_tracer_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD

	_spark_mat = StandardMaterial3D.new()
	_spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_spark_mat.albedo_color = Color(1.0, 0.76, 0.28, 1.0)
	_spark_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD

	_blood_mat = StandardMaterial3D.new()
	_blood_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_blood_mat.albedo_texture = puff
	_blood_mat.albedo_color = Color(0.76, 0.10, 0.08, 0.88)
	_blood_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_blood_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED

	_dust_mat = StandardMaterial3D.new()
	_dust_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_dust_mat.albedo_texture = puff
	_dust_mat.albedo_color = Color(0.76, 0.72, 0.64, 0.52)
	_dust_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_dust_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED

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
		_casings.append({"node": c, "vel": Vector3.ZERO, "rot": Vector3.ZERO, "life": 0.0, "floor_y": 0.02})

	# Build a fixed tracer pool once. Full-auto fire no longer creates a mesh
	# and Tween for every bullet on the mobile render/physics hot path.
	_tracer_mesh = BoxMesh.new()
	_tracer_mesh.size = Vector3(0.019, 0.019, 8.8)
	for i in range(MAX_TRACERS):
		var tracer_node := MeshInstance3D.new()
		tracer_node.name = "PooledTracer_%02d" % i
		tracer_node.mesh = _tracer_mesh
		tracer_node.material_override = _tracer_mat
		tracer_node.visible = false
		tracer_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(tracer_node)
		_tracers.append({"node": tracer_node, "start": Vector3.ZERO, "finish": Vector3.ZERO, "age": 0.0, "duration": 0.05, "segment_scale": 1.0, "life": 0.0})

func _process(delta: float) -> void:
	for c in _casings:
		var life: float = float(c["life"])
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
		var fy: float = float(c["floor_y"])
		if node.global_position.y < fy and vel.y < 0.0:
			node.global_position.y = fy
			vel.y *= -0.35
			vel.x *= 0.65
			vel.z *= 0.65
		c["vel"] = vel
		var r: Vector3 = c["rot"]
		node.rotation += r * delta

	# Pooled tracer movement; bounded by MAX_TRACERS and never allocates per shot.
	for i in range(_tracers.size()):
		var tracer: Dictionary = _tracers[i]
		if float(tracer["life"]) <= 0.0:
			continue
		var age: float = float(tracer["age"]) + delta
		var duration: float = maxf(float(tracer["duration"]), 0.001)
		var t: float = clampf(age / duration, 0.0, 1.0)
		var tracer_node: MeshInstance3D = tracer["node"] as MeshInstance3D
		if t >= 1.0:
			tracer_node.visible = false
			tracer["life"] = 0.0
		else:
			var start: Vector3 = tracer["start"]
			var finish: Vector3 = tracer["finish"]
			var shrink: float = lerpf(1.0, 0.35, t)
			tracer_node.global_position = start.lerp(finish, t)
			tracer_node.scale = Vector3(shrink, shrink, float(tracer["segment_scale"]) * lerpf(1.0, 0.55, t))
			tracer["age"] = age
		_tracers[i] = tracer

func spawn_tracer(from_pos: Vector3, to_pos: Vector3) -> void:
	var dist: float = from_pos.distance_to(to_pos)
	if dist < 0.8 or _tracers.is_empty():
		return
	var tracer: Dictionary = _tracers[_tracer_idx]
	var tracer_node: MeshInstance3D = tracer["node"] as MeshInstance3D
	var segment: float = maxf(compute_tracer_length(dist), 0.4)
	var segment_scale: float = segment / 8.8
	var start: Vector3 = from_pos.lerp(to_pos, 0.14)
	tracer_node.scale = Vector3(1.0, 1.0, segment_scale)
	tracer_node.global_position = start
	tracer_node.look_at(to_pos, Vector3.UP)
	tracer_node.visible = true
	tracer["start"] = start
	tracer["finish"] = to_pos
	tracer["age"] = 0.0
	tracer["duration"] = compute_tracer_duration(dist)
	tracer["segment_scale"] = segment_scale
	tracer["life"] = 1.0
	_tracers[_tracer_idx] = tracer
	_tracer_idx = (_tracer_idx + 1) % _tracers.size()

func spawn_bullet_hole(pos: Vector3, normal: Vector3) -> void:
	var h: MeshInstance3D = _holes[_hole_idx]
	_hole_idx = (_hole_idx + 1) % _holes.size()
	var n: Vector3 = normal.normalized()
	h.global_position = pos + n * 0.015
	if absf(n.dot(Vector3.UP)) > 0.98:
		h.look_at(h.global_position + n, Vector3.FORWARD)
	else:
		h.look_at(h.global_position + n, Vector3.UP)
	h.rotate_object_local(Vector3.FORWARD, randf() * TAU)
	h.scale = Vector3.ONE * randf_range(0.85, 1.38)
	h.visible = true

func _on_impact_particles_finished(particles: CPUParticles3D) -> void:
	if is_instance_valid(particles):
		particles.queue_free()
	_active_impact_particles = maxi(_active_impact_particles - 1, 0)

static func detect_surface(node: Node) -> String:
	if not is_instance_valid(node):
		return "concrete"
	if node.has_meta("surface"):
		return str(node.get_meta("surface"))
	var nm: String = node.name.to_lower()
	if nm.contains("metal") or nm.contains("steel") or nm.contains("door") or nm.contains("container") or nm.contains("truck") or nm.contains("beam") or nm.contains("railing") or nm.contains("crane") or nm.contains("car") or nm.contains("gen") or nm.contains("power"):
		return "metal"
	if nm.contains("wood") or nm.contains("crate") or nm.contains("box") or nm.contains("pallet") or nm.contains("plank") or nm.contains("scaffold") or nm.contains("bench") or nm.contains("cart"):
		return "wood"
	if nm.contains("sand") or nm.contains("dust") or nm.contains("dirt"):
		return "sand"
	if nm.contains("tile") or nm.contains("cobble") or nm.contains("fountain") or nm.contains("plaza") or nm.contains("marble"):
		return "tile"
	return "concrete"

static func compute_tracer_length(distance: float) -> float:
	return minf(maxf(distance, 0.0) * 0.48, 8.8)

static func compute_tracer_duration(distance: float) -> float:
	return clampf(maxf(distance, 0.0) / 145.0, 0.038, 0.11)

static func _fx_level() -> int:
	return GameSettings.effect_detail if is_instance_valid(GameSettings) else 2

func spawn_impact_sparks(pos: Vector3, normal: Vector3, is_flesh: bool = false, is_headshot: bool = false, surface: String = "stone") -> void:
	var lv: int = _fx_level()
	var n: Vector3 = normal.normalized()
	var is_metal: bool = (not is_flesh and surface == "metal")
	var is_wood: bool = (not is_flesh and surface == "wood")
	if _active_impact_particles >= MAX_ACTIVE_IMPACT_PARTICLES:
		return
	var p := CPUParticles3D.new()
	_active_impact_particles += 1
	p.one_shot = true
	p.explosiveness = 1.0
	var base_amt: int = 14 if is_headshot else (12 if is_metal else (8 if is_flesh else 7))
	var mult: float = 0.45 if lv == 0 else (0.75 if lv == 1 else 1.0)
	p.amount = maxi(int(round(float(base_amt) * mult)), 3)
	p.lifetime = 0.30 if (is_headshot or is_metal) else 0.22
	p.direction = n
	p.spread = 58.0 if (is_headshot or is_metal) else 44.0
	p.initial_velocity_min = 3.2 if (is_headshot or is_metal) else 2.2
	p.initial_velocity_max = 8.4 if (is_headshot or is_metal) else 5.2
	p.gravity = Vector3(0, -14.0, 0)
	var m := BoxMesh.new()
	m.size = Vector3(0.032, 0.032, 0.095) if (not is_flesh and not is_wood) else (Vector3(0.04, 0.02, 0.11) if is_wood else Vector3.ONE * 0.085)
	p.mesh = m
	if is_headshot or is_metal or (not is_flesh and not is_wood):
		p.material_override = _spark_mat
	elif is_wood:
		var wm := StandardMaterial3D.new()
		wm.albedo_color = Color("#8f6236")
		wm.roughness = 0.85
		p.material_override = wm
	else:
		p.material_override = _blood_mat
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.global_position = pos
	p.finished.connect(_on_impact_particles_finished.bind(p))
	p.emitting = true

	# Soft wall dust puff (CS2 feel, skipped on Low effect_detail)
	if not is_flesh and lv >= 1:
		var puff := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.32, 0.32)
		puff.mesh = qm
		var dm := _dust_mat.duplicate() as StandardMaterial3D
		if surface == "sand":
			dm.albedo_color = Color(0.84, 0.72, 0.50, 0.58)
		elif is_wood:
			dm.albedo_color = Color(0.68, 0.52, 0.34, 0.48)
		elif is_metal:
			dm.albedo_color = Color(0.85, 0.88, 0.92, 0.32)
		puff.material_override = dm
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(puff)
		puff.global_position = pos + n * 0.08
		var tw: Tween = create_tween().set_parallel(true)
		tw.tween_property(puff, "scale", Vector3.ONE * 2.1, 0.36).set_ease(Tween.EASE_OUT)
		tw.tween_property(puff, "global_position", puff.global_position + n * 0.28 + Vector3.UP * 0.14, 0.36)
		tw.tween_property(dm, "albedo_color:a", 0.0, 0.36)
		tw.chain().tween_callback(puff.queue_free)

func spawn_shell_casing(world_pos: Vector3, right_dir: Vector3, up_dir: Vector3, floor_y: float = -999.0) -> void:
	if _fx_level() == 0:
		return
	for c in _casings:
		if float(c["life"]) <= 0.0:
			var n: MeshInstance3D = c["node"]
			n.global_position = world_pos
			n.rotation = Vector3(randf() * TAU, randf() * TAU, 0.0)
			n.visible = true
			c["vel"] = right_dir * randf_range(1.9, 3.2) + up_dir * randf_range(1.6, 2.5)
			c["rot"] = Vector3(randf_range(-16, 16), randf_range(-14, 14), randf_range(-12, 12))
			c["floor_y"] = floor_y if floor_y > -500.0 else maxf(world_pos.y - 1.48, 0.02)
			c["life"] = 1.35
			return

func spawn_explosion(pos: Vector3, radius: float = 4.5, is_flash: bool = false) -> void:
	var lv: int = _fx_level()
	var puff_tex: ImageTexture = get_soft_puff_texture()

	# 1. Core bright flash billboard
	var flash := MeshInstance3D.new()
	var fq := QuadMesh.new()
	fq.size = Vector2(radius * 0.9, radius * 0.9)
	flash.mesh = fq
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.albedo_texture = puff_tex
	fm.albedo_color = Color(1.0, 0.96, 0.85, 0.96) if is_flash else Color(1.0, 0.72, 0.24, 0.96)
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	flash.material_override = fm
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flash)
	flash.global_position = pos + Vector3.UP * 0.45
	var ftw: Tween = create_tween().set_parallel(true)
	ftw.tween_property(flash, "scale", Vector3.ONE * (1.8 if is_flash else 2.2), 0.16).set_ease(Tween.EASE_OUT)
	ftw.tween_property(fm, "albedo_color:a", 0.0, 0.26)
	ftw.chain().tween_callback(flash.queue_free)

	if is_flash:
		return

	# 2. Ground shockwave ring
	var ring := MeshInstance3D.new()
	var rq := QuadMesh.new()
	rq.size = Vector2(radius * 0.9, radius * 0.9)
	rq.orientation = PlaneMesh.FACE_Y
	ring.mesh = rq
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.albedo_texture = get_ring_texture()
	rm.albedo_color = Color(1.0, 0.82, 0.48, 0.75)
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	rm.cull_mode = BaseMaterial3D.CULL_DISABLED
	ring.material_override = rm
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	ring.global_position = Vector3(pos.x, maxf(pos.y, 0.06), pos.z)
	var rtw: Tween = create_tween().set_parallel(true)
	rtw.tween_property(ring, "scale", Vector3.ONE * 2.5, 0.34).set_ease(Tween.EASE_OUT)
	rtw.tween_property(rm, "albedo_color:a", 0.0, 0.36)
	rtw.chain().tween_callback(ring.queue_free)

	# 3. Layered fiery + dark debris smoke puffs (scaled by effect_detail)
	var puff_n: int = 3 if lv == 0 else (4 if lv == 1 else 6)
	for i in range(puff_n):
		var s := MeshInstance3D.new()
		var sq := QuadMesh.new()
		var base_sz: float = randf_range(1.5, 2.4)
		sq.size = Vector2(base_sz, base_sz)
		s.mesh = sq
		var sm := StandardMaterial3D.new()
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.albedo_texture = puff_tex
		var is_fire: bool = (i < maxi(puff_n / 2, 1))
		sm.albedo_color = Color(1.0, 0.42, 0.10, 0.88) if is_fire else Color(0.18, 0.17, 0.16, 0.78)
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		s.material_override = sm
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(s)
		var off := Vector3(randf_range(-0.9, 0.9), randf_range(0.2, 0.9), randf_range(-0.9, 0.9))
		s.global_position = pos + off
		var dur: float = randf_range(0.42, 0.62) if is_fire else randf_range(1.05, 1.55)
		var stw: Tween = create_tween().set_parallel(true)
		stw.tween_property(s, "scale", Vector3.ONE * randf_range(1.9, 2.8), dur).set_ease(Tween.EASE_OUT)
		stw.tween_property(s, "global_position", s.global_position + Vector3(off.x * 0.9, randf_range(1.2, 2.6), off.z * 0.9), dur)
		stw.tween_property(sm, "albedo_color:a", 0.0, dur)
		stw.chain().tween_callback(s.queue_free)

	# 4. Crisp spark debris burst
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 10 if lv == 0 else (16 if lv == 1 else 22)
	p.lifetime = 0.62
	p.spread = 180.0
	p.initial_velocity_min = 4.5
	p.initial_velocity_max = 12.5
	p.gravity = Vector3(0, -14, 0)
	var bm := BoxMesh.new()
	bm.size = Vector3(0.06, 0.06, 0.22)
	p.mesh = bm
	p.material_override = _spark_mat
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.global_position = pos + Vector3.UP * 0.35
	p.emitting = true
	get_tree().create_timer(0.9).timeout.connect(p.queue_free)

func clear_holes() -> void:
	for h in _holes:
		h.visible = false
	for c in _casings:
		c["life"] = 0.0
		var n: MeshInstance3D = c["node"]
		if is_instance_valid(n):
			n.visible = false
	for tracer in _tracers:
		tracer["life"] = 0.0
		var tracer_node: MeshInstance3D = tracer["node"]
		if is_instance_valid(tracer_node):
			tracer_node.visible = false
