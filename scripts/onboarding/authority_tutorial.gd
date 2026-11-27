extends Control
signal step_changed(step: int)
const FONT = preload("res://assets/fonts/SourceHanSansSC-Regular.otf")
const Brass = preload("res://scripts/ui/brass/brass.gd")
const W = preload("res://scripts/ui/brass/brass_widgets.gd")
const HINTS = ["引路灯熄灭了。前方的装置也停摆了。", "停摆装置位于上方的低台。", "装置的齿轮卡住了。"]
var _step = 0
var _hint: Label
var _plate: Control

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var holder := CenterContainer.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	holder.offset_top = 36
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	_plate = W.Frame.new(Vector2(34, 18), 10)
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(_plate)
	var row := Brass.hbox(16)
	_plate.add_child(row)
	row.add_child(W.GearIcon.new(11, 10, 0.4))
	_hint = Brass.label("", 22, Brass.TEXT, false)
	row.add_child(_hint)
	Brass.settings().changed.connect(func(key: String): if key == "gameplay/hints": _refresh())
	_refresh()

func configure(step: int) -> void:
	_step = clampi(step,0,3)
	_refresh()

func observe(event: String, _data: Dictionary = {}) -> void:
	if (_step == 0 and event == "walked") or (_step == 1 and event == "jump_landed"):
		_step += 1
		_refresh()
		step_changed.emit(_step)

func _refresh() -> void:
	visible = _step < 3
	if is_instance_valid(_hint): _hint.text = HINTS[_step] if visible else ""
	if is_instance_valid(_plate): _plate.visible = Brass.settings().hints_enabled()

func presentation_state() -> Dictionary:
	return {"step":_step,"complete":_step == 3,"hint":HINTS[_step] if _step < 3 else ""}
