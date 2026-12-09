extends Camera3D
class_name KiandaTrainingCamera

@export var target_path: NodePath = NodePath("../Player")
@export var orbit_degrees_per_second: float = 105.0
@export var drag_sensitivity: float = 0.006
@export var follow_smoothing: float = 9.0

const CAMERA_MODES := {
	1: {"label": "OBLÍQUA", "pitch": 32.0, "distance": 14.0, "fov": 50.0},
	2: {"label": "ALTA", "pitch": 57.0, "distance": 15.5, "fov": 52.0},
	3: {"label": "LATERAL", "pitch": 16.0, "distance": 13.5, "fov": 48.0},
	4: {"label": "CINEMÁTICA", "pitch": 25.0, "distance": 9.0, "fov": 43.0},
}

var target: Node3D
var mode_index: int = 1
var orbit_yaw: float = 0.0
var _pitch_degrees: float = 32.0
var camera_label: String = "OBLÍQUA"
var _pitch_radians: float = deg_to_rad(29.0)
var _distance: float = 13.0
var _min_zoom: float = 7.0
var _max_zoom: float = 21.0
var _shake_strength: float = 0.0
var _shake_decay: float = 0.0
var _shake_clock: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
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

	look_at(focus, Vector3.UP)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.is_action_pressed("camera_drag"):
		orbit_yaw -= event.relative.x * drag_sensitivity
		_pitch_degrees = clampf(_pitch_degrees + event.relative.y * 0.22, 12.0, 70.0)
		_pitch_radians = deg_to_rad(_pitch_degrees)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_distance = clampf(_distance - 1.1, _min_zoom, _max_zoom)
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_distance = clampf(_distance + 1.1, _min_zoom, _max_zoom)
			get_viewport().set_input_as_handled()


func set_camera_shake(amount: float, decay: float = 13.0) -> void:
	_shake_strength = maxf(_shake_strength, amount)
	_shake_decay = maxf(decay, 1.0)


func _set_mode(index: int) -> void:
	if not CAMERA_MODES.has(index):
		return
	mode_index = index
	var preset: Dictionary = CAMERA_MODES[index]
	camera_label = str(preset["label"])
	_pitch_degrees = float(preset["pitch"])
	_pitch_radians = deg_to_rad(_pitch_degrees)
	_distance = clampf(float(preset["distance"]), _min_zoom, _max_zoom)
	projection = Camera3D.PROJECTION_PERSPECTIVE
	fov = float(preset["fov"])
