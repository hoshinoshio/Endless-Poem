extends Node

signal return_to_menu
signal hp_changed(current: int, maximum: int)

const Brass = preload("res://scripts/ui/brass/brass.gd")
const UiRoot = preload("res://scripts/ui/brass/ui_root.gd")
const ScreenStack = preload("res://scripts/ui/brass/screen_stack.gd")
const SettingsScreen = preload("res://scripts/ui/settings_screen.gd")
const PauseDashboard = preload("res://scripts/ui/pause_dashboard.gd")
const StatusBar = preload("res://scripts/ui/status_bar.gd")
const Map = preload("res://scripts/exploration/chapter_map.gd")
const World = preload("res://scripts/exploration/exploration_world.gd")
const Opening = preload("res://scripts/onboarding/opening_sequence.gd")
const DragHand = preload("res://scripts/authority/drag_cast_hand.gd")
const CardConfig = preload("res://scripts/authority/time_card_config.gd")
const NpcAttitude = preload("res://scripts/exploration/npc_attitude.gd")
const StoryState = preload("res://scripts/story/story_state.gd")
const StoryFlow = preload("res://scripts/story/chapter1_story_flow.gd")
const Data = preload("res://scripts/story/chapter1_story_data.gd")
const Dialogue = preload("res://scripts/story/dialogue_overlay.gd")
const Bubble = preload("res://scripts/story/companion_bubble.gd")
const MagicBook = preload("res://scripts/story/magic_book_ui.gd")
const ForkGuidance = preload("res://scripts/exploration/fork_guidance.gd")
const AuthorityTutorial = preload("res://scripts/onboarding/authority_tutorial.gd")
const HP_MAX := 50

var store
var world
var story := StoryState.new()
var flow := StoryFlow.new()
var attitude := NpcAttitude.new()
var tutorial := AuthorityTutorial.new()
var hud: CanvasLayer
var overlay_layer: CanvasLayer
var canvas: Control
var stack
var bubble
var fork_guidance: Control
var opening
var hand: Control
var status_bar
var mode := "opening"
var suspended := false
var run: Dictionary = {}
var checkpoint: Dictionary = {}
var drag_card := ""
var cast_mana := 0.0
var _drag_elapsed := 0.0
var _jump := false
var _autosave := 0.0
var _seen_hits := {}
var last_error := ""
var moved_from_start := false
var used_first_fork := false

func configure(collection_store, new_exploration: bool) -> void:
	store = collection_store
	story.load_save(store.data)
	hud = CanvasLayer.new()
	hud.layer = 150
	add_child(hud)
	canvas = UiRoot.new()
	canvas.theme = Brass.theme()
	hud.add_child(canvas)
	overlay_layer = CanvasLayer.new()
	overlay_layer.layer = 160
	add_child(overlay_layer)
	var overlay_root := UiRoot.new()
	overlay_root.theme = Brass.theme()
	overlay_layer.add_child(overlay_root)
	stack = ScreenStack.new()
	stack.underlay = canvas
	overlay_root.add_child(stack)
	run = store.data.get("exploration_run", {}).duplicate(true)
	checkpoint = store.data.get("exploration_checkpoint", run).duplicate(true)
	if new_exploration or run.is_empty():
		opening = Opening.new()
		opening.allow_skip = bool(store.data.get("intro_accepted", false) or store.data.get("tutorial_completed", false))
		canvas.add_child(opening)
		opening.accepted.connect(_accept_opening)
	else:
		_build_world()

func _accept_opening() -> void:
	var candidate := {"active":true, "position":[200,1900], "region":0, "hp":HP_MAX, "mana":1.0, "chapter1_layout":true}
	var metadata := {"intro_accepted":true, "intro_refusal_count":opening.refusal_count, "visits":int(store.data.get("visits",0))+1}
	var previous := story.metadata()
	story.puzzles = {}
	story.flags = {}
	story.visited_hubs = []
	for id in ["cenyu", "huaijin", "musheng"]:
		story.npc_story[id] = {"resolved":false, "delusion_agreed":false, "abused":false, "talked":false, "glove_returned":false, "guarded":false, "needs_amends":false}
	for id in ["fixed_wedge", "winding_spring", "rewind_hairspring", "beacon_timing_plate", "load_bearing_bolt", "banded_bolt", "maintenance_key", "clock_master_key", "singed_draft", "star_sketch"]:
		story.items.erase(id)
	story.trial_combat_passed = false
	story.pending_ending = ""
	story.ending_tier = ""
	story.chapter_completed = false
	metadata.chapter_night = false
	metadata.merge(story.metadata())
	if not store.commit_exploration(candidate, candidate, metadata):
		story.load_save(store.data.merged(previous, true))
		last_error = store.last_error
		opening._accepted = false
		opening._phase = "question"
		opening._transition = 0.0
		return
	run = candidate
	checkpoint = candidate.duplicate(true)
	opening.queue_free()
	opening = null
	_build_world()

func _create_world():
	return World.new()

func _build_world() -> void:
	world = _create_world()
	add_child(world)
	world.configure(run, story, self)
	attitude.load_run(run)
	world.world_advanced.connect(attitude.advance)
	world.forced_cancel.connect(cancel_drag)
	if world.story_props != null: world.interaction_requested.connect(world.story_props.interact)
	world.enemy_attack_hit.connect(_enemy_hit)
	world.branch_chosen.connect(func(_id, _direction): used_first_fork = true)
	world.checkpoint_requested.connect(func(_at, region):
		if region != 1 or story.flags.get("lamp_arrival", false): status_bar.set_region(Map.NAMES[region])
		if region >= 3: bubble.enter_area(Map.NAMES[region])
		_save_checkpoint())
	status_bar = StatusBar.new()
	canvas.add_child(status_bar)
	status_bar.position = Vector2(22,18)
	status_bar.set_region(Map.NAMES[world.current_region])
	hp_changed.connect(status_bar.set_hp)
	bubble = Bubble.new()
	bubble.session = self
	canvas.add_child(bubble)
	fork_guidance = ForkGuidance.new()
	canvas.add_child(fork_guidance)
	hand = DragHand.new()
	canvas.add_child(hand)
	hand.configure(self)
	mode = "explore"
	_update_hud()
	flow.configure(self)
	if world.story_props != null:
		if story.pending_ending == "record": flow.late.resume_record()
		else: flow.start()

func _save_checkpoint() -> bool:
	if mode != "explore" or not world.player.grounded or world.is_branch_travelling() or world.has_hostile_attention() or (flow.late != null and flow.late.trial.active()): return false
	var at: Vector2 = world.player.position
	if (at.x < 2720 and at.x > 1955 and not story.puzzles.get("blades_stopped",false)) or (at.x > 13380 and at.x < 14170 and at.y > 2130):
		return false
	return commit_story_at(at)

func commit_story_at(at: Vector2, night: bool = false) -> bool:
	var candidate := run.duplicate(true)
	candidate.position = [at.x, at.y]
	candidate.region = clampi(int(at.x / 3000.0), 0, 7)
	candidate.chapter_night = night or world.chapter_night
	if candidate.chapter_night and world.story_props != null:
		candidate.night_beacon_time = world.story_props.night_beacon_time
	attitude.save_into(candidate)
	var metadata := story.metadata()
	metadata.chapter_night = candidate.chapter_night
	if not store.commit_exploration(candidate, candidate, metadata): return _save_failed()
	run = candidate
	checkpoint = candidate.duplicate(true)
	last_error = ""
	return true

func _save_failed() -> bool:
	last_error = store.last_error
	hint(last_error, true, "存档")
	return false

func persist_story() -> bool:
	var candidate := run.duplicate(true)
	candidate.position = checkpoint.get("position", [200,1900])
	candidate.region = checkpoint.get("region", 0)
	attitude.save_into(candidate)
	var metadata := story.metadata()
	var saved_run: Dictionary = store.data.get("exploration_run", {})
	var saved_checkpoint: Dictionary = store.data.get("exploration_checkpoint", {})
	var completed: Array = candidate.get("completed", [])
	var safe := checkpoint.duplicate(true)
	if not completed.is_empty(): safe.completed = completed.duplicate()
	if metadata.keys().all(func(key): return store.data.get(key) == metadata[key]) \
			and candidate.get("npc_attitudes", {}) == saved_run.get("npc_attitudes", {}) \
			and completed == saved_run.get("completed", []) and completed == saved_checkpoint.get("completed", []):
		return true
	if not store.commit_exploration(candidate, safe, metadata): return _save_failed()
	checkpoint = safe
	last_error = ""
	return true

func can_interact() -> bool:
	return mode == "explore" and not suspended and drag_card.is_empty() and is_instance_valid(hand) and hand.pending.is_empty()

func disperse_enemy(id: String) -> bool:
	var previous: Array = run.get("completed", [])
	run.completed = previous + [id]
	if not persist_story():
		run.completed = previous
		return false
	world.finish_encounter(id)
	world.play_player_action("cast")
	return true

func unlock(card: String, item: String, extra: Array = []) -> bool:
	var previous := story.metadata()
	if not item in story.items: story.items.append(item)
	for id in extra:
		if Data.CLUES.has(id) and not id in story.clues: story.clues.append(id)
		elif Data.ITEMS.has(id) and not id in story.items: story.items.append(id)
	if card in story.unlocked_cards:
		if not persist_story():
			story.load_save(store.data.merged(previous, true))
			return false
	else:
		var candidate := run.duplicate(true)
		var safe := checkpoint.duplicate(true)
		if card == "stop":
			var at: Vector2 = world.player.position
			safe.position = [at.x, at.y]
			safe.region = 0
		elif card == "reverse":
			safe.position = [13975, 2200]
			safe.region = 4
			candidate.mana = maxf(0.80, mana_available())
			safe.mana = candidate.mana
		candidate.position = safe.position
		candidate.region = safe.region
		attitude.save_into(candidate)
		if not store.unlock_authority_card(card, candidate, safe, story.metadata()):
			story.load_save(store.data.merged(previous, true))
			return _save_failed()
		checkpoint = safe
		run = candidate
		story.unlocked_cards.assign(store.data.unlocked_cards)
	world.temporal.unlocked_cards.assign(story.unlocked_cards)
	world.player.set_authority_unlocked(not story.unlocked_cards.is_empty())
	hand.refresh_cards()
	_update_hud()
	return true

func collect(id: String) -> bool:
	var records: Array
	var label: String
	if Data.CLUES.has(id):
		records = story.clues
		label = Data.CLUES[id].name
	elif Data.ORAL.has(id):
		records = story.oral_records
		label = Data.ORAL[id].name
	elif Data.ITEMS.has(id):
		records = story.items
		label = Data.ITEMS[id]
	elif Data.RELICS.has(id):
		records = story.relics
		label = Data.RELICS[id].name
	else:
		return false
	if id in records: return true
	records.append(id)
	if not persist_story():
		records.erase(id)
		return false
	bubble.journal_update("手札已收录 · " + label)
	if id == "dock_log": visit("dock")
	return true

func resolve_npc(id: String, rewards: Array) -> bool:
	var entry: Dictionary = story.npc_story[id]
	var previous := entry.duplicate(true)
	var given: Array = []
	for item in rewards:
		if item in story.items: continue
		story.items.append(item)
		given.append(item)
	entry.resolved = true
	entry.guarded = false
	entry.needs_amends = false
	entry.delusion_agreed = false
	if not persist_story():
		story.npc_story[id] = previous
		for item in given: story.items.erase(item)
		return false
	for item in given: bubble.journal_update("获得信物 · " + Data.ITEMS[item])
	return true

func amends_npc(id: String) -> bool:
	if not story.npc_story.has(id): return false
	var entry: Dictionary = story.npc_story[id]
	var previous := entry.duplicate(true)
	entry.guarded = false
	entry.needs_amends = false
	if not persist_story():
		story.npc_story[id] = previous
		return false
	return true

func visit(id: String) -> void:
	if id in story.visited_hubs: return
	story.visited_hubs.append(id)
	if not persist_story(): story.visited_hubs.erase(id)

func travel(to: Vector2) -> void:
	if commit_story_at(to): arrive_at(to)

func arrive_at(to: Vector2) -> void:
	cancel_drag()
	if flow.late != null and flow.late.trial != null: flow.late.trial.exit()
	world.set_player_position(to)
	world.player.set_input(0.0, false)
	world.player.jump_queued = false
	_jump = false
	world.camera.force_update_scroll()
	world.temporal.reset_room_history()
	status_bar.set_region(Map.NAMES[world.current_region])
	bubble.enter_area(Map.NAMES[world.current_region])

func choose_hub() -> void:
	var options := {}
	for id in story.visited_hubs:
		if id != "ring" and Map.HUB_NAMES.has(id): options[id] = Map.HUB_NAMES[id]
	options["stay"] = "留在观测环"
	dialogue_rows([["洛笺", "这里的近道通往我们已经走过的站点。"]], func(choice):
		if Map.HUBS.has(choice): travel(Map.HUBS[choice]), options)

func choose_wick() -> void:
	if story.puzzles.has("wick_choice"): return
	var comparison := [
		{"title": "高处末灯侧架", "contrast": "点亮沿廊的观礼灯，目送居民映像走过，留下双结观礼带尾。"},
		{"title": "中层检修灯", "contrast": "装入后用【时间：加速】催亮，报时前廊会显出齿槽的重合标号。"},
	]
	dialogue_rows([["洛笺", "公用柜里只剩一段备用灯芯。剪下后，两处只能点亮其一。"]], func(choice):
		if choice == "leave" or story.puzzles.has("wick_choice"): return
		story.puzzles.wick_choice = choice
		if choice == "upper":
			var saved := persist_story() if "ribbon_tail" in story.relics else collect("ribbon_tail")
			if not saved:
				story.puzzles.erase("wick_choice")
				return
			world.story_props.start_wick_walk()
		elif not persist_story():
			story.puzzles.erase("wick_choice"),
		{"upper":"装入高处侧架", "middle":"装入中层检修灯", "leave":"先保留"}, comparison)

func talk_cenyu() -> void: flow.talk_cenyu()
func talk_huaijin() -> void: flow.talk_huaijin()
func bolt_choice() -> void: flow.bolt_choice()
func npc_cast(id: String, card: String) -> void: flow.npc_cast(id, card)

func _physics_process(delta: float) -> void:
	if suspended or not is_instance_valid(world) or mode != "explore": return
	var axis := Input.get_axis("explore_left", "explore_right")
	if flow.late != null: axis *= flow.late.trial.movement_scale()
	world.set_movement_input(axis, _jump, Input.is_action_pressed("explore_run"))
	_jump = false
	world.advance_simulation(minf(delta,0.1))
	if mode != "explore": return
	if absf(axis) > 0.0 and absf(world.player.position.x - 200.0) >= 140.0: moved_from_start = true
	var fork: Dictionary = world.proximity_fork()
	var screen := Vector2.ZERO
	if fork.get("visible", false):
		screen = world.get_canvas_transform() * world.player.position
		screen = canvas.get_global_transform().affine_inverse() * screen
	fork_guidance.advance(delta, fork, screen, true)
	if world.story_props != null: flow.advance(delta * world.world_time_scale)
	_autosave += delta
	if _autosave >= 5.0:
		_autosave = 0.0
		_save_checkpoint()

func _unhandled_input(event: InputEvent) -> void:
	if suspended or not event is InputEventKey or not event.pressed or event.echo: return
	var key: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	if key == KEY_ESCAPE:
		if mode == "focus_cast" or (mode == "explore" and (not drag_card.is_empty() or not hand.pending.is_empty())):
			cancel_drag()
		elif mode == "pause" and stack.screens.size() > 1: stack.back()
		elif mode == "pause": _resume()
		elif mode == "explore": show_pause()
		else: return
	elif mode == "explore":
		match key:
			KEY_J, KEY_TAB: show_journal()
			KEY_SPACE: _jump = true
			KEY_E:
				if can_interact(): world.interact()
			KEY_W, KEY_S:
				if not world.choose_branch(-1 if key == KEY_W else 1): return
			_: return
	else:
		return
	get_viewport().set_input_as_handled()

func focus_cast() -> void:
	cancel_drag()
	world.cancel_bridge_vista()
	mode = "focus_cast"
	fork_guidance.hide()
	tutorial.step = 1
	world.focus_cast = true
	world.set_movement_input(0.0,false)
	world.temporal.cooldowns.stop = 0.0
	ensure_mana(0.25)
	world.camera.position = world.player.position + Vector2(100, -100)
	world.camera.force_update_scroll()

func finish_focus() -> void:
	if mode != "focus_cast": return
	world.focus_cast = false
	tutorial.step = 0
	mode = "explore"
	bubble_scene("blade_hit", true)

func begin_drag(id: String, held_for := 0.0) -> bool:
	if suspended or not mode in ["explore","focus_cast"] or not drag_card.is_empty() or not world.temporal.can_cast(id) or mana_available() < CardConfig.INITIAL_MANA:
		return false
	world.cancel_bridge_vista()
	cast_mana = CardConfig.INITIAL_MANA
	_drag_elapsed = held_for
	drag_card = id
	world.world_time_scale = Brass.settings().drag_time_scale()
	return true

func _process(delta: float) -> void:
	if suspended or not mode in ["explore","focus_cast"] or story.unlocked_cards.is_empty(): return
	if not drag_card.is_empty():
		_drag_elapsed += delta
		cast_mana = minf(mana_available(), CardConfig.INITIAL_MANA + maxf(0.0, _drag_elapsed - CardConfig.LIGHT_HOLD_GRACE) * CardConfig.CHARGE_PER_SECOND)
	elif mode == "explore" and mana_available() < 1.0:
		run.mana = minf(1.0, mana_available() + delta * CardConfig.MANA_REGEN)
	_update_hud()

func release_drag(point: Vector2) -> bool:
	if drag_card.is_empty(): return false
	var card := drag_card
	var target: String = world.temporal.target_at_point(point)
	drag_card = ""
	world.world_time_scale = 1.0
	var previous := mana_available()
	var success := false
	if not suspended and mode in ["explore","focus_cast"] and not target.is_empty():
		run.mana = maxf(0.0, previous - cast_mana)
		success = world.temporal.apply_card(card, target, cast_mana)
		if not success: run.mana = previous
	if success: world.play_player_action("cast")
	elif mode == "focus_cast": hint(tutorial.MISS, true)
	hand.finish(card, success)
	_update_hud()
	return success

func cancel_drag() -> void:
	var id := drag_card
	var pending: bool = is_instance_valid(hand) and not hand.pending.is_empty()
	drag_card = ""
	if is_instance_valid(world):
		world.world_time_scale = 1.0
		world.temporal.cancel_selection()
	if is_instance_valid(hand): hand.finish(id,false)
	if mode == "focus_cast" and (not id.is_empty() or pending): hint(tutorial.CANCEL, true)

func mana_available() -> float: return clampf(float(run.get("mana",1.0)), 0.0, 1.0)

func ensure_mana(amount: float) -> void:
	run.mana = maxf(mana_available(), amount)
	_update_hud()

func _update_hud() -> void:
	if not is_instance_valid(status_bar): return
	hp_changed.emit(int(run.get("hp", HP_MAX)), HP_MAX)
	status_bar.set_mana(mana_available(), cast_mana if not drag_card.is_empty() else 0.0, not story.unlocked_cards.is_empty())

func _enemy_hit(enemy: String, attack: String, damage: int) -> void:
	if mode != "explore" or _seen_hits.has(attack): return
	_seen_hits[attack] = true
	run.hp = maxi(0, int(run.get("hp", HP_MAX)) - damage)
	_update_hud()
	if enemy.contains("outer_patrol") and story.unlocked_cards.is_empty(): bubble_scene("fork_hurt", true)
	if run.hp == 0:
		dialogue_rows([["洛笺","先退回落脚稳当的地方。书里的记录都在。"]], func(_choice): retry_checkpoint())

func trial_hit(damage: int) -> void:
	run.hp = maxi(1, int(run.get("hp", HP_MAX)) - damage)
	_update_hud()

func retry_checkpoint() -> void:
	var position: Array = checkpoint.get("position",[200,1900])
	run.hp = HP_MAX
	world.reset_enemy_encounters()
	_seen_hits.clear()
	travel(Vector2(position[0],position[1]))
	_update_hud()

func dialogue(scene: String, callback := Callable()) -> void:
	dialogue_rows(Data.SCENES[scene], callback)

func dialogue_rows(rows: Array, callback := Callable(), choices: Dictionary = {}, comparison: Array = []) -> void:
	if rows.is_empty(): return
	cancel_drag()
	mode = "dialog"
	_freeze()
	var overlay := Dialogue.new()
	overlay.present(rows, choices, comparison)
	overlay.finished.connect(func(choice):
		stack.pop()
		_resume()
		if callback.is_valid(): callback.call(choice))
	stack.push(overlay)

func bubble_scene(scene: String, priority := false) -> void: bubble.speak(Data.SCENES[scene],priority)
func hint(message: String, priority := false, speaker := "洛笺") -> void:
	if is_instance_valid(bubble): bubble.speak([[speaker,message]],priority)

func _freeze() -> void:
	fork_guidance.hide()
	_jump = false
	world.set_paused(true)

func _resume() -> void:
	stack.clear()
	mode = "explore"
	world.set_paused(false)

func show_journal(force_tutorial := false) -> void:
	var from_pause := mode == "pause"
	cancel_drag()
	mode = "journal"
	_freeze()
	var book := MagicBook.new()
	book.state = story
	book.tutorial = force_tutorial or (story.clues.has("seismograph") and not story.journal_slots.get("bridge_cause", []).has("seismograph"))
	book.persist = persist_story
	book.closed.connect(func():
		stack.pop()
		if from_pause: mode = "pause"
		else: _resume())
	if world.story_props != null: book.field_action = func(target: String) -> String:
		var point: Vector2 = world.story_props.hotspot_position(target)
		if world.player.position.distance_to(point) > 130 or absf(world.player.position.y - point.y) > 62:
			match target:
				"cenyu": return "去望港灯廊找岑羽。"
				"musheng": return "去观测环高台石桌旁找暮笙。"
				"clock_cover": return "去主钟坛的大钟护盖前。"
				_: return "去桥拱检修坊找怀瑾。"
		if not world.story_props.available(target): return "这件信物的记录已在书里。"
		_resume()
		world.story_props.interact(target)
		return ""
	book.filed.connect(func(question, clue):
		if question == "bridge_cause" and clue == "seismograph" and not story.flags.get("first_clue_filed",false):
			story.flags.first_clue_filed = true
			persist_story()
			bubble_scene("paper_filed"))
	stack.push(book)

func show_pause() -> void:
	mode = "pause"
	_freeze()
	var dash := PauseDashboard.new()
	dash.configure({"chapter":"第一章 · 失刻星台","region":Map.NAMES[world.current_region],
		"hp":int(run.get("hp",HP_MAX)),"hp_max":HP_MAX,"evidence":story.clues.size(),"evidence_total":16,
		"authority":story.unlocked_cards.size(),"authority_total":3},
		{"resume":_resume,"journal":show_journal,"settings":show_settings,"menu":leave_to_menu})
	stack.push(dash)

func show_settings() -> void:
	var settings := SettingsScreen.new()
	settings.close_requested.connect(func(): stack.pop())
	stack.push(settings)

func leave_to_menu() -> void:
	if mode == "pause": _resume()
	_save_checkpoint()
	suspend_session()
	return_to_menu.emit()

func suspend_session() -> void:
	if suspended: return
	cancel_drag()
	suspended = true
	hud.visible = false
	overlay_layer.visible = false
	if is_instance_valid(world):
		if flow.late != null and flow.late.trial != null: flow.late.trial.exit()
		world.set_paused(true)
		world.visible = false
		world.camera.enabled = false
	if is_instance_valid(opening): opening.set_process(false)
	get_viewport().canvas_transform = Transform2D.IDENTITY

func resume_session() -> void:
	suspended = false
	hud.visible = true
	overlay_layer.visible = true
	if is_instance_valid(world):
		world.visible = true
		world.camera.enabled = true
		world.set_paused(not mode in ["explore","focus_cast"])
		if mode == "explore" and story.pending_ending == "record": flow.late.resume_record()
	if is_instance_valid(opening): opening.set_process(true)

func presentation_state() -> Dictionary:
	return {"mode":mode,"run":run.duplicate(true),"suspended":suspended,"drag_card":drag_card,"world":world.presentation_state() if is_instance_valid(world) else {},"last_error":last_error}
