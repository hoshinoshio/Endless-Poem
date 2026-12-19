extends SceneTree

const Temporal = preload("res://scripts/authority/temporal_controller.gd")
const Config = preload("res://scripts/authority/time_card_config.gd")
var failed := false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var controller := Temporal.new({"history_limit": 8})
	var primary := _target(controller, "primary", 0.0)
	var nearby := _target(controller, "nearby", 100.0)
	var distant := _target(controller, "distant", 250.0)
	_target(controller, "fixed", 500.0, false)
	_target(controller, "unchanged", 750.0, true, func(): return false)
	_check(not controller.apply_card("stop", "primary"), "TIME-01", "未解锁时拒绝施放")
	controller.set_unlocked(true)
	_check(not controller.apply_card("stop", "missing"), "TIME-02", "未注册目标拒绝施放")
	var invalid_mana := [NAN, INF, -1.0, 0.0]
	for i in invalid_mana.size():
		var mana: float = invalid_mana[i]
		_check(not controller.apply_card("stop", "primary", mana), "TIME-03-%d" % (i + 1),
			"拒绝魔力 %s" % str(mana))

	var boundary: Array = []
	controller.boundary_probed.connect(func(card, id): boundary.append([card, id]))
	_check(not controller.apply_card("reverse", "fixed") and boundary == [["reverse", "fixed"]],
		"TIME-04", "倒转不可倒转目标时拒绝施放并发送边界信号")
	_check(not controller.apply_card("reverse", "unchanged") and boundary.size() == 1,
		"TIME-05", "无近期变化时拒绝倒转，且不发送边界信号")

	var radii := [[0.0, 0.0], [0.5, 92.5], [1.0, 185.0], [1.5, 185.0]]
	for i in radii.size():
		var row: Array = radii[i]
		_check(is_equal_approx(Config.cast_radius(row[0]), row[1]), "TIME-06-%d" % (i + 1),
			"魔力 %.1f 对应施放半径 %.1f" % [row[0], row[1]])

	_check(controller.apply_card("stop", "primary", 0.25)
		and controller.get_target_mode("primary") == "stop"
		and controller.get_target_mode("nearby") == "normal",
		"TIME-07", "低魔力静止仅覆盖主目标")
	_check(not controller.apply_card("stop", "nearby"), "TIME-08", "冷却期间拒绝再次施放静止")
	controller.advance(0.25)
	_check(is_zero_approx(primary.value) and is_equal_approx(nearby.value, 0.25),
		"TIME-09", "静止目标停止推进，附近未命中目标照常推进")
	controller.advance(Config.CARDS.stop.cooldown)
	_check(controller.can_cast("stop") and controller.get_target_mode("primary") == "normal",
		"TIME-10", "静止结束且冷却恢复后可再次施放")

	var before := Vector3(primary.value, nearby.value, distant.value)
	var cast := controller.apply_card("fast_forward", "primary", 1.0)
	controller.advance(0.25)
	var after := Vector3(primary.value, nearby.value, distant.value)
	_check(cast and (after - before).is_equal_approx(Vector3(0.5, 0.5, 0.25)),
		"TIME-11", "满魔力加速使主目标和邻近目标两倍推进，范围外保持原速")

	var notices: Array = []
	var unregister_on_notice := func(_card: String, id: String, _category: String):
		notices.append(id)
		if id == "primary": controller.unregister_target("nearby")
	controller.card_applied.connect(unregister_on_notice)
	cast = controller.apply_card("stop", "primary", 1.0)
	controller.card_applied.disconnect(unregister_on_notice)
	_check(cast and notices == ["primary"] and controller.get_target_mode("nearby").is_empty(),
		"TIME-12", "施放通知期间注销的目标不再接收后续通知")

	controller.reset_target_history("primary")
	var rewind_start: float = primary.value
	controller.advance(12 * Config.HISTORY_INTERVAL)
	var count: int = controller.get_presentation().targets.primary.history_count
	cast = controller.apply_card("reverse", "primary", 1.0)
	_check(count == 8 and cast and is_equal_approx(primary.value, rewind_start + 5 * Config.HISTORY_INTERVAL),
		"TIME-13", "倒转最远退到八帧历史中最早保留的一帧")
	controller.advance(Config.HISTORY_INTERVAL)
	_check(is_equal_approx(primary.value, rewind_start + 6 * Config.HISTORY_INTERVAL),
		"TIME-14", "倒转后从恢复的快照继续正常推进")
	quit(1 if failed else 0)

func _target(controller: Temporal, id: String, x: float, rewindable := true,
		recent := Callable()) -> Dictionary:
	var state := {"value": 0.0}
	controller.register_target(id, id, func(): return Rect2(x, 0, 10, 10),
		func(): return state, func(frame): state.value = frame.value,
		func(delta): state.value += delta, "scene", rewindable, recent)
	return state

func _check(passed: bool, id: String, detail: String) -> void:
	failed = failed or not passed
	print(("PASS " if passed else "FAIL ") + id + " " + (detail if passed else "预期未达成：" + detail))
