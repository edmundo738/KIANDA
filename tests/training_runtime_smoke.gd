extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed := load("res://scenes/training/training_ground.tscn") as PackedScene
	if packed == null:
		push_error("Training scene failed to load")
		quit(1)
		return
	var ground := packed.instantiate()
	root.add_child(ground)
	current_scene = ground
	await process_frame
	await physics_frame
	var player := ground.get_node("Player") as CharacterBody3D
	var camera := ground.get_node("Camera") as Camera3D
	if player == null or camera == null or camera.projection != Camera3D.PROJECTION_PERSPECTIVE:
		push_error("Player/camera missing or camera has no perspective")
		quit(1)
		return
	var start := player.global_position
	Input.action_press("move_right")
	for _i in range(45):
		await physics_frame
	Input.action_release("move_right")
	var moved := player.global_position.distance_to(start)
	if moved < 1.0 or not player.is_on_floor():
		push_error("Movement/grounding failed: moved %.2f m, grounded=%s" % [moved, player.is_on_floor()])
		quit(1)
		return
	var training_camera := camera as KiandaTrainingCamera
	var old_yaw := training_camera.orbit_yaw
	var drag := InputEventMouseMotion.new()
	drag.relative = Vector2(90.0, -30.0)
	Input.action_press("camera_drag")
	training_camera._unhandled_input(drag)
	Input.action_release("camera_drag")
	if is_equal_approx(old_yaw, training_camera.orbit_yaw):
		push_error("Mouse orbit did not respond")
		quit(1)
		return
	var controller := player as KiandaPlayerController
	var dummy := ground.get_node("PracticeDummy") as TrainingDummy
	player.global_position = Vector3(dummy.global_position.x, dummy.global_position.y + 0.02, dummy.global_position.z + 1.35)
	player.velocity = Vector3.ZERO
	controller.facing_world = Vector3.FORWARD
	var combat := player.get_node("CombatController") as KiandaPlayerCombat
	var left_click_mapped := false
	for mapped_event in InputMap.action_get_events("attack"):
		if mapped_event is InputEventMouseButton and mapped_event.button_index == MOUSE_BUTTON_LEFT:
			left_click_mapped = true
	combat._perform_spear_attack()
	if combat.combo_step == 0 or not left_click_mapped:
		push_error("Spear combo or left-click mapping is missing")
		quit(1)
		return
	var dummy_health_before := dummy.health
	for _frame in range(10):
		await physics_frame
	if dummy.health >= dummy_health_before:
		push_error("Spear strike windup did not resolve damage on the training target")
		quit(1)
		return
	for _frame in range(12):
		await physics_frame
	var heavy_health_before := dummy.health
	var heavy_stamina_before := combat.stamina
	Input.action_press("charge_attack")
	for _frame in range(60):
		await physics_frame
	Input.action_release("charge_attack")
	for _frame in range(10):
		await physics_frame
	if combat.stamina >= heavy_stamina_before or dummy.health >= heavy_health_before:
		push_error("Held heavy attack did not spend stamina and strike the target")
		quit(1)
		return
	var safe_position := player.global_position
	player.global_position.y = -10.0
	await physics_frame
	await physics_frame
	if player.global_position.y < -1.0 or player.global_position.distance_to(safe_position) > 0.5:
		push_error("Fell-out-of-world recovery did not return to the safe point")
		quit(1)
		return
	for _frame in range(36):
		await physics_frame
	Engine.time_scale = 1.0
	ground.queue_free()
	await process_frame
	print("PASS training runtime: %.2f m movement, grounded, perspective/mouse controls, attack mapping, strike and fall recovery" % moved)
	quit()
