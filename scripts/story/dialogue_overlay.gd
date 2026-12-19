extends Control

signal finished(choice: String)

const Brass = preload("res://scripts/ui/brass/brass.gd")
const W = preload("res://scripts/ui/brass/brass_widgets.gd")
const COLORS := {"洛笺": Color("#edba72"), "月璃": Color("#c3d9f4"), "克洛诺斯": Color("#e9b35d"), "岑羽": Color("#f4c582"), "怀瑾": Color("#ed9378"), "暮笙": Color("#c7bded")}
var lines: Array
var options: Dictionary
var index := 0
var speaker: Label
var body: Label
var accent: ColorRect
var choices: HFlowContainer
var comparison: Array = []
var next: Button
var reveal: Tween

func present(rows: Array, branches: Dictionary = {}, compare: Array = []) -> void:
	comparison = compare
	lines = rows
	options = branches

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	if size.x <= 1.0 or size.y <= 1.0:
		size = get_viewport_rect().size
	theme = Brass.theme()
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.02, 0.04, 0.30)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var panel := W.Frame.new(Vector2(26, 18), 12)
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(panel)
	panel.set_anchor_and_offset(SIDE_RIGHT, 0.91, 0, true)
	panel.set_anchor_and_offset(SIDE_LEFT, 0.09, 0, true)
	panel.set_anchor_and_offset(SIDE_BOTTOM, 1.0, -28, true)
	panel.set_anchor_and_offset(SIDE_TOP, 1.0, -430 if not comparison.is_empty() else (-340 if options.size() > 4 else -280), true)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_PASS
	column.add_theme_constant_override("separation", 9)
	panel.add_child(column)
	accent = ColorRect.new()
	accent.custom_minimum_size.y = 3
	accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(accent)
	speaker = Label.new()
	speaker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(speaker)
	body = Label.new()
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 24)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL if comparison.is_empty() else Control.SIZE_FILL
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(body)
	if not comparison.is_empty(): _add_comparison(column)
	choices = HFlowContainer.new()
	choices.mouse_filter = Control.MOUSE_FILTER_PASS
	choices.alignment = FlowContainer.ALIGNMENT_END
	choices.add_theme_constant_override("h_separation", 10)
	choices.add_theme_constant_override("v_separation", 8)
	column.add_child(choices)
	next = W.PlateButton.new()
	next.text = "继续"
	next.pressed.connect(advance)
	choices.add_child(next)
	gui_input.connect(func(event):
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			advance()
			accept_event())
	_show_line()
	if not comparison.is_empty():
		if is_instance_valid(reveal): reveal.kill()
		body.visible_ratio = 1.0
		_show_choices()

func _add_comparison(parent: VBoxContainer) -> void:
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 18)
	parent.add_child(row)
	for record in comparison:
		var frame := W.Frame.new(Vector2(18, 12), 7)
		frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		frame.custom_minimum_size.x = 1
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(frame)
		var text := VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.custom_minimum_size.x = 1
		text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		text.add_theme_constant_override("separation", 5)
		frame.add_child(text)
		text.add_child(Brass.label(record.title, 22, Brass.BRASS_HI))
		text.add_child(Brass.label(record.contrast, 19, Brass.TEXT))

func _show_line() -> void:
	var row: Array = lines[index]
	speaker.text = row[0]
	accent.color = COLORS.get(row[0], Color("#bda077"))
	speaker.add_theme_color_override("font_color", accent.color)
	body.text = row[1]
	body.visible_ratio = 0.0
	reveal = create_tween()
	reveal.tween_property(body, "visible_ratio", 1.0, clampf(body.text.length() * 0.020, 0.18, 1.6))
	next.grab_focus()

func advance() -> void:
	if not next.visible: return
	if body.visible_ratio < 1.0:
		if is_instance_valid(reveal): reveal.kill()
		body.visible_ratio = 1.0
		return
	if index + 1 < lines.size():
		index += 1
		_show_line()
		return
	if options.is_empty():
		finished.emit("")
		return
	_show_choices()

func _show_choices() -> void:
	next.hide()
	for id in options:
		var button := W.PlateButton.new()
		button.text = options[id]
		choices.add_child(button)
		button.pressed.connect(func(): finished.emit(id))
		if choices.get_child_count() == 2: button.grab_focus()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER] and next.visible:
		get_viewport().set_input_as_handled()
		advance()
