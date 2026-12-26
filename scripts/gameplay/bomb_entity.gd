extends Node3D
class_name BombEntity
## Planted C4 bomb with blinking red LED, accelerating beep tempo & rising pitch,
## defuse spark particles, and massive CS2 explosion shockwave.

var led_mesh: MeshInstance3D
var led_light: OmniLight3D
var _defuse_sparks: CPUParticles3D
var _beep_timer: float = 0.9
var _led_on: bool = false
var time_remaining: float = 40.0
var exploded: bool = false

func _ready() -> void:
	add_to_group("planted_bomb")
	var path: String = "res://assets/weapons/c4.glb"
	var led_pos := Vector3(0.11, 0.112, -0.023)
	if ResourceLoader.exists(path):
		var m := (ResourceLoader.load(path) as PackedScene).instantiate() as Node3D
		if m:
			m.scale = Vector3.ONE * 1.15
			add_child(m)
			var lp := m.find_child("LEDPoint", true, false) as Node3D
			if lp != null:
				led_pos = lp.position * 1.15
	led_mesh = MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.009
	sph.height = 0.018
	led_mesh.mesh = sph
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.14, 0.10)
	led_mesh.material_override = mat
	led_mesh.position = led_pos
	led_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(led_mesh)

	led_light = OmniLight3D.new()
	led_light.light_color = Color(1.0, 0.16, 0.10)
	led_light.light_energy = 1.1
	led_light.omni_range = 1.6
	led_light.position = led_pos + Vector3(0.0, 0.05, 0.0)
	add_child(led_light)

	_defuse_sparks = CPUParticles3D.new()
	_defuse_sparks.emitting = false
	_defuse_sparks.amount = 10
	_defuse_sparks.lifetime = 0.35
	_defuse_sparks.spread = 65.0
	_defuse_sparks.direction = Vector3.UP
	_defuse_sparks.initial_velocity_min = 1.6
	_defuse_sparks.initial_velocity_max = 3.6
	_defuse_sparks.gravity = Vector3(0, -10.0, 0)
	var bm := BoxMesh.new()
	bm.size = Vector3(0.025, 0.025, 0.065)
	_defuse_sparks.mesh = bm
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = Color("#5ce8ff")
	sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_defuse_sparks.material_override = sm
	_defuse_sparks.position = Vector3(0.0, 0.16, 0.0)
	_defuse_sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_defuse_sparks)

	AudioManager.play_3d("c4_plant", global_position, 1.0, 0.0, 52.0)

func set_defusing(active: bool) -> void:
	if is_instance_valid(_defuse_sparks):
		_defuse_sparks.emitting = active

func update_timer(remaining: float, delta: float) -> void:
	time_remaining = maxf(remaining, 0.0)
	var interval: float = clampf(time_remaining / 38.0, 0.12, 0.95)
	var urgency: float = 1.0 - clampf(time_remaining / 40.0, 0.0, 1.0)
	_beep_timer -= delta
	if _beep_timer <= 0.0:
		_beep_timer = interval
		_led_on = true
		led_mesh.visible = true
		led_light.visible = true
		AudioManager.play_3d("c4_beep", global_position, 0.8 + urgency * 1.4, 0.0, 56.0, 1.0 + urgency * 0.45)
	elif _beep_timer < interval - 0.075 and _led_on:
		_led_on = false
		led_mesh.visible = false
		led_light.visible = false

func trigger_explosion() -> void:
	if exploded:
		return
	exploded = true
	set_defusing(false)
	var pos: Vector3 = global_position
	AudioManager.play_3d("explosion", pos, 4.0, 0.02, 95.0)
	var fx := get_tree().get_first_node_in_group("fx_pool") as FXPool
	if is_instance_valid(fx):
		fx.spawn_explosion(pos, 9.5, false)
	for c in get_tree().get_nodes_in_group("combatants"):
		if not is_instance_valid(c) or not (c is Node3D):
			continue
		var dist: float = pos.distance_to((c as Node3D).global_position)
		if c.has_method("add_camera_shake") and dist < 32.0:
			c.add_camera_shake(clampf(1.0 - dist / 32.0, 0.15, 1.0) * 5.0)
		if c.has_method("apply_flash") and dist < 24.0:
			c.apply_flash(clampf(1.0 - dist / 24.0, 0.1, 0.65))
		if c.has_method("apply_damage") and dist < 18.0:
			var f: float = 1.0 - (dist / 18.0)
			var dmg: int = int(round(120.0 * f * f))
			if dmg > 4:
				c.apply_damage(dmg, -1, null, false, "c4")
	visible = false
