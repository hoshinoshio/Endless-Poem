extends SceneTree

const MAIN = preload("res://scenes/main.tscn")
const Menu = preload("res://scripts/ui/start_menu.gd")
const SettingsScreen = preload("res://scripts/ui/settings_screen.gd")
const Session = preload("res://scripts/exploration/exploration_session.gd")
const World = preload("res://scripts/exploration/exploration_world.gd")
const Dialogue = preload("res://scripts/story/dialogue_overlay.gd")
var failed := false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var main = MAIN.instantiate()
	var path := "user://test_se_main_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	main.save_path = path
	root.add_child(main)
	await process_frame
	_check(main.screen == "start_menu" and main.start_menu is Menu and main.start_menu.is_visible_in_tree()
		and main.stack.is_empty() and main.start_menu.buttons["continue"].disabled,
		"SYS-01", "主控启动到开始菜单，独立空档下继续探索不可用")
	if main.start_menu is Menu:
		await _open_overlays(main)
		await _start_exploration(main)

	var session: Node = main.exploration_session
	var world: Node = session.world if is_instance_valid(session) else null
	main.queue_free()
	await process_frame
	await process_frame
	_check(not is_instance_valid(main) and not is_instance_valid(session) and not is_instance_valid(world),
		"SYS-08", "主控关闭后释放菜单、探索会话和世界节点")
	var cleaned := true
	for suffix in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(path + suffix):
			cleaned = DirAccess.remove_absolute(path + suffix) == OK and cleaned
	_check(cleaned, "SYS-09", "移除整合测试临时档")
	quit(1 if failed else 0)

func _open_overlays(main) -> void:
	main.start_menu.buttons["settings"].pressed.emit()
	await process_frame
	_check(main.stack.top() is SettingsScreen, "SYS-02", "从开始菜单打开设置覆盖层")
	_escape()
	_check(main.stack.is_empty() and main.screen == "start_menu", "SYS-03", "Esc 关闭设置并返回开始菜单")

	# 当前开始菜单没有帮助按钮，操作说明由主控的帮助入口打开。
	main.show_help()
	await process_frame
	var help: Control = main.stack.top()
	_check(help != null and help.find_child("Body", true, false) != null,
		"SYS-04", "操作说明打开在主控的覆盖层栈中")
	_escape()
	_check(main.stack.is_empty() and main.screen == "start_menu", "SYS-05", "Esc 关闭操作说明并返回开始菜单")

func _start_exploration(main) -> void:
	main.start_menu.buttons["new"].pressed.emit()
	var session = main.exploration_session
	var opened: bool = main.screen == "exploration" and session is Session and session.get_parent() == main \
		and session.mode == "opening" and is_instance_valid(session.opening)
	_check(opened, "SYS-06", "新的探索从菜单创建会话并加载开场")
	if not opened: return

	# 推进开场时钟，触发真实确认按钮及过场完成信号。
	var opening = session.opening
	opening.advance(12.5)
	opening.advance(0.5)
	opening.buttons["yes"].pressed.emit()
	opening.advance(1.0)
	var pact = session.stack.top()
	if pact is Dialogue:
		for i in pact.lines.size() * 2: pact.next.pressed.emit()
	await process_frame
	await physics_frame
	await process_frame

	var world = session.world
	var ready: bool = world is World and world.get_parent() == session and is_instance_valid(world.player) \
		and is_instance_valid(world.camera) and is_instance_valid(world.story_props) and world.temporal != null \
		and world.fork_navigation != null and is_instance_valid(session.hand) and is_instance_valid(session.status_bar)
	_check(ready and session.mode == "explore" and session.can_interact() and not world.paused
		and session.story.flags.get("prologue_pact_done", false) and session.store.data.exploration_run.active,
		"SYS-07", "通过开场与对话进入可操作探索，场景、玩家、时间权柄、剧情和界面均已装载")

func _escape() -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_ESCAPE
	event.pressed = true
	root.push_input(event)

func _check(passed: bool, id: String, detail: String) -> void:
	failed = failed or not passed
	print(("PASS " if passed else "FAIL ") + id + " " + (detail if passed else "预期未达成：" + detail))
