extends Node3D
class_name FXPool
## Mobile-safe pooled tactical VFX manager:
## - 128x128 fBM volumetric smoke puffs, multi-lobe muzzle flash, organic rising flames
## - Tapered glowing crossed-quad tracers, cracked bullet holes, directional spark streaks
## - Pooled muzzle smoke wisps, explosion ground scorches, brass/shotgun shell casings
## - Layered HE explosions (flash + dynamic light + shockwave + fireball + smoke + debris sparks)

const MAX_HOLES: int = 56
const MAX_SCORCHES: int = 8
const MAX_CASINGS: int = 16
const MAX_TRACERS: int = 24
const MAX_DUST_PUFFS: int = 24
const MAX_ACTIVE_IMPACT_PARTICLES: int = 14

static var _soft_tex: ImageTexture = null
static var _dense_smoke_tex: ImageTexture = null
static var _ring_tex: ImageTexture = null
static var _muzzle_tex: ImageTexture = null
static var _flame_tex: ImageTexture = null
static var _tracer_tex: ImageTexture = null
static var _bullet_hole_tex: ImageTexture = null
static var _spark_tex: ImageTexture = null

var _transient_root: Node3D
var _holes: Array[MeshInstance3D] = []
var _hole_idx: int = 0
var _hole_mat: StandardMaterial3D
var _hole_mesh: QuadMesh
var _scorches: Array[MeshInstance3D] = []
var _scorch_idx: int = 0
var _scorch_mat: StandardMaterial3D
var _scorch_mesh: QuadMesh
var _tracer_mat: StandardMaterial3D
var _spark_mat: StandardMaterial3D
var _headshot_spark_mat: StandardMaterial3D
var _wood_mat: StandardMaterial3D
var _blood_mat: StandardMaterial3D
var _dust_mat: StandardMaterial3D
var _spark_mesh: QuadMesh
var _wood_mesh: BoxMesh
var _blood_mesh: QuadMesh
var _exp_spark_mesh: QuadMesh
var _dust_quad_mesh: QuadMesh
var _flash_quad_mesh: QuadMesh
var _ring_quad_mesh: QuadMesh
var _dust_puffs: Array[Dictionary] = []
var _dust_idx: int = 0
var _casing_mesh: CylinderMesh
var _casing_mat: StandardMaterial3D
var _shotgun_casing_mat: StandardMaterial3D
var _casings: Array[Dictionary] = []
var _tracer_mesh: ArrayMesh
var _tracers: Array[Dictionary] = []
var _tracer_idx: int = 0
var _active_impact_particles: int = 0
var _explosion_light: OmniLight3D = null
var _explosion_light_tween: Tween = null

static func _hash2(x: int, y: int) -> float:
	var n: int = x * 374761393 + y * 668265263
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return float(n & 0x7fffffff) / 2147483647.0

static func _value_noise(x: float, y: float) -> float:
	var ix: int = int(floor(x))
	var iy: int = int(floor(y))
	var fx: float = x - float(ix)
	var fy: float = y - float(iy)
	var ux: float = fx * fx * (3.0 - 2.0 * fx)
	var uy: float = fy * fy * (3.0 - 2.0 * fy)
	var a: float = _hash2(ix, iy)
	var b: float = _hash2(ix + 1, iy)
	var c: float = _hash2(ix, iy + 1)
	var d: float = _hash2(ix + 1, iy + 1)
	return lerpf(lerpf(a, b, ux), lerpf(c, d, ux), uy)

static func _fbm(x: float, y: float) -> float:
	var val: float = 0.0
	var amp: float = 0.55
	var freq: float = 1.0
	for _i in range(3):
		val += _value_noise(x * freq, y * freq) * amp
		freq *= 2.05
		amp *= 0.48
	return val

static func get_muzzle_flash_texture() -> ImageTexture:
	if _muzzle_tex != null:
		return _muzzle_tex
	var sz: int = 128
	var img: Image = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half: float = float(sz) * 0.5
	for y in range(sz):
		for x in range(sz):
			var dx: float = (float(x) - half + 0.5) / half
			var dy: float = (float(y) - half + 0.5) / half
			var r: float = sqrt(dx * dx + dy * dy)
			var ang: float = atan2(dy, dx)
			var lobe_a: float = pow(maxf(0.0, cos(ang * 2.0)), 6.0) * 0.62
			var lobe_b: float = pow(maxf(0.0, cos(ang * 3.0 + 0.55)), 8.0) * 0.44
			var micro: float = _value_noise(dx * 5.5 + 3.1, dy * 5.5 - 2.4) * 0.22
			var rad_lim: float = 0.26 + lobe_a + lobe_b + micro
			var core: float = clampf(1.0 - smoothstep(0.02, 0.34, r), 0.0, 1.0)
			var plasma: float = clampf(1.0 - smoothstep(0.0, rad_lim, r), 0.0, 1.0)
			var a: float = clampf(core * 0.95 + plasma * 0.85, 0.0, 1.0)
			a = pow(a, 1.65)
			var col := Color(1.0, lerpf(0.42, 0.99, core * 0.8 + plasma * 0.2), lerpf(0.06, 0.90, core * core), a)
			img.set_pixel(x, y, col)
	_muzzle_tex = ImageTexture.create_from_image(img)
	return _muzzle_tex

static func get_soft_puff_texture() -> ImageTexture:
	if _soft_tex != null:
		return _soft_tex
	var sz: int = 128
	var img: Image = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half: float = float(sz) * 0.5
	for y in range(sz):
		for x in range(sz):
			var dx: float = (float(x) - half + 0.5) / half
			var dy: float = (float(y) - half + 0.5) / half
			var r: float = sqrt(dx * dx + dy * dy)
			var n: float = (_fbm(dx * 2.6 + 4.2, dy * 2.6 + 1.9) - 0.5) * 0.42
			var a: float = clampf(1.0 - smoothstep(0.14, 0.94, r + n), 0.0, 1.0)
			a = a * a * (3.0 - 2.0 * a)
			# Subtle directional top-lit volumetric billow shading
			var billow: float = _fbm(dx * 3.1 + 1.0, dy * 3.1 + 0.4)
			var shade: float = clampf(0.76 + (1.0 - dy) * 0.14 + billow * 0.18 - r * 0.08, 0.56, 1.0)
			img.set_pixel(x, y, Color(shade, shade, shade, a))
	_soft_tex = ImageTexture.create_from_image(img)
	return _soft_tex

static func get_dense_smoke_texture() -> ImageTexture:
	if _dense_smoke_tex != null:
		return _dense_smoke_tex
	var sz: int = 128
	var img: Image = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half: float = float(sz) * 0.5
	for y in range(sz):
		for x in range(sz):
			var dx: float = (float(x) - half + 0.5) / half
			var dy: float = (float(y) - half + 0.5) / half
			var r: float = sqrt(dx * dx + dy * dy)
			var n1: float = (_fbm(dx * 2.4 + 3.1, dy * 2.4 + 7.3) - 0.5) * 0.28
			var n2: float = (_fbm(dx * 5.2 - 1.7, dy * 5.2 + 2.9) - 0.5) * 0.14
			var edge_r: float = r + n1 + n2
			# Solid opaque cloud core out to r~0.54, billowing smooth edge to r=0.96
			var a: float = clampf(1.0 - smoothstep(0.54, 0.96, edge_r), 0.0, 1.0)
			a = pow(a, 0.85)
			var billow: float = _fbm(dx * 3.0 + 1.4, dy * 3.0 - 0.8)
			var top_lit: float = clampf((1.0 - dy) * 0.5, 0.0, 1.0)
			var shade: float = clampf(0.62 + top_lit * 0.24 + billow * 0.18 - r * 0.06, 0.56, 0.99)
			img.set_pixel(x, y, Color(shade, shade, shade, a))
	_dense_smoke_tex = ImageTexture.create_from_image(img)
	return _dense_smoke_tex

static func get_flame_texture() -> ImageTexture:
	if _flame_tex != null:
		return _flame_tex
	var sz: int = 128
	var img: Image = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y in range(sz):
		for x in range(sz):
			var u: float = (float(x) / float(sz) - 0.5) * 2.0
			# v = 0 at base, 1 at flame tip
			var v: float = 1.0 - float(y) / float(sz)
			var taper: float = pow(maxf(0.0, 1.0 - v * 0.92), 0.68) * (0.68 + 0.32 * sin(minf(v * 1.45, 1.0) * PI))
			var sway: float = (_fbm(v * 3.4 + 2.0, u * 1.8 + 5.1) - 0.5) * (0.18 + v * 0.38)
			var dist_x: float = absf(u - sway) / maxf(taper, 0.08)
			var lick: float = _fbm(u * 3.6 + 1.3, v * 4.5 - 0.8)
			var body: float = clampf(1.0 - smoothstep(0.18, 1.0, dist_x + (0.45 - lick) * 0.52), 0.0, 1.0)
			var v_mask: float = smoothstep(0.0, 0.14, v) * (1.0 - smoothstep(0.55, 0.98, v + (0.5 - lick) * 0.25))
			var a: float = clampf(body * v_mask, 0.0, 1.0)
			var heat: float = clampf((1.0 - v) * 0.72 + (1.0 - dist_x) * 0.45, 0.0, 1.0)
			var r: float = 1.0
			var g: float = lerpf(0.24, 0.96, pow(heat, 1.15))
			var b: float = lerpf(0.03, 0.68, pow(heat, 3.0))
			img.set_pixel(x, y, Color(r, g, b, a))
	_flame_tex = ImageTexture.create_from_image(img)
	return _flame_tex

static func get_tracer_texture() -> ImageTexture:
	if _tracer_tex != null:
		return _tracer_tex
	var w: int = 128
	var h: int = 16
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		var dy: float = absf((float(y) + 0.5) / float(h) - 0.5) * 2.0
		var core_y: float = pow(clampf(1.0 - dy, 0.0, 1.0), 2.2)
		for x in range(w):
			# u = 0 tail, u = 1 hot tip
			var u: float = float(x) / float(w - 1)
			var tail: float = pow(u, 1.6) * (1.0 - smoothstep(0.92, 1.0, u) * 0.35)
			var a: float = clampf(core_y * tail, 0.0, 1.0)
			var col := Color(1.0, lerpf(0.60, 0.98, u), lerpf(0.18, 0.86, u * u), a)
			img.set_pixel(x, y, col)
	_tracer_tex = ImageTexture.create_from_image(img)
	return _tracer_tex

static func get_bullet_hole_texture() -> ImageTexture:
	if _bullet_hole_tex != null:
		return _bullet_hole_tex
	var sz: int = 64
	var img: Image = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half: float = float(sz) * 0.5
	for y in range(sz):
		for x in range(sz):
			var dx: float = (float(x) - half + 0.5) / half
			var dy: float = (float(y) - half + 0.5) / half
			var r: float = sqrt(dx * dx + dy * dy)
			var ang: float = atan2(dy, dx)
			var n: float = (_fbm(dx * 5.0 + 3.0, dy * 5.0 + 7.0) - 0.5) * 0.28
			var crater: float = 1.0 - smoothstep(0.16, 0.34, r + n * 0.35)
			var crack_spike: float = pow(maxf(0.0, absf(sin(ang * 4.5 + n * 3.0))), 16.0) * (1.0 - smoothstep(0.28, 0.88, r))
			var spall: float = (1.0 - smoothstep(0.24, 0.62, r + n * 0.45)) * 0.58
			var scorch: float = (1.0 - smoothstep(0.32, 0.95, r + n * 0.25)) * 0.42
			var a: float = clampf(crater + crack_spike * 0.72 + spall * 0.85 + scorch, 0.0, 1.0)
			var v: float = lerpf(0.26, 0.02, crater)
			v = lerpf(v, 0.48, clampf(spall * (1.0 - crater), 0.0, 0.65))
			v = lerpf(v, 0.05, crack_spike * 0.6)
			img.set_pixel(x, y, Color(v, v * 0.96, v * 0.90, a))
	_bullet_hole_tex = ImageTexture.create_from_image(img)
	return _bullet_hole_tex

static func get_spark_texture() -> ImageTexture:
	if _spark_tex != null:
		return _spark_tex
	var w: int = 32
	var h: int = 12
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		var dy: float = absf((float(y) + 0.5) / float(h) - 0.5) * 2.0
		for x in range(w):
			var dx: float = absf((float(x) + 0.5) / float(w) - 0.5) * 2.0
			var fall: float = clampf(1.0 - sqrt(dx * dx * 0.85 + dy * dy), 0.0, 1.0)
			var a: float = pow(fall, 1.8)
			img.set_pixel(x, y, Color(1.0, lerpf(0.62, 1.0, fall), lerpf(0.15, 0.92, fall * fall), a))
	_spark_tex = ImageTexture.create_from_image(img)
	return _spark_tex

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
			var band: float = 1.0 - clampf(absf(r - 0.72) / 0.16, 0.0, 1.0)
			var a: float = band * band
			img.set_pixel(x, y, Color(1.0, 0.88, 0.66, a))
	_ring_tex = ImageTexture.create_from_image(img)
	return _ring_tex

static func _build_crossed_tracer_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hz: float = 4.4
	var hw: float = 0.036
	# Plane 1 (horizontal along -Z forward) & Plane 2 (vertical along -Z forward)
	for plane in [
		[Vector3(-hw, 0, hz), Vector3(-hw, 0, -hz), Vector3(hw, 0, -hz), Vector3(hw, 0, hz)],
		[Vector3(0, -hw, hz), Vector3(0, -hw, -hz), Vector3(0, hw, -hz), Vector3(0, hw, hz)],
	]:
		var p0: Vector3 = plane[0]
		var p1: Vector3 = plane[1]
		var p2: Vector3 = plane[2]
		var p3: Vector3 = plane[3]
		st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(p0)
		st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(p1)
		st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(p2)
		st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(p0)
		st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(p2)
		st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(p3)
	return st.commit()

func _ready() -> void:
	add_to_group("fx_pool")
	var puff: ImageTexture = get_soft_puff_texture()
	var spark_t: ImageTexture = get_spark_texture()

	_hole_mesh = QuadMesh.new()
	_hole_mesh.size = Vector2(0.11, 0.11)
	_hole_mat = StandardMaterial3D.new()
	_hole_mat.albedo_texture = get_bullet_hole_texture()
	_hole_mat.albedo_color = Color.WHITE
	_hole_mat.roughness = 0.95
	_hole_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_hole_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	_scorch_mesh = QuadMesh.new()
	_scorch_mesh.size = Vector2(3.8, 3.8)
	_scorch_mesh.orientation = PlaneMesh.FACE_Y
	_scorch_mat = StandardMaterial3D.new()
	_scorch_mat.albedo_texture = puff
	_scorch_mat.albedo_color = Color(0.04, 0.035, 0.03, 0.72)
	_scorch_mat.roughness = 0.98
	_scorch_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_scorch_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	_tracer_mat = StandardMaterial3D.new()
	_tracer_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_tracer_mat.albedo_texture = get_tracer_texture()
	_tracer_mat.albedo_color = Color(1.0, 0.92, 0.72, 0.96)
	_tracer_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_tracer_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_tracer_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_tracer_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	_spark_mat = StandardMaterial3D.new()
	_spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_spark_mat.albedo_texture = spark_t
	_spark_mat.albedo_color = Color(1.0, 0.86, 0.48, 1.0)
	_spark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_spark_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_spark_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_spark_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	_headshot_spark_mat = StandardMaterial3D.new()
	_headshot_spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_headshot_spark_mat.albedo_texture = spark_t
	_headshot_spark_mat.albedo_color = Color(1.0, 0.96, 0.72, 1.0)
	_headshot_spark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_headshot_spark_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_headshot_spark_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_headshot_spark_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	_blood_mat = StandardMaterial3D.new()
	_blood_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_blood_mat.albedo_texture = puff
	_blood_mat.albedo_color = Color(0.68, 0.08, 0.07, 0.82)
	_blood_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_blood_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_blood_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	_dust_mat = StandardMaterial3D.new()
	_dust_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_dust_mat.albedo_texture = puff
	_dust_mat.albedo_color = Color(0.76, 0.72, 0.64, 0.52)
	_dust_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_dust_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_dust_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	_wood_mat = StandardMaterial3D.new()
	_wood_mat.albedo_color = Color("#8f6236")
	_wood_mat.roughness = 0.85

	_spark_mesh = QuadMesh.new()
	_spark_mesh.size = Vector2(0.14, 0.045)
	_wood_mesh = BoxMesh.new()
	_wood_mesh.size = Vector3(0.036, 0.018, 0.11)
	_blood_mesh = QuadMesh.new()
	_blood_mesh.size = Vector2(0.24, 0.24)
	_exp_spark_mesh = QuadMesh.new()
	_exp_spark_mesh.size = Vector2(0.30, 0.095)
	_dust_quad_mesh = QuadMesh.new()
	_dust_quad_mesh.size = Vector2(0.36, 0.36)
	_flash_quad_mesh = QuadMesh.new()
	_flash_quad_mesh.size = Vector2(1.0, 1.0)
	_ring_quad_mesh = QuadMesh.new()
	_ring_quad_mesh.size = Vector2(1.0, 1.0)
	_ring_quad_mesh.orientation = PlaneMesh.FACE_Y

	_transient_root = Node3D.new()
	_transient_root.name = "TransientFX"
	add_child(_transient_root)

	_casing_mesh = CylinderMesh.new()
	_casing_mesh.top_radius = 0.0048
	_casing_mesh.bottom_radius = 0.0052
	_casing_mesh.height = 0.028
	_casing_mesh.radial_segments = 6
	_casing_mat = StandardMaterial3D.new()
	_casing_mat.albedo_color = Color("#e0b24c")
	_casing_mat.metallic = 0.92
	_casing_mat.roughness = 0.24
	_shotgun_casing_mat = StandardMaterial3D.new()
	_shotgun_casing_mat.albedo_color = Color("#b82420")
	_shotgun_casing_mat.metallic = 0.08
	_shotgun_casing_mat.roughness = 0.42

	for _i in range(MAX_HOLES):
		var h := MeshInstance3D.new()
		h.mesh = _hole_mesh
		h.material_override = _hole_mat
		h.visible = false
		h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(h)
		_holes.append(h)

	for _i in range(MAX_SCORCHES):
		var sc := MeshInstance3D.new()
		sc.mesh = _scorch_mesh
		sc.material_override = _scorch_mat
		sc.visible = false
		sc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sc)
		_scorches.append(sc)

	for _i in range(MAX_CASINGS):
		var c := MeshInstance3D.new()
		c.mesh = _casing_mesh
		c.material_override = _casing_mat
		c.visible = false
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(c)
		_casings.append({"node": c, "vel": Vector3.ZERO, "rot": Vector3.ZERO, "life": 0.0, "floor_y": 0.02})

	for i in range(MAX_DUST_PUFFS):
		var puff_node := MeshInstance3D.new()
		puff_node.name = "PooledDust_%02d" % i
		puff_node.mesh = _dust_quad_mesh
		var dm := _dust_mat.duplicate() as StandardMaterial3D
		puff_node.material_override = dm
		puff_node.visible = false
		puff_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(puff_node)
		_dust_puffs.append({
			"node": puff_node,
			"mat": dm,
			"vel": Vector3.ZERO,
			"age": 0.0,
			"duration": 0.36,
			"base_alpha": 0.52,
			"scale_start": 1.0,
			"scale_end": 2.1,
			"active": false,
		})

	_tracer_mesh = _build_crossed_tracer_mesh()
	for i in range(MAX_TRACERS):
		var tracer_node := MeshInstance3D.new()
		tracer_node.name = "PooledTracer_%02d" % i
		tracer_node.mesh = _tracer_mesh
		tracer_node.material_override = _tracer_mat
		tracer_node.visible = false
		tracer_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(tracer_node)
		_tracers.append({"node": tracer_node, "start": Vector3.ZERO, "finish": Vector3.ZERO, "age": 0.0, "duration": 0.05, "segment_scale": 1.0, "life": 0.0})

	_explosion_light = OmniLight3D.new()
	_explosion_light.name = "PooledExplosionLight"
	_explosion_light.shadow_enabled = false
	_explosion_light.light_energy = 0.0
	_explosion_light.omni_range = 12.0
	_explosion_light.position = Vector3(0.0, -1000.0, 0.0)
	add_child(_explosion_light)

func _process(delta: float) -> void:
	for c in _casings:
		var life: float = float(c["life"])
		if life <= 0.0:
			continue
		life -= delta
		c["life"] = life
		var node: MeshInstance3D = c["node"] as MeshInstance3D
		if life <= 0.0:
			node.visible = false
			continue
		var vel: Vector3 = c["vel"] as Vector3
		vel.y -= 15.0 * delta
		node.global_position += vel * delta
		var fy: float = float(c["floor_y"])
		if node.global_position.y < fy and vel.y < 0.0:
			node.global_position.y = fy
			vel.y *= -0.35
			vel.x *= 0.65
			vel.z *= 0.65
		c["vel"] = vel
		var r: Vector3 = c["rot"] as Vector3
		node.rotation += r * delta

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
			var start: Vector3 = tracer["start"] as Vector3
			var finish: Vector3 = tracer["finish"] as Vector3
			var shrink: float = lerpf(1.0, 0.40, t)
			tracer_node.global_position = start.lerp(finish, t)
			tracer_node.scale = Vector3(shrink, shrink, float(tracer["segment_scale"]) * lerpf(1.0, 0.55, t))
			tracer["age"] = age
		_tracers[i] = tracer

	for i in range(_dust_puffs.size()):
		var dp: Dictionary = _dust_puffs[i]
		if not bool(dp["active"]):
			continue
		var d_age: float = float(dp["age"]) + delta
		var d_dur: float = maxf(float(dp["duration"]), 0.001)
		var d_node: MeshInstance3D = dp["node"] as MeshInstance3D
		if d_age >= d_dur:
			d_node.visible = false
			dp["active"] = false
		else:
			var dt: float = d_age / d_dur
			var ease_t: float = 1.0 - (1.0 - dt) * (1.0 - dt)
			var vel: Vector3 = dp["vel"] as Vector3
			d_node.global_position += vel * delta
			var s0: float = float(dp.get("scale_start", 1.0))
			var s1: float = float(dp.get("scale_end", 2.1))
			d_node.scale = Vector3.ONE * lerpf(s0, s1, ease_t)
			var dm: StandardMaterial3D = dp["mat"] as StandardMaterial3D
			var col: Color = dm.albedo_color
			col.a = float(dp["base_alpha"]) * (1.0 - dt)
			dm.albedo_color = col
			dp["age"] = d_age
		_dust_puffs[i] = dp

func _alloc_dust_puff(pos: Vector3, vel: Vector3, col: Color, dur: float, s_start: float, s_end: float) -> void:
	if _dust_puffs.is_empty():
		return
	var dp: Dictionary = _dust_puffs[_dust_idx]
	var puff: MeshInstance3D = dp["node"] as MeshInstance3D
	var dm: StandardMaterial3D = dp["mat"] as StandardMaterial3D
	dm.albedo_color = col
	puff.global_position = pos
	puff.scale = Vector3.ONE * s_start
	puff.visible = true
	dp["vel"] = vel
	dp["age"] = 0.0
	dp["duration"] = dur
	dp["base_alpha"] = col.a
	dp["scale_start"] = s_start
	dp["scale_end"] = s_end
	dp["active"] = true
	_dust_puffs[_dust_idx] = dp
	_dust_idx = (_dust_idx + 1) % _dust_puffs.size()

func spawn_muzzle_smoke(pos: Vector3, dir: Vector3) -> void:
	if _fx_level() < 1:
		return
	var d: Vector3 = dir.normalized() if dir.length_squared() > 0.001 else Vector3.FORWARD
	_alloc_dust_puff(
		pos + d * 0.05,
		d * 0.55 + Vector3.UP * 0.42 + Vector3(randf_range(-0.12, 0.12), 0.0, randf_range(-0.12, 0.12)),
		Color(0.84, 0.86, 0.88, 0.28),
		0.42,
		0.38,
		1.25
	)

func spawn_tracer(from_pos: Vector3, to_pos: Vector3) -> void:
	var dist: float = from_pos.distance_to(to_pos)
	if dist < 0.8 or _tracers.is_empty():
		return
	var tracer: Dictionary = _tracers[_tracer_idx]
	var tracer_node: MeshInstance3D = tracer["node"] as MeshInstance3D
	var segment: float = maxf(compute_tracer_length(dist), 0.4)
	var segment_scale: float = segment / 8.8
	var start: Vector3 = from_pos.lerp(to_pos, 0.12)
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
	h.scale = Vector3.ONE * randf_range(0.82, 1.32)
	h.visible = true

func _spawn_scorch(pos: Vector3) -> void:
	if _scorches.is_empty():
		return
	var sc: MeshInstance3D = _scorches[_scorch_idx]
	_scorch_idx = (_scorch_idx + 1) % _scorches.size()
	sc.global_position = Vector3(pos.x, maxf(pos.y, 0.03), pos.z)
	sc.rotation = Vector3(0.0, randf() * TAU, 0.0)
	sc.scale = Vector3.ONE * randf_range(0.92, 1.24)
	sc.visible = true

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
	if _active_impact_particles < MAX_ACTIVE_IMPACT_PARTICLES:
		var p := CPUParticles3D.new()
		_active_impact_particles += 1
		p.one_shot = true
		p.explosiveness = 1.0
		var base_amt: int = 16 if is_headshot else (14 if is_metal else (9 if is_flesh else 8))
		var mult: float = 0.45 if lv == 0 else (0.75 if lv == 1 else 1.0)
		p.amount = maxi(int(round(float(base_amt) * mult)), 3)
		p.lifetime = 0.34 if (is_headshot or is_metal) else 0.24
		p.direction = n
		p.spread = 62.0 if (is_headshot or is_metal) else 46.0
		p.initial_velocity_min = 3.4 if (is_headshot or is_metal) else 2.0
		p.initial_velocity_max = 8.8 if (is_headshot or is_metal) else 5.2
		p.gravity = Vector3(0, -14.0, 0)
		if is_headshot:
			p.mesh = _spark_mesh
			p.material_override = _headshot_spark_mat
		elif is_metal or (not is_flesh and not is_wood):
			p.mesh = _spark_mesh
			p.material_override = _spark_mat
		elif is_wood:
			p.mesh = _wood_mesh
			p.material_override = _wood_mat
		else:
			p.mesh = _blood_mesh
			p.material_override = _blood_mat
			p.scale_amount_min = 0.55
			p.scale_amount_max = 1.35
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var host: Node3D = _transient_root if is_instance_valid(_transient_root) else self
		host.add_child(p)
		p.global_position = pos
		p.finished.connect(_on_impact_particles_finished.bind(p))
		p.emitting = true

	if is_headshot and lv >= 1:
		_alloc_dust_puff(pos + n * 0.04, n * 0.4, Color(1.0, 0.92, 0.56, 0.85), 0.16, 0.9, 2.2)
	elif is_flesh and lv >= 1:
		_alloc_dust_puff(pos + n * 0.05, n * 0.5 + Vector3.UP * 0.15, Color(0.62, 0.06, 0.05, 0.56), 0.28, 0.65, 1.55)
	elif not is_flesh and lv >= 1:
		var col := Color(0.76, 0.72, 0.64, 0.52)
		if surface == "sand":
			col = Color(0.84, 0.72, 0.50, 0.60)
		elif is_wood:
			col = Color(0.68, 0.52, 0.34, 0.50)
		elif is_metal:
			col = Color(0.88, 0.90, 0.94, 0.36)
		_alloc_dust_puff(pos + n * 0.08, (n * 0.28 + Vector3.UP * 0.14) / 0.36, col, 0.38, 0.95, 2.15)

func spawn_shell_casing(world_pos: Vector3, right_dir: Vector3, up_dir: Vector3, floor_y: float = -999.0, is_shotgun: bool = false) -> void:
	if _fx_level() == 0:
		return
	for c in _casings:
		if float(c["life"]) <= 0.0:
			var n: MeshInstance3D = c["node"] as MeshInstance3D
			n.material_override = _shotgun_casing_mat if is_shotgun else _casing_mat
			n.scale = Vector3(1.55, 1.75, 1.55) if is_shotgun else Vector3.ONE
			n.global_position = world_pos
			n.rotation = Vector3(randf() * TAU, randf() * TAU, 0.0)
			n.visible = true
			c["vel"] = right_dir * randf_range(1.9, 3.2) + up_dir * randf_range(1.6, 2.5)
			c["rot"] = Vector3(randf_range(-16, 16), randf_range(-14, 14), randf_range(-12, 12))
			c["floor_y"] = floor_y if floor_y > -500.0 else maxf(world_pos.y - 1.48, 0.02)
			c["life"] = 1.45
			return

func spawn_explosion(pos: Vector3, radius: float = 4.5, is_flash: bool = false) -> void:
	var lv: int = _fx_level()
	var puff_tex: ImageTexture = get_soft_puff_texture()
	var host: Node3D = _transient_root if is_instance_valid(_transient_root) else self

	# 1. Core bright flash billboard
	var flash := MeshInstance3D.new()
	var f_sz: float = radius * 0.95
	flash.mesh = _flash_quad_mesh
	flash.scale = Vector3(f_sz, f_sz, 1.0)
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.albedo_texture = puff_tex
	fm.albedo_color = Color(1.0, 0.96, 0.85, 0.98) if is_flash else Color(1.0, 0.76, 0.28, 0.98)
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fm.billboard_keep_scale = true
	flash.material_override = fm
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(flash)
	flash.global_position = pos + Vector3.UP * 0.45
	var ftw: Tween = flash.create_tween().set_parallel(true)
	ftw.tween_property(flash, "scale", Vector3.ONE * f_sz * (1.85 if is_flash else 2.25), 0.16).set_ease(Tween.EASE_OUT)
	ftw.tween_property(fm, "albedo_color:a", 0.0, 0.26)
	ftw.chain().tween_callback(flash.queue_free)

	# Brief dynamic explosion flash light (pooled; Medium/High only)
	if lv >= 1 and is_instance_valid(_explosion_light):
		if is_instance_valid(_explosion_light_tween):
			_explosion_light_tween.kill()
		_explosion_light.light_color = Color(0.95, 0.97, 1.0) if is_flash else Color(1.0, 0.58, 0.22)
		_explosion_light.light_energy = 7.0 if is_flash else 6.0
		_explosion_light.omni_range = 14.0 if is_flash else 12.0
		_explosion_light.global_position = pos + Vector3.UP * 0.75
		_explosion_light_tween = create_tween()
		_explosion_light_tween.tween_property(_explosion_light, "light_energy", 0.0, 0.22 if is_flash else 0.34).set_ease(Tween.EASE_OUT)
		_explosion_light_tween.tween_callback(func():
			if is_instance_valid(_explosion_light):
				_explosion_light.global_position = Vector3(0.0, -1000.0, 0.0)
		)

	if is_flash:
		return

	# Leave ground scorch mark from HE blast
	_spawn_scorch(pos)

	# 2. Ground shockwave ring
	var ring := MeshInstance3D.new()
	var r_sz: float = radius * 0.92
	ring.mesh = _ring_quad_mesh
	ring.scale = Vector3(r_sz, 1.0, r_sz)
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.albedo_texture = get_ring_texture()
	rm.albedo_color = Color(1.0, 0.84, 0.50, 0.80)
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	rm.cull_mode = BaseMaterial3D.CULL_DISABLED
	ring.material_override = rm
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(ring)
	ring.global_position = Vector3(pos.x, maxf(pos.y, 0.06), pos.z)
	var rtw: Tween = ring.create_tween().set_parallel(true)
	rtw.tween_property(ring, "scale", Vector3.ONE * r_sz * 2.55, 0.34).set_ease(Tween.EASE_OUT)
	rtw.tween_property(rm, "albedo_color:a", 0.0, 0.36)
	rtw.chain().tween_callback(ring.queue_free)

	# 3. Layered fiery + dark debris smoke puffs
	var puff_n: int = 3 if lv == 0 else (5 if lv == 1 else 7)
	for i in range(puff_n):
		var s := MeshInstance3D.new()
		var base_sz: float = randf_range(1.6, 2.5)
		s.mesh = _flash_quad_mesh
		s.scale = Vector3(base_sz, base_sz, 1.0)
		var sm := StandardMaterial3D.new()
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.albedo_texture = puff_tex
		var is_fire: bool = (i < maxi(puff_n / 2, 1))
		sm.albedo_color = Color(1.0, 0.44, 0.12, 0.90) if is_fire else Color(0.18, 0.17, 0.16, 0.82)
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		sm.billboard_keep_scale = true
		s.material_override = sm
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		host.add_child(s)
		var off := Vector3(randf_range(-0.9, 0.9), randf_range(0.2, 0.9), randf_range(-0.9, 0.9))
		s.global_position = pos + off
		var dur: float = randf_range(0.42, 0.64) if is_fire else randf_range(1.10, 1.65)
		var stw: Tween = s.create_tween().set_parallel(true)
		stw.tween_property(s, "scale", Vector3.ONE * base_sz * randf_range(1.9, 2.8), dur).set_ease(Tween.EASE_OUT)
		stw.tween_property(s, "global_position", s.global_position + Vector3(off.x * 0.9, randf_range(1.2, 2.6), off.z * 0.9), dur)
		stw.tween_property(sm, "albedo_color:a", 0.0, dur)
		stw.chain().tween_callback(s.queue_free)

	# 4. Crisp stretched spark debris burst
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 10 if lv == 0 else (18 if lv == 1 else 26)
	p.lifetime = 0.62
	p.spread = 180.0
	p.initial_velocity_min = 4.5
	p.initial_velocity_max = 12.8
	p.gravity = Vector3(0, -14, 0)
	p.mesh = _exp_spark_mesh
	p.material_override = _spark_mat
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(p)
	p.global_position = pos + Vector3.UP * 0.35
	p.finished.connect(func():
		if is_instance_valid(p):
			p.queue_free()
	)
	p.emitting = true

func clear_holes() -> void:
	for h in _holes:
		h.visible = false
	for sc in _scorches:
		sc.visible = false
	for c in _casings:
		c["life"] = 0.0
		var n: MeshInstance3D = c["node"] as MeshInstance3D
		if is_instance_valid(n):
			n.visible = false
	for tracer in _tracers:
		tracer["life"] = 0.0
		var tracer_node: MeshInstance3D = tracer["node"] as MeshInstance3D
		if is_instance_valid(tracer_node):
			tracer_node.visible = false
	for i in range(_dust_puffs.size()):
		var dp: Dictionary = _dust_puffs[i]
		dp["active"] = false
		var dn: MeshInstance3D = dp["node"] as MeshInstance3D
		if is_instance_valid(dn):
			dn.visible = false
		_dust_puffs[i] = dp
	if is_instance_valid(_transient_root):
		for child in _transient_root.get_children():
			child.queue_free()
	if is_instance_valid(_explosion_light_tween):
		_explosion_light_tween.kill()
		_explosion_light_tween = null
	if is_instance_valid(_explosion_light):
		_explosion_light.light_energy = 0.0
		_explosion_light.global_position = Vector3(0.0, -1000.0, 0.0)
	_active_impact_particles = 0
