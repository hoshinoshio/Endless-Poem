extends SceneTree

const Store = preload("res://scripts/progression/collection_store.gd")
const Story = preload("res://scripts/story/story_state.gd")
const Data = preload("res://scripts/story/chapter1_story_data.gd")
var failed := false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var path := "user://test_se_store_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	_test_store(path)
	var cleaned := true
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(path + suffix):
			cleaned = DirAccess.remove_absolute(path + suffix) == OK and cleaned
	_check(cleaned, "SAVE-10", "清理临时存档及其备份")
	_test_story()
	quit(1 if failed else 0)

func _test_store(path: String) -> void:
	var store := Store.new()
	var defaults := Story.new().metadata()
	defaults.merge({"unlocked_cards": [], "intro_refusal_count": 0, "active_ruleset": Store.TIME_RULESET})
	_check(store.initialize_time_authority(path) and FileAccess.file_exists(path)
		and defaults.keys().all(func(key): return store.data.get(key) == defaults[key]),
		"SAVE-01", "首次初始化落盘并补齐默认字段")
	var malformed := "{broken"
	var damaged := _write_text(path, malformed)
	# JSON.parse_string 会打印预期的解析错误，仅在此调用期间关闭引擎错误输出。
	var print_errors := Engine.print_error_messages
	Engine.print_error_messages = false
	var accepted := store.initialize_time_authority(path)
	Engine.print_error_messages = print_errors
	_check(damaged and not accepted and store.last_error == "存档格式无效，原文件已保留"
		and FileAccess.get_file_as_string(path) == malformed, "SAVE-02", "拒绝损坏 JSON 并保留原文")
	var backup := _write_text(path + ".bak", JSON.stringify({"visits": 7}))
	var removed := DirAccess.remove_absolute(path) == OK
	_check(backup and removed and store.initialize_time_authority(path) and store.data.get("visits") == 7
		and store.data.get("story_clues") == [] and not FileAccess.file_exists(path + ".bak"),
		"SAVE-03", "原档缺失时恢复遗留备份并为旧档补齐默认字段")
	var run := {"active": true, "chapter1_layout": true, "position": [450.0, 1900.0]}
	var checkpoint := {"active": true, "chapter1_layout": true, "position": [200.0, 1900.0]}
	_check(not store.unlock_authority_card("fast_forward", run, checkpoint)
		and store.get_authority_loadout().is_empty(), "SAVE-04", "跳过静止直接解锁加速被拒绝")
	var order := ["stop", "fast_forward", "reverse"]
	var ordered := order.all(func(card): return store.unlock_authority_card(card, run, checkpoint))
	_check(ordered and store.get_authority_loadout().map(func(card): return card.id) == order,
		"SAVE-05", "按静止、加速、倒转的顺序解锁")
	var before := FileAccess.get_file_as_string(path)
	_check(store.unlock_authority_card("stop", {}, {}) and FileAccess.get_file_as_string(path) == before
		and store.data.get("exploration_run") == run, "SAVE-06", "重复解锁不覆盖进度，也不增加卡牌")
	var choice := store.save_metadata({"record_choice": "observatory_log"})
	var committed := store.commit_exploration(run, checkpoint, {"record_choice": "musheng_notes", "visits": 8})
	var reopened := Store.new()
	var loaded := reopened.initialize_time_authority(path)
	_check(choice and committed and loaded and reopened.data.get("record_choice") == "observatory_log",
		"SAVE-07", "首次原件选择落盘，后续提交无法改写")
	_check(committed and loaded and reopened.data.get("visits") == 8
		and reopened.data.get("exploration_run") == run and reopened.data.get("exploration_checkpoint") == checkpoint,
		"SAVE-08", "探索进度、检查点与元数据一次提交后重载一致")
	before = FileAccess.get_file_as_string(path)
	var previous := store.data.duplicate(true)
	store.save_path = path + "/blocked.json"
	_check(not store.commit_exploration({}, {}, {"visits": 99}) and store.data == previous
		and FileAccess.get_file_as_string(path) == before, "SAVE-09", "原子提交写入失败时保留已提交的数据")

func _test_story() -> void:
	var story := Story.new()
	story.load_save({"unlocked_cards": Store.CARDS, "story_items": ["clock_master_key"]})
	for id in ["cenyu", "huaijin", "musheng"]: story.npc_story[id].resolved = true
	_check(not story.place_clue("bridge_cause", "seismograph"), "STORY-01", "未取得的线索不能归档")
	story.clues.append("seismograph")
	_check(story.place_clue("bridge_cause", "seismograph") and not story.is_question_solved("bridge_cause")
		and story.question_status_text("bridge_cause") == "1/2", "STORY-02", "归档部分证据后显示进度 1/2")
	_check(story.evaluate_judgment() == "fail_incomplete", "STORY-03", "必答问题未证实时判定线索不足")
	story.npc_story.musheng.delusion_agreed = true
	_check(story.evaluate_judgment() == "fail_delusion", "STORY-04", "附和错误执念时判定失败")
	story.npc_story.huaijin.abused = true
	story.npc_story.huaijin.resolved = false
	story.puzzles.forge_warm = true
	_check(story.evaluate_judgment() == "fail_abuse", "STORY-05", "滥用权柄优先触发失败判定")
	story.apply_retry_aftershock()
	_check(story.flags.aftershock and story.npc_story.huaijin.needs_amends and not story.npc_story.huaijin.abused
		and story.npc_story.huaijin.guarded and story.npc_story.musheng.guarded and not story.puzzles.forge_warm,
		"STORY-06", "重试后进入余震状态，转为补救与戒备并重置炉温")
	story.npc_story.huaijin.merge({"needs_amends": false, "resolved": true}, true)
	story.npc_story.musheng.delusion_agreed = false
	for required in [true, false]:
		for id in Data.QUESTIONS:
			if Data.QUESTIONS[id].required != required: continue
			for clue in Data.QUESTIONS[id].routes[0]:
				if not clue in story.clues: story.clues.append(clue)
				story.place_clue(id, clue)
		var tier := "pass_normal" if required else "pass_perfect"
		_check(story.evaluate_judgment() == tier and story.is_question_solved("bridge_cause")
			and story.question_status_text("bridge_cause") == "已证", "STORY-07" if required else "STORY-08",
			"必答已证获得普通通过" if required else "补齐选答且完成全部托付后完美通过")

func _write_text(path: String, content: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null: return false
	file.store_string(content)
	file.close()
	return true

func _check(passed: bool, id: String, detail: String) -> void:
	failed = failed or not passed
	print(("PASS " if passed else "FAIL ") + id + " " + (detail if passed else "预期未达成：" + detail))
