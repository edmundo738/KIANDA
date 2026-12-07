extends Node3D
class_name KiandaTrainingGround

const PLAYER_SCENE: PackedScene = preload("res://scenes/actors/player/player.tscn")
const DUMMY_SCENE: PackedScene = preload("res://scenes/actors/training_dummy.tscn")
const CAMERA_SCRIPT = preload("res://scripts/camera/training_camera.gd")
const HUD_SCRIPT = preload("res://scripts/ui/training_hud.gd")
const INTERACTABLE_SCRIPT = preload("res://scripts/training/training_interactable.gd")
const Direction8 = preload("res://scripts/characters/direction8.gd")

const TASKS := ["soba", "spear", "spirit", "dodge", "altar"]
const TASK_LABELS := {
	"soba": "Falar com Soba Muanza",
	"spear": "Acertar o boneco com a lança",
	"spirit": "Libertar um Pulso Espiritual",
	"dodge": "Treinar uma esquiva",
	"altar": "Despertar o Altar de Kianda",
}

var player: CharacterBody3D
var camera: KiandaTrainingCamera
var hud: KiandaTrainingHUD
var dummy: TrainingDummy
var gate_body: StaticBody3D
var gate_mesh: MeshInstance3D
var gate_label: Label3D
var _task_state: Dictionary = {}
var _entered_valley := false
var _fire_clock := 0.0
var _fire_light: OmniLight3D
var _region_label: String = "MBANZA NGOLA"
var _last_safe_position := Vector3.ZERO
var _respawn_lock := 0.0


func _ready() -> void:
	for task_id in TASKS:
		_task_state[task_id] = false
	_build_environment()
	_build_terrain()
	_build_river_and_bridge()
	_build_settlement()
	_build_campfire()
	_build_altar()
	_build_training_gate()
	_build_dummy()
	_build_player_and_camera()
	_build_valley_trigger()
	_build_hud()
	_connect_gameplay()
	hud.notify("Bem-vindo ao campo de treino. Fala com Soba Muanza.", 4.0)


func _physics_process(delta: float) -> void:
	_respawn_lock = maxf(0.0, _respawn_lock - delta)
	if not is_instance_valid(player):
		return
	var out_of_bounds := player.global_position.y < -4.0 or absf(player.global_position.x) > 38.0 or absf(player.global_position.z) > 38.0
	if out_of_bounds and _respawn_lock <= 0.0:
		_respawn_player()
	elif player.is_on_floor() and player.global_position.y > -1.0:
		_last_safe_position = player.global_position


func _respawn_player() -> void:
	player.global_position = _last_safe_position
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	_respawn_lock = 0.75
	if is_instance_valid(hud):
		hud.notify("Caíste fora do caminho. Regressaste ao último ponto seguro.", 3.0)


func _process(delta: float) -> void:
	_fire_clock += delta
	if is_instance_valid(_fire_light):
		_fire_light.light_energy = 1.9 + 0.28 * sin(_fire_clock * 7.1) + 0.16 * sin(_fire_clock * 13.7)
	if is_instance_valid(hud) and is_instance_valid(camera):
		hud.set_camera_mode(camera.camera_label)
		var nearest := _nearest_interactable()
		hud.set_prompt(nearest.prompt_text if nearest != null else "")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and not event.is_echo():
		var nearest := _nearest_interactable()
		if nearest != null:
			nearest.interact(self)
			get_viewport().set_input_as_handled()


func handle_interaction(interaction_id: String) -> void:
	match interaction_id:
		"soba":
			if not _task_state["soba"]:
				_complete_task("soba")
				hud.notify("SOBA MUANZA: Aprende o ritmo do lugar. Controla o espaço; não lutes às cegas.", 4.6)
			else:
				hud.notify("SOBA MUANZA: Lança, pulso e esquiva. Quando estiveres pronto, desperta o altar.", 3.4)
		"fire":
			(player.get_node("CombatController") as KiandaPlayerCombat).restore_all()
		"altar":
			if _all_training_tasks_complete():
				_complete_task("altar")
				_open_training_gate()
				hud.notify("O altar responde. A ponte para o Vale do Kwanza está livre.", 4.0)
			else:
				hud.notify("O altar ainda está adormecido. Completa primeiro os exercícios do Soba.", 3.2)


func _build_environment() -> void:
	var world := WorldEnvironment.new()
	world.name = "WorldEnvironment"
	var environment := Environment.new()
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("#496b69")
	sky_material.sky_horizon_color = Color("#dfaa70")
	sky_material.ground_bottom_color = Color("#29392f")
	sky_material.ground_horizon_color = Color("#8d7250")
	sky_material.sun_angle_max = 18.0
	sky_material.use_debanding = true
	sky.sky_material = sky_material
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.78
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = true
	environment.glow_intensity = 0.65
	environment.glow_bloom = 0.075
	environment.fog_enabled = true
	environment.fog_light_color = Color("#bda37b")
	environment.fog_density = 0.0016
	world.environment = environment
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.name = "LateAfternoonSun"
	sun.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
	sun.light_color = Color("#ffd69b")
	sun.light_energy = 1.55
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 82.0
	add_child(sun)

	var fill := OmniLight3D.new()
	fill.name = "CourtyardWarmFill"
	fill.position = Vector3(-5.0, 5.5, 5.0)
	fill.light_color = Color("#d3a967")
	fill.light_energy = 0.35
	fill.omni_range = 17.0
	fill.shadow_enabled = false
	add_child(fill)


func _build_terrain() -> void:
	var surface_tool := SurfaceTool.new()
	surface_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var width := 40.0
	var depth := 42.0
	var cells_x := 40
	var cells_z := 42
	var step_x := width / float(cells_x)
	var step_z := depth / float(cells_z)
	for iz in range(cells_z):
		for ix in range(cells_x):
			var x0 := -width * 0.5 + float(ix) * step_x
			var x1 := x0 + step_x
			var z0 := -24.0 + float(iz) * step_z
			var z1 := z0 + step_z
			var p00 := Vector3(x0, _terrain_height(x0, z0), z0)
			var p10 := Vector3(x1, _terrain_height(x1, z0), z0)
			var p01 := Vector3(x0, _terrain_height(x0, z1), z1)
			var p11 := Vector3(x1, _terrain_height(x1, z1), z1)
			_add_terrain_triangle(surface_tool, p00, p01, p10)
			_add_terrain_triangle(surface_tool, p10, p01, p11)
		# Smooth normals across generated faces and retain the vertex palette.
	var terrain_mesh := surface_tool.commit()
	terrain_mesh.surface_set_material(0, _terrain_material())

	var terrain_body := StaticBody3D.new()
	terrain_body.name = "SculptedTrainingTerrain"
	var terrain_visual := MeshInstance3D.new()
	terrain_visual.name = "TerracedGround"
	terrain_visual.mesh = terrain_mesh
	terrain_visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	terrain_body.add_child(terrain_visual)
	add_child(terrain_body)

	# Reliable walkable courtyard apron; the sculpted mesh remains visual and extends into the hills.
	var courtyard_floor := StaticBody3D.new()
	courtyard_floor.name = "CourtyardWalkableApron"
	var floor_collision := CollisionShape3D.new()
	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(19.0, 0.24, 17.0)
	floor_collision.shape = floor_shape
	floor_collision.position = Vector3(0.0, -0.12, 1.0)
	courtyard_floor.add_child(floor_collision)
	add_child(courtyard_floor)

	# Warm dirt path guides the eye from the courtyard toward the river crossing.
	for i in range(12):
		var z := 3.5 - float(i) * 0.88
		var path_piece := MeshInstance3D.new()
		var path_mesh := BoxMesh.new()
		path_mesh.size = Vector3(2.45, 0.035, 0.92)
		path_piece.mesh = path_mesh
		path_piece.position = Vector3(0.0, _terrain_height(0.0, z) + 0.035, z)
		var path_material := _material(Color("#9a7750"), 0.96)
		path_piece.material_override = path_material
		add_child(path_piece)


func _add_terrain_triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	for point in [a, b, c]:
		tool.set_color(_terrain_color(point))
		tool.set_uv(Vector2(point.x * 0.18, point.z * 0.18))
		tool.add_vertex(point)


func _terrain_height(x: float, z: float) -> float:
	var edge := maxf(absf(x) / 19.0, absf(z + 2.0) / 22.0)
	var ridge := clampf((edge - 0.34) / 0.66, 0.0, 1.0)
	var broad_hills := ridge * (0.85 + 0.45 * sin(x * 0.23 + z * 0.08) * cos(z * 0.17))
	var roughness := 0.18 * sin(x * 0.62) * cos(z * 0.48)
	var courtyard_flatten := 1.0 - clampf(maxf(absf(x) / 8.0, absf(z - 1.0) / 8.5), 0.0, 1.0)
	var hill_height := (broad_hills + roughness) * (1.0 - courtyard_flatten)
	var river_cut := 0.95 * exp(-pow((z + 10.0) / 2.15, 2.0)) * (1.0 - clampf(absf(x) / 21.0, 0.0, 1.0) * 0.45)
	return hill_height - river_cut


func _terrain_color(point: Vector3) -> Color:
	var grass := Color("#64784d")
	var sunlit_grass := Color("#889060")
	var earth := Color("#9c7951")
	var path_amount := exp(-pow(point.x / 2.0, 2.0)) * (1.0 - clampf(absf(point.z + 2.0) / 12.0, 0.0, 1.0))
	var color := grass.lerp(sunlit_grass, clampf(point.y * 0.18, 0.0, 0.35))
	color = color.lerp(earth, path_amount * 0.64)
	if point.y > 0.9:
		color = color.lerp(Color("#7a684d"), 0.35)
	return color


func _terrain_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.98
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


func _build_river_and_bridge() -> void:
	var water := MeshInstance3D.new()
	water.name = "KwanzaRiver"
	var water_mesh := PlaneMesh.new()
	water_mesh.size = Vector2(40.0, 3.8)
	water.mesh = water_mesh
	water.position = Vector3(0.0, -0.49, -10.0)
	var water_shader := load("res://art/shaders/river_water.gdshader") as Shader
	var water_material := ShaderMaterial.new()
	water_material.shader = water_shader
	water.material_override = water_material
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)

	# Stone banks and reeds make the channel read as part of the landscape.
	for side in [-1.0, 1.0]:
		for i in range(11):
			var x := -15.0 + float(i) * 3.0
			if absf(x) < 2.4:
				continue
			var stone := MeshInstance3D.new()
			var stone_mesh := SphereMesh.new()
			stone_mesh.radial_segments = 7
			stone_mesh.rings = 4
			stone_mesh.radius = 1.0
			stone.mesh = stone_mesh
			stone.scale = Vector3(0.55 + fmod(float(i) * 0.23, 0.35), 0.24, 0.35)
			stone.position = Vector3(x, _terrain_height(x, -10.0) + 0.14, -10.0 + side * 2.25)
			stone.material_override = _material(Color("#72644f"), 0.95)
			add_child(stone)

	var bridge := StaticBody3D.new()
	bridge.name = "MulembaBridge"
	add_child(bridge)
	var far_bank_walkable := StaticBody3D.new()
	far_bank_walkable.name = "FarBankWalkable"
	var far_bank_shape := CollisionShape3D.new()
	var far_bank_box := BoxShape3D.new()
	far_bank_box.size = Vector3(34.0, 0.3, 8.0)
	far_bank_shape.shape = far_bank_box
	far_bank_shape.position = Vector3(0.0, -0.05, -17.2)
	far_bank_walkable.add_child(far_bank_shape)
	add_child(far_bank_walkable)
	for i in range(13):
		var z := -12.8 + float(i) * 0.47
		var plank_body := StaticBody3D.new()
		plank_body.position = Vector3(0.0, 0.22, z)
		var plank_shape := CollisionShape3D.new()
		var plank_box := BoxShape3D.new()
		plank_box.size = Vector3(2.55, 0.16, 0.44)
		plank_shape.shape = plank_box
		plank_body.add_child(plank_shape)
		bridge.add_child(plank_body)
		_add_box(plank_body, Vector3.ZERO, plank_box.size, Color("#8d6038" if i % 2 == 0 else "#a87845"), "DeckPlank")

	for side in [-1.0, 1.0]:
		_add_cylinder(bridge, Vector3(side * 1.23, 0.68, -9.8), 0.10, 0.10, 4.8, Color("#593e2b"), 7)
		_add_cylinder(bridge, Vector3(side * 1.23, 0.68, -7.5), 0.10, 0.10, 4.8, Color("#593e2b"), 7)
		for i in range(5):
			_add_cylinder(bridge, Vector3(side * 1.23, 0.68, -12.0 + float(i) * 1.1), 0.09, 0.09, 0.84, Color("#704d31"), 7)
		_add_box(bridge, Vector3(side * 1.23, 1.08, -9.8), Vector3(0.16, 0.16, 4.8), Color("#795435"), "BridgeHandrail")
	for x in [-0.86, 0.86]:
		_add_cylinder(bridge, Vector3(x, -0.45, -9.9), 0.24, 0.18, 1.65, Color("#76624a"), 7)

	var valley_label := Label3D.new()
	valley_label.name = "ValleyNameplate"
	valley_label.text = "VALE DO KWANZA"
	valley_label.position = Vector3(0.0, 3.6, -18.0)
	valley_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	valley_label.font_size = 52
	valley_label.pixel_size = 0.009
	valley_label.modulate = Color("#e7c788")
	valley_label.outline_size = 8
	valley_label.outline_modulate = Color("#2b3930")
	add_child(valley_label)


func _build_settlement() -> void:
	_build_hut(Vector3(-8.0, _terrain_height(-8.0, 4.4), 4.4), 1.0, "Cubata do Soba")
	_build_hut(Vector3(8.5, _terrain_height(8.5, 5.6), 5.6), 0.82, "Cubata")
	_build_baobab(Vector3(-13.0, _terrain_height(-13.0, 5.0), 5.0), 1.0)
	_build_baobab(Vector3(13.0, _terrain_height(13.0, 7.0), 7.0), 0.82)
	_build_acacia(Vector3(10.5, _terrain_height(10.5, -2.2), -2.2), 1.0)
	_build_acacia(Vector3(-11.0, _terrain_height(-11.0, -4.5), -4.5), 0.9)
	_build_rocks()
	_build_soba()

	var place_label := Label3D.new()
	place_label.name = "MbanzaNameplate"
	place_label.text = "MBANZA NGOLA"
	place_label.position = Vector3(0.0, 0.14, 7.6)
	place_label.rotation_degrees.x = -90.0
	place_label.font_size = 48
	place_label.pixel_size = 0.012
	place_label.modulate = Color("#dfbc7b")
	place_label.outline_size = 7
	place_label.outline_modulate = Color("#45402e")
	add_child(place_label)


func _build_hut(origin: Vector3, scale_factor: float, hut_name: String) -> void:
	var hut := StaticBody3D.new()
	hut.name = hut_name.replace(" ", "")
	hut.position = origin
	var wall_box := BoxShape3D.new()
	wall_box.size = Vector3(3.2, 2.45, 3.0) * scale_factor
	var wall_collision := CollisionShape3D.new()
	wall_collision.shape = wall_box
	wall_collision.position.y = 1.18 * scale_factor
	hut.add_child(wall_collision)
	_add_box(hut, Vector3(0.0, 1.18, 0.0) * scale_factor, Vector3(3.05, 2.3, 2.85) * scale_factor, Color("#96663f"), "ClayWalls")
	var roof := CylinderMesh.new()
	roof.top_radius = 0.1 * scale_factor
	roof.bottom_radius = 2.0 * scale_factor
	roof.height = 1.35 * scale_factor
	roof.radial_segments = 8
	var roof_mesh := MeshInstance3D.new()
	roof_mesh.name = "ThatchedRoof"
	roof_mesh.mesh = roof
	roof_mesh.position = Vector3(0.0, 2.85, 0.0) * scale_factor
	roof_mesh.material_override = _material(Color("#675039"), 1.0)
	hut.add_child(roof_mesh)
	_add_box(hut, Vector3(0.0, 0.78, 1.44) * scale_factor, Vector3(0.78, 1.45, 0.08) * scale_factor, Color("#3c2b22"), "Doorway")
	_add_box(hut, Vector3(-0.88, 1.25, 1.47) * scale_factor, Vector3(0.06, 2.05, 0.09) * scale_factor, Color("#d0a766"), "DoorFrame")
	_add_box(hut, Vector3(0.88, 1.25, 1.47) * scale_factor, Vector3(0.06, 2.05, 0.09) * scale_factor, Color("#d0a766"), "DoorFrame")
	add_child(hut)


func _build_baobab(origin: Vector3, size: float) -> void:
	var tree := StaticBody3D.new()
	tree.name = "Baobab"
	tree.position = origin
	var collision := CollisionShape3D.new()
	var trunk_shape := CylinderShape3D.new()
	trunk_shape.radius = 0.8 * size
	trunk_shape.height = 3.5 * size
	collision.shape = trunk_shape
	collision.position.y = 1.75 * size
	tree.add_child(collision)
	_add_cylinder(tree, Vector3(0.0, 1.85, 0.0) * size, 0.85 * size, 0.68 * size, 3.7 * size, Color("#65503a"), 8)
	for side in [-1.0, 1.0]:
		_add_cylinder(tree, Vector3(side * 0.88, 3.48, 0.0) * size, 0.26 * size, 0.11 * size, 2.0 * size, Color("#654c37"), 7, Vector3(0, 0, side * -28.0))
	var crown := SphereMesh.new()
	crown.radius = 1.0
	crown.height = 2.0
	crown.radial_segments = 9
	crown.rings = 5
	for offset in [Vector3(0.0, 5.1, 0.0), Vector3(-1.0, 4.72, 0.0), Vector3(1.0, 4.75, 0.2)]:
		var canopy := MeshInstance3D.new()
		canopy.mesh = crown
		canopy.position = offset * size
		canopy.scale = Vector3(1.75, 0.82, 1.65) * size
		canopy.material_override = _material(Color("#5b7044"), 0.95)
		tree.add_child(canopy)
	add_child(tree)


func _build_acacia(origin: Vector3, size: float) -> void:
	var tree := StaticBody3D.new()
	tree.name = "Acacia"
	tree.position = origin
	var collision := CollisionShape3D.new()
	var trunk_shape := CylinderShape3D.new()
	trunk_shape.radius = 0.22 * size
	trunk_shape.height = 3.2 * size
	collision.shape = trunk_shape
	collision.position.y = 1.6 * size
	tree.add_child(collision)
	_add_cylinder(tree, Vector3(0.0, 1.6, 0.0) * size, 0.27 * size, 0.17 * size, 3.25 * size, Color("#60452f"), 7)
	_add_cylinder(tree, Vector3(-0.8, 3.1, 0.0) * size, 0.13 * size, 0.08 * size, 1.7 * size, Color("#60452f"), 6, Vector3(0, 0, -55.0))
	_add_cylinder(tree, Vector3(0.8, 3.1, 0.0) * size, 0.13 * size, 0.08 * size, 1.7 * size, Color("#60452f"), 6, Vector3(0, 0, 55.0))
	var canopy := SphereMesh.new()
	canopy.radius = 1.0
	canopy.height = 2.0
	canopy.radial_segments = 10
	canopy.rings = 5
	for offset in [Vector3(0.0, 4.2, 0.0), Vector3(-1.5, 4.0, 0.1), Vector3(1.45, 4.06, -0.15)]:
		var leaf_crown := MeshInstance3D.new()
		leaf_crown.mesh = canopy
		leaf_crown.position = offset * size
		leaf_crown.scale = Vector3(1.75, 0.43, 1.28) * size
		leaf_crown.material_override = _material(Color("#526b42"), 0.97)
		tree.add_child(leaf_crown)
	add_child(tree)


func _build_rocks() -> void:
	for i in range(17):
		var side := -1.0 if i % 2 == 0 else 1.0
		var z := -5.0 - float(i) * 0.72
		var x := side * (11.5 + fmod(float(i) * 1.73, 5.0))
		var rock := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radial_segments = 7
		mesh.rings = 4
		mesh.radius = 1.0
		rock.mesh = mesh
		rock.position = Vector3(x, _terrain_height(x, z) + 0.32, z)
		rock.scale = Vector3(0.72 + fmod(float(i) * 0.19, 0.65), 0.45 + fmod(float(i) * 0.11, 0.3), 0.6)
		rock.material_override = _material(Color("#75644d" if i % 3 == 0 else "#65704d"), 0.98)
		add_child(rock)


func _build_soba() -> void:
	var soba := Node3D.new()
	soba.name = "SobaMuanza"
	soba.set_script(INTERACTABLE_SCRIPT)
	soba.set("interaction_id", "soba")
	soba.set("display_name", "SOBA MUANZA")
	soba.set("prompt_text", "E  FALAR COM SOBA MUANZA")
	soba.position = Vector3(-3.2, _terrain_height(-3.2, 1.3), 1.3)
	_add_capsule(soba, Vector3(0.0, 0.95, 0.0), 0.35, 1.6, Color("#503c38"), "SobaCloth")
	_add_sphere(soba, Vector3(0.0, 1.95, 0.0), Vector3(0.26, 0.3, 0.26), Color("#5a352c"), "SobaHead")
	_add_box(soba, Vector3(0.0, 1.25, 0.21), Vector3(0.62, 0.16, 0.08), Color("#d4ad68"), "SobaSash")
	_add_cylinder(soba, Vector3(0.65, 1.05, 0.1), 0.045, 0.035, 2.1, Color("#4f3b2d"), 6)
	var collision := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.7
	shape.shape = capsule
	shape.position.y = 0.85
	collision.add_child(shape)
	soba.add_child(collision)
	add_child(soba)


func _build_campfire() -> void:
	var fire_root := Node3D.new()
	fire_root.name = "TrainingFire"
	fire_root.set_script(INTERACTABLE_SCRIPT)
	fire_root.set("interaction_id", "fire")
	fire_root.set("display_name", "FOGUEIRA")
	fire_root.set("prompt_text", "E  DESCANSAR E RECUPERAR")
	fire_root.position = Vector3(-2.1, _terrain_height(-2.1, -1.55), -1.55)
	for i in range(9):
		var angle := TAU * float(i) / 9.0
		var stone := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radial_segments = 6
		mesh.rings = 3
		mesh.radius = 1.0
		stone.mesh = mesh
		stone.position = Vector3(cos(angle) * 0.62, 0.12, sin(angle) * 0.62)
		stone.scale = Vector3(0.28, 0.18, 0.24)
		stone.material_override = _material(Color("#74634b"), 0.92)
		fire_root.add_child(stone)
	_add_cylinder(fire_root, Vector3(0.0, 0.19, 0.0), 0.12, 0.12, 1.2, Color("#503829"), 6, Vector3(0, 0, 72.0))
	_add_cylinder(fire_root, Vector3(0.0, 0.22, 0.0), 0.12, 0.12, 1.15, Color("#674632"), 6, Vector3(0, 0, -72.0))
	var flame := GPUParticles3D.new()
	flame.name = "FireParticles"
	flame.amount = 28
	flame.lifetime = 0.72
	flame.preprocess = 0.5
	flame.emitting = true
	flame.draw_pass_1 = _sphere_mesh(0.11, 6, 4)
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 0.22
	process.direction = Vector3(0, 1, 0)
	process.spread = 11.0
	process.initial_velocity_min = 0.65
	process.initial_velocity_max = 1.65
	process.gravity = Vector3(0, 1.15, 0)
	process.scale_min = 0.55
	process.scale_max = 1.0
	process.color_ramp = _build_fire_gradient()
	flame.process_material = process
	flame.position.y = 0.55
	fire_root.add_child(flame)
	_fire_light = OmniLight3D.new()
	_fire_light.name = "Firelight"
	_fire_light.position.y = 0.95
	_fire_light.light_color = Color("#ff9c48")
	_fire_light.light_energy = 1.9
	_fire_light.omni_range = 5.5
	_fire_light.shadow_enabled = false
	fire_root.add_child(_fire_light)
	add_child(fire_root)


func _build_altar() -> void:
	var altar := Node3D.new()
	altar.name = "KiandaAltar"
	altar.set_script(INTERACTABLE_SCRIPT)
	altar.set("interaction_id", "altar")
	altar.set("display_name", "ALTAR DE KIANDA")
	altar.set("prompt_text", "E  DESPERTAR O ALTAR")
	altar.position = Vector3(5.2, _terrain_height(5.2, -1.25), -1.25)
	_add_cylinder(altar, Vector3(0.0, 0.2, 0.0), 1.05, 0.92, 0.4, Color("#71634d"), 8)
	_add_cylinder(altar, Vector3(0.0, 0.47, 0.0), 0.72, 0.72, 0.15, Color("#9b8154"), 8)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.47
	torus.outer_radius = 0.54
	torus.rings = 8
	torus.ring_segments = 24
	ring.mesh = torus
	ring.position.y = 0.58
	var glow_material := _material(Color("#47c5b0"), 0.26)
	glow_material.emission_enabled = true
	glow_material.emission = Color("#35a990")
	glow_material.emission_energy_multiplier = 1.7
	ring.material_override = glow_material
	altar.add_child(ring)
	_add_cylinder(altar, Vector3(0.0, 0.77, 0.0), 0.12, 0.02, 0.46, Color("#4aa996"), 8)
	_add_sphere(altar, Vector3(0.0, 1.25, 0.0), Vector3(0.17, 0.3, 0.17), Color("#6de1c5"), "AltarSpiritStone", true)
	for side in [-1.0, 1.0]:
		_add_cylinder(altar, Vector3(side * 0.92, 0.65, 0.0), 0.12, 0.08, 1.3, Color("#796347"), 7)
	add_child(altar)


func _build_training_gate() -> void:
	var gate := Node3D.new()
	gate.name = "TrainingGate"
	gate.position = Vector3(0.0, 0.0, -5.9)
	_add_cylinder(gate, Vector3(-1.75, 1.65, 0.0), 0.19, 0.14, 3.3, Color("#594431"), 8)
	_add_cylinder(gate, Vector3(1.75, 1.65, 0.0), 0.19, 0.14, 3.3, Color("#594431"), 8)
	_add_box(gate, Vector3(0.0, 3.15, 0.0), Vector3(3.7, 0.32, 0.42), Color("#725338"), "GateHeader")
	gate_mesh = _make_box_mesh(Vector3(0.0, 1.2, 0.0), Vector3(3.1, 1.65, 0.3), Color("#513729"), "LockedCrossbar")
	gate.add_child(gate_mesh)
	gate_label = Label3D.new()
	gate_label.text = "TREINO INCOMPLETO"
	gate_label.position = Vector3(0.0, 3.65, 0.0)
	gate_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	gate_label.font_size = 34
	gate_label.pixel_size = 0.006
	gate_label.modulate = Color("#e5c789")
	gate_label.outline_size = 5
	gate_label.outline_modulate = Color("#29231a")
	gate.add_child(gate_label)

	gate_body = StaticBody3D.new()
	gate_body.name = "LockedGateCollision"
	var gate_shape := CollisionShape3D.new()
	var gate_box := BoxShape3D.new()
	gate_box.size = Vector3(3.2, 1.8, 0.42)
	gate_shape.shape = gate_box
	gate_shape.position.y = 1.25
	gate_body.add_child(gate_shape)
	gate.add_child(gate_body)
	add_child(gate)


func _build_dummy() -> void:
	dummy = DUMMY_SCENE.instantiate() as TrainingDummy
	dummy.name = "PracticeDummy"
	dummy.position = Vector3(2.45, _terrain_height(2.45, 0.0), 0.0)
	add_child(dummy)


func _build_player_and_camera() -> void:
	player = PLAYER_SCENE.instantiate() as CharacterBody3D
	player.name = "Player"
	player.position = Vector3(0.0, _terrain_height(0.0, 3.3) + 0.02, 3.3)
	_last_safe_position = player.position
	add_child(player)

	camera = CAMERA_SCRIPT.new() as KiandaTrainingCamera
	camera.name = "Camera"
	camera.current = true
	camera.position = Vector3(0.0, 7.4, 10.0)
	camera.far = 180.0
	add_child(camera)


func _build_valley_trigger() -> void:
	var area := Area3D.new()
	area.name = "ValeTransition"
	area.position = Vector3(0.0, 0.0, -17.2)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(35.0, 5.0, 2.8)
	shape.shape = box
	area.add_child(shape)
	area.body_entered.connect(_on_valley_entered)
	add_child(area)


func _build_hud() -> void:
	hud = HUD_SCRIPT.new()
	hud.name = "TrainingHUD"
	add_child(hud)
	for task_id in TASKS:
		hud.set_task(task_id, false)


func _connect_gameplay() -> void:
	var controller := player as KiandaPlayerController
	var combat := player.get_node("CombatController") as KiandaPlayerCombat
	combat.resource_changed.connect(hud.set_resources)
	combat.charge_changed.connect(hud.set_charge)
	combat.feedback.connect(hud.notify)
	combat.attack_resolved.connect(_on_attack_resolved)
	combat.spirit_pulse_used.connect(func() -> void: _complete_task("spirit"))
	dummy.struck.connect(_on_dummy_struck)
	controller.dodge_started.connect(_on_dodge_started)


func _on_attack_resolved(hit_count: int, _combo_step: int) -> void:
	if hit_count > 0:
		_complete_task("spear")


func _on_dummy_struck(_damage: float, kind: String, _remaining_health: float) -> void:
	if kind == "spear":
		_complete_task("spear")
	elif kind == "spirit":
		_complete_task("spirit")


func _on_dodge_started(_world_position: Vector3, _direction: Vector3) -> void:
	_complete_task("dodge")
	camera.set_camera_shake(0.08, 22.0)


func _complete_task(task_id: String) -> void:
	if not _task_state.has(task_id) or _task_state[task_id]:
		return
	_task_state[task_id] = true
	hud.set_task(task_id, true)
	if task_id != "altar":
		hud.notify("Exercício concluído: %s" % TASK_LABELS[task_id], 1.8)


func _all_training_tasks_complete() -> bool:
	for task_id in ["soba", "spear", "spirit", "dodge"]:
		if not _task_state[task_id]:
			return false
	return true


func _open_training_gate() -> void:
	if is_instance_valid(gate_mesh):
		gate_mesh.visible = false
	if is_instance_valid(gate_body):
		gate_body.queue_free()
	if is_instance_valid(gate_label):
		gate_label.text = "VALE DO KWANZA  →"
		gate_label.modulate = Color("#6be0bd")


func _nearest_interactable() -> TrainingInteractable:
	if not is_instance_valid(player):
		return null
	var nearest: TrainingInteractable
	var nearest_distance := 3.1
	for node in get_tree().get_nodes_in_group("training_interactables"):
		if not node is TrainingInteractable:
			continue
		var candidate := node as TrainingInteractable
		var distance := player.global_position.distance_to(candidate.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = candidate
	return nearest


func _on_valley_entered(body: Node3D) -> void:
	if body != player or _entered_valley:
		return
	_entered_valley = true
	_region_label = "VALE DO KWANZA"
	hud.notify("VALE DO KWANZA  ·  A ponte liga a zona de treino ao primeiro caminho.", 4.2)


func _build_fire_gradient() -> GradientTexture1D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color("#fff0b5"))
	gradient.add_point(0.38, Color("#ffc04f"))
	gradient.add_point(0.72, Color("#ef6d32"))
	gradient.set_color(gradient.get_point_count() - 1, Color(0.42, 0.12, 0.025, 0.0))
	var texture := GradientTexture1D.new()
	texture.gradient = gradient
	texture.width = 128
	return texture


func _material(color: Color, roughness: float = 0.9) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material


func _make_box_mesh(at: Vector3, size: Vector3, color: Color, node_name: String) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.position = at
	instance.material_override = _material(color)
	return instance


func _add_box(parent: Node3D, at: Vector3, size: Vector3, color: Color, node_name: String) -> MeshInstance3D:
	var instance := _make_box_mesh(at, size, color, node_name)
	parent.add_child(instance)
	return instance


func _add_cylinder(
	parent: Node3D,
	at: Vector3,
	bottom_radius: float,
	top_radius: float,
	height: float,
	color: Color,
	segments: int = 8,
	rotation: Vector3 = Vector3.ZERO
) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom_radius
	mesh.top_radius = top_radius
	mesh.height = height
	mesh.radial_segments = segments
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	instance.rotation_degrees = rotation
	instance.material_override = _material(color)
	parent.add_child(instance)
	return instance


func _add_capsule(parent: Node3D, at: Vector3, radius: float, height: float, color: Color, node_name: String) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.position = at
	instance.material_override = _material(color)
	parent.add_child(instance)
	return instance


func _add_sphere(parent: Node3D, at: Vector3, dimensions: Vector3, color: Color, node_name: String, glowing: bool = false) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 9
	mesh.rings = 5
	mesh.radius = 1.0
	mesh.height = 2.0
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.position = at
	instance.scale = dimensions
	var material := _material(color, 0.55 if glowing else 0.92)
	if glowing:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 1.1
	instance.material_override = material
	parent.add_child(instance)
	return instance


func _sphere_mesh(radius: float, segments: int, rings: int) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = segments
	mesh.rings = rings
	return mesh
