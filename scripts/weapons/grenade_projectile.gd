extends RigidBody3D
class_name GrenadeProjectile

var grenade_kind := "he_grenade"
var throwing_team := 0
var _detonated := false

const GRENADE_COLORS := {
	"he_grenade": Color("#d95b42"),
	"flashbang": Color("#e8dfad"),
	"smoke_grenade": Color("#9ba7ae"),
	"molotov": Color("#e58b32"),
	"decoy": Color("#c7a45b")
}

func _ready() -> void:
	name = "Thrown_" + grenade_kind
	mass = 0.45
	gravity_scale = 1.0
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 4
	collision_layer = 0
	collision_mask = 1
	var shape_node := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.13
	shape_node.shape = shape
	add_child(shape_node)
	var visual := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.13
	mesh.height = 0.26
	mesh.radial_segments = 12
	mesh.rings = 6
	visual.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = GRENADE_COLORS.get(grenade_kind, Color.WHITE)
	material.metallic = 0.45
	material.roughness = 0.42
	visual.material_override = material
	add_child(visual)
	_detonate_after_fuse()

func _detonate_after_fuse() -> void:
	await get_tree().create_timer(2.0).timeout
	if is_inside_tree():
		_detonate()

func _detonate() -> void:
	if _detonated:
		return
	_detonated = true
	var center := global_position
	match grenade_kind:
		"he_grenade":
			_apply_radius_damage(center, 6.5, 58.0)
			_spawn_effect(center, Color("#e56a42"), 1.1, 0.28)
		"molotov":
			_spawn_effect(center, Color("#e58b32"), 3.8, 4.2)
			_burn_area(center)
		"smoke_grenade":
			_spawn_effect(center, Color("#9ba7ae"), 5.0, 5.5)
		"flashbang":
			_flash_nearby_players(center)
			_spawn_effect(center, Color("#fff3c4"), 2.0, 0.18)
		"decoy":
			_spawn_effect(center, Color("#c7a45b"), 1.8, 2.5)
	queue_free()

func _apply_radius_damage(center: Vector3, radius: float, maximum_damage: float) -> void:
	for target in _all_combat_targets():
		if not is_instance_valid(target) or _is_friendly(target):
			continue
		var distance := center.distance_to(target.global_position)
		if distance > radius:
			continue
		var amount := maxi(1, int(round(maximum_damage * (1.0 - distance / radius))))
		if target.has_method("apply_damage"):
			target.apply_damage(amount, throwing_team)

func _burn_area(center: Vector3) -> void:
	for tick in range(5):
		await get_tree().create_timer(0.8).timeout
		if not is_inside_tree():
			return
		for target in _all_combat_targets():
			if not is_instance_valid(target) or _is_friendly(target):
				continue
			if center.distance_to(target.global_position) <= 3.8 and target.has_method("apply_damage"):
				target.apply_damage(9, throwing_team)

func _flash_nearby_players(center: Vector3) -> void:
	var local_player := get_tree().get_first_node_in_group("local_player")
	if is_instance_valid(local_player) and center.distance_to(local_player.global_position) <= 10.0:
		if local_player.has_method("_show_interaction_hint"):
			local_player._show_interaction_hint("FLAŞ PATLADI")

func _all_combat_targets() -> Array[Node]:
	var targets: Array[Node] = []
	for group_name in ["team_alpha", "team_bravo"]:
		for target in get_tree().get_nodes_in_group(group_name):
			if not targets.has(target):
				targets.append(target)
	return targets

func _is_friendly(target: Node) -> bool:
	if throwing_team == 0 and target.is_in_group("team_alpha"):
		return true
	if throwing_team == 1 and target.is_in_group("team_bravo"):
		return true
	return false

func _spawn_effect(center: Vector3, color: Color, radius: float, duration: float) -> void:
	var effect := MeshInstance3D.new()
	effect.name = "GrenadeEffect"
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 16
	mesh.rings = 8
	effect.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(color, 0.26)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	effect.material_override = material
	get_tree().current_scene.add_child(effect)
	effect.global_position = center
	await get_tree().create_timer(duration).timeout
	if is_instance_valid(effect):
		effect.queue_free()
