extends SceneTree

const Stack = preload("res://scripts/ui/brass/screen_stack.gd")
const SettingsScript = preload("res://scripts/ui/settings.gd")
const SCALE := "display/ui_scale"
const DRAG := "gameplay/drag_slowmo"
var failed := false

class BackScreen extends Control:
	var consume := true
	func on_back() -> bool:
		return consume

class MemorySettings extends SettingsScript:
	var saved := 0
	# Keep the real setter and reset behavior, with persistence confined to memory.
	func _save() -> void:
		saved += 1

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var stack := Stack.new()
	var underlay := Control.new()
	root.add_child(underlay)
	root.add_child(stack)
	stack.underlay = underlay
	var empty_back := stack.back()
	stack.pop()
	_check(not empty_back and stack.is_empty(), "UI-01", "空栈返回 false，弹栈后仍为空")

	var base := Control.new()
	stack.push(base)
	var modal := BackScreen.new()
	stack.push(modal)
	_check(stack.top() == modal and _disabled(base) and _disabled(underlay),
		"UI-02", "压栈时禁用底层键盘焦点和鼠标交互")
	_check(stack.back() and stack.top() == modal, "UI-03", "顶层 on_back 消费返回事件并保留页面")
	modal.consume = false
	_check(stack.back() and stack.top() == base and _live(base) and _disabled(underlay),
		"UI-04", "顶层正常退栈后仅恢复下一层交互")
	stack.pop()
	_check(stack.is_empty() and _live(underlay), "UI-05", "最后一层弹出后恢复底页交互")
	stack.queue_free()
	underlay.queue_free()

	var settings := MemorySettings.new()
	var signals: Array = []
	settings.changed.connect(func(key): signals.append(key))
	settings.set_value("test/unknown", 123)
	_check(settings.value("test/unknown") == null and signals.is_empty() and settings.saved == 0,
		"SET-01", "未知设置键不保存、不发信号，也不进入配置")
	var scales := [[50, 0.8], [80, 0.8], [100, 1.0], [140, 1.4], [200, 1.4]]
	for i in scales.size():
		var row: Array = scales[i]
		settings.set_value(SCALE, row[0])
		_check(is_equal_approx(settings.ui_scale(), row[1]), "SET-02-%d" % (i + 1),
			"缩放设置 %d 对应倍率 %.1f" % [row[0], row[1]])
	var speeds := [[1, 0.02], [2, 0.02], [5, 0.05], [30, 0.30], [50, 0.30]]
	for i in speeds.size():
		var row: Array = speeds[i]
		settings.set_value(DRAG, row[0])
		_check(is_equal_approx(settings.drag_time_scale(), row[1]), "SET-03-%d" % (i + 1),
			"拖牌设置 %d 对应流速 %.2f" % [row[0], row[1]])
	settings.reset([SCALE, DRAG])
	_check(settings.value(SCALE) == 100 and settings.value(DRAG) == 5,
		"SET-04", "重置后恢复默认界面缩放与拖牌流速")
	settings.free()
	await process_frame
	quit(1 if failed else 0)

func _disabled(screen: Control) -> bool:
	return screen.focus_behavior_recursive == Control.FOCUS_BEHAVIOR_DISABLED \
		and screen.mouse_behavior_recursive == Control.MOUSE_BEHAVIOR_DISABLED

func _live(screen: Control) -> bool:
	return screen.focus_behavior_recursive == Control.FOCUS_BEHAVIOR_INHERITED \
		and screen.mouse_behavior_recursive == Control.MOUSE_BEHAVIOR_INHERITED

func _check(passed: bool, id: String, detail: String) -> void:
	failed = failed or not passed
	print(("PASS " if passed else "FAIL ") + id + " " + (detail if passed else "预期未达成：" + detail))
