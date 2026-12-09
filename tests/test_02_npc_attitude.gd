extends SceneTree

const Attitude = preload("res://scripts/exploration/npc_attitude.gd")
const NPC := "musheng"
var failed := false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var attitude := Attitude.new()
	var boundaries := [[-60, "敌对"], [-59, "警惕"], [-20, "警惕"], [-19, "中立"],
		[19, "中立"], [20, "友善"], [59, "友善"], [60, "信赖"]]
	for i in boundaries.size():
		var row: Array = boundaries[i]
		_check(Attitude.tier(row[0]) == row[1], "NPC-01-%d" % (i + 1),
			"态度 %d 属于%s" % [row[0], row[1]])

	var entry := attitude.entry(NPC)
	attitude.apply(NPC, "buff")
	_check(entry.value == 15 and entry.buff_remaining == 60.0, "NPC-02", "首次正向效果增加 15 点并启动 60 秒冷却")
	attitude.advance(59.0)
	attitude.apply(NPC, "buff")
	_check(entry.value == 15 and entry.buff_remaining == 1.0, "NPC-03", "冷却内重复施加正向效果无效")
	attitude.advance(1.0)
	attitude.apply(NPC, "buff")
	_check(entry.value == 30, "NPC-04", "满 60 秒可再次获得正向态度增益")

	entry.value = 95
	attitude.advance(60.0)
	attitude.apply(NPC, "buff")
	_check(entry.value == 100, "NPC-05", "态度上限钳制为 100")
	entry.value = -40
	var harm := attitude.apply(NPC, "harm")
	_check(harm.tier == "敌对" and not attitude.can_interact(NPC), "NPC-06", "伤害导致敌对并锁定交互")
	attitude.apply(NPC, "harm")
	_check(entry.value == -100, "NPC-07", "态度下限钳制为 -100")
	attitude.soften_after_retry(NPC)
	_check(attitude.can_interact(NPC) and entry.value == -20 and entry.buff_remaining == 0.0,
		"NPC-08", "重试后恢复交互，态度提升至警惕下界并清除冷却")

	entry.value = 20
	var first := attitude.interaction_rewards(NPC)
	var again := attitude.interaction_rewards(NPC)
	_check(first.evidence == [Attitude.EXTRA] and first.gifts.is_empty() and again.evidence.is_empty(),
		"NPC-09", "友善时首次领取额外情报，重复交谈不给同一情报")
	entry.value = 60
	first = attitude.interaction_rewards(NPC)
	again = attitude.interaction_rewards(NPC)
	_check(first.gifts == ["无针的银面表盖"] and again.gifts.is_empty(),
		"NPC-10", "信赖时首次获赠表盖，第二次交谈不重复赠送")

	attitude.apply(NPC, "buff")
	var run := {}
	attitude.save_into(run)
	var restored := Attitude.new()
	restored.load_run(run)
	_check(restored.entry(NPC) == entry and restored.interaction_rewards(NPC) == {"evidence": [], "gifts": []},
		"NPC-11", "态度、冷却、情报和赠礼状态往返一致")
	quit(1 if failed else 0)

func _check(passed: bool, id: String, detail: String) -> void:
	failed = failed or not passed
	print(("PASS " if passed else "FAIL ") + id + " " + (detail if passed else "预期未达成：" + detail))
