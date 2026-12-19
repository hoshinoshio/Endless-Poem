extends SceneTree

const Navigation = preload("res://scripts/exploration/fork_navigation.gd")
const Map = preload("res://scripts/exploration/chapter_map.gd")
const UPPER := "lamp_upper"
const MIDDLE := "lamp_middle"
const ENTRY := "tutorial_upper"
var failed := false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var navigation := Navigation.new()
	var changed := navigation.select(MIDDLE)
	var repeated := navigation.select(MIDDLE)
	var switched := navigation.select(UPPER)
	_check(changed and not repeated and switched and navigation.selected == {UPPER: true},
		"FORK-01", "切换路线时替换原选线，重复选择同一路线不改变状态")
	_check(navigation.select("") and not navigation.select("") and navigation.selected.is_empty(),
		"FORK-02", "清空选线后再次清空保持幂等")

	var entry: Vector2
	for path in Map.fork_paths():
		if path.id == ENTRY: entry = path.points[0]
	var hint := navigation.proximity(entry, true)
	_check(hint.get("visible", false) and hint.get("id") == ENTRY and hint.get("side") == 0,
		"FORK-03", "站在有效路线入口时显示该入口的提示")
	_check(not navigation.proximity(entry, false).visible, "FORK-04", "离地时隐藏岔路提示")
	_check(not navigation.begin(hint, 0, entry) and navigation.active.is_empty(),
		"FORK-05", "拒绝方向 0 且保持未激活")
	_check(navigation.begin(hint, -1, entry) and navigation.active.get("direction") == -1
		and navigation.selected.has(ENTRY), "FORK-06", "方向 -1 激活上层路线")
	_check(not navigation.proximity(entry, true).visible, "FORK-07", "已激活的岔路行进中隐藏提示")
	navigation.adopt_position(entry)
	navigation.select("")
	_check(navigation.begin(navigation.proximity(entry, true), 1, entry)
		and navigation.active.get("direction") == 1 and navigation.active.get("lower")
		and navigation.selected.is_empty(), "FORK-08", "方向 1 激活沿公共地面的下层路线")

	# x = 5000 同时穿过高度分别为 1590 和 1860 的两层平台。
	_check(navigation.landing_route(Vector2(5000, 1500)) == UPPER
		and navigation.landing_route(Vector2(5000, 1700)) == MIDDLE,
		"FORK-09", "落地优先选择脚下最高平台，忽略脚上方的平台")
	navigation.manual_axis = -0.5
	navigation.jumping = true
	var snapshot := navigation.capture()
	navigation.adopt_position(Vector2(5000, 1600))
	_check(navigation.selected == {UPPER: true} and navigation.active.is_empty() and not navigation.jumping,
		"FORK-10", "按坐标吸附到最近平台，并清除行进与跳跃状态")
	navigation.adopt_position(Vector2(5000, Map.ground_y(5000)))
	_check(navigation.selected.is_empty(), "FORK-11", "坐标回到地面时清除平台选线")
	navigation.manual_axis = 0.0
	navigation.restore(snapshot)
	_check(navigation.capture() == snapshot, "FORK-12", "恢复行进、选线、移动轴与跳跃快照")
	quit(1 if failed else 0)

func _check(passed: bool, id: String, detail: String) -> void:
	failed = failed or not passed
	print(("PASS " if passed else "FAIL ") + id + " " + (detail if passed else "预期未达成：" + detail))
