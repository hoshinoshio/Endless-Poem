extends RefCounted

const Data = preload("res://scripts/story/chapter1_story_data.gd")
const CARDS := ["stop", "fast_forward", "reverse"]
const SAVE_FIELDS := {
	"clues": "story_clues", "oral_records": "story_oral_records", "journal_slots": "journal_slots",
	"items": "story_items", "relics": "story_relics", "npc_story": "npc_story",
	"visited_hubs": "visited_hubs", "puzzles": "story_puzzles", "flags": "story_flags",
	"trial_combat_passed": "trial_combat_passed", "ending_tier": "ending_tier", "bookmarks": "bookmarks",
	"pending_ending": "pending_ending", "chapter_completed": "chapter_completed",
	"record_choice": "record_choice", "perfect_epilogue": "perfect_epilogue",
}

var unlocked_cards: Array[String] = []
var clues: Array = []
var oral_records: Array = []
var journal_slots: Dictionary = {}
var items: Array = []
var relics: Array = []
var npc_story: Dictionary = {}
var visited_hubs: Array = []
var puzzles: Dictionary = {}
var flags: Dictionary = {}
var trial_combat_passed := false
var ending_tier := ""
var bookmarks: Array = []
var pending_ending := ""
var chapter_completed := false
var record_choice := ""
var perfect_epilogue := false

func load_save(saved: Dictionary) -> void:
	unlocked_cards.assign(saved.get("unlocked_cards", []))
	for field in SAVE_FIELDS:
		var value: Variant = saved.get(SAVE_FIELDS[field], get(field))
		set(field, value.duplicate(true) if value is Array or value is Dictionary else value)
	if "chime" in visited_hubs:
		visited_hubs.erase("chime")
		if not "corridor" in visited_hubs: visited_hubs.append("corridor")
	for id in ["cenyu", "huaijin", "musheng"]:
		var entry: Dictionary = npc_story.get(id, {})
		for key in ["resolved", "delusion_agreed", "abused", "talked", "glove_returned", "guarded", "needs_amends"]:
			if not entry.has(key): entry[key] = false
		npc_story[id] = entry

func metadata() -> Dictionary:
	var saved := {}
	for field in SAVE_FIELDS:
		var value: Variant = get(field)
		saved[SAVE_FIELDS[field]] = value.duplicate(true) if value is Array or value is Dictionary else value
	return saved

func has_record(id: String) -> bool:
	return id in clues or id in oral_records

func question_visible(id: String) -> bool:
	var question: Dictionary = Data.QUESTIONS.get(id, {})
	if question.is_empty(): return false
	if flags.get("question_" + id, false) or (flags.get("aftershock", false) and question.required): return true
	for route in question.routes:
		for clue in route:
			if has_record(clue): return true
	return id == "bell_or_bridge" and "musheng_notes" in clues

func place_clue(question_id: String, clue_id: String) -> bool:
	if not has_record(clue_id) or not Data.QUESTIONS.has(question_id): return false
	var matched := question_id == "bell_or_bridge" and clue_id == "musheng_notes"
	for route in Data.QUESTIONS[question_id].routes:
		if clue_id in route: matched = true
	if not matched: return false
	var slot: Array = journal_slots.get(question_id, [])
	if not clue_id in slot: slot.append(clue_id)
	journal_slots[question_id] = slot
	return true

func _routes_satisfied(id: String, records: Array) -> bool:
	for route in Data.QUESTIONS.get(id, {}).get("routes", []):
		var complete := true
		for clue in route:
			if not clue in records: complete = false
		if complete: return true
	return false

func is_question_solved(qid: String) -> bool:
	return _routes_satisfied(qid, journal_slots.get(qid, []))

func question_status_text(qid: String) -> String:
	if is_question_solved(qid): return "已证"
	var capacity := 1
	var progress := 0
	for route in Data.QUESTIONS.get(qid, {}).get("routes", []):
		capacity = maxi(capacity, route.size())
		for clue in route:
			if clue in journal_slots.get(qid, []): progress += 1
	return "%d/%d" % [progress, capacity]

func timeline_entries() -> Array:
	var result: Array = []
	for id in clues + oral_records:
		var source: Dictionary = Data.CLUES.get(id, Data.ORAL.get(id, {}))
		if source.is_empty(): continue
		var entry := source.duplicate()
		entry.id = id
		entry.filed = id in journal_slots.get(entry.question, [])
		if id == "musheng_notes":
			entry.annotation = "当事人口述"
			if "observatory_log" in clues: entry.order = Data.CLUES.observatory_log.order + 0.01
		result.append(entry)
	result.sort_custom(func(a, b): return a.order < b.order)
	return result

func can_musheng_hand_key() -> bool:
	var records := clues + oral_records
	if not _routes_satisfied("bell_or_bridge", records): return false
	var beacon := "beacon_timing_plate" in items
	var bolt := "banded_bolt" in items
	return (beacon and bolt) or (beacon and _routes_satisfied("bridge_cause", records)) or (bolt and _routes_satisfied("ship_where", records))

func evaluate_judgment() -> String:
	for id in npc_story:
		if npc_story[id].abused or npc_story[id].needs_amends: return "fail_abuse"
	for id in ["huaijin", "musheng"]:
		if npc_story.get(id, {}).get("delusion_agreed", false): return "fail_delusion"
	var early_resolved := bool(npc_story.get("cenyu", {}).get("resolved", false))
	var smith_resolved := bool(npc_story.get("huaijin", {}).get("resolved", false))
	var keeper_resolved := bool(npc_story.get("musheng", {}).get("resolved", false))
	if unlocked_cards.size() != 3 or not keeper_resolved or not "clock_master_key" in items or not (early_resolved or smith_resolved):
		return "fail_incomplete"
	var optional_complete := true
	for id in Data.QUESTIONS:
		if is_question_solved(id): continue
		if Data.QUESTIONS[id].required: return "fail_incomplete"
		optional_complete = false
	return "pass_perfect" if optional_complete and early_resolved and smith_resolved else "pass_normal"

func apply_retry_aftershock() -> void:
	flags["aftershock"] = true
	for id in npc_story:
		var entry: Dictionary = npc_story[id]
		if entry.abused:
			entry.abused = false
			entry.needs_amends = true
			if id == "huaijin" and not entry.resolved: puzzles["forge_warm"] = false
		if entry.needs_amends or entry.delusion_agreed:
			entry.guarded = true
