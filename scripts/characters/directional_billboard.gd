extends AnimatedSprite3D
class_name DirectionalBillboard

const Direction8 = preload("res://scripts/characters/direction8.gd")

@export var pixel_height_in_world: float = 1.72

var facing_index: int = Direction8.Facing.NORTH
var is_moving: bool = false
var _missing_animation_reported: Dictionary = {}


func _ready() -> void:
	billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	pixel_size = pixel_height_in_world / 690.0
	shaded = true
	texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_update_animation()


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
