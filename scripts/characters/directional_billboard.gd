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
	var bob := sin(_phase) * (0.035 if is_moving else 0.012)
	position.y = _home_y + bob
	var squash := 1.0 - absf(sin(_phase)) * (0.035 if is_moving else 0.012)
	scale = Vector3(_home_scale.x * (1.0 + (1.0 - squash) * 0.45), _home_scale.y * squash, _home_scale.z)


func set_facing(direction: int, moving: bool) -> void:
	if direction < 0 or direction >= Direction8.NAMES.size():
		push_warning("DirectionalBillboard received invalid facing index: %d" % direction)
		return
	facing_index = direction
	is_moving = moving
	_update_animation()


func _update_animation() -> void:
	if sprite_frames == null:
		return
	var state_name := "walk" if is_moving else "idle"
	var direction_name: String = Direction8.NAMES[facing_index]
	var requested := StringName("%s_%s" % [state_name, direction_name])
	var selected := requested

	# Until walk-cycle art exists, use the corresponding idle view rather than
	# showing a fabricated animation. The controller remains ready for authored frames.
	if not sprite_frames.has_animation(selected):
		selected = StringName("idle_%s" % direction_name)
	if not sprite_frames.has_animation(selected):
		selected = StringName("idle_north")
	if not sprite_frames.has_animation(selected):
		if not _missing_animation_reported.has(String(selected)):
			_missing_animation_reported[String(selected)] = true
			push_warning("DirectionalBillboard has no SpriteFrames animation '%s'." % selected)
		return

	if animation != selected or not is_playing():
		play(selected)
