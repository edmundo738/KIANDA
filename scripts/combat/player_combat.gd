extends Node
class_name KiandaPlayerCombat

signal attack_resolved(hit_count: int, combo_step: int)
signal spirit_pulse_used
signal resource_changed(health: float, stamina: float, spirit: float, combo: int)
signal charge_changed(ratio: float)
signal feedback(message: String)

const SLASH_SCENE: PackedScene = preload("res://addons/reeboo_vfx/effects/slash.tscn")
const HIT_SPARK_SCENE: PackedScene = preload("res://addons/reeboo_vfx/effects/hit_spark.tscn")
const PICKUP_SCENE: PackedScene = preload("res://addons/reeboo_vfx/effects/pickup_sparkle.tscn")
const SPEAR_SWIPE_AUDIO: AudioStreamWAV = preload("res://audio/sfx/spear_swipe.wav")
const HIT_AUDIO: AudioStreamWAV = preload("res://audio/sfx/impact_wood.wav")
const SPIRIT_AUDIO: AudioStreamWAV = preload("res://audio/sfx/spirit_pulse.wav")

@export var attack_reach: float = 2.35
@export var attack_half_angle_dot: float = -0.12
@export var pulse_radius: float = 4.3
@export var spirit_cost: float = 34.0
@export var dodge_cost: float = 24.0
@export var heavy_stamina_cost: float = 30.0
@export var heavy_charge_time: float = 0.9

var health: float = 100.0
var stamina: float = 100.0
var spirit: float = 100.0
var combo_step: int = 0
var _controller: KiandaPlayerController
var _attack_timer: float = 0.0
var _attack_buffer_left: float = 0.0
var _combo_timer: float = 0.0
var _pulse_cooldown: float = 0.0
var _heavy_charge_elapsed: float = 0.0
var _is_charging_heavy: bool = false
var _charge_fx: Node3D
var _hitstop_serial: int = 0


func _ready() -> void:
	_controller = get_parent() as KiandaPlayerController
	if _controller == null:
		push_error("KiandaPlayerCombat must be a child of KiandaPlayerController.")
	_emit_resources()


func _physics_process(delta: float) -> void:
	_attack_timer = maxf(0.0, _attack_timer - delta)
	_attack_buffer_left = maxf(0.0, _attack_buffer_left - delta)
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

	if Input.is_action_just_pressed("charge_attack") and not _is_charging_heavy and _attack_timer <= 0.0:
		if stamina >= heavy_stamina_cost:
			_is_charging_heavy = true
			_heavy_charge_elapsed = 0.0
			_controller.begin_attack_commit(heavy_charge_time + 0.2, true)
			_charge_fx = _spawn_effect(PICKUP_SCENE, _controller.global_position + Vector3.UP * 1.2 + _controller.get_facing_world() * 0.72, Basis.IDENTITY, 0.18)
			_tint_effect(_charge_fx, Color("#e7aa49"), Color("#fff0b0"))
		else:
			feedback.emit("Precisas de mais fôlego para preparar o golpe pesado.")
	if _is_charging_heavy:
		if Input.is_action_pressed("charge_attack"):
			_heavy_charge_elapsed = minf(heavy_charge_time, _heavy_charge_elapsed + delta)
			charge_changed.emit(_heavy_charge_elapsed / heavy_charge_time)
			if is_instance_valid(_charge_fx):
				_charge_fx.global_position = _controller.global_position + Vector3.UP * 1.2 + _controller.get_facing_world() * 0.72
				_charge_fx.scale = Vector3.ONE * (0.18 + 0.38 * _heavy_charge_elapsed / heavy_charge_time)
		elif Input.is_action_just_released("charge_attack"):
			var charge_ratio := clampf(_heavy_charge_elapsed / heavy_charge_time, 0.0, 1.0)
			_is_charging_heavy = false
			charge_changed.emit(0.0)
			if is_instance_valid(_charge_fx):
				_charge_fx.queue_free()
			_charge_fx = null
			_perform_heavy_attack(charge_ratio)
	if Input.is_action_just_pressed("attack") and not _is_charging_heavy:
		_attack_buffer_left = 0.18
	if _attack_buffer_left > 0.0 and not _is_charging_heavy and _attack_timer <= 0.0:
		_attack_buffer_left = 0.0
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
	_attack_timer = 0.28 if combo_step < 2 else 0.38
	_combo_timer = 0.82
	combo_step = (combo_step % 3) + 1
	var facing := _controller.get_facing_world()
	_controller.begin_attack_commit(0.3 if combo_step < 3 else 0.4, combo_step == 3)
	var weapon_tip := _controller.global_position + Vector3.UP * 1.18 + facing * 0.68
	var charge := _spawn_effect(PICKUP_SCENE, weapon_tip, Basis.IDENTITY, 0.24 if combo_step < 3 else 0.38)
	_tint_effect(charge, Color("#e8bd64"), Color("#fff2c6"))
	await get_tree().create_timer(0.075).timeout
	var origin := _controller.global_position + Vector3.UP * 1.12 + facing * 0.55
	var right := Vector3.UP.cross(facing).normalized()
	var slash_basis := Basis(Vector3.UP, facing, right)
	var slash_size := 0.8 if combo_step < 3 else 1.02
	var slash := _spawn_effect(SLASH_SCENE, origin, slash_basis, slash_size)
	_tint_slash(slash, Color("#d9a84e"), Color("#fff1c4"))
	_controller.play_spatial_sfx(SPEAR_SWIPE_AUDIO, origin, -7.0, 1.0 + float(combo_step - 1) * 0.07)
	var damage: float = [0.0, 12.0, 16.0, 23.0][combo_step]
	var hit_count := _apply_spear_hits(facing, attack_reach, damage, "spear", 0.82)
	attack_resolved.emit(hit_count, combo_step)
	_resolve_impact(hit_count, 0.055, 0.11, 0.16)
	_emit_resources()


func _perform_heavy_attack(charge_ratio: float) -> void:
	if charge_ratio < 0.12:
		_controller.begin_attack_commit(0.06, false)
		feedback.emit("Mantém L premido para concentrar a energia antes do corte.")
		return
	if _attack_timer > 0.0:
		feedback.emit("Espera o fim do golpe atual antes de carregar outro.")
		return
	if stamina < heavy_stamina_cost:
		feedback.emit("Fôlego insuficiente para libertar o golpe pesado.")
		return
	stamina -= heavy_stamina_cost
	combo_step = 0
	_combo_timer = 0.0
	_attack_timer = 0.5
	var facing := _controller.get_facing_world()
	_controller.begin_attack_commit(0.42, true)
	_emit_resources()
	await get_tree().create_timer(0.12 - 0.045 * charge_ratio).timeout
	var origin := _controller.global_position + Vector3.UP * 1.12 + facing * 0.62
	var slash_basis := Basis(Vector3.UP, facing, Vector3.UP.cross(facing).normalized())
	var slash := _spawn_effect(SLASH_SCENE, origin, slash_basis, 1.0 + charge_ratio * 0.38)
	_tint_slash(slash, Color("#f3a946"), Color("#fff3bd"))
	_controller.play_spatial_sfx(SPEAR_SWIPE_AUDIO, origin, -4.0, 0.82 + charge_ratio * 0.18)
	var damage := 18.0 + 30.0 * charge_ratio
	var reach := attack_reach + 0.5 * charge_ratio
	var hit_count := _apply_spear_hits(facing, reach, damage, "heavy", 1.08 + charge_ratio * 0.3)
	attack_resolved.emit(hit_count, 3)
	_resolve_impact(hit_count, 0.085, 0.09, 0.24)
	_emit_resources()


func _apply_spear_hits(facing: Vector3, reach: float, damage: float, kind: String, spark_scale: float) -> int:
	var hit_count := 0
	for target in _targets_in_front(facing, reach, attack_half_angle_dot):
		var impact_position: Vector3 = target.global_position + Vector3.UP * 1.3
		target.take_hit(damage, facing, kind)
		_spawn_effect(HIT_SPARK_SCENE, impact_position, Basis.IDENTITY, spark_scale)
		if hit_count == 0:
			_controller.play_spatial_sfx(HIT_AUDIO, impact_position, -4.5, 0.97 + minf(damage, 40.0) * 0.002)
		hit_count += 1
	return hit_count


func _resolve_impact(hit_count: int, hitstop: float, slow_scale: float, camera_shake: float) -> void:
	if hit_count > 0:
		_request_hitstop(hitstop, slow_scale)
		_camera_shake(camera_shake, 15.0)
	else:
		_camera_shake(0.035, 20.0)


func _perform_spirit_pulse() -> void:
	if _pulse_cooldown > 0.0:
		return
	if spirit < spirit_cost:
		feedback.emit("Ainda não há energia espiritual suficiente.")
		return
	spirit -= spirit_cost
	_pulse_cooldown = 0.32
	_controller.begin_attack_commit(0.2, true)
	spirit_pulse_used.emit()
	var center := _controller.global_position + Vector3.UP * 0.15
	var pulse := _spawn_effect(PICKUP_SCENE, center, Basis.IDENTITY, 2.6)
	_tint_effect(pulse, Color("#49c7bd"), Color("#d4fff0"))
	_controller.play_spatial_sfx(SPIRIT_AUDIO, center, -6.0, 1.0)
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
