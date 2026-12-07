extends CanvasLayer
class_name KiandaTrainingHUD

const GOLD := Color("#e6b45d")
const PAPER := Color("#f1e4c7")
const MUTED := Color("#a99b7f")
const PANEL := Color(0.055, 0.065, 0.055, 0.91)

var _task_labels: Dictionary = {}
var _bars: Dictionary = {}
var _camera_label: Label
var _prompt_label: Label
var _toast_panel: PanelContainer
var _toast_label: Label
var _toast_serial := 0
var _combo_label: Label


func _ready() -> void:
	_build_interface()


func set_task(task_id: String, completed: bool) -> void:
	if not _task_labels.has(task_id):
		return
	var label: Label = _task_labels[task_id]
	var original: String = label.get_meta("task_text", label.text)
	label.text = ("✓  " if completed else "○  ") + original
	label.add_theme_color_override("font_color", GOLD if completed else PAPER)


func set_resources(health: float, stamina: float, spirit: float, combo: int) -> void:
	_set_bar("health", health)
	_set_bar("stamina", stamina)
	_set_bar("spirit", spirit)
	if is_instance_valid(_combo_label):
		_combo_label.text = "COMBO  %02d" % combo if combo > 0 else "LANÇA  ·  PRONTA"
		_combo_label.add_theme_color_override("font_color", GOLD if combo > 0 else MUTED)


func set_charge(ratio: float) -> void:
	_set_bar("charge", ratio * 100.0)


func set_camera_mode(mode_name: String) -> void:
	if is_instance_valid(_camera_label):
		_camera_label.text = "CÂMARA  /  %s" % mode_name


func set_prompt(message: String) -> void:
	if is_instance_valid(_prompt_label):
		_prompt_label.text = message
		_prompt_label.visible = not message.is_empty()


func notify(message: String, duration: float = 2.8) -> void:
	_toast_serial += 1
	var serial := _toast_serial
	_toast_label.text = message
	_toast_panel.visible = true
	_toast_panel.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(_toast_panel, "modulate:a", 1.0, 0.16)
	tween.tween_interval(maxf(0.1, duration))
	tween.tween_property(_toast_panel, "modulate:a", 0.0, 0.24)
	tween.tween_callback(func() -> void:
		if serial == _toast_serial:
			_toast_panel.visible = false
	)


func _build_interface() -> void:
	var objective_panel := _make_panel(Vector2(24, 24), Vector2(330, 255))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 7)
	objective_panel.add_child(column)
	column.add_child(_label("KIANDA  /  CAMPO DE TREINO", 16, GOLD))
	column.add_child(_label("MBANZA NGOLA  ·  SOBa MUANZA", 11, MUTED))
	var divider := ColorRect.new()
	divider.color = Color("#b98b46")
	divider.custom_minimum_size.y = 1.0
	column.add_child(divider)
	column.add_child(_label("APRENDE ANTES DE ATRAVESSAR O VALE", 10, MUTED))
	_add_task(column, "soba", "Falar com Soba Muanza")
	_add_task(column, "spear", "Acertar o boneco com J")
	_add_task(column, "spirit", "Usar o Pulso Espiritual")
	_add_task(column, "dodge", "Treinar a esquiva com Espaço")
	_add_task(column, "altar", "Despertar o Altar de Kianda")

	var camera_panel := _make_panel(Vector2(1120, 24), Vector2(295, 58))
	_camera_label = _label("CÂMARA  /  OBLÍQUA", 13, GOLD)
	camera_panel.add_child(_camera_label)

	var resource_panel := _make_panel(Vector2(24, 592), Vector2(305, 184))
	var resource_column := VBoxContainer.new()
	resource_column.add_theme_constant_override("separation", 8)
	resource_panel.add_child(resource_column)
	resource_column.add_child(_label("VIGOR  ·  FÔLEGO  ·  ESPÍRITO", 10, MUTED))
	_add_bar(resource_column, "health", "VIGOR", Color("#cc6650"))
	_add_bar(resource_column, "stamina", "FÔLEGO", Color("#d8a84e"))
	_add_bar(resource_column, "spirit", "ESPÍRITO", Color("#51b6a7"))
	_add_bar(resource_column, "charge", "CARGA", Color("#e7aa49"))
	_combo_label = _label("LANÇA  ·  PRONTA", 11, MUTED)
	resource_column.add_child(_combo_label)

	var controls_panel := _make_panel(Vector2(370, 690), Vector2(700, 72))
	var controls := _label("WASD / SETAS  MOVER     CLIQUE ESQUERDO / J  COMBO     SEGURAR L  CARREGAR GOLPE     K  PULSO\nSHIFT  ESQUIVA     ESPAÇO  SALTO     BOTÃO DIREITO + ARRASTAR  RODAR     RODA DO RATO  ZOOM     E  INTERAGIR", 10, PAPER)
	controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls_panel.add_child(controls)

	_prompt_label = _label("", 16, GOLD)
	_prompt_label.position = Vector2(400, 565)
	_prompt_label.custom_minimum_size = Vector2(640, 32)
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.visible = false
	add_child(_prompt_label)

	_toast_panel = _make_panel(Vector2(470, 296), Vector2(500, 72))
	_toast_label = _label("", 16, PAPER)
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast_panel.add_child(_toast_label)
	_toast_panel.visible = false
	set_resources(100.0, 100.0, 100.0, 0)


func _make_panel(at: Vector2, size: Vector2) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.position = at
	panel.custom_minimum_size = size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL
	style.border_color = Color("#7e6542")
	style.set_border_width_all(1)
	style.border_width_left = 3
	style.set_corner_radius_all(8)
	style.content_margin_left = 15.0
	style.content_margin_right = 15.0
	style.content_margin_top = 11.0
	style.content_margin_bottom = 11.0
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.32)
	style.shadow_size = 7
	style.shadow_offset = Vector2(0, 3)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	return panel


func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _add_task(parent: VBoxContainer, task_id: String, text: String) -> void:
	var label := _label("○  " + text, 12, PAPER)
	label.set_meta("task_text", text)
	parent.add_child(label)
	_task_labels[task_id] = label


func _add_bar(parent: VBoxContainer, bar_id: String, title: String, color: Color) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var name_label := _label(title, 10, MUTED)
	name_label.custom_minimum_size.x = 62.0
	row.add_child(name_label)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(174, 14)
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.value = 100.0
	bar.show_percentage = false
	var background := StyleBoxFlat.new()
	background.bg_color = Color("#2b2a24")
	background.set_corner_radius_all(4)
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("background", background)
	bar.add_theme_stylebox_override("fill", fill)
	row.add_child(bar)
	parent.add_child(row)
	_bars[bar_id] = bar


func _set_bar(bar_id: String, value: float) -> void:
	if _bars.has(bar_id):
		(_bars[bar_id] as ProgressBar).value = clampf(value, 0.0, 100.0)
