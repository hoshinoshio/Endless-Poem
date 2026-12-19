extends RefCounted

var save_path = "user://chapter_one.json"
var data: Dictionary = {}
var last_error = ""
var needs_legacy_migration := false
var legacy_reason := ""

const TIME_RULESET = "time_authority_v2"
const TIME_SOURCE = "authority:stalled_device"
const CARDS := ["stop", "fast_forward", "reverse"]
const TITLES := ["时间：静止", "时间：加速", "时间：倒转"]
const AUTHORITY_FIELDS = ["authority_collection", "authority_equipped_ids", "authority_granted", "active_ruleset", "claimed_rewards", "unlocked_cards"]

func _is_legacy_save(loaded: Dictionary) -> bool:
	if loaded.is_empty(): return false
	if loaded.has("active_ruleset") and str(loaded.get("active_ruleset", "")) != TIME_RULESET:
		return true
	for field in ["exploration_run", "exploration_checkpoint"]:
		if loaded.has(field) and loaded[field] is Dictionary and not loaded[field].has("chapter1_layout"):
			return true
	return false

func _build_migrated_candidate(loaded: Dictionary) -> Dictionary:
	var candidate = loaded.duplicate(true)
	if not candidate.has("unlocked_cards"):
		candidate["unlocked_cards"] = CARDS.duplicate() if bool(candidate.get("authority_granted", false)) else []
	var normalized: Array = []
	for id in CARDS:
		if id in candidate["unlocked_cards"]: normalized.append(id)
	candidate["unlocked_cards"] = normalized
	candidate["active_ruleset"] = TIME_RULESET
	for field in ["story_clues", "story_oral_records", "story_items", "story_relics", "bookmarks", "visited_hubs"]:
		if not candidate.has(field): candidate[field] = []
	for field in ["journal_slots", "npc_story", "story_flags", "story_puzzles"]:
		if not candidate.has(field): candidate[field] = {}
	var defaults := {"intro_refusal_count":0, "ending_tier":"", "trial_combat_passed":false, "pending_ending":"", "chapter_completed":false, "record_choice":"", "perfect_epilogue":false}
	for field in defaults:
		if not candidate.has(field):
			candidate[field] = defaults[field]
	var legacy_records := {"观测环刻录": "observatory_log", "暮笙手记": "musheng_notes"}
	var saved_record := str(candidate.get("record_choice", ""))
	if legacy_records.has(saved_record):
		candidate["record_choice"] = legacy_records[saved_record]
	for field in ["exploration_run", "exploration_checkpoint"]:
		if candidate.has(field) and not candidate[field].has("chapter1_layout"):
			candidate[field]["position"] = [200, 1900]
			candidate[field]["region"] = 0
			candidate[field]["completed"] = []
			candidate[field]["interactions"] = []
			candidate[field]["chapter1_layout"] = true
	return candidate

func initialize_time_authority(path: String = "") -> bool:
	if not path.is_empty(): save_path = path
	needs_legacy_migration = false
	legacy_reason = ""
	var absolute = ProjectSettings.globalize_path(save_path)
	if not FileAccess.file_exists(absolute) and FileAccess.file_exists(absolute + ".bak"):
		DirAccess.rename_absolute(absolute + ".bak", absolute)
	var loaded: Dictionary = {}
	if FileAccess.file_exists(save_path):
		var file = FileAccess.open(save_path, FileAccess.READ)
		if file == null:
			last_error = "无法读取存档"
			return false
		var parsed = JSON.parse_string(file.get_as_text())
		file.close()
		if not parsed is Dictionary:
			last_error = "存档格式无效，原文件已保留"
			return false
		loaded = parsed.duplicate(true)
	if _is_legacy_save(loaded):
		needs_legacy_migration = true
		legacy_reason = "检测到旧规则存档，已只读保留原档，请确认备份迁移或取消返回"
		data = loaded
		last_error = ""
		return true
	var candidate := _build_migrated_candidate(loaded)
	if candidate != loaded and not _write(candidate):
		data = loaded
		return false
	data = candidate
	last_error = ""
	return true

func migrate_legacy_save() -> bool:
	if not needs_legacy_migration:
		last_error = ""
		return true
	var absolute = ProjectSettings.globalize_path(save_path)
	var legacy_backup = absolute + ".legacy.bak"
	if FileAccess.file_exists(absolute):
		var raw_bytes := FileAccess.get_file_as_bytes(absolute)
		var bak := FileAccess.open(legacy_backup, FileAccess.WRITE)
		if bak == null:
			last_error = "旧档备份失败，原档未被改写"
			return false
		bak.store_buffer(raw_bytes)
		bak.flush()
		var err := bak.get_error()
		bak.close()
		if err != OK or FileAccess.get_file_as_bytes(legacy_backup) != raw_bytes:
			last_error = "旧档备份校验失败，原档未被改写"
			return false
	var candidate := _build_migrated_candidate(data)
	if not _write(candidate):
		return false
	data = candidate
	needs_legacy_migration = false
	legacy_reason = ""
	last_error = ""
	return true

func get_authority_loadout() -> Array:
	var result := []
	for id in data.get("unlocked_cards", []):
		result.append({"id": id, "type": id, "title": TITLES[CARDS.find(id)]})
	return result

func unlock_authority_card(card_id: String, run: Dictionary, checkpoint: Dictionary, metadata: Dictionary = {}) -> bool:
	if card_id in data.get("unlocked_cards", []):
		last_error = ""
		return true
	var cards: Array = data.get("unlocked_cards", []).duplicate()
	if cards.size() >= CARDS.size() or card_id != CARDS[cards.size()]:
		last_error = "权柄铭刻的解锁顺序无效"
		return false
	cards.append(card_id)
	var candidate = data.duplicate(true)
	_merge_metadata(candidate, metadata)
	candidate["unlocked_cards"] = cards
	candidate["exploration_run"] = run.duplicate(true)
	candidate["exploration_checkpoint"] = checkpoint.duplicate(true)
	return _commit(candidate)

func _merge_metadata(candidate: Dictionary, metadata: Dictionary) -> void:
	for key in metadata:
		if key in AUTHORITY_FIELDS: continue
		if key == "record_choice" and not str(candidate.get(key, "")).is_empty(): continue
		candidate[key] = metadata[key]

func save_metadata(metadata: Dictionary) -> bool:
	var candidate = data.duplicate(true)
	for key in metadata:
		if key in AUTHORITY_FIELDS: continue
		# A chosen record cannot be changed by a subsequent expedition.
		if key == "record_choice" and not str(candidate.get(key, "")).is_empty(): continue
		candidate[key] = metadata[key]
	return _commit(candidate)

func commit_exploration(run: Dictionary, checkpoint: Dictionary, metadata: Dictionary = {}) -> bool:
	# Metadata and the exploration checkpoint are one write.
	var candidate = data.duplicate(true)
	for key in metadata:
		if key in AUTHORITY_FIELDS: continue
		if key == "record_choice" and not str(candidate.get(key, "")).is_empty(): continue
		candidate[key] = metadata[key]
	candidate["exploration_run"] = run.duplicate(true)
	candidate["exploration_checkpoint"] = checkpoint.duplicate(true)
	return _commit(candidate)

func _commit(candidate: Dictionary) -> bool:
	if not _write(candidate): return false
	data = candidate
	last_error = ""
	return true

func _write(candidate: Dictionary) -> bool:
	var absolute = ProjectSettings.globalize_path(save_path)
	var temporary = absolute + ".tmp"
	var backup = absolute + ".bak"
	var f = FileAccess.open(temporary, FileAccess.WRITE)
	if f == null:
		last_error = "存档写入失败：%s" % error_string(FileAccess.get_open_error())
		return false
	f.store_string(JSON.stringify(candidate))
	f.flush()
	var write_error = f.get_error()
	f.close()
	if write_error != OK:
		last_error = "存档写入失败：%s" % error_string(write_error)
		DirAccess.remove_absolute(temporary)
		return false
	var had_previous = FileAccess.file_exists(absolute)
	if had_previous:
		if FileAccess.file_exists(backup): DirAccess.remove_absolute(backup)
		var backup_error = DirAccess.rename_absolute(absolute, backup)
		if backup_error != OK:
			last_error = "旧存档无法安全备份"
			DirAccess.remove_absolute(temporary)
			return false
	var replace_error = DirAccess.rename_absolute(temporary, absolute)
	if replace_error != OK:
		if had_previous: DirAccess.rename_absolute(backup, absolute)
		DirAccess.remove_absolute(temporary)
		last_error = "存档替换失败：%s" % error_string(replace_error)
		return false
	if had_previous: DirAccess.remove_absolute(backup)
	return true
