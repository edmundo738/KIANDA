extends SceneTree

const SQUARE: PackedScene = preload("res://scenes/regions/central_square.tscn")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var level := SQUARE.instantiate() as Node3D
	_check(level != null, "scene instantiates")
	if level == null:
		quit(1)
		return
	root.add_child(level)
	for _i in range(3):
		await physics_frame
	_check(level.get_node_or_null("Player") is CharacterBody3D, "player exists")
	_check(level.get_node_or_null("WorldEnvironment") is WorldEnvironment, "lighting environment exists")
	_check(level.get_node_or_null("OldChurch") is StaticBody3D, "church exists")
	_check(level.get_node_or_null("OldFortress") is StaticBody3D, "fortress exists")
	_check(level.get_node_or_null("CentralWell") is StaticBody3D, "central well exists")
	_check(level.get_node_or_null("SpiceMarket") is StaticBody3D, "market stalls exist")
	var hero := level.get_node_or_null("Player") as CharacterBody3D
	if hero != null:
		var before := hero.global_position
		Input.action_press("move_right")
		for _i in range(24):
			await physics_frame
		Input.action_release("move_right")
		_check(hero.global_position.distance_to(before) > 0.3, "player moves in square")
	level.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: central square checks")
		quit(0)
	else:
		push_error("FAIL: %d checks failed" % failures)
		quit(1)

func _check(ok: bool, detail: String) -> void:
	if ok:
		print("[PASS] " + detail)
	else:
		failures += 1
		push_error("[FAIL] " + detail)
