extends Node3D
class_name BombEntity
## Planted C4 bomb with blinking red LED, accelerating audio beep, and explosion VFX.

var led_mesh: MeshInstance3D
var led_light: OmniLight3D
var _beep_timer := 0.9
var _led_on := false
var time_remaining := 40.0
var exploded := false

func _ready() -> void:
	add_to_group("planted_bomb")
	var path := "res://assets/weapons/c4.glb"
	if ResourceLoader.exists(path):
		var m := (ResourceLoader.load(path) as PackedScene).instantiate() as Node3D
		if m:
			m.scale = Vector3.ONE * 2.2
			add_child(m)
	led_mesh = MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.06
	sph.height = 0.12
	led_mesh.mesh = sph
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.15, 0.12)
	led_mesh.material_override = mat
	led_mesh.position = Vector3(0.05, 0.12, -0.05)
	add_child(led_mesh)

	led_light = OmniLight3D.new()
	led_light.light_color = Color(1.0, 0.15, 0.12)
	led_light.light_energy = 3.5
	led_light.omni_range = 4.5
	led_light.position = Vector3(0.05, 0.2, -0.05)
	add_child(led_light)
	AudioManager.play_3d("c4_plant", global_position, 1.0, 0.0, 50.0)

func update_timer(remaining: float, delta: float) -> void:
	time_remaining = maxf(remaining, 0.0)
	var interval := clampf(time_remaining / 38.0, 0.14, 0.95)
	_beep_timer -= delta
	if _beep_timer <= 0.0:
		_beep_timer = interval
		_led_on = true
		led_mesh.visible = true
		led_light.visible = true
		AudioManager.play_3d("c4_beep", global_position, 0.5, 0.0, 52.0)
	elif _beep_timer < interval - 0.08 and _led_on:
		_led_on = false
		led_mesh.visible = false
		led_light.visible = false

func trigger_explosion() -> void:
	if exploded:
		return
	exploded = true
	var pos: Vector3 = global_position
	AudioManager.play_3d("explosion", pos, 4.0, 0.02, 95.0)
	var fx := get_tree().get_first_node_in_group("fx_pool") as FXPool
	if is_instance_valid(fx):
		fx.spawn_explosion(pos, 9.5, false)
	# Blast shockwave flash, camera shake & proximity damage for authentic CS2 C4 impact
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
				c.apply_damage(dmg, -1, null, false, "he_grenade")
	visible = false
