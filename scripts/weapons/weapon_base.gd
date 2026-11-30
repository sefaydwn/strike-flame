extends Node3D
class_name WeaponBase

signal ammo_changed(current: int, reserve: int)
signal shot_fired
signal hit_confirmed(target: Node)

@export var weapon_name := "RIFLE"
@export var weapon_asset_key := ""
@export_range(1, 100) var magazine_size := 30
@export_range(0, 500) var reserve_ammo := 90
@export_range(0.04, 1.0) var fire_rate := 0.095
@export_range(1, 100) var damage := 27
@export_range(0.4, 6.0) var reload_seconds := 2.2
@export_range(10.0, 500.0) var max_range := 180.0
@export_range(0.0, 8.0) var recoil_degrees := 2.2

var magazine_ammo := 30
var cooldown := 0.0
var reloading := false
var _camera: Camera3D
var _base_position := Vector3.ZERO
var _base_rotation := Vector3.ZERO
var _fire_tween: Tween
var _muzzle_flash: MeshInstance3D
var _authored_model_instance: Node3D

func _ready() -> void:
	magazine_ammo = magazine_size
	_camera = get_parent() as Camera3D
	_base_position = position
	_base_rotation = rotation
	_attach_authored_weapon_model()
	_create_muzzle_flash()
	ammo_changed.emit(magazine_ammo, reserve_ammo)


func set_weapon_identity(asset_key: String, display_name: String) -> void:
	weapon_asset_key = asset_key.strip_edges().to_lower()
	weapon_name = display_name
	_refresh_authored_weapon_model()

func _attach_authored_weapon_model() -> void:
	_refresh_authored_weapon_model()

func _refresh_authored_weapon_model() -> void:
	if weapon_asset_key.is_empty() or not has_node("/root/AssetPipeline"):
		return
	var authored_model := AssetPipeline.instantiate_weapon(weapon_asset_key)
	if authored_model == null:
		return
	if is_instance_valid(_authored_model_instance):
		_authored_model_instance.queue_free()
	authored_model.name = "AuthoredWeaponModel"
	for child in get_children():
		if child is MeshInstance3D and child != _muzzle_flash:
			child.visible = false
	_authored_model_instance = authored_model
	add_child(_authored_model_instance)

func _process(delta: float) -> void:
	cooldown = maxf(cooldown - delta, 0.0)

func try_fire() -> bool:
	if reloading or cooldown > 0.0 or magazine_ammo <= 0:
		return false
	magazine_ammo -= 1
	cooldown = fire_rate
	_trace_shot()
	_play_fire_feedback()
	ammo_changed.emit(magazine_ammo, reserve_ammo)
	shot_fired.emit()
	return true

func _trace_shot() -> void:
	if not is_instance_valid(_camera):
		return
	var origin := _camera.global_position
	var destination := origin - _camera.global_basis.z * max_range
	var query := PhysicsRayQueryParameters3D.create(origin, destination)
	query.collide_with_areas = true
	var shooter := get_parent().get_parent().get_parent()
	if shooter is CollisionObject3D:
		query.exclude = [shooter.get_rid()]
	var hit := _camera.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var collider: Object = hit.get("collider")
	var damage_target: Node = collider as Node
	while is_instance_valid(damage_target):
		if damage_target.has_method("apply_damage"):
			damage_target.apply_damage(damage, int(MatchDirector.Team.ALPHA))
			hit_confirmed.emit(damage_target)
			return
		damage_target = damage_target.get_parent()

func _play_fire_feedback() -> void:
	if _fire_tween and _fire_tween.is_running():
		_fire_tween.kill()
	position = _base_position
	rotation = _base_rotation
	_fire_tween = create_tween()
	_fire_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_fire_tween.tween_property(self, "position", _base_position + Vector3(0.0, 0.012, 0.075), 0.045)
	_fire_tween.parallel().tween_property(self, "rotation", _base_rotation + Vector3(-deg_to_rad(recoil_degrees), 0.0, 0.0), 0.045)
	_fire_tween.set_ease(Tween.EASE_OUT)
	_fire_tween.tween_property(self, "position", _base_position, 0.13)
	_fire_tween.parallel().tween_property(self, "rotation", _base_rotation, 0.16)
	if is_instance_valid(_muzzle_flash):
		_muzzle_flash.visible = true
		get_tree().create_timer(0.045).timeout.connect(_hide_muzzle_flash)

func _create_muzzle_flash() -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.07
	mesh.height = 0.14
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(1.0, 0.58, 0.12, 1.0)
	material.emission_enabled = true
	material.emission = Color(1.0, 0.28, 0.035, 1.0)
	material.emission_energy_multiplier = 3.0
	_muzzle_flash = MeshInstance3D.new()
	_muzzle_flash.name = "MuzzleFlash"
	_muzzle_flash.mesh = mesh
	_muzzle_flash.material_override = material
	_muzzle_flash.position = Vector3(0.0, 0.0, -0.84)
	_muzzle_flash.scale = Vector3.ONE
	add_child(_muzzle_flash)
	_muzzle_flash.visible = false

func _hide_muzzle_flash() -> void:
	if is_instance_valid(_muzzle_flash):
		_muzzle_flash.visible = false

func reload_weapon() -> void:
	if reloading or magazine_ammo == magazine_size or reserve_ammo <= 0:
		return
	reloading = true
	var reload_tween := create_tween()
	reload_tween.tween_property(self, "rotation:x", rotation.x - deg_to_rad(12.0), reload_seconds * 0.35)
	reload_tween.tween_property(self, "rotation:x", _base_rotation.x, reload_seconds * 0.65)
	await get_tree().create_timer(reload_seconds).timeout
	if not is_inside_tree():
		return
	var needed := magazine_size - magazine_ammo
	var loaded: int = mini(needed, reserve_ammo)
	magazine_ammo += loaded
	reserve_ammo -= loaded
	reloading = false
	ammo_changed.emit(magazine_ammo, reserve_ammo)
