extends Control

const Brass = preload("res://scripts/ui/brass/brass.gd")
const W = preload("res://scripts/ui/brass/brass_widgets.gd")
const UiRoot = preload("res://scripts/ui/brass/ui_root.gd")
const ScreenStack = preload("res://scripts/ui/brass/screen_stack.gd")
const SettingsScreen = preload("res://scripts/ui/settings_screen.gd")
const CollectionStore = preload("res://scripts/progression/collection_store.gd")
const StartMenu = preload("res://scripts/ui/start_menu.gd")
const ExplorationSession = preload("res://scripts/exploration/exploration_session.gd")
const Temporal = preload("res://scripts/authority/temporal_controller.gd")
const TimeCard = preload("res://scripts/authority/time_card.gd")
const CHAPTER = "第一章 · 失刻星台"
var exploration_session
var start_menu
var save_path = "user://chapter_one.json"
var store = CollectionStore.new()
var ui: Control
var page: Control
var stack
var overlay: Control:
	get: return stack.top() if stack != null else null
var return_button
var screen = "start_menu"
var evidence = []
var record_choice = ""

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = Brass.theme()
	ui = UiRoot.new()
	ui.z_index = 100
	add_child(ui)
	page = Control.new()
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.add_child(page)
	stack = ScreenStack.new()
	stack.underlay = page
	ui.add_child(stack)
	load_progress()
	show_start_menu()

func show_start_menu():
	if is_instance_valid(exploration_session):
		exploration_session.suspend_session()
		load_progress()
	clear_page("start_menu")
	start_menu = StartMenu.new()
	page.add_child(start_menu)
	start_menu.set_continue_available(is_instance_valid(exploration_session) or bool(store.data.get("exploration_run",{}).get("active",false)))
	start_menu.action_requested.connect(_start_menu_action)
	start_menu.focus_default.call_deferred()

func _start_menu_action(action: String):
	match action:
		"new": start_exploration_session(true)
		"continue": continue_session_exploration()
		"authority": show_time_authority_collection()
		"journal": show_journal()
		"settings": show_settings()
		"quit": get_tree().quit()

func continue_session_exploration():
	if is_instance_valid(exploration_session):
		close_overlay()
		ui.visible = false
		screen = "exploration"
		exploration_session.resume_session()
	elif store.data.get("exploration_run",{}).get("active",false):
		start_exploration_session(false)

func start_exploration_session(new_exploration: bool):
	close_overlay()
	if is_instance_valid(exploration_session):
		exploration_session.suspend_session()
		remove_child(exploration_session)
		exploration_session.queue_free()
	ui.visible = false
	screen = "exploration"
	exploration_session = ExplorationSession.new()
	add_child(exploration_session)
	exploration_session.return_to_menu.connect(show_start_menu)
	exploration_session.configure(store,new_exploration)

func clear_page(new_screen: String):
	if is_instance_valid(exploration_session): exploration_session.suspend_session()
	ui.visible = true
	close_overlay()
	for child in page.get_children():
		page.remove_child(child)
		child.queue_free()
	screen = new_screen
	if new_screen == "start_menu": return
	var backdrop = ColorRect.new()
	backdrop.color = Brass.INK_DEEP
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(backdrop)
	var path = "res://assets/chapter1/observatory_courtyard.png"
	if ResourceLoader.exists(path):
		var art = TextureRect.new()
		art.texture = load(path)
		art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.modulate = Color(0.42, 0.40, 0.38, 0.55)
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		page.add_child(art)
	page.add_child(_HeaderBand.new())
	var bar := Brass.margin(null, 36, 0)
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.offset_bottom = 86
	page.add_child(bar)
	var row := Brass.hbox(18)
	bar.add_child(row)
	row.add_child(W.GearIcon.new(14, 12, 0.3))
	row.add_child(_vcenter(Brass.label("未尽之诗", 28, Brass.TEXT, false)))
	row.add_child(_vcenter(Brass.label(CHAPTER, Brass.SIZE_NOTE, Brass.BRASS, false)))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(spacer)
	for entry in [["日志", show_journal], ["操作", show_help], ["设置", show_settings]]:
		var b := W.PlateButton.new(entry[0], "quiet")
		b.custom_minimum_size = Vector2(118, 50)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(entry[1])
		row.add_child(b)

func _vcenter(c: Control) -> Control:
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return c

func show_time_authority_collection():
	clear_page("collection")
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_top = 86
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(center)
	var col := Brass.vbox(28)
	col.custom_minimum_size = Vector2(1000, 0)
	center.add_child(col)
	col.add_child(W.header("时间权柄"))
	var gifts: Array = store.get_authority_loadout()
	if gifts.is_empty():
		var frame := W.Frame.new(Vector2(44, 40))
		var inner := Brass.hbox(28)
		frame.add_child(inner)
		inner.add_child(W.GearIcon.new(34, 14, 0.15))
		var text := Brass.vbox(8)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.add_child(Brass.label("权柄尚未显现。", Brass.SIZE_HEADING, Brass.TEXT, false))
		text.add_child(Brass.label("在星台阶梯上方修好停摆的装置后，停止、快进与倒退三张时间权柄会收录在这里。", Brass.SIZE_BODY, Brass.TEXT_MUTED))
		inner.add_child(text)
		col.add_child(frame)
	else:
		var cards := Brass.hbox(40)
		cards.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_child(cards)
		var catalog = Temporal.card_catalog()
		for i in gifts.size():
			var holder := Control.new()
			holder.custom_minimum_size = TimeCard.DESIGN_SIZE * 0.9
			holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var face = TimeCard.new()
			face.card_scale = 0.9
			holder.add_child(face)
			for entry in catalog:
				if entry.id == gifts[i].type: face.configure(entry)
			cards.add_child(holder)
	var footer := Brass.hbox(0)
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(footer)
	return_button = W.PlateButton.new("返回主菜单", "primary")
	return_button.custom_minimum_size = Vector2(300, 58)
	return_button.pressed.connect(show_start_menu)
	footer.add_child(return_button)
	return_button.grab_focus.call_deferred()

func _unhandled_input(event):
	if screen == "exploration": return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if not stack.is_empty(): stack.back()
		elif screen != "start_menu": show_start_menu()
		get_viewport().set_input_as_handled()

## Opens a brass dialog on the stack and returns the column to fill.
func modal(title_value: String, width := 1040.0) -> VBoxContainer:
	var screen_node := Control.new()
	screen_node.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(Brass.INK_SUNK, 0.74)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen_node.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen_node.add_child(center)
	var frame := W.Frame.new(Vector2(48, 38))
	frame.custom_minimum_size = Vector2(width, 0)
	center.add_child(frame)
	var col := Brass.vbox(20)
	frame.add_child(col)
	col.add_child(W.header(title_value))
	var body := Brass.vbox(18)
	body.name = "Body"
	col.add_child(body)
	col.add_child(W.Rule.new())
	var footer := Brass.hbox(16)
	footer.alignment = BoxContainer.ALIGNMENT_END
	col.add_child(footer)
	var hint := Brass.label("Esc 也可关闭", Brass.SIZE_NOTE, Brass.TEXT_MUTED, false)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	footer.add_child(hint)
	var close := W.PlateButton.new("关闭", "primary")
	close.custom_minimum_size = Vector2(180, 54)
	close.pressed.connect(close_overlay)
	footer.add_child(close)
	stack.push(screen_node)
	return body

func close_overlay():
	if stack != null: stack.clear()

func show_settings():
	var s := SettingsScreen.new()
	s.close_requested.connect(func(): stack.pop())
	stack.push(s)

func show_help():
	close_overlay()
	var body := modal("操作说明")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 28)
	grid.add_theme_constant_override("v_separation", 12)
	body.add_child(grid)
	for row in [[["A", "D"], "或", ["←", "→"], "左右移动"], [["Shift"], "", [], "按住奔跑"], [["空格"], "", [], "跳跃，优先落上高路"], [["E"], "", [], "与附近的人或装置互动"],
			[["W", "S"], "", [], "岔路口选上路或下路"], [["左键拖动"], "", [], "把时间卡拖到对象上施放"], [["右键"], "或", ["Esc"], "取消正在拖动的卡牌"], [["Esc"], "", [], "暂停，打开暂停仪表盘"]]:
		var keys := Brass.hbox(8)
		keys.custom_minimum_size = Vector2(300, 0)
		for k in row[0]: keys.add_child(_Key.new(k))
		if not str(row[1]).is_empty(): keys.add_child(_vcenter(Brass.label(row[1], Brass.SIZE_NOTE, Brass.TEXT_MUTED, false)))
		for k in row[2]: keys.add_child(_Key.new(k))
		grid.add_child(keys)
		grid.add_child(_vcenter(Brass.label(row[3], Brass.SIZE_BODY, Brass.TEXT, false)))
	body.add_child(W.Rule.new())
	var cards := Brass.hbox(20)
	body.add_child(cards)
	for entry in [["时间：静止", "让对象停在当前状态。"], ["时间：加速", "让对象的时间加速流逝。"], ["时间：倒转", "让对象沿刚才的轨迹回退。"]]:
		var c := Brass.vbox(6)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.add_child(Brass.label(entry[0], Brass.SIZE_HEADING - 2, Brass.BRASS_HI, false))
		c.add_child(Brass.label(entry[1], Brass.SIZE_BODY, Brass.TEXT_MUTED))
		cards.add_child(c)
	body.add_child(Brass.label("修好停摆装置后取得这三张卡。效果与数值仍在原型阶段，之后会调整。", Brass.SIZE_NOTE, Brass.TEXT_MUTED))

func show_journal():
	close_overlay()
	var body := modal("调查日志")
	body.add_child(Brass.label("日志把亲眼证实的事、别人转述的记录和尚未确认的推测分开记下，不替冲突的记录判定真伪。", Brass.SIZE_BODY, Brass.TEXT_MUTED))
	var cols := Brass.hbox(36)
	body.add_child(cols)
	var proof := _journal_column("已证实", Brass.PATINA)
	if evidence.is_empty(): proof.add_child(Brass.label("尚未取得证据。调查断桥、证人与时间锚可以获得。", Brass.SIZE_BODY, Brass.TEXT_MUTED))
	for item in evidence: proof.add_child(Brass.label("◆  " + str(item), Brass.SIZE_BODY, Brass.TEXT))
	if evidence.has("断桥刻痕"): proof.add_child(Brass.label("切片只是观察：同一次救援的失败没有被改写。", Brass.SIZE_BODY, Brass.TEXT_MUTED))
	cols.add_child(proof.get_parent().get_parent())
	var told := _journal_column("转述 · 待核对", Brass.BRASS_HI)
	told.add_child(Brass.label("《观测环刻录》：桥先断，钟后响。", Brass.SIZE_BODY, Brass.TEXT))
	told.add_child(Brass.label("《暮笙手记》：钟先响，众人想看完星升。", Brass.SIZE_BODY, Brass.TEXT))
	told.add_child(Brass.label("月璃的推测", Brass.SIZE_NOTE, Brass.BRASS))
	told.add_child(Brass.label("凝固的黄昏留住了人，也使道别无从发生。", Brass.SIZE_BODY, Brass.TEXT_MUTED))
	told.add_child(Brass.label("带走的原件：" + (record_choice if not record_choice.is_empty() else "尚未决定"), Brass.SIZE_BODY, Brass.TEXT))
	cols.add_child(told.get_parent().get_parent())

## A sunk sub-card inside a dialog: same ink and brass as the panel around it.
func _journal_column(title: String, accent: Color) -> VBoxContainer:
	var card := W.Frame.new(Vector2(28, 24), 10)
	card.opacity = 0.75
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0, 300)
	var col := Brass.vbox(12)
	card.add_child(col)
	col.add_child(Brass.label(title, Brass.SIZE_HEADING, accent, false))
	var items := Brass.vbox(10)
	col.add_child(items)
	return items

func load_progress():
	if not store.initialize_time_authority(save_path):
		push_error(store.last_error)
		return
	evidence = store.data.get("evidence", [])
	record_choice = store.data.get("record_choice", "")

## Brass band behind the page header.
class _HeaderBand extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		offset_bottom = 86
	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED: queue_redraw()
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		Brass.fill_gradient(self, PackedVector2Array([r.position, Vector2(r.end.x, 0), r.end, Vector2(0, r.end.y)]), Color(Brass.INK_RAISED, 0.96), Color(Brass.INK_DEEP, 0.96))
		draw_line(Vector2(0, size.y - 1), Vector2(size.x, size.y - 1), Brass.BRASS, 2.0)
		draw_line(Vector2(0, size.y - 6), Vector2(size.x, size.y - 6), Color(Brass.BRASS_LINE, 0.6), 1.0)
		Brass.ticks(self, Vector2(36, size.y - 7), size.x - 72)

## Keyboard key label for the help page.
class _Key extends Control:
	var key := ""
	func _init(k: String) -> void:
		key = k
		var w := Brass.FONT.get_string_size(k, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		custom_minimum_size = Vector2(maxf(44.0, w + 26.0), 40)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		Brass.keycap(self, Rect2(Vector2.ZERO, size))
		draw_string(Brass.FONT, Vector2(0, 27), key, HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, Brass.TEXT)
