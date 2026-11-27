extends Control
## Settings overlay: three tabs on brass plates, each row named and explained.
signal close_requested
const Brass = preload("res://scripts/ui/brass/brass.gd")
const W = preload("res://scripts/ui/brass/brass_widgets.gd")
const TABS := [
	{"id": "display", "title": "显示", "rows": [
		{"key": "display/window_mode", "name": "窗口模式", "desc": "窗口运行，或铺满整块屏幕。独占全屏延迟最低，无边框全屏切换程序更快。", "type": "choice",
			"options": [["windowed", "窗口"], ["fullscreen", "独占全屏"], ["borderless", "无边框全屏"]]},
		{"key": "display/ui_scale", "name": "界面缩放", "desc": "只放大或缩小菜单与状态栏，探索画面保持不变。", "type": "slider", "min": 80, "max": 140, "step": 5, "unit": "%"},
		{"key": "display/vsync", "name": "垂直同步", "desc": "画面与显示器刷新同步，避免横向撕裂。", "type": "lever"}]},
	{"id": "audio", "title": "声音", "rows": [
		{"key": "audio/master", "name": "总音量", "desc": "所有声音的整体音量。", "type": "slider", "min": 0, "max": 100, "step": 1, "unit": "%"},
		{"key": "audio/music", "name": "音乐", "desc": "背景乐曲的音量。", "type": "slider", "min": 0, "max": 100, "step": 1, "unit": "%"},
		{"key": "audio/sfx", "name": "音效", "desc": "脚步、施放与界面操作的音量。", "type": "slider", "min": 0, "max": 100, "step": 1, "unit": "%"}]},
	{"id": "gameplay", "title": "玩法", "rows": [
		{"key": "gameplay/drag_slowmo", "name": "拖牌时的时间流速", "desc": "拖动时间卡时，世界放慢到原速的这一比例，方便瞄准目标。", "type": "slider", "min": 2, "max": 30, "step": 1, "unit": "%"},
		{"key": "gameplay/hints", "name": "操作提示", "desc": "探索时显示新手引导与岔路方向提示。", "type": "lever"}]},
]
var tab_buttons: Dictionary = {}
var _rows_box: VBoxContainer
var _current := ""
var _done: Control

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(Brass.INK_SUNK, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var frame := W.Frame.new(Vector2(48, 38))
	frame.custom_minimum_size = Vector2(1060, 0)
	center.add_child(frame)
	var col := Brass.vbox(22)
	frame.add_child(col)
	col.add_child(W.header("设置"))
	var body := Brass.hbox(34)
	body.custom_minimum_size = Vector2(0, 430)
	col.add_child(body)
	var tabs := Brass.vbox(12)
	tabs.custom_minimum_size = Vector2(196, 0)
	body.add_child(tabs)
	var group := ButtonGroup.new()
	for i in TABS.size():
		var tab: Dictionary = TABS[i]
		var b := W.PlateButton.new(tab.title, "plate", Brass.roman(i + 1))
		b.toggle_mode = true
		b.button_group = group
		b.pressed.connect(func(): _show_tab(tab.id))
		tabs.add_child(b)
		tab_buttons[tab.id] = b
	var divider := _Divider.new()
	body.add_child(divider)
	_rows_box = Brass.vbox(26)
	_rows_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(_rows_box)
	var footer := Brass.hbox(18)
	col.add_child(W.Rule.new())
	col.add_child(footer)
	var reset := W.PlateButton.new("恢复本页默认", "quiet")
	reset.custom_minimum_size = Vector2(220, 50)
	reset.pressed.connect(_reset_tab)
	footer.add_child(reset)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_child(spacer)
	_done = W.PlateButton.new("完成", "primary")
	_done.custom_minimum_size = Vector2(200, 54)
	_done.pressed.connect(func(): close_requested.emit())
	footer.add_child(_done)
	tab_buttons.display.button_pressed = true
	_show_tab("display")

func first_focus() -> Control:
	return tab_buttons.get(_current)

func _show_tab(id: String) -> void:
	if _current == id and _rows_box.get_child_count() > 0: return
	_current = id
	for child in _rows_box.get_children():
		_rows_box.remove_child(child)
		child.queue_free()
	for tab in TABS:
		if tab.id != id: continue
		for row in tab.rows: _rows_box.add_child(_row(row))

func _reset_tab() -> void:
	var keys: Array = []
	for tab in TABS:
		if tab.id == _current:
			for row in tab.rows: keys.append(row.key)
	Brass.settings().reset(keys)
	var id := _current
	_current = ""
	_show_tab(id)

func _row(row: Dictionary) -> Control:
	var line := Brass.hbox(28)
	var text := Brass.vbox(4)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_child(Brass.label(row.name, Brass.SIZE_HEADING - 2, Brass.TEXT, false))
	var desc := Brass.label(row.desc, Brass.SIZE_NOTE, Brass.TEXT_MUTED)
	desc.custom_minimum_size = Vector2(300, 0)
	text.add_child(desc)
	line.add_child(text)
	var control_box := Brass.hbox(14)
	control_box.custom_minimum_size = Vector2(390, 0)
	control_box.alignment = BoxContainer.ALIGNMENT_END
	control_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var key: String = row.key
	# Choices sit under their description so the explanation keeps the full width.
	if row.type == "choice":
		text.add_child(control_box)
		control_box.alignment = BoxContainer.ALIGNMENT_BEGIN
		text.add_theme_constant_override("separation", 10)
	else:
		line.add_child(control_box)
	match row.type:
		"choice":
			var group := ButtonGroup.new()
			for option in row.options:
				var b := W.PlateButton.new(option[1], "plate")
				b.custom_minimum_size = Vector2(176, 50)
				b.add_theme_font_size_override("font_size", Brass.SIZE_NOTE)
				b.toggle_mode = true
				b.button_group = group
				b.button_pressed = str(Brass.settings().value(key)) == option[0]
				var v: String = option[0]
				b.pressed.connect(func(): Brass.settings().set_value(key, v))
				control_box.add_child(b)
		"slider":
			var dial := W.Dial.new(row.min, row.max, row.step)
			dial.value = float(Brass.settings().value(key))
			var readout := Brass.label("", Brass.SIZE_BODY, Brass.BRASS_HI, false)
			readout.custom_minimum_size = Vector2(64, 0)
			readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			var unit: String = row.unit
			var render := func(v: float): readout.text = "%d%s" % [int(v), unit]
			render.call(dial.value)
			dial.value_changed.connect(func(v: float):
				render.call(v)
				Brass.settings().set_value(key, int(v)))
			control_box.add_child(dial)
			control_box.add_child(readout)
		"lever":
			control_box.custom_minimum_size = Vector2(140, 0)
			var lever := W.Lever.new()
			lever.button_pressed = bool(Brass.settings().value(key))
			lever.toggled.connect(func(on: bool): Brass.settings().set_value(key, on))
			control_box.add_child(lever)
	return line

class _Divider extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(12, 0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED: queue_redraw()
	func _draw() -> void:
		var x := size.x * 0.5
		draw_line(Vector2(x, 8), Vector2(x, size.y - 8), Color(Brass.BRASS_LINE, 0.8), 1.0, true)
		for y in [8.0, size.y - 8.0]: draw_circle(Vector2(x, y), 2.5, Brass.BRASS_LINE)
		Brass.gear(self, Vector2(x, size.y * 0.5), 6, 8, 0.0, Brass.BRASS, 1.2, 3, true)
