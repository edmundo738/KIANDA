extends SceneTree

const MAIN_SCENE = preload("res://scenes/main.tscn")
const Direction8 = preload("res://scripts/characters/direction8.gd")

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game := MAIN_SCENE.instantiate()
	root.add_child(game)
	for _frame in range(36):
		await physics_frame

	var player := game.get_node_or_null("Player") as CharacterBody3D
	_check(player != null, "main scene creates player")
	var obstacle := game.get_node_or_null("TreeMarker_East") as StaticBody3D
	_check(obstacle != null, "landmark has a static collision body")
	if obstacle != null:
		_check(obstacle.get_node_or_null("CollisionShape3D") is CollisionShape3D, "landmark collision shape exists")
	if player == null:
		quit(1)
		return

	_check(player.is_on_floor(), "player settles on walkable ground")
	var initial_position := player.global_position
	Input.action_press("move_right")
	for _frame in range(15):
		await physics_frame
	Input.action_release("move_right")
	_check(player.global_position.x > initial_position.x + 0.35, "right input moves the player in camera-relative X")
	var controller := player as KiandaPlayerController
	_check(controller.facing_index == Direction8.Facing.EAST, "right movement selects east-facing sprite")

	var wall := StaticBody3D.new()
	wall.position = Vector3(2.0, 0.0, 0.0)
	var wall_collision := CollisionShape3D.new()
	var wall_shape := BoxShape3D.new()
	wall_shape.size = Vector3(0.3, 2.0, 2.0)
	wall_collision.shape = wall_shape
	wall_collision.position.y = 1.0
	wall.add_child(wall_collision)
	game.add_child(wall)
	Input.action_press("move_right")
	for _frame in range(90):
		await physics_frame
	Input.action_release("move_right")
	_check(player.global_position.x < 1.7, "solid obstacle prevents character penetration")

	var before_jump := player.global_position.y
	Input.action_press("jump")
	for _frame in range(3):
		await physics_frame
	Input.action_release("jump")
	_check(player.global_position.y > before_jump + 0.08, "jump input produces upward movement")

	game.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: gameplay smoke checks passed")
		quit(0)
	else:
		push_error("FAIL: %d gameplay smoke checks failed" % failures)
		quit(1)


func _check(condition: bool, description: String) -> void:
	if condition:
		print("[PASS] %s" % description)
	else:
		failures += 1
		push_error("[FAIL] %s" % description)
