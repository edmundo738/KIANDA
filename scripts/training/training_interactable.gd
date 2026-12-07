extends Node3D
class_name TrainingInteractable

@export var interaction_id: String = ""
@export var display_name: String = ""
@export var prompt_text: String = "E  INTERAGIR"


func _ready() -> void:
	add_to_group("training_interactables")
	if not display_name.is_empty():
		var title := Label3D.new()
		title.name = "Nameplate"
		title.text = display_name
		title.position = Vector3(0.0, 2.8, 0.0)
		title.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		title.font_size = 36
		title.pixel_size = 0.006
		title.modulate = Color("#f0d79a")
		title.outline_size = 6
		title.outline_modulate = Color("#201d17")
		add_child(title)


func interact(training_ground: Node) -> void:
	if training_ground.has_method("handle_interaction"):
		training_ground.handle_interaction(interaction_id)
