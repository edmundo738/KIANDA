extends AnimatedSprite3D
class_name DirectionalBillboard

const Direction8 = preload("res://scripts/characters/direction8.gd")

@export var pixel_height_in_world: float = 1.72

var facing_index: int = Direction8.Facing.NORTH
var is_moving: bool = false
var _missing_animation_reported: Dictionary = {}
var _phase := 0.0
var _home_y := 0.88
var _home_scale := Vector3.ONE
var _action_name := ""
var _action_left := 0.0
var _action_duration := 0.0


func _ready() -> void:
	_home_y = position.y
	_home_scale = scale
	billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	pixel_size = pixel_height_in_world / 690.0
	shaded = true
	texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_update_animation()


func _process(delta: float) -> void:
	_phase += delta * (11.5 if is_moving else 2.1)
	if _action_left > 0.0:
		_action_left = maxf(0.0, _action_left - delta)
		if _action_left == 0.0:
			_action_name = ""
			_update_animation()
	var bob := sin(_phase) * (0.032 if is_moving else 0.01)
	var squash := 1.0 - absf(sin(_phase)) * (0.032 if is_moving else 0.008)
	var action_amount := _action_left / maxf(_action_duration, 0.001)
	var action_squash := 0.0
	var action_lift := 0.0
	match _action_name:
		"attack":
			action_squash = sin((1.0 - action_amount) * PI) * 0.08
		"heavy":
			action_squash = sin((1.0 - action_amount) * PI) * 0.14
		"dodge":
			action_squash = sin((1.0 - action_amount) * PI) * 0.17
		"jump":
			action_lift = sin((1.0 - action_amount) * PI) * 0.075
		"hurt":
			action_squash = sin((1.0 - action_amount) * PI) * 0.12
	position.y = _home_y + bob + action_lift - action_squash * 0.35
	scale = Vector3(_home_scale.x * (1.0 + action_squash * 0.42), _home_scale.y * squash * (1.0 - action_squash), _home_scale.z)


func set_facing(direction: int, moving: bool) -> void:
	if direction < 0 or direction >= Direction8.NAMES.size():
		push_warning("DirectionalBillboard received invalid facing index: %d" % direction)
		return
	facing_index = direction
	is_moving = moving
	_update_animation()


func play_action(action: String, duration: float) -> void:
	_action_name = action
	_action_duration = maxf(duration, 0.04)
	_action_left = _action_duration
	_update_animation()


func _update_animation() -> void:
	if sprite_frames == null:
		return
	var direction_name: String = Direction8.NAMES[facing_index]
	var selected := StringName("idle_%s" % direction_name)
	if not _action_name.is_empty():
		var action_animation := StringName("%s_%s" % [_action_name, direction_name])
		if sprite_frames.has_animation(action_animation):
			selected = action_animation
	if selected == StringName("idle_%s" % direction_name) and is_moving:
		var locomotion_animation := StringName("walk_%s" % direction_name)
		if sprite_frames.has_animation(locomotion_animation):
			selected = locomotion_animation
	if not sprite_frames.has_animation(selected):
		selected = StringName("idle_north")
	if not sprite_frames.has_animation(selected):
		if not _missing_animation_reported.has(String(selected)):
			_missing_animation_reported[String(selected)] = true
			push_warning("DirectionalBillboard has no SpriteFrames animation '%s'." % selected)
		return
	if animation == selected and not is_playing() and not _action_name.is_empty() and not sprite_frames.get_animation_loop(selected):
		return
	if animation != selected or not is_playing():
		play(selected)
