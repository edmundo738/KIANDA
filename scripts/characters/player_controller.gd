extends CharacterBody3D
class_name KiandaPlayerController

const Direction8 = preload("res://scripts/characters/direction8.gd")

@export var move_speed: float = 4.6
@export var jump_velocity: float = 5.2
@export var gravity: float = 16.0
@export var camera_path: NodePath = NodePath("../Camera")

var facing_index: int = Direction8.Facing.NORTH
var _camera: Camera3D
var _billboard: DirectionalBillboard


func _ready() -> void:
	_camera = get_node_or_null(camera_path) as Camera3D
	if _camera == null:
		_camera = get_viewport().get_camera_3d()
	_billboard = get_node_or_null("DirectionalBillboard") as DirectionalBillboard
	if _billboard == null:
		push_error("KiandaPlayerController requires a DirectionalBillboard child.")
	else:
		_billboard.set_facing(facing_index, false)


func _physics_process(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var camera_right := Vector3.RIGHT
	var camera_forward := Vector3.FORWARD
	if is_instance_valid(_camera):
		camera_right = _flat_direction(_camera.global_basis.x, Vector3.RIGHT)
		camera_forward = _flat_direction(-_camera.global_basis.z, Vector3.FORWARD)

	var move_direction: Vector3 = Direction8.camera_relative_move(input, camera_right, camera_forward)
	var moving := move_direction.length_squared() > 0.0001
	velocity.x = move_direction.x * move_speed
	velocity.z = move_direction.z * move_speed

	if is_on_floor():
		velocity.y = jump_velocity if Input.is_action_just_pressed("jump") else 0.0
	else:
		velocity.y -= gravity * delta

	if moving:
		facing_index = Direction8.from_camera_relative(
			move_direction,
			camera_right,
			-camera_forward,
			facing_index
		)
	if is_instance_valid(_billboard):
		_billboard.set_facing(facing_index, moving)

	move_and_slide()


func _flat_direction(direction: Vector3, fallback: Vector3) -> Vector3:
	var flat := Vector3(direction.x, 0.0, direction.z)
	if flat.length_squared() < 0.000001:
		flat = fallback
	return flat.normalized()
