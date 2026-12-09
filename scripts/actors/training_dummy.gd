extends StaticBody3D
class_name TrainingDummy

signal struck(damage: float, kind: String, remaining_health: float)

@export var maximum_health: float = 90.0
@export var recoil_distance: float = 0.22

var health: float = 90.0
var _home_position := Vector3.ZERO
var _recoil_tween: Tween
var _body_material: StandardMaterial3D
var _health_label: Label3D


func _ready() -> void:
	add_to_group("training_targets")
	health = maximum_health
	_home_position = position
	_build_visuals()


func take_hit(damage: float, direction: Vector3, kind: String) -> void:
	health = maxf(0.0, health - damage)
	struck.emit(damage, kind, health)
	if is_instance_valid(_body_material):
		_body_material.albedo_color = Color("#f3d28a")
		var flash := create_tween()
		flash.tween_property(_body_material, "albedo_color", Color("#9b6b43"), 0.18)
	if is_instance_valid(_health_label):
		_health_label.text = "ALVO  %d%%" % int(round(100.0 * health / maximum_health))
	var flat := Vector3(direction.x, 0.0, direction.z).normalized()
	if flat.length_squared() > 0.001:
		if _recoil_tween and _recoil_tween.is_running():
			_recoil_tween.kill()
		_recoil_tween = create_tween()
		_recoil_tween.tween_property(self, "position", _home_position + flat * recoil_distance, 0.045).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_recoil_tween.tween_property(self, "position", _home_position, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	if health <= 0.0:
		_health_label.text = "ALVO  ·  RECUPERA-SE"
		await get_tree().create_timer(1.0).timeout
		if not is_inside_tree():
			return
		health = maximum_health
		_health_label.text = "ALVO  100%"
		position = _home_position


func _build_visuals() -> void:
	var wood := _make_material(Color("#68422d"))
	var leather := _make_material(Color("#9b6b43"))
	var straw := _make_material(Color("#b99555"))
	_body_material = straw

	_add_cylinder(Vector3(0.0, 1.0, 0.0), 0.15, 2.0, wood, "SupportPost")
	_add_box(Vector3(0.0, 1.55, 0.0), Vector3(0.88, 0.72, 0.52), straw, "PracticeBale")
	_add_cylinder(Vector3(0.0, 1.55, 0.29), 0.28, 0.035, leather, "TargetSeal")
	_add_cylinder(Vector3(-0.48, 1.36, 0.0), 0.075, 0.9, wood, "LeftArm")
	_add_cylinder(Vector3(0.48, 1.36, 0.0), 0.075, 0.9, wood, "RightArm")
	_add_cylinder(Vector3(0.0, 2.14, 0.0), 0.22, 0.34, straw, "HeadBundle")
	_add_cylinder(Vector3(0.0, 2.3, 0.0), 0.25, 0.07, leather, "HeadTie")

	_health_label = Label3D.new()
	_health_label.name = "TargetReadout"
	_health_label.text = "ALVO  100%"
	_health_label.position = Vector3(0.0, 2.78, 0.0)
	_health_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_health_label.font_size = 26
	_health_label.pixel_size = 0.004
	_health_label.modulate = Color("#f3e5bd")
	_health_label.outline_size = 5
	_health_label.outline_modulate = Color("#30251b")
	add_child(_health_label)


func _add_cylinder(at: Vector3, radius: float, height: float, material: Material, node_name: String) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 8
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(instance)


func _add_box(at: Vector3, size: Vector3, material: Material, node_name: String) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	add_child(instance)


func _make_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.92
	return material
