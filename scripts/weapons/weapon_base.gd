extends Node3D
class_name WeaponBase

signal ammo_changed(current: int, reserve: int)
signal shot_fired

@export var weapon_name := "RIFLE"
@export var magazine_size := 30
@export var reserve_ammo := 90
@export var fire_rate := 0.095
@export var damage := 27
@export var reload_seconds := 2.2

var magazine_ammo := 30
var cooldown := 0.0
var reloading := false

func _ready() -> void:
	magazine_ammo = magazine_size
	ammo_changed.emit(magazine_ammo, reserve_ammo)

func _process(delta: float) -> void:
	cooldown = maxf(cooldown - delta, 0.0)

func try_fire() -> bool:
	if reloading or cooldown > 0.0 or magazine_ammo <= 0:
		return false
	magazine_ammo -= 1
	cooldown = fire_rate
	ammo_changed.emit(magazine_ammo, reserve_ammo)
	shot_fired.emit()
	return true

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
