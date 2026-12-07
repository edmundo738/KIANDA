extends Node3D
class_name KiandaCentralSquare

const PLAYER_SCENE: PackedScene = preload("res://scenes/actors/player/player.tscn")
const CAMERA_SCRIPT = preload("res://scripts/camera/training_camera.gd")

const PLASTER := Color("#d6c39e")
const OCHRE := Color("#b8865e")
const STONE := Color("#9c8b70")
const DARK_STONE := Color("#6f6250")
const WOOD := Color("#59402d")
const ROOF := Color("#69483a")
const EARTH := Color("#816348")
const GOLD := Color("#c39a55")
const RED := Color("#914d42")
const LEAF := Color("#506343")

var player: CharacterBody3D
var interactables: Array[Node3D] = []
var walkers: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
var prompt: Label
var toast: Label
var toast_left := 0.0

func _ready() -> void:
	rng.seed = 20261207
	_build_lighting()
	_build_floor()
	_build_square()
	_build_church()
	_build_fortress()
	_build_market()
	_build_houses()
	_build_trees()
	_build_npcs()
	_build_player_camera()
	_build_hud()
	_show("A praça está aberta. Explora o mercado e conhece os habitantes.", 5.0)

func _process(delta: float) -> void:
	for entry in walkers:
		var actor := entry["node"] as Node3D
		if not is_instance_valid(actor):
			continue
		var phase := float(entry["phase"]) + delta * float(entry["speed"])
		entry["phase"] = phase
		var origin: Vector3 = entry["origin"]
		var radius := float(entry["radius"])
		actor.position = origin + Vector3(cos(phase) * radius, 0.0, sin(phase * 0.7) * radius * 0.5)
		actor.rotation.y = -phase + PI * 0.5
	if toast_left > 0.0:
		toast_left = maxf(0.0, toast_left - delta)
		toast.visible = toast_left > 0.0
	var nearest := _nearest_npc()
	prompt.visible = nearest != null
	if nearest != null:
		prompt.text = str(nearest.get_meta("prompt", "E  FALAR"))

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and not event.is_echo():
		var target := _nearest_npc()
		if target != null:
			_talk(str(target.get_meta("id", "")))
			get_viewport().set_input_as_handled()

func _build_lighting() -> void:
	var world := WorldEnvironment.new()
	world.name = "WorldEnvironment"
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#354c5a")
	sky_mat.sky_horizon_color = Color("#dba16f")
	sky_mat.ground_bottom_color = Color("#34302a")
	sky_mat.ground_horizon_color = Color("#92714f")
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color("#c0a47e")
	env.fog_density = 0.0016
	env.glow_enabled = true
	env.glow_intensity = 0.34
	env.glow_bloom = 0.04
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-43.0, -31.0, 0.0)
	sun.light_color = Color("#ffd19b")
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	add_child(sun)

func _build_floor() -> void:
	var ground_body := StaticBody3D.new()
	ground_body.name = "TownGround"
	_collision(ground_body, Vector3(0, -0.25, 0), Vector3(82, 0.5, 78))
	add_child(ground_body)
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(82, 78)
	var floor := MeshInstance3D.new()
	floor.name = "EarthGround"
	floor.mesh = floor_mesh
	floor.position.y = 0.0 # align rendered ground with the top of TownGround collision
	floor.material_override = _mat(Color("#78634a"))
	add_child(floor)
	_box(self, "SouthRoad", Vector3(0, -0.03, 25), Vector3(7, 0.06, 24), EARTH)
	_box(self, "WestRoad", Vector3(-27, -0.03, 1), Vector3(22, 0.06, 4), EARTH)
	_box(self, "EastRoad", Vector3(27, -0.03, 1), Vector3(22, 0.06, 4), EARTH)

func _build_square() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in range(-9, 10):
		for x in range(-11, 12):
			var origin := Vector3(float(x) * 1.15, 0.025, float(z) * 1.15)
			var a := origin
			var b := origin + Vector3(1.1, 0, 0)
			var c := origin + Vector3(0, 0, 1.1)
			var d := origin + Vector3(1.1, 0, 1.1)
			var tint := Color("#9a8b73")
			match rng.randi_range(0, 3):
				1: tint = Color("#ad9b7d")
				2: tint = Color("#887a65")
				3: tint = Color("#b5a488")
			for vertex in [a, c, b, b, c, d]:
				tool.set_color(tint)
				tool.add_vertex(vertex)
	tool.generate_normals()
	var paving := MeshInstance3D.new()
	paving.name = "CentralPaving"
	paving.mesh = tool.commit()
	var paving_material := StandardMaterial3D.new()
	paving_material.vertex_color_use_as_albedo = true
	paving_material.roughness = 1.0
	paving.material_override = paving_material
	add_child(paving)
	for side in [-1.0, 1.0]:
		_box(self, "SquareKerb", Vector3(0, 0.1, side * 10.7), Vector3(26, 0.18, 0.28), DARK_STONE)
		_box(self, "SquareKerb", Vector3(side * 12.85, 0.1, 0), Vector3(0.28, 0.18, 21.4), DARK_STONE)
	var well := StaticBody3D.new()
	well.name = "CentralWell"
	_collision(well, Vector3(0, 0.45, 0), Vector3(3.2, 0.9, 3.2))
	_cylinder(well, "StoneWell", Vector3(0, 0.22, 0), 1.65, 1.48, 0.44, DARK_STONE, 10)
	_cylinder(well, "WellRim", Vector3(0, 0.62, 0), 1.5, 1.5, 0.35, STONE, 10)
	_cylinder(well, "Water", Vector3(0, 0.59, 0), 1.22, 1.22, 0.08, Color("#456b70"), 12)
	add_child(well)
	for side in [-1.0, 1.0]:
		_box(self, "SquareBench", Vector3(side * 8.5, 0.62, 0), Vector3(2.6, 0.28, 0.72), WOOD)
		_cylinder(self, "LampPost", Vector3(side * 7, 2, -8.7), 0.1, 0.08, 4, WOOD, 7)
		_box(self, "Lamp", Vector3(side * 7, 4, -8.7), Vector3(0.55, 0.6, 0.55), GOLD)

func _build_church() -> void:
	var church := StaticBody3D.new()
	church.name = "OldChurch"
	church.position = Vector3(-2, 0, -19)
	_collision(church, Vector3(0, 2.8, 0), Vector3(11, 5.6, 8.8))
	_box(church, "StoneBase", Vector3(0, 0.28, 0), Vector3(11.5, 0.56, 9.2), DARK_STONE)
	_box(church, "LimewashedNave", Vector3(0, 3, 0), Vector3(11, 5.25, 8.8), PLASTER)
	_box(church, "MainDoor", Vector3(0, 1.5, 4.48), Vector3(1.7, 2.95, 0.14), WOOD)
	for side in [-1.0, 1.0]:
		_box(church, "Window", Vector3(side * 3.15, 3.05, 4.5), Vector3(1.05, 1.55, 0.12), Color("#393a35"))
		_box(church, "Pilaster", Vector3(side * 4.95, 3, 4.55), Vector3(0.28, 5, 0.3), STONE)
	_box(church, "RoofLeft", Vector3(-2.45, 6, 0), Vector3(5.65, 0.4, 9.5), ROOF, Vector3(0, 0, -24))
	_box(church, "RoofRight", Vector3(2.45, 6, 0), Vector3(5.65, 0.4, 9.5), ROOF, Vector3(0, 0, 24))
	_box(church, "RoofRidge", Vector3(0, 7.15, 0), Vector3(0.32, 0.3, 9.7), WOOD)
	_box(church, "BellTower", Vector3(3.8, 4, 2.45), Vector3(2.25, 7.7, 2.4), OCHRE)
	_box(church, "BellOpening", Vector3(3.8, 6.65, 3.68), Vector3(0.86, 1.3, 0.08), Color("#3b342c"))
	_cylinder(church, "TowerCap", Vector3(3.8, 8.65, 2.45), 1.35, 0.12, 1.55, ROOF, 5)
	_box(church, "Cross", Vector3(3.8, 9.65, 2.45), Vector3(0.12, 0.9, 0.12), WOOD)
	add_child(church)
	for i in range(3):
		_box(self, "ChurchStep", Vector3(-2, 0.18 + float(i) * 0.16, -13 + float(i) * 0.7), Vector3(4.2, 0.36, 0.78), STONE)

func _build_fortress() -> void:
	var fort := StaticBody3D.new()
	fort.name = "OldFortress"
	fort.position = Vector3(25, 0, -20)
	_box(fort, "FortressTerrace", Vector3(0, 0.95, 0), Vector3(19, 1.9, 14), DARK_STONE)
	_collision(fort, Vector3(0, 0.95, 0), Vector3(19, 1.9, 14))
	_wall(fort, Vector3(-5.1, 4.1, 6.25), Vector3(8.6, 4.4, 1.1))
	_wall(fort, Vector3(5.1, 4.1, 6.25), Vector3(8.6, 4.4, 1.1))
	_wall(fort, Vector3(0, 4.1, -6.25), Vector3(18.2, 4.4, 1.1))
	_wall(fort, Vector3(-9, 4.1, 0), Vector3(1.1, 4.4, 12.5))
	_wall(fort, Vector3(9, 4.1, 0), Vector3(1.1, 4.4, 12.5))
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			_cylinder(fort, "Bastion", Vector3(x * 8.7, 4.25, z * 5.7), 1.8, 1.35, 4.7, STONE, 8)
	_box(fort, "Gate", Vector3(0, 3.55, 6.85), Vector3(3.55, 3.4, 0.24), WOOD)
	_box(fort, "GateLintel", Vector3(0, 6.25, 6.65), Vector3(4.25, 0.45, 1), STONE)
	add_child(fort)
	for i in range(6):
		_box(self, "FortressStair", Vector3(25, 0.22 + float(i) * 0.34, -8 - float(i) * 0.95), Vector3(5, 0.44, 1.05), DARK_STONE)

func _build_market() -> void:
	_stall("SpiceMarket", Vector3(-13.8, 0, -3.5), RED, "ESPECIARIAS")
	_stall("TextileMarket", Vector3(-13.8, 0, 2.2), GOLD, "TECIDOS")
	_stall("PotteryMarket", Vector3(13.8, 0, 4.2), Color("#536d72"), "CERÂMICA")
	_stall("FoodMarket", Vector3(13.8, 0, -2), Color("#8e6848"), "ALIMENTOS")

func _stall(title: String, origin: Vector3, cloth: Color, sign_text: String) -> void:
	var stall := StaticBody3D.new()
	stall.name = title
	stall.position = origin
	_collision(stall, Vector3(0, 0.52, 0), Vector3(3.2, 1.05, 1.35))
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			_cylinder(stall, "TimberPost", Vector3(x * 1.45, 1.55, z * 1.05), 0.09, 0.07, 3.1, WOOD, 6)
	_box(stall, "Counter", Vector3(0, 0.85, 0), Vector3(3.25, 0.34, 1.3), WOOD)
	_box(stall, "Canopy", Vector3(0, 3.1, 0), Vector3(3.6, 0.16, 2.7), cloth)
	stall.add_child(_label(sign_text, Vector3(0, 2.55, 1.2)))
	for i in range(4):
		var x := -1.15 + float(i) * 0.76
		_cylinder(stall, "Basket", Vector3(x, 1.45, -0.08), 0.31, 0.26, 0.45, Color("#947044"), 7)
		var fruit_color := Color("#bd7041") if i % 2 == 0 else Color("#8c9c50")
		_sphere(stall, "Fruit", Vector3(x, 1.76, -0.08), Vector3(0.19, 0.15, 0.19), fruit_color)
	add_child(stall)

func _build_houses() -> void:
	_house("MerchantHouse", Vector3(-26, 0, 8), Vector3(8, 5.3, 7), Color("#d3b78c"))
	_house("EastStreetHouse", Vector3(26, 0, 9), Vector3(8, 5.5, 7.5), Color("#c9a27c"))
	_house("WestStreetHouse", Vector3(-26, 0, -10), Vector3(7.5, 5, 7), Color("#d8c8a7"))
	_hut("AdobeCompound", Vector3(-31, 0, 20))
	_hut("ThatchedCompound", Vector3(31, 0, 20))

func _house(title: String, origin: Vector3, size: Vector3, wall: Color) -> void:
	var house := StaticBody3D.new()
	house.name = title
	house.position = origin
	_collision(house, Vector3(0, size.y * 0.5, 0), size)
	_box(house, "PlasteredFacade", Vector3(0, size.y * 0.5, 0), size, wall)
	_box(house, "StonePlinth", Vector3(0, 0.28, 0), Vector3(size.x + 0.3, 0.56, size.z + 0.3), DARK_STONE)
	_box(house, "WoodenDoor", Vector3(0, 1.3, size.z * 0.5 + 0.07), Vector3(1.35, 2.45, 0.13), WOOD)
	for side in [-1.0, 1.0]:
		_box(house, "Window", Vector3(side * size.x * 0.29, 2.55, size.z * 0.5 + 0.08), Vector3(0.95, 1.1, 0.12), Color("#3d3c36"))
	_box(house, "RoofLeft", Vector3(-size.x * 0.24, size.y + 0.48, 0), Vector3(size.x * 0.55, 0.35, size.z + 0.65), ROOF, Vector3(0, 0, -22))
	_box(house, "RoofRight", Vector3(size.x * 0.24, size.y + 0.48, 0), Vector3(size.x * 0.55, 0.35, size.z + 0.65), ROOF, Vector3(0, 0, 22))
	_box(house, "VerandaBeam", Vector3(0, 3, size.z * 0.5 + 1.25), Vector3(size.x * 0.72, 0.18, 0.2), WOOD)
	add_child(house)

func _hut(title: String, origin: Vector3) -> void:
	var hut := StaticBody3D.new()
	hut.name = title
	hut.position = origin
	_collision(hut, Vector3(0, 1.1, 0), Vector3(4.3, 2.2, 4.1))
	_box(hut, "AdobeWalls", Vector3(0, 1.1, 0), Vector3(4.2, 2.2, 4), Color("#a66f48"))
	_box(hut, "DarkDoorway", Vector3(0, 0.85, 2.04), Vector3(0.95, 1.7, 0.08), Color("#38291f"))
	_cylinder(hut, "ThatchedRoof", Vector3(0, 2.65, 0), 2.8, 0.15, 1.65, Color("#65503a"), 8)
	add_child(hut)

func _build_trees() -> void:
	_tree(Vector3(-19, 0, 14), true, 1.0)
	_tree(Vector3(19, 0, 15), true, 0.88)
	_tree(Vector3(-35, 0, 4), false, 1.1)
	_tree(Vector3(35, 0, 3), false, 1.0)
	_tree(Vector3(4, 0, -32), false, 1.15)

func _tree(at: Vector3, baobab: bool, size: float) -> void:
	var tree := StaticBody3D.new()
	tree.name = "Baobab" if baobab else "Acacia"
	tree.position = at
	var height := 4.0 if baobab else 3.6
	_collision(tree, Vector3(0, height * 0.5 * size, 0), Vector3(0.8, height, 0.8) * size)
	var bottom := 0.8 * size if baobab else 0.23 * size
	var top := 0.6 * size if baobab else 0.16 * size
	_cylinder(tree, "Trunk", Vector3(0, height * 0.5, 0) * size, bottom, top, height * size, Color("#68513c"), 7)
	var canopy := Vector3(2.2, 0.9, 1.8) * size if baobab else Vector3(2.8, 0.5, 1.6) * size
	_sphere(tree, "Canopy", Vector3(0, 4.7 if baobab else 3.9, 0) * size, canopy, LEAF)
	add_child(tree)

func _build_npcs() -> void:
	_person("TextileMerchant", Vector3(-13.8, 0, 4.1), Color("#70423e"), GOLD, "Vendedora", "market_vendor")
	_person("SpiceSeller", Vector3(-13.8, 0, -1.5), Color("#4f6758"), Color("#be8e53"), "Mercador", "spice_vendor")
	_person("Potter", Vector3(13.8, 0, 6.2), Color("#87583f"), Color("#b8a17b"), "Oleiro", "potter")
	_person("ChurchKeeper", Vector3(-8, 0, -11.6), Color("#72624f"), GOLD, "Zelador", "church_keeper")
	_person("FortressGuard", Vector3(17.5, 0, -5.8), Color("#4a5149"), GOLD, "Guarda", "fortress_guard")
	_person("PedestrianA", Vector3(-5, 0, 7.5), Color("#8f5941"), Color("#b98955"), "Habitante", "", true, 1.9, 0.55)
	_person("PedestrianB", Vector3(5, 0, 6.8), Color("#536a5a"), Color("#c08a4d"), "Habitante", "", true, 1.5, 0.43)
	_person("PedestrianC", Vector3(-4, 0, -5.5), Color("#8c754c"), Color("#6d5141"), "Habitante", "", true, 1.25, 0.38)
	_person("PedestrianD", Vector3(6, 0, -4.5), Color("#704b63"), Color("#c99d61"), "Habitante", "", true, 1.4, 0.47)

func _person(title: String, at: Vector3, clothing: Color, wrap: Color, role: String, id: String, moving: bool = false, radius: float = 0.0, speed: float = 0.0) -> void:
	var person := Node3D.new()
	person.name = title
	person.position = at
	_cylinder(person, "Robe", Vector3(0, 0.82, 0), 0.4, 0.25, 1.25, clothing, 7)
	_sphere(person, "Head", Vector3(0, 1.65, 0), Vector3(0.23, 0.28, 0.23), Color("#684535"))
	_box(person, "HeadWrap", Vector3(0, 1.86, 0), Vector3(0.52, 0.15, 0.48), wrap)
	if not moving:
		var body := StaticBody3D.new()
		var shape := CapsuleShape3D.new()
		shape.radius = 0.28
		shape.height = 1.7
		var collision := CollisionShape3D.new()
		collision.shape = shape
		collision.position.y = 0.85
		body.add_child(collision)
		person.add_child(body)
	add_child(person)
	if not id.is_empty():
		person.set_meta("id", id)
		person.set_meta("prompt", "E  FALAR COM " + role.to_upper())
		interactables.append(person)
	if moving:
		walkers.append({"node": person, "origin": at, "radius": radius, "speed": speed, "phase": rng.randf_range(0.0, TAU)})

func _build_player_camera() -> void:
	player = PLAYER_SCENE.instantiate() as CharacterBody3D
	player.name = "Player"
	player.position = Vector3(0, 0.03, 14)
	add_child(player)
	var camera := CAMERA_SCRIPT.new() as Camera3D
	camera.name = "Camera"
	camera.far = 120.0
	camera.current = true
	add_child(camera)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "TownHUD"
	add_child(layer)
	var title := Label.new()
	title.position = Vector2(26, 22)
	title.text = "KIANDA  /  PRAÇA CENTRAL"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color("#f2dfbd"))
	layer.add_child(title)
	var subtitle := Label.new()
	subtitle.position = Vector2(28, 52)
	subtitle.text = "MERCADO VELHO  ·  CIDADE DA ENSEADA"
	subtitle.add_theme_font_size_override("font_size", 12)
	subtitle.add_theme_color_override("font_color", Color("#c2a77c"))
	layer.add_child(subtitle)
	prompt = Label.new()
	prompt.position = Vector2(420, 680)
	prompt.custom_minimum_size = Vector2(600, 32)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_font_size_override("font_size", 16)
	prompt.add_theme_color_override("font_color", Color("#f0cf8d"))
	prompt.visible = false
	layer.add_child(prompt)
	toast = Label.new()
	toast.position = Vector2(320, 625)
	toast.custom_minimum_size = Vector2(800, 44)
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.add_theme_font_size_override("font_size", 15)
	toast.add_theme_color_override("font_color", Color("#f2e5c6"))
	toast.visible = false
	layer.add_child(toast)

func _nearest_npc() -> Node3D:
	if not is_instance_valid(player):
		return null
	var result: Node3D
	var nearest_distance := 3.8
	for candidate in interactables:
		if not is_instance_valid(candidate):
			continue
		var distance := player.global_position.distance_to(candidate.global_position)
		if distance < nearest_distance:
			result = candidate
			nearest_distance = distance
	return result

func _talk(id: String) -> void:
	match id:
		"market_vendor": _show("Vendedora: Tecidos, cestos e notícias chegam pelas rotas do interior.", 4.0)
		"spice_vendor": _show("Mercador: As especiarias viajam de longe. Cada saco traz uma história.", 4.0)
		"potter": _show("Oleiro: A argila desta região guarda a memória das mãos que a trabalham.", 4.0)
		"church_keeper": _show("Zelador: A praça e a igreja mudaram com o tempo. As pedras lembram-se de tudo.", 4.0)
		"fortress_guard": _show("Guarda: A fortaleza vigia a cidade e o caminho até à enseada.", 4.0)

func _show(message: String, duration: float) -> void:
	if not is_instance_valid(toast):
		return
	toast.text = message
	toast.visible = true
	toast_left = duration

func _wall(parent: Node3D, at: Vector3, size: Vector3) -> void:
	_box(parent, "FortWall", at, size, OCHRE)
	_collision(parent, at, size)

func _collision(parent: Node3D, at: Vector3, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var node := CollisionShape3D.new()
	node.shape = shape
	node.position = at
	parent.add_child(node)

func _box(parent: Node3D, title: String, at: Vector3, size: Vector3, color: Color, rotation: Vector3 = Vector3.ZERO) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.name = title
	instance.mesh = mesh
	instance.position = at
	instance.rotation_degrees = rotation
	instance.material_override = _mat(color)
	parent.add_child(instance)

func _cylinder(parent: Node3D, title: String, at: Vector3, bottom: float, top: float, height: float, color: Color, sides: int = 8) -> void:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = height
	mesh.radial_segments = sides
	var instance := MeshInstance3D.new()
	instance.name = title
	instance.mesh = mesh
	instance.position = at
	instance.material_override = _mat(color)
	parent.add_child(instance)

func _sphere(parent: Node3D, title: String, at: Vector3, dimensions: Vector3, color: Color) -> void:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 8
	mesh.rings = 5
	var instance := MeshInstance3D.new()
	instance.name = title
	instance.mesh = mesh
	instance.position = at
	instance.scale = dimensions
	instance.material_override = _mat(color)
	parent.add_child(instance)

func _mat(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.94
	return material

func _label(text_value: String, at: Vector3) -> Label3D:
	var label := Label3D.new()
	label.text = text_value
	label.position = at
	label.font_size = 18
	label.pixel_size = 0.008
	label.modulate = Color("#f2dfbd")
	label.outline_size = 5
	label.outline_modulate = Color("#31281e")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	return label
