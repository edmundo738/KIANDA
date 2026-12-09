extends Node3D

## First KIANDA vertical-slice scaffold: a small 3D clearing viewed as a 2.5D stage.
## Temporary geometric actor and scenery are intentional; replace them with authored art later.

const PLAYER_SCENE := preload("res://scenes/actors/player/player.tscn")

var player: CharacterBody3D
var camera: Camera3D


func _ready() -> void:
	_build_lighting()
	_build_ground()
	_build_landmarks()
	_build_camera()
	_build_player()
	_build_hud()


func _process(delta: float) -> void:
	if is_instance_valid(player) and is_instance_valid(camera):
		var target := player.global_position + Vector3(0.0, 2.8, 0.0)
		camera.global_position = camera.global_position.lerp(
			target + Vector3(0.0, 5.2, 10.0), 1.0 - exp(-4.0 * delta)
		)
		camera.look_at(target, Vector3.UP)


func _build_lighting() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#18242a")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#b9a881")
	environment.ambient_light_energy = 0.48
	world.environment = environment
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	sun.light_color = Color("#ffd59b")
	sun.light_energy = 1.25
	add_child(sun)


func _build_ground() -> void:
	var ground := StaticBody3D.new()
	ground.name = "Ground"
	ground.position.y = -0.12
	add_child(ground)

	var collision := CollisionShape3D.new()
	collision.name = "GroundCollision"
	var shape := BoxShape3D.new()
	shape.size = Vector3(24.0, 0.24, 18.0)
	collision.shape = shape
	ground.add_child(collision)

	var surface := MeshInstance3D.new()
	surface.position.y = 0.12 # align the rendered surface with the collision top at world Y=0
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(24.0, 18.0)
	surface.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#66744d")
	material.roughness = 1.0
	surface.material_override = material
	ground.add_child(surface)

	# A restrained grid makes the movement plane and its depth legible while prototyping.
	for x in range(-10, 11, 2):
		_add_marker(Vector3(float(x), 0.012, 0.0), Vector3(0.025, 0.02, 14.0), Color("#81845c"), "GroundGuide_X_%d" % x)
	for z in range(-6, 7, 2):
		_add_marker(Vector3(0.0, 0.013, float(z)), Vector3(20.0, 0.02, 0.025), Color("#81845c"), "GroundGuide_Z_%d" % z)


func _build_landmarks() -> void:
	# Simple warm stone silhouettes give the test space scale without committing to final art.
	_add_marker(Vector3(-5.5, 1.0, -2.0), Vector3(1.2, 2.0, 1.0), Color("#705b48"), "StoneMarker_West", true)
	_add_marker(Vector3(5.0, 0.7, -3.0), Vector3(1.5, 1.4, 1.2), Color("#786349"), "StoneMarker_East", true)
	_add_marker(Vector3(-8.0, 1.4, 2.2), Vector3(0.9, 2.8, 0.9), Color("#52684b"), "TreeMarker_West", true)
	_add_marker(Vector3(8.0, 1.8, 1.5), Vector3(0.8, 3.6, 0.8), Color("#52684b"), "TreeMarker_East", true)


func _build_player() -> void:
	player = PLAYER_SCENE.instantiate() as CharacterBody3D
	player.name = "Player"
	player.position = Vector3(0.0, 0.015, 0.0)
	add_child(player)


func _build_camera() -> void:
	camera = Camera3D.new()
	camera.name = "Camera"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 12.0
	camera.position = Vector3(0.0, 7.8, 10.0)
	camera.current = true
	add_child(camera)
	camera.look_at(Vector3(0.0, 2.5, 0.0), Vector3.UP)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "PrototypeHUD"
	add_child(layer)

	var label := Label.new()
	label.position = Vector2(24.0, 20.0)
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", Color("#f3e7c8"))
	label.text = "KIANDA  /  PROTÓTIPO 0.1\nWASD — mover em profundidade   |   ESPAÇO — saltar"
	layer.add_child(label)


func _add_marker(at: Vector3, size: Vector3, color: Color, node_name: String, blocking: bool = false) -> void:
	if blocking:
		var obstacle := StaticBody3D.new()
		obstacle.name = node_name
		obstacle.position = at
		var collision := CollisionShape3D.new()
		collision.name = "CollisionShape3D"
		var shape := BoxShape3D.new()
		shape.size = size
		collision.shape = shape
		obstacle.add_child(collision)
		obstacle.add_child(_make_box_marker(size, color, "Visual"))
		add_child(obstacle)
	else:
		var marker := _make_box_marker(size, color, node_name)
		marker.position = at
		add_child(marker)


func _make_box_marker(size: Vector3, color: Color, node_name: String) -> MeshInstance3D:
	var marker := MeshInstance3D.new()
	marker.name = node_name
	var box := BoxMesh.new()
	box.size = size
	marker.mesh = box
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	marker.material_override = material
	return marker
