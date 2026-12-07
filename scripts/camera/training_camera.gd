extends Camera3D
class_name KiandaTrainingCamera

@export var target_path: NodePath = NodePath("../Player")
@export var orbit_degrees_per_second: float = 105.0
@export var drag_sensitivity: float = 0.006
@export var follow_smoothing: float = 9.0

const CAMERA_MODES := {
	1: {"label": "OBLÍQUA", "pitch": 29.0, "distance": 13.0, "ortho": 11.5, "perspective": false},
	2: {"label": "ALTA", "pitch": 68.0, "distance": 15.0, "ortho": 14.0, "perspective": false},
	3: {"label": "LATERAL", "pitch": 8.0, "distance": 13.0, "ortho": 10.0, "perspective": false},
	4: {"label": "CINEMÁTICA", "pitch": 20.0, "distance": 7.5, "ortho": 9.5, "perspective": true},
}

var target: Node3D
var mode_index: int = 1
var orbit_yaw: float = 0.0
var camera_label: String = "OBLÍQUA"
var _pitch_radians: float = deg_to_rad(29.0)
var _distance: float = 13.0
var _ortho_target: float = 11.5
var _shake_strength: float = 0.0
var _shake_decay: float = 0.0
var _shake_clock: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("kianda_camera")
	target = get_node_or_null(target_path) as Node3D
	_rng.randomize()
	_set_mode(1)


func _process(delta: float) -> void:
	if not is_instance_valid(target):
		target = get_node_or_null(target_path) as Node3D
	if not is_instance_valid(target):
		return
	if Input.is_action_pressed("camera_rotate_left"):
		orbit_yaw -= deg_to_rad(orbit_degrees_per_second) * delta
	if Input.is_action_pressed("camera_rotate_right"):
		orbit_yaw += deg_to_rad(orbit_degrees_per_second) * delta
	for index in range(1, 5):
		if Input.is_action_just_pressed("camera_mode_%d" % index):
			_set_mode(index)

	var focus := target.global_position + Vector3(0.0, 1.0, 0.0)
	var horizontal := cos(_pitch_radians) * _distance
	var offset := Vector3(sin(orbit_yaw) * horizontal, sin(_pitch_radians) * _distance, cos(orbit_yaw) * horizontal)
	var desired_position := focus + offset
	var blend := 1.0 - exp(-follow_smoothing * delta)
	global_position = global_position.lerp(desired_position, blend)

	_shake_clock += delta
	if _shake_strength > 0.001:
		var decay := exp(-_shake_decay * delta)
		var sample := Vector3(
			sin(_shake_clock * 57.0) * _rng.randf_range(0.55, 1.0),
			cos(_shake_clock * 71.0) * _rng.randf_range(0.4, 0.8),
			sin(_shake_clock * 43.0 + 1.2) * _rng.randf_range(0.25, 0.6)
		)
		global_position += sample * _shake_strength
		_shake_strength *= decay
	else:
		_shake_strength = 0.0

	if projection == Camera3D.PROJECTION_ORTHOGONAL:
		size = lerpf(size, _ortho_target, blend)
	look_at(focus, Vector3.UP)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.is_action_pressed("camera_drag"):
		orbit_yaw -= event.relative.x * drag_sensitivity


func set_camera_shake(amount: float, decay: float = 13.0) -> void:
	_shake_strength = maxf(_shake_strength, amount)
	_shake_decay = maxf(decay, 1.0)


func _set_mode(index: int) -> void:
	if not CAMERA_MODES.has(index):
		return
	mode_index = index
	var preset: Dictionary = CAMERA_MODES[index]
	camera_label = str(preset["label"])
	_pitch_radians = deg_to_rad(float(preset["pitch"]))
	_distance = float(preset["distance"])
	_ortho_target = float(preset["ortho"])
	projection = Camera3D.PROJECTION_PERSPECTIVE if bool(preset["perspective"]) else Camera3D.PROJECTION_ORTHOGONAL
	if projection == Camera3D.PROJECTION_PERSPECTIVE:
		fov = 48.0
	else:
		size = _ortho_target
