extends SceneTree

const DIRECTION8 = preload("res://scripts/characters/direction8.gd")

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var directions := [
		Vector2(0.0, 1.0),
		Vector2(1.0, 1.0),
		Vector2(1.0, 0.0),
		Vector2(1.0, -1.0),
		Vector2(0.0, -1.0),
		Vector2(-1.0, -1.0),
		Vector2(-1.0, 0.0),
		Vector2(-1.0, 1.0),
	]
	for i in range(directions.size()):
		_check(DIRECTION8.quantize(directions[i]) == i, "8-way sector %d" % i)

	var angle_inside := deg_to_rad(25.0)
	var angle_outside := deg_to_rad(28.0)
	_check(
		DIRECTION8.quantize(Vector2(sin(angle_inside), cos(angle_inside)), DIRECTION8.Facing.NORTH, 4.0)
			== DIRECTION8.Facing.NORTH,
		"direction hysteresis retains current view inside boundary"
	)
	_check(
		DIRECTION8.quantize(Vector2(sin(angle_outside), cos(angle_outside)), DIRECTION8.Facing.NORTH, 4.0)
			== DIRECTION8.Facing.NORTHEAST,
		"direction hysteresis switches after boundary"
	)
	_check(
		DIRECTION8.quantize(Vector2(-0.12, 1.0), DIRECTION8.Facing.NORTH, 4.0)
			== DIRECTION8.Facing.NORTH,
		"direction hysteresis is stable across angle wrap"
	)
	_check(
		DIRECTION8.quantize(Vector2.ZERO, DIRECTION8.Facing.WEST) == DIRECTION8.Facing.WEST,
		"zero direction preserves last facing"
	)
	_check(DIRECTION8.quantize(Vector2.ZERO) == DIRECTION8.Facing.NORTH, "zero direction has deterministic default")

	var right := Vector3.RIGHT
	var forward := Vector3.FORWARD
	_check(
		DIRECTION8.camera_relative_move(Vector2(1.0, 0.0), right, forward).is_equal_approx(Vector3.RIGHT),
		"camera-relative right movement"
	)
	_check(
		DIRECTION8.camera_relative_move(Vector2(0.0, -1.0), right, forward).is_equal_approx(Vector3.FORWARD),
		"camera-relative forward movement"
	)
	var diagonal := DIRECTION8.camera_relative_move(Vector2(1.0, -1.0), right, forward)
	_check(is_equal_approx(diagonal.length(), 1.0), "diagonal movement is normalized")

	_check(
		DIRECTION8.from_camera_relative(Vector3.BACK, right, Vector3.BACK) == DIRECTION8.Facing.NORTH,
		"facing camera selects front view"
	)
	_check(
		DIRECTION8.from_camera_relative(Vector3.RIGHT, right, Vector3.BACK) == DIRECTION8.Facing.EAST,
		"screen-right facing selects right profile"
	)
	_check(
		DIRECTION8.from_camera_relative(Vector3.FORWARD, right, Vector3.BACK) == DIRECTION8.Facing.SOUTH,
		"facing away selects back view"
	)
	_check(
		DIRECTION8.from_camera_relative(Vector3.LEFT, right, Vector3.BACK) == DIRECTION8.Facing.WEST,
		"screen-left facing selects left profile"
	)
	var rotated_camera_right := Vector3.BACK
	var rotated_camera_forward := Vector3.RIGHT
	var rotated_forward_move := DIRECTION8.camera_relative_move(
		Vector2(0.0, -1.0), rotated_camera_right, rotated_camera_forward
	)
	_check(rotated_forward_move.is_equal_approx(Vector3.RIGHT), "forward input follows a rotated camera")
	_check(
		DIRECTION8.from_camera_relative(rotated_forward_move, rotated_camera_right, -rotated_camera_forward)
			== DIRECTION8.Facing.SOUTH,
		"camera-forward movement presents the back view after camera rotation"
	)

	if failures == 0:
		print("PASS: all Direction8 checks passed")
		quit(0)
	else:
		push_error("FAIL: %d Direction8 checks failed" % failures)
		quit(1)


func _check(condition: bool, description: String) -> void:
	if condition:
		print("[PASS] %s" % description)
	else:
		failures += 1
		push_error("[FAIL] %s" % description)
