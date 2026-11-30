extends Node3D
class_name WeaponBase

signal ammo_changed(current: int, reserve: int)
signal shot_fired
signal hit_confirmed(target: Node)

@export var weapon_name := "RIFLE"
@export var magazine_size := 30
@export var reserve_ammo := 90
@export var fire_rate := 0.095
@export var damage := 27
@export var reload_seconds := 2.2
@export var max_range := 180.0

var magazine_ammo := 30
var cooldown := 0.0
var reloading := false
var _camera: Camera3D

func _ready() -> void:
	magazine_ammo = magazine_size
	_camera = get_parent() as Camera3D
	ammo_changed.emit(magazine_ammo, reserve_ammo)

func _process(delta: float) -> void:
	cooldown = maxf(cooldown - delta, 0.0)

func try_fire() -> bool:
	if reloading or cooldown > 0.0 or magazine_ammo <= 0:
		return false
	magazine_ammo -= 1
	cooldown = fire_rate
	_trace_shot()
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
	var target: Object = hit.get("collider")
	if target is Node and target.has_method("apply_damage"):
		target.apply_damage(damage)
		hit_confirmed.emit(target)

func reload_weapon() -> void:
	if reloading or magazine_ammo == magazine_size or reserve_ammo <= 0:
		return
	reloading = true
	await get_tree().create_timer(reload_seconds).timeout
	var needed := magazine_size - magazine_ammo
	var loaded: int = mini(needed, reserve_ammo)
	magazine_ammo += loaded
	reserve_ammo -= loaded
	reloading = false
	ammo_changed.emit(magazine_ammo, reserve_ammo)
