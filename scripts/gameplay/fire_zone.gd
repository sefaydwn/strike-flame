extends Node3D
class_name FireZone
## Authentic CS2-style Molotov fire patch:
## - Glowing scorched ember ground disc + rising layered flame quads + subtle flickering point light
## - Ramping DPS (18 -> 38/s) every 0.25s ignoring armor (0.25x friendly fire)
## - Instantly extinguishes with white steam & hiss SFX when hit by an active Smoke cloud!

static var _shared_disc_mesh: PlaneMesh = null
static var _shared_flame_quad: QuadMesh = null
static var _shared_particle_mesh: BoxMesh = null
static var _shared_particle_mat: StandardMaterial3D = null

var owner_actor: Node = null
var owner_team: int = 0
var radius: float = 3.85
var duration: float = 7.0
var _elapsed: float = 0.0
var _tick_timer: float = 0.20
var _crackle_timer: float = 0.15
var _extinguished: bool = false
var _smoke_check_timer: float = 0.0
var _flame_mat: StandardMaterial3D
var _scorch_mat: StandardMaterial3D
var _light: OmniLight3D
var _particles: CPUParticles3D
var _quads: Array[MeshInstance3D] = []
var _quad_scales: Array[Vector2] = []

static func _ensure_shared() -> void:
	if _shared_disc_mesh == null:
		_shared_disc_mesh = PlaneMesh.new()
		_shared_disc_mesh.size = Vector2(1.0, 1.0)
	if _shared_flame_quad == null:
		_shared_flame_quad = QuadMesh.new()
		_shared_flame_quad.size = Vector2(1.0, 1.15)
	if _shared_particle_mesh == null:
		_shared_particle_mesh = BoxMesh.new()
		_shared_particle_mesh.size = Vector3(0.055, 0.09, 0.055)
	if _shared_particle_mat == null:
		_shared_particle_mat = StandardMaterial3D.new()
		_shared_particle_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_shared_particle_mat.albedo_color = Color(1.0, 0.78, 0.28, 0.95)
		_shared_particle_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD

func _ready() -> void:
	_ensure_shared()
	var active_lights: int = 0
	for existing in get_tree().get_nodes_in_group("fire_zones"):
		if is_instance_valid(existing) and existing.get("_light") != null and is_instance_valid(existing.get("_light")):
			active_lights += 1
	add_to_group("fire_zones")
	var puff_tex: ImageTexture = FXPool.get_soft_puff_texture()

	# 1. Dark glowing ember scorch pool on ground
	var disc := MeshInstance3D.new()
	disc.mesh = _shared_disc_mesh
	disc.scale = Vector3(radius * 2.05, 1.0, radius * 2.05)
	_scorch_mat = StandardMaterial3D.new()
	_scorch_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_scorch_mat.albedo_texture = puff_tex
	_scorch_mat.albedo_color = Color(0.95, 0.28, 0.05, 0.62)
	_scorch_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_scorch_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_scorch_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	disc.material_override = _scorch_mat
	disc.position = Vector3(0.0, 0.06, 0.0)
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(disc)

	# 2. Shared unshaded additive billboard flame material (lightweight GL Compatibility cost)
	var fx_lv: int = GameSettings.effect_detail if is_instance_valid(GameSettings) else 2
	_flame_mat = StandardMaterial3D.new()
	_flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flame_mat.albedo_texture = FXPool.get_flame_texture()
	_flame_mat.albedo_color = Color(1.0, 0.72, 0.34, 0.92)
	_flame_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flame_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_flame_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_flame_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	var flame_quad_count: int = 6 if fx_lv == 0 else (8 if fx_lv == 1 else 11)
	for i in range(flame_quad_count):
		var ang: float = float(i) * (TAU / float(flame_quad_count)) + randf_range(-0.22, 0.22)
		var rr: float = randf_range(0.0, radius * 0.68) if i > 0 else 0.0
		var sz: float = randf_range(1.35, 2.25)
		var q := MeshInstance3D.new()
		q.mesh = _shared_flame_quad
		q.scale = Vector3(sz, sz, 1.0)
		q.material_override = _flame_mat
		q.position = Vector3(cos(ang) * rr, sz * 0.42, sin(ang) * rr)
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(q)
		_quads.append(q)
		_quad_scales.append(Vector2(sz, sz))

	# 3. Rising glowing ember sparks
	_particles = CPUParticles3D.new()
	_particles.amount = 6 if fx_lv == 0 else (11 if fx_lv == 1 else 18)
	_particles.lifetime = 0.85
	_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_particles.emission_sphere_radius = radius * 0.62
	_particles.direction = Vector3.UP
	_particles.spread = 22.0
	_particles.initial_velocity_min = 1.4
	_particles.initial_velocity_max = 3.2
	_particles.gravity = Vector3(0, 1.5, 0)
	_particles.mesh = _shared_particle_mesh
	_particles.material_override = _shared_particle_mat
	_particles.position = Vector3(0.0, 0.25, 0.0)
	_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_particles)

	# 4. Warm flickering glow light (capped for mobile GL Compatibility shader budget)
	var light_limit: int = 0 if fx_lv == 0 else (1 if fx_lv == 1 else 2)
	if active_lights < light_limit:
		_light = OmniLight3D.new()
		_light.light_color = Color(1.0, 0.46, 0.12)
		_light.light_energy = 2.6
		_light.omni_range = 8.5
		_light.shadow_enabled = false
		_light.position = Vector3(0.0, 0.9, 0.0)
		add_child(_light)

	# Fast expansion bloom on shatter
	scale = Vector3(0.2, 0.3, 0.2)
	var tw: Tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(self, "scale", Vector3.ONE, 0.45)

	AudioManager.play_3d("molotov_break", global_position, 1.5, 0.04, 58.0)

	# If tossed into an already-active smoke cloud, extinguish immediately!
	for sc in get_tree().get_nodes_in_group("smoke_clouds"):
		if is_instance_valid(sc) and sc is Node3D:
			if float(sc.get_meta("opacity", 1.0)) < 0.25:
				continue
			var sr: float = float(sc.get_meta("radius", 4.6))
			if global_position.distance_to((sc as Node3D).global_position) < sr + 1.4:
				extinguish()
				return

func extinguish() -> void:
	if _extinguished:
		return
	_extinguished = true
	AudioManager.play_3d("smoke_extinguish", global_position, 0.8, 0.05, 42.0)
	if is_instance_valid(_particles):
		_particles.emitting = false
	# Soft steam puff burst
	var steam := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(radius * 1.4, radius * 1.2)
	steam.mesh = qm
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_texture = FXPool.get_soft_puff_texture()
	sm.albedo_color = Color(0.88, 0.93, 0.96, 0.78)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	steam.material_override = sm
	steam.position = Vector3(0.0, 0.95, 0.0)
	steam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(steam)
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(steam, "position:y", 2.8, 0.85)
	tw.tween_property(steam, "scale", Vector3.ONE * 1.6, 0.85)
	tw.tween_property(sm, "albedo_color:a", 0.0, 0.85)
	tw.tween_property(_flame_mat, "albedo_color:a", 0.0, 0.30)
	tw.tween_property(_scorch_mat, "albedo_color:a", 0.0, 0.45)
	if is_instance_valid(_light):
		tw.tween_property(_light, "light_energy", 0.0, 0.30)
	tw.chain().tween_callback(queue_free)

func _process(delta: float) -> void:
	if _extinguished:
		return
	_elapsed += delta
	var rem: float = duration - _elapsed
	if rem <= 0.0:
		_extinguished = true
		var tw: Tween = create_tween().set_parallel(true)
		tw.tween_property(_flame_mat, "albedo_color:a", 0.0, 0.65)
		tw.tween_property(_scorch_mat, "albedo_color:a", 0.0, 0.80)
		if is_instance_valid(_light):
			tw.tween_property(_light, "light_energy", 0.0, 0.65)
		tw.chain().tween_callback(queue_free)
		return

	# Check smoke overlap at a bounded cadence instead of scanning the group every frame.
	_smoke_check_timer -= delta
	if _smoke_check_timer <= 0.0:
		_smoke_check_timer = 0.22
		for sc in get_tree().get_nodes_in_group("smoke_clouds"):
			if is_instance_valid(sc) and sc is Node3D:
				if float(sc.get_meta("opacity", 1.0)) < 0.25:
					continue
				var sr: float = float(sc.get_meta("radius", 4.6))
				if global_position.distance_to((sc as Node3D).global_position) < sr + 1.2:
					extinguish()
					return

	# Organic flame flicker
	var t_ms: float = float(Time.get_ticks_msec()) * 0.015
	for i in range(_quads.size()):
		var q: MeshInstance3D = _quads[i]
		var base_sz: Vector2 = _quad_scales[i]
		var fl: float = 0.85 + 0.25 * sin(t_ms + float(i) * 1.9)
		q.scale = Vector3(base_sz.x * fl, base_sz.y * (0.90 + 0.30 * absf(cos(t_ms * 1.3 + float(i)))), 1.0)
	if is_instance_valid(_light):
		var fade_mult: float = clampf(rem / 1.2, 0.0, 1.0)
		_light.light_energy = (2.1 + 0.9 * sin(t_ms * 1.7)) * fade_mult

	# Periodic ambient crackle
	_crackle_timer -= delta
	if _crackle_timer <= 0.0:
		_crackle_timer = 1.25
		AudioManager.play_3d("molotov_burn", global_position, -7.5, 0.08, 22.0)

	# Burn damage tick every 0.25s (ramping DPS from 18 to 38 like CS2)
	_tick_timer -= delta
	if _tick_timer <= 0.0:
		_tick_timer = 0.25
		var ramp: float = clampf(_elapsed / 3.0, 0.0, 1.0)
		var base_dmg: float = lerpf(4.5, 9.5, ramp)
		var pos: Vector3 = global_position
		for c in get_tree().get_nodes_in_group("combatants"):
			if not is_instance_valid(c) or not (c is Node3D) or not c.has_method("apply_damage"):
				continue
			var cp: Vector3 = (c as Node3D).global_position
			var horiz: float = Vector2(cp.x - pos.x, cp.z - pos.z).length()
			if horiz <= radius and absf(cp.y - pos.y) < 1.35:
				var dmg_f: float = base_dmg
				if c.get("team") != null and int(c.team) == owner_team and c != owner_actor:
					dmg_f *= 0.25
				var dmg: int = maxi(int(round(dmg_f)), 1)
				if c == owner_actor:
					# Self-burn bypasses team check so player respects own fire
					c.apply_damage(dmg, -1, owner_actor, false, "molotov")
				else:
					c.apply_damage(dmg, owner_team, owner_actor, false, "molotov")
