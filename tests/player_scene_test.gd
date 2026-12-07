extends SceneTree

const PLAYER_SCENE = preload("res://scenes/actors/player/player.tscn")
const DIRECTION8 = preload("res://scripts/characters/direction8.gd")

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var player := PLAYER_SCENE.instantiate() as CharacterBody3D
	root.add_child(player)
	await process_frame

	_check(player != null, "player scene instantiates as CharacterBody3D")
	_check(player.get_node_or_null("CollisionShape3D") is CollisionShape3D, "player collision shape exists")
	var sprite := player.get_node_or_null("DirectionalBillboard") as DirectionalBillboard
	_check(sprite != null, "directional billboard exists")
	if sprite != null:
		_check(sprite.billboard == BaseMaterial3D.BILLBOARD_FIXED_Y, "sprite billboards while keeping world-up")
		_check(sprite.sprite_frames != null, "directional SpriteFrames resource loads")
		_check(sprite.pixel_size > 0.0, "sprite pixel scale is configured")
		var front_texture := sprite.sprite_frames.get_frame_texture(&"idle_north", 0) as Texture2D
		if front_texture != null:
			var front_image := front_texture.get_image()
			_check(front_image.get_pixel(0, 0).a == 0.0, "hero cutout has transparent exterior, no grey rectangle")
		for i in range(DIRECTION8.NAMES.size()):
			var idle_name := StringName("idle_%s" % DIRECTION8.NAMES[i])
			_check(sprite.sprite_frames.has_animation(idle_name), "idle art slot exists for %s" % DIRECTION8.NAMES[i])
			if sprite.sprite_frames.has_animation(idle_name):
				_check(
					sprite.sprite_frames.get_frame_texture(idle_name, 0) != null,
					"view texture is assigned for %s" % DIRECTION8.NAMES[i]
				)
			sprite.set_facing(i, false)
			_check(sprite.animation == idle_name, "idle selects correct view: %s" % DIRECTION8.NAMES[i])
			sprite.set_facing(i, true)
			var walk_name := StringName("walk_%s" % DIRECTION8.NAMES[i])
			var expected_walk := walk_name if sprite.sprite_frames.has_animation(walk_name) else idle_name
			_check(sprite.animation == expected_walk, "locomotion selects available directional cycle: %s" % DIRECTION8.NAMES[i])
		_check(sprite.sprite_frames.has_animation(&"walk_north"), "six-frame front-facing walk cycle is authored")
		_check(sprite.sprite_frames.get_frame_count(&"walk_north") == 6, "walk cycle has six ordered frames")
		_check(sprite.sprite_frames.has_animation(&"attack_north"), "front-facing spear-cut animation exists")
		_check(sprite.sprite_frames.get_frame_count(&"attack_north") == 4, "spear cut has four key frames")
		sprite.set_facing(DIRECTION8.Facing.NORTH, true)
		sprite.play_action("attack", 0.28)
		_check(sprite.animation == &"attack_north", "attack state selects attack frames, not idle")
		await create_timer(0.36).timeout
		_check(sprite.animation == &"walk_north", "one-shot attack returns to locomotion cycle")

	if is_instance_valid(player):
		player.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: player scene integration checks passed")
		quit(0)
	else:
		push_error("FAIL: %d player scene integration checks failed" % failures)
		quit(1)


func _check(condition: bool, description: String) -> void:
	if condition:
		print("[PASS] %s" % description)
	else:
		failures += 1
		push_error("[FAIL] %s" % description)
