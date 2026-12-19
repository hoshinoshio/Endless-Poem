extends Control

signal closed
signal filed(question_id: String, clue_id: String)

const Brass = preload("res://scripts/ui/brass/brass.gd")
const W = preload("res://scripts/ui/brass/brass_widgets.gd")
const Ending = preload("res://scripts/story/chapter1_ending.gd")
const Data = preload("res://scripts/story/chapter1_story_data.gd")

class RecordButton extends W.PlateButton:
	var record_id: String
	func _get_drag_data(_at: Vector2) -> Variant:
		var preview := Label.new()
		preview.text = text
		set_drag_preview(preview)
		return {"clue": record_id}

class QuestionButton extends W.PlateButton:
	var book: Control
	var question_id: String
	func _can_drop_data(_at: Vector2, data: Variant) -> bool:
		return data is Dictionary and data.has("clue")
	func _drop_data(_at: Vector2, data: Variant) -> void:
		book.submit(question_id, data.clue)

var state
var tutorial := false
var selected := ""
var bag := false
var content: VBoxContainer
var feedback: Label
var persist: Callable
var field_action: Callable

func _ready() -> void:
	theme = Brass.theme()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.04, 0.025, 0.045, 0.92)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var panel := W.Frame.new(Vector2(28, 20), 14)
	add_child(panel)
	panel.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	panel.offset_left = 36
	panel.offset_right = -36
	panel.offset_top = 30
	panel.offset_bottom = -30
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 10)
	panel.add_child(content)
	rebuild()

func _label(parent: Control, value: String, font_size := 19, tint := Color("#ebdbc5")) -> Label:
	var label := Label.new()
	label.text = value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	parent.add_child(label)
	return label

func _button(parent: Control, value: String, action: Callable) -> Button:
	var button := W.PlateButton.new()
	button.text = value
	parent.add_child(button)
	button.pressed.connect(action)
	return button

func _scroll(parent: Control) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(column)
	return column

func rebuild(message := "") -> void:
	for node in content.get_children():
		content.remove_child(node)
		node.queue_free()
	var header := HBoxContainer.new()
	content.add_child(header)
	var title := _label(header, "魔法书  ·  事故时序", 34, Color("#f5c881"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var close := _button(header, "合上  [Esc]", func(): closed.emit())
	close.grab_focus()
	_label(content, "聚焦教学 2/2   将《星震纸卷》放入「桥为什么会断？」" if tutorial else "拖放旧物，或先选旧物再点问题。", 19)
	var spread := HBoxContainer.new()
	spread.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spread.add_theme_constant_override("separation", 18)
	content.add_child(spread)
	var cases := _scroll(spread)
	cases.get_parent().size_flags_stretch_ratio = 2.15
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 8)
	cases.add_child(columns)
	for kind in ["cause", "process", "result"]:
		var column := VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.size_flags_stretch_ratio = 1.0
		column.custom_minimum_size.x = 1
		columns.add_child(column)
		_label(column, {"cause":"起因", "process":"经过", "result":"结果"}[kind], 24, Color("#e4b378"))
		for id in Data.QUESTIONS:
			var question: Dictionary = Data.QUESTIONS[id]
			if question.column != kind or not state.question_visible(id): continue
			var card := QuestionButton.new()
			card.book = self
			card.question_id = id
			card.text = "%s\n%s  ·  %s" % [question.title, "必答" if question.required else "选做", state.question_status_text(id)]
			card.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			card.custom_minimum_size.y = 66
			if tutorial and id == "bridge_cause": card.modulate = Color("#ffda91")
			column.add_child(card)
			card.pressed.connect(func(): submit(id, selected))
			for clue in state.journal_slots.get(id, []):
				var record: Dictionary = Data.CLUES.get(clue, Data.ORAL.get(clue, {}))
				var mark := " · 当事人口述" if clue == "musheng_notes" or Data.ORAL.has(clue) else ""
				_label(column, record.get("name", clue) + mark, 16)
			if state.flags.get("aftershock", false) and not state.is_question_solved(id):
				_label(column, "洛笺 · " + question.hint, 16, Color("#d4b083"))
	if state.flags.get("aftershock", false): _append_revisit_hints(cases)
	_append_epilogue(cases)
	var inventory := _scroll(spread)
	var tabs := HBoxContainer.new()
	inventory.add_child(tabs)
	_button(tabs, "事故旧物", func(): bag = false; rebuild())
	_button(tabs, "信物与收藏", func(): bag = true; rebuild())
	if bag:
		if state.flags.get("judgment_passed", false) or state.chapter_completed:
			_label(inventory, "时间权柄 · 三块铭刻已合拢", 20, Color("#f0c58f"))
		for id in state.items:
			var item_text := "『%s』" % Data.ITEMS.get(id, id)
			if id == "silver_cover" and Data.RELICS.has(id):
				item_text += "\n" + str(Data.RELICS[id].detail)
			_label(inventory, item_text, 19)
			if id == "load_bearing_bolt": _field_button(inventory, "交予怀瑾查验断栓", "huaijin")
			elif id in ["beacon_timing_plate", "banded_bolt"]: _field_button(inventory, "摆上观测环石桌", "musheng")
			elif id == "clock_master_key": _field_button(inventory, "前往主钟坛开盖", "clock_cover")
		for id in state.relics:
			var relic: Dictionary = Data.RELICS.get(id, {})
			_label(inventory, "%s · %s\n%s" % [relic.get("kind", ""), relic.get("name", id), relic.get("detail", "")], 17)
		for id in state.bookmarks:
			var bookmark: Dictionary = Data.RELICS.get(id, {})
			if not bookmark.is_empty():
				_label(inventory, "『%s』\n%s" % [bookmark.name, bookmark.detail], 18, Color("#f0c58f"))
		if state.items.is_empty() and state.relics.is_empty() and state.bookmarks.is_empty(): _label(inventory, "袋中空着。")
	else:
		for id in state.clues + state.oral_records:
			var record: Dictionary = Data.CLUES.get(id, Data.ORAL.get(id, {}))
			if record.is_empty(): continue
			var button := RecordButton.new()
			button.record_id = id
			var excerpt: bool = Ending.RECORDS.has(id) and not state.record_choice.is_empty() and state.record_choice != id
			var detail: String = Ending.RECORDS[id].excerpt if excerpt else record.detail
			button.text = record.name + (" · 洛笺摘录" if excerpt else "")
			button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			button.tooltip_text = detail
			inventory.add_child(button)
			if selected == id or (tutorial and id == "seismograph"): button.modulate = Color("#ffda91")
			button.pressed.connect(func():
				selected = id
				rebuild(detail))
			if selected == id:
				match id:
					"telegram_full", "dock_log": _field_button(inventory, "交予岑羽核对", "cenyu")
					"lantern_glove": _field_button(inventory, "交还烧焦皮手套", "return_glove")
					"bolt_crystal": _field_button(inventory, "请怀瑾对证", "huaijin")
		if state.clues.is_empty() and state.oral_records.is_empty(): _label(inventory, "尚未取得旧物。")
	feedback = _label(content, message, 18, Color("#f0c58f"))
	feedback.custom_minimum_size.y = 52
	content.add_child(W.Rule.new())
	_label(content, "时间轴", 21)
	var timeline := ScrollContainer.new()
	timeline.custom_minimum_size.y = 66
	timeline.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(timeline)
	var ticks := HBoxContainer.new()
	ticks.add_theme_constant_override("separation", 22)
	timeline.add_child(ticks)
	for entry in state.timeline_entries():
		var tick := _label(ticks, "%s\n%s%s" % [entry.tick, entry.name, " · " + entry.annotation if entry.has("annotation") else ""], 16, Color("#ffcf84") if entry.filed else Color("#bcaea5"))
		tick.autowrap_mode = TextServer.AUTOWRAP_OFF

func _append_revisit_hints(parent: Control) -> void:
	var cenyu_hint := "望港灯台那盏末灯还黑着。"
	if state.puzzles.get("lamp_lit", false):
		cenyu_hint = "末灯已经亮了，还差船坞的电报或离港簿交给岑羽核对。"
	var huaijin_hint := "桥拱工坊的老匠人还在等井底那截断栓。"
	if state.puzzles.get("bolt_probed", false):
		huaijin_hint = "稳住工坊的悬臂放大镜，再陪怀瑾核对断栓与旧记录。"
	elif state.puzzles.get("bolt_delivered", false):
		huaijin_hint = "回桥拱工坊，把碎灯与断栓的事跟怀瑾当面验清楚。"
	var destinations := {
		"cenyu": ["望港灯台的岑羽", cenyu_hint],
		"huaijin": ["桥拱检修坊的怀瑾", huaijin_hint],
		"musheng": ["观测环的暮笙", "带上钟桥先后的实证和山下的托付，到石桌旁找暮笙。"],
	}
	for id in destinations:
		var person: Dictionary = state.npc_story[id]
		var destination: Array = destinations[id]
		var hint := ""
		if person.needs_amends: hint = "去找%s，为先前的惊吓说句话。" % destination[0]
		elif not person.resolved: hint = destination[1]
		if not hint.is_empty(): _label(parent, "洛笺 · " + hint, 17, Color("#d4b083"))

func _append_epilogue(parent: Control) -> void:
	if not Ending.RECORDS.has(state.record_choice) and not state.perfect_epilogue: return
	parent.add_child(W.Rule.new())
	if state.perfect_epilogue:
		_label(parent, "洛笺的终章批注", 23, Color("#e4b378"))
		_label(parent, Ending.PERFECT_NOTE, 17)
	if Ending.RECORDS.has(state.record_choice):
		var other := "musheng_notes" if state.record_choice == "observatory_log" else "observatory_log"
		_label(parent, "留存原件 · " + Ending.RECORDS[state.record_choice].title, 21, Color("#f0c58f"))
		_label(parent, Data.CLUES[state.record_choice].detail, 17)
		_label(parent, "洛笺抄存 · " + Ending.RECORDS[other].title + "（摘录）", 21, Color("#e4b378"))
		_label(parent, Ending.RECORDS[other].excerpt, 17)
	if "brass_bookmark" in state.bookmarks:
		var bookmark: Dictionary = Data.RELICS.brass_bookmark
		_label(parent, "%s\n%s" % [bookmark.name, bookmark.detail], 18, Color("#f0c58f"))

func _field_button(parent: Control, label: String, target: String) -> void:
	if not field_action.is_valid(): return
	_button(parent, label, func():
		var hint: String = field_action.call(target)
		if not hint.is_empty(): feedback.text = "洛笺 · " + hint)

func submit(question_id: String, clue_id: String) -> void:
	if clue_id.is_empty(): return
	var previous: Dictionary = state.journal_slots.duplicate(true)
	if not state.place_clue(question_id, clue_id):
		selected = ""
		rebuild("洛笺 · 这件旧物记的好像不是这一桩呢。" if not tutorial else "洛笺 · 这件旧物写着「主桥待检」，试试放进「桥为什么会断？」。")
		return
	if persist.is_valid() and not persist.call():
		state.journal_slots = previous
		rebuild("进度暂未写入，请再试一次。")
		return
	selected = ""
	if tutorial and question_id == "bridge_cause" and clue_id == "seismograph": tutorial = false
	rebuild()
	filed.emit(question_id, clue_id)

func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END and is_inside_tree() and not get_viewport().gui_is_drag_successful() and is_instance_valid(feedback):
		feedback.text = "洛笺 · 这件旧物可以放进左页的问题栏。"

func _input(event: InputEvent) -> void:
	if is_visible_in_tree() and event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ESCAPE, KEY_J, KEY_TAB]:
		get_viewport().set_input_as_handled()
		closed.emit()
