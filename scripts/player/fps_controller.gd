extends CharacterBody3D
class_name FPSController

@export var walk_speed := 5.2
@export var acceleration := 18.0
@export var air_control := 0.35
@export var jump_velocity := 4.8
@export var look_sensitivity := 0.0022
@export var max_health := 100

@onready var head: Node3D = $Head
@onready var weapon: WeaponBase = $Head/Camera3D/WeaponViewModel
var health := 100
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

func _ready() -> void:
	add_to_group("local_player")
	health = max_health
	if not OS.has_feature("mobile"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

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

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = jump_velocity
	var input_2d := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (global_transform.basis * Vector3(input_2d.x, 0, input_2d.y)).normalized()
	var control := 1.0 if is_on_floor() else air_control
	var target := direction * walk_speed
	velocity.x = move_toward(velocity.x, target.x, acceleration * control * delta)
	velocity.z = move_toward(velocity.z, target.z, acceleration * control * delta)
	move_and_slide()

func apply_damage(amount: int) -> void:
	health = maxi(health - amount, 0)
	if health == 0:
		set_physics_process(false)
