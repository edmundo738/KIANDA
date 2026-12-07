extends Node
class_name KiandaPlayerCombat

signal attack_resolved(hit_count: int, combo_step: int)
signal spirit_pulse_used
signal resource_changed(health: float, stamina: float, spirit: float, combo: int)
signal feedback(message: String)

const Direction8 = preload("res://scripts/characters/direction8.gd")
const SLASH_SCENE: PackedScene = preload("res://addons/reeboo_vfx/effects/slash.tscn")
const HIT_SPARK_SCENE: PackedScene = preload("res://addons/reeboo_vfx/effects/hit_spark.tscn")
const PICKUP_SCENE: PackedScene = preload("res://addons/reeboo_vfx/effects/pickup_sparkle.tscn")
const VFX_EFFECT_SCRIPT = preload("res://addons/reeboo_vfx/vfx_effect.gd")

@export var attack_reach: float = 2.35
@export var attack_half_angle_dot: float = -0.12
@export var pulse_radius: float = 4.3
@export var spirit_cost: float = 34.0
@export var dodge_cost: float = 24.0

var health: float = 100.0
var stamina: float = 100.0
var spirit: float = 100.0
var combo_step: int = 0
var _controller: KiandaPlayerController
var _attack_timer: float = 0.0
var _combo_timer: float = 0.0
var _pulse_cooldown: float = 0.0
var _hitstop_serial: int = 0


func _ready() -> void:
	_controller = get_parent() as KiandaPlayerController
	if _controller == null:
		push_error("KiandaPlayerCombat must be a child of KiandaPlayerController.")
	_emit_resources()


func _physics_process(delta: float) -> void:
	_attack_timer = maxf(0.0, _attack_timer - delta)
	_pulse_cooldown = maxf(0.0, _pulse_cooldown - delta)
	_combo_timer = maxf(0.0, _combo_timer - delta)
	if _combo_timer == 0.0:
		combo_step = 0

	var old_stamina := stamina
	var old_spirit := spirit
	stamina = minf(100.0, stamina + 20.0 * delta)
	spirit = minf(100.0, spirit + 5.5 * delta)
	if not is_instance_valid(_controller):
		return

	if Input.is_action_just_pressed("attack"):
		_perform_spear_attack()
	if Input.is_action_just_pressed("spirit_pulse"):
		_perform_spirit_pulse()
	if Input.is_action_just_pressed("dodge"):
		_perform_dodge()
	if absf(stamina - old_stamina) > 0.01 or absf(spirit - old_spirit) > 0.01:
		_emit_resources()


func restore_all() -> void:
	health = 100.0
	stamina = 100.0
	spirit = 100.0
	_emit_resources()
	feedback.emit("A fogueira renovou as tuas forças.")


func _perform_spear_attack() -> void:
	if _attack_timer > 0.0:
		return
	_attack_timer = 0.24
	_combo_timer = 0.72
	combo_step = (combo_step % 3) + 1
	var facing := _controller.get_facing_world()
	var origin := _controller.global_position + Vector3.UP * 1.12 + facing * 0.55
	var right := Vector3.UP.cross(facing).normalized()
	var slash_basis := Basis(Vector3.UP, facing, right)
	var slash := _spawn_effect(SLASH_SCENE, origin, slash_basis, 0.88)
	_tint_slash(slash, Color("#d9a84e"), Color("#fff1c4"))

	var hit_count := 0
	var damage: float = [0.0, 12.0, 16.0, 23.0][combo_step]
	for target in _targets_in_front(facing, attack_reach, attack_half_angle_dot):
		var impact_position: Vector3 = target.global_position + Vector3.UP * 1.3
		target.take_hit(damage, facing, "spear")
		_spawn_effect(HIT_SPARK_SCENE, impact_position, Basis.IDENTITY, 0.82)
		hit_count += 1

	attack_resolved.emit(hit_count, combo_step)
	if hit_count > 0:
		_request_hitstop(0.055, 0.11)
		_camera_shake(0.16, 15.0)
	else:
		_camera_shake(0.035, 20.0)
	_emit_resources()


func _perform_spirit_pulse() -> void:
	if _pulse_cooldown > 0.0:
		return
	if spirit < spirit_cost:
		feedback.emit("Ainda não há energia espiritual suficiente.")
		return
	spirit -= spirit_cost
	_pulse_cooldown = 0.32
	spirit_pulse_used.emit()
	var center := _controller.global_position + Vector3.UP * 0.15
	var pulse := _spawn_effect(PICKUP_SCENE, center, Basis.IDENTITY, 2.6)
	_tint_effect(pulse, Color("#49c7bd"), Color("#d4fff0"))
	var hit_count := 0
	for target in get_tree().get_nodes_in_group("training_targets"):
		if not target is Node3D:
			continue
		var offset: Vector3 = target.global_position - _controller.global_position
		var flat_offset := Vector3(offset.x, 0.0, offset.z)
		if flat_offset.length() <= pulse_radius:
			var direction := flat_offset.normalized()
			if direction.length_squared() < 0.001:
				direction = _controller.get_facing_world()
			target.take_hit(18.0, direction, "spirit")
			_spawn_effect(HIT_SPARK_SCENE, target.global_position + Vector3.UP * 1.25, Basis.IDENTITY, 0.55)
			hit_count += 1
	if hit_count > 0:
		_request_hitstop(0.075, 0.09)
	_camera_shake(0.24 if hit_count > 0 else 0.12, 11.0)
	_emit_resources()


func _perform_dodge() -> void:
	if stamina < dodge_cost or not _controller.try_dodge():
		feedback.emit("Esquiva indisponível — recupera fôlego.")
		return
	stamina -= dodge_cost
	var facing := _controller.get_facing_world()
	_spawn_effect(HIT_SPARK_SCENE, _controller.global_position + Vector3.UP * 0.55 - facing * 0.35, Basis.IDENTITY, 0.34)
	_camera_shake(0.055, 24.0)
	_emit_resources()


func _targets_in_front(facing: Vector3, reach: float, min_dot: float) -> Array[Node3D]:
	var hits: Array[Node3D] = []
	for candidate in get_tree().get_nodes_in_group("training_targets"):
		if not candidate is Node3D:
			continue
		var target := candidate as Node3D
		var offset := target.global_position - _controller.global_position
		var flat_offset := Vector3(offset.x, 0.0, offset.z)
		var distance := flat_offset.length()
		if distance <= reach and distance > 0.01 and absf(offset.y) < 2.0:
			if facing.dot(flat_offset / distance) >= min_dot:
				hits.append(target)
	return hits


func _spawn_effect(scene: PackedScene, at: Vector3, orientation: Basis, size: float) -> Node3D:
	var effect := scene.instantiate() as Node3D
	effect.scale = Vector3.ONE * size
	get_tree().current_scene.add_child(effect)
	effect.global_transform = Transform3D(orientation.scaled(Vector3.ONE * size), at)
	return effect


func _tint_slash(effect: Node3D, color: Color, core: Color) -> void:
	for node in effect.find_children("*", "GPUParticles3D", true, false):
		var material := node.material_override as ShaderMaterial
		if material != null and material.shader != null:
			var parameters := material.shader.get_shader_uniform_list()
			if parameters.any(func(item: Dictionary) -> bool: return item.name == "color"):
				material.set_shader_parameter("color", color)
			if parameters.any(func(item: Dictionary) -> bool: return item.name == "core_color"):
				material.set_shader_parameter("core_color", core)


func _tint_effect(effect: Node3D, color: Color, core: Color) -> void:
	for node in effect.find_children("*", "Light3D", true, false):
		node.light_color = color
	for node in effect.find_children("*", "GPUParticles3D", true, false):
		var process_material := node.process_material as ParticleProcessMaterial
		if process_material != null:
			process_material = process_material.duplicate() as ParticleProcessMaterial
			process_material.color = color
			node.process_material = process_material
		var shader_material := node.material_override as ShaderMaterial
		if shader_material != null and shader_material.shader != null:
			var parameters := shader_material.shader.get_shader_uniform_list()
			if parameters.any(func(item: Dictionary) -> bool: return item.name == "color"):
				shader_material.set_shader_parameter("color", color)
			if parameters.any(func(item: Dictionary) -> bool: return item.name == "core_color"):
				shader_material.set_shader_parameter("core_color", core)


func _request_hitstop(duration: float, slow_scale: float) -> void:
	_hitstop_serial += 1
	var serial := _hitstop_serial
	Engine.time_scale = minf(Engine.time_scale, slow_scale)
	await get_tree().create_timer(duration, true, false, true).timeout
	if serial == _hitstop_serial:
		Engine.time_scale = 1.0


func _camera_shake(amount: float, decay: float) -> void:
	for camera in get_tree().get_nodes_in_group("kianda_camera"):
		camera.set_camera_shake(amount, decay)


func _emit_resources() -> void:
	resource_changed.emit(health, stamina, spirit, combo_step)
