extends CharacterBody3D
class_name KiandaPlayerController

signal dodge_started(world_position: Vector3, direction: Vector3)
signal dodge_finished

const Direction8 = preload("res://scripts/characters/direction8.gd")

@export var move_speed: float = 4.6
@export var ground_acceleration: float = 25.0
@export var ground_friction: float = 32.0
@export var dodge_speed: float = 12.5
@export var dodge_duration: float = 0.17
@export var dodge_cooldown: float = 0.48
@export var gravity: float = 16.0
@export var jump_velocity: float = 5.4
@export var camera_path: NodePath = NodePath("../Camera")

var facing_index: int = Direction8.Facing.NORTH
var facing_world: Vector3 = Vector3.BACK
var is_dodging: bool = false
var _camera: Camera3D
var _billboard: DirectionalBillboard
var _move_direction := Vector3.ZERO
var _dash_direction := Vector3.ZERO
var _dodge_time_left := 0.0
var _dodge_cooldown_left := 0.0


func _ready() -> void:
	_camera = get_node_or_null(camera_path) as Camera3D
	if _camera == null:
		_camera = get_viewport().get_camera_3d()
	_billboard = get_node_or_null("DirectionalBillboard") as DirectionalBillboard
	if _camera != null:
		facing_world = _flat_direction(_camera.global_position - global_position, Vector3.BACK)
	if _billboard == null:
		push_error("KiandaPlayerController requires a DirectionalBillboard child.")
	else:
		_billboard.set_facing(facing_index, false)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_camera):
		_camera = get_node_or_null(camera_path) as Camera3D
		if _camera == null:
			_camera = get_viewport().get_camera_3d()
	_dodge_cooldown_left = maxf(0.0, _dodge_cooldown_left - delta)
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var camera_right := Vector3.RIGHT
	var camera_forward := Vector3.FORWARD
	if is_instance_valid(_camera):
		camera_right = _flat_direction(_camera.global_basis.x, Vector3.RIGHT)
		camera_forward = _flat_direction(-_camera.global_basis.z, Vector3.FORWARD)

	_move_direction = Direction8.camera_relative_move(input, camera_right, camera_forward)
	var moving := _move_direction.length_squared() > 0.0001
	if moving:
		facing_world = _move_direction.normalized()
		facing_index = Direction8.from_camera_relative(
			facing_world,
			camera_right,
			-camera_forward,
			facing_index
		)

	is_dodging = _dodge_time_left > 0.0
	if is_dodging:
		velocity.x = _dash_direction.x * dodge_speed
		velocity.z = _dash_direction.z * dodge_speed
		_dodge_time_left = maxf(0.0, _dodge_time_left - delta)
	else:
		var target_velocity := _move_direction * move_speed
		var response := ground_acceleration if moving else ground_friction
		velocity.x = move_toward(velocity.x, target_velocity.x, response * delta)
		velocity.z = move_toward(velocity.z, target_velocity.z, response * delta)

	if is_on_floor():
		if Input.is_action_just_pressed("jump"):
			velocity.y = jump_velocity
		else:
			velocity.y = 0.0
	else:
		velocity.y -= gravity * delta

	if is_instance_valid(_billboard):
		_billboard.set_facing(facing_index, moving or is_dodging)

	move_and_slide()
	if is_dodging and _dodge_time_left <= 0.0:
		is_dodging = false
		dodge_finished.emit()


func try_dodge() -> bool:
	if _dodge_cooldown_left > 0.0 or _dodge_time_left > 0.0:
		return false
	_dash_direction = _move_direction.normalized() if _move_direction.length_squared() > 0.0001 else facing_world.normalized()
	if _dash_direction.length_squared() < 0.0001:
		_dash_direction = Vector3.BACK
	_dodge_time_left = dodge_duration
	_dodge_cooldown_left = dodge_cooldown
	is_dodging = true
	dodge_started.emit(global_position, _dash_direction)
	return true


func get_facing_world() -> Vector3:
	return facing_world.normalized()


func _flat_direction(direction: Vector3, fallback: Vector3) -> Vector3:
	var flat := Vector3(direction.x, 0.0, direction.z)
	if flat.length_squared() < 0.000001:
		flat = fallback
	return flat.normalized()
