extends CharacterBody3D
class_name FPSController

signal health_changed(current: int, maximum: int)
signal player_died

@export var walk_speed := 5.2
@export var acceleration := 18.0
@export var air_control := 0.35
@export var jump_velocity := 4.8
@export var look_sensitivity := 0.0022
@export var max_health := 100
@export var crouch_speed_multiplier := 0.58
@export var crouch_height := 1.15
@export var standing_height := 1.8

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var weapon: WeaponBase = $Head/Camera3D/WeaponViewModel
@onready var collision_shape: CollisionShape3D = $CollisionShape3D

var health := 100
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _is_crouching := false
var _camera_tween: Tween

func _ready() -> void:
	add_to_group("local_player")
	add_to_group("team_alpha")
	health = max_health
	weapon.shot_fired.connect(_on_weapon_shot_fired)
	weapon.ammo_changed.connect(_on_ammo_changed)
	weapon.hit_confirmed.connect(_on_weapon_hit_confirmed)
	player_died.connect(_on_player_died)
	if not OS.has_feature("mobile"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	health_changed.emit(health, max_health)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_apply_look(event.relative)
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not OS.has_feature("mobile"):
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func apply_touch_look(relative_motion: Vector2) -> void:
	_apply_look(relative_motion)

func _apply_look(delta: Vector2) -> void:
	rotate_y(-delta.x * look_sensitivity)
	head.rotation.x = clampf(head.rotation.x - delta.y * look_sensitivity, deg_to_rad(-85), deg_to_rad(85))

func _process(_delta: float) -> void:
	if Input.is_action_pressed("fire"):
		weapon.try_fire()
	if Input.is_action_just_pressed("reload"):
		weapon.reload_weapon()
	if Input.is_action_just_pressed("crouch"):
		_toggle_crouch()

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	elif Input.is_action_just_pressed("jump") and not _is_crouching:
		velocity.y = jump_velocity
	var input_2d := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (global_transform.basis * Vector3(input_2d.x, 0, input_2d.y)).normalized()
	var speed := walk_speed * (crouch_speed_multiplier if _is_crouching else 1.0)
	var control := 1.0 if is_on_floor() else air_control
	var target := direction * speed
	velocity.x = move_toward(velocity.x, target.x, acceleration * control * delta)
	velocity.z = move_toward(velocity.z, target.z, acceleration * control * delta)
	move_and_slide()

func _toggle_crouch() -> void:
	_is_crouching = not _is_crouching
	var shape := collision_shape.shape as CapsuleShape3D
	if shape:
		shape.height = crouch_height if _is_crouching else standing_height
		collision_shape.position.y = shape.height * 0.5
	var target_head_y := 1.0 if _is_crouching else 1.58
	if _camera_tween and _camera_tween.is_running():
		_camera_tween.kill()
	_camera_tween = create_tween()
	_camera_tween.tween_property(head, "position:y", target_head_y, 0.12)

func _on_weapon_shot_fired() -> void:
	head.rotation.x = clampf(head.rotation.x - deg_to_rad(0.45), deg_to_rad(-85), deg_to_rad(85))

func _on_ammo_changed(current: int, reserve: int) -> void:
	var hud := get_tree().get_first_node_in_group("game_hud")
	if is_instance_valid(hud) and hud.has_method("set_ammo"):
		hud.set_ammo(current, reserve)

func _on_weapon_hit_confirmed(_target: Node) -> void:
	var hud := get_tree().get_first_node_in_group("game_hud")
	if is_instance_valid(hud) and hud.has_method("show_hit_marker"):
		hud.show_hit_marker()

func is_alive() -> bool:
	return health > 0

func _on_player_died() -> void:
	var director := get_tree().get_first_node_in_group("match_director") as MatchDirector
	if is_instance_valid(director):
		director.register_player_eliminated(MatchDirector.Team.ALPHA)

func apply_damage(amount: int, attacker_team: int = -1) -> void:
	if amount <= 0 or health <= 0:
		return
	health = maxi(health - amount, 0)
	health_changed.emit(health, max_health)
	if health == 0:
		var director := get_tree().get_first_node_in_group("match_director") as MatchDirector
		if is_instance_valid(director) and attacker_team >= 0:
			director.award_kill(attacker_team)
		player_died.emit()
		set_physics_process(false)
		set_process(false)
