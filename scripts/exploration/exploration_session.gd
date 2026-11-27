extends Node
## Persistent chapter coordinator for the time-authority flow; world owns positions.
signal return_to_menu
signal hp_changed(current: int, maximum: int)
const Brass = preload("res://scripts/ui/brass/brass.gd")
const W = preload("res://scripts/ui/brass/brass_widgets.gd")
const UiRoot = preload("res://scripts/ui/brass/ui_root.gd")
const ScreenStack = preload("res://scripts/ui/brass/screen_stack.gd")
const SettingsScreen = preload("res://scripts/ui/settings_screen.gd")
const PauseDashboard = preload("res://scripts/ui/pause_dashboard.gd")
const StatusBar = preload("res://scripts/ui/status_bar.gd")
const Map = preload("res://scripts/exploration/chapter_map.gd")
const HP_MAX = 50
const EVIDENCE_TOTAL = 3
const PRIMARY_ACTIONS = ["continue", "repair_device", "dial", "retry", "retry_opening"]
const World = preload("res://scripts/exploration/exploration_world.gd")
const Opening = preload("res://scripts/onboarding/opening_sequence.gd")
const AuthorityTutorial = preload("res://scripts/onboarding/authority_tutorial.gd")
const FONT = preload("res://assets/fonts/SourceHanSansSC-Regular.otf")
const ForkGuidance = preload("res://scripts/exploration/fork_guidance.gd")
var store
var world
var hud: CanvasLayer
var canvas: Control
var battle_hud: Control
var dialog: Control
var opening
var tutorial
var mode = "opening"
var suspended = false
var run: Dictionary = {}
var checkpoint: Dictionary = {}
var card_buttons: Dictionary = {}
const DragHand = preload("res://scripts/authority/drag_cast_hand.gd")
const CardConfig = preload("res://scripts/authority/time_card_config.gd")
const NpcAttitude = preload("res://scripts/exploration/npc_attitude.gd")
var attitude = NpcAttitude.new()
var hand: Control
var drag_card := ""
var cast_mana := 0.0
var status_bar: Control
var overlay_layer: CanvasLayer
var stack
var _jump = false
var _autosave = 0.0
var _pause_return = "explore"
var ui_buttons: Dictionary = {}
var last_error = ""
var save_notice: Label
var boot_error: Control
var _authority_resolved_hits: Dictionary = {}
var fork_guidance: Control
var _fork_narration_started := false
var _fork_guidance_seen := false

func configure(collection_store, new_exploration: bool) -> void:
	store = collection_store
	hud = CanvasLayer.new()
	hud.layer = 150
	add_child(hud)
	canvas = UiRoot.new()
	canvas.theme = Brass.theme()
	hud.add_child(canvas)
	# Pause and settings live on their own layer above every HUD element.
	overlay_layer = CanvasLayer.new()
	overlay_layer.layer = 160
	add_child(overlay_layer)
	var overlay_root := UiRoot.new()
	overlay_root.theme = Brass.theme()
	overlay_layer.add_child(overlay_root)
	stack = ScreenStack.new()
	overlay_root.add_child(stack)
	if new_exploration and not store.data.get("intro_accepted", false) and not store.data.get("tutorial_completed", false):
		opening = Opening.new()
		canvas.add_child(opening)
		opening.accepted.connect(_accept_opening)
	elif new_exploration:
		_new_run()
	else:
		run = store.data.get("exploration_run", {}).duplicate(true)
		checkpoint = store.data.get("exploration_checkpoint", run).duplicate(true)
		if run.is_empty(): _new_run()
		else:
			run.lamp_lit = run.get("lamp_lit",store.data.get("lamp_lit",false))
			_build_world()
			if run.get("pending_ending", "") == "record": _show_records()

func _accept_opening() -> void:
	_new_run()

func _new_run() -> void:
	var unlocked = bool(store.data.get("authority_granted",false))
	var candidate = {"active":true,"position":[200,1900],"region":0,"hp":50,"completed":[],"interactions":[],"ruleset":store.TIME_RULESET,"authority_unlocked":unlocked,"authority_tutorial_step":3 if unlocked else 0}
	var metadata = {"intro_accepted":true,"visits":int(store.data.get("visits",0))+1}
	candidate.lamp_lit = store.data.get("lamp_lit",false)
	if not _commit(candidate,metadata):
		if is_instance_valid(boot_error): boot_error.queue_free()
		boot_error = Control.new()
		canvas.add_child(boot_error)
		boot_error.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_label("进度尚未保存，请重试。",Rect2(410,560,700,60),boot_error)
		_button("retry_opening","重试保存",Rect2(550,650,340,65),_new_run,boot_error)
		return
	_build_world()
	if is_instance_valid(opening): opening.queue_free(); opening = null
	if is_instance_valid(boot_error): boot_error.queue_free(); boot_error = null

func _create_world():
	return World.new()

func _build_world() -> void:
	world = _create_world()
	add_child(world)
	world.configure(run)
	attitude.load_run(run)
	world.set_npc_hostile(bool(attitude.entry("musheng").hostile))
	world.world_advanced.connect(attitude.advance)
	world.temporal.card_applied.connect(_card_applied)
	world.forced_cancel.connect(cancel_drag)
	world.interaction_requested.connect(_interact)
	world.enemy_attack_hit.connect(_authority_enemy_hit)
	world.branch_chosen.connect(_branch_chosen)
	world.tutorial_event.connect(_tutorial_event)
	world.checkpoint_requested.connect(func(_p,r):
		if is_instance_valid(status_bar): status_bar.set_region(Map.NAMES[clampi(int(r), 0, Map.NAMES.size() - 1)])
		if mode == "explore": _save_checkpoint())
	tutorial = AuthorityTutorial.new()
	canvas.add_child(tutorial)
	tutorial.configure(int(run.get("authority_tutorial_step",0)))
	tutorial.step_changed.connect(_tutorial_step)
	mode = "explore"
	_fork_guidance_seen = bool(store.data.get("fork_guidance_seen",false))
	fork_guidance = ForkGuidance.new()
	canvas.add_child(fork_guidance)
	_build_hud()

func _commit(candidate: Dictionary, metadata: Dictionary = {}) -> bool:
	if world != null: attitude.save_into(candidate)
	var safe = candidate.duplicate(true)
	if not store.commit_exploration(candidate,safe,metadata):
		last_error = store.last_error
		push_warning(last_error)
		if not is_instance_valid(save_notice): save_notice = _toast(last_error)
		else: save_notice.text = last_error
		return false
	run = candidate.duplicate(true)
	checkpoint = safe
	last_error = ""
	if is_instance_valid(save_notice): save_notice.queue_free(); save_notice = null
	if world != null: world.apply_run(run)
	_update_hud()
	return true

func _position_into(candidate: Dictionary) -> void:
	if world == null: return
	var p: Vector2 = world.get_player_position()
	candidate.position = [p.x,p.y]
	candidate.region = world.current_region

func _save_checkpoint() -> bool:
	if run.is_empty(): return false
	if world != null and world.proximity_fork().get("route_active",false): return false
	# A hostile approach must not replace the last safe retry position with a hitbox.
	if int(run.get("hp",50)) <= 0 or world.has_hostile_attention(): return false
	var candidate = run.duplicate(true)
	_position_into(candidate)
	return _commit(candidate)

func _tutorial_event(event: String, data: Dictionary) -> void:
	if tutorial != null: tutorial.observe(event,data)

func _tutorial_step(step: int) -> void:
	var candidate = run.duplicate(true)
	_position_into(candidate)
	candidate.authority_tutorial_step = step
	if not _commit(candidate): tutorial.configure(int(run.get("authority_tutorial_step",0)))

func _physics_process(delta: float) -> void:
	if suspended or world == null: return
	if mode == "explore":
		var axis = Input.get_axis("explore_left","explore_right")
		world.set_movement_input(axis,_jump,Input.is_action_pressed("explore_run"))
		_jump = false
		world.advance_simulation(minf(delta,0.1))
		_autosave += delta
		if _autosave >= 5.0 and world.player.grounded:
			_autosave = 0
			_save_checkpoint()
	elif mode in ["ending","complete"]:
		# The finale is a cinematic interaction, not a paused gameplay menu.
		world.set_paused(false)
		world.set_movement_input(0,false)
		world.advance_simulation(minf(delta,0.1))
	_update_fork_guidance(delta)

func _unhandled_input(event: InputEvent) -> void:
	if suspended or mode == "opening": return
	if event is InputEventKey and event.pressed and not event.echo:
		var key = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		if key == KEY_ESCAPE:
			if mode == "explore" and (not drag_card.is_empty() or (is_instance_valid(hand) and not hand.pending.is_empty())):
				cancel_drag()
			elif mode == "pause" and stack.screens.size() > 1: stack.back()
			elif mode in ["pause", "dialog", "device", "device_complete", "inspection", "journal"]: _resume_dialog()
			elif mode == "explore": show_pause()
			get_viewport().set_input_as_handled()
		elif key == KEY_SPACE and mode == "explore":
			_jump = true
			get_viewport().set_input_as_handled()
		elif key == KEY_E and mode == "explore":
			world.interact()
			get_viewport().set_input_as_handled()
		elif key in [KEY_W,KEY_S] and mode == "explore":
			if world.choose_branch(-1 if key == KEY_W else 1):
				get_viewport().set_input_as_handled()
func _update_fork_guidance(delta: float) -> void:
	if not is_instance_valid(fork_guidance) or world == null: return
	var context: Dictionary = world.proximity_fork()
	var active: bool = mode == "explore" and not suspended
	if active and context.get("visible",false) and not _fork_guidance_seen and not _fork_narration_started:
		_fork_narration_started = true
		fork_guidance.begin_narration()
	var point: Vector2 = world.get_viewport_transform() * Vector2(context.get("world_position",Vector2.ZERO))
	fork_guidance.advance(delta,context,point,active)
	if _fork_narration_started and not _fork_guidance_seen and fork_guidance.narration_remaining <= 0.0:
		_mark_fork_guidance_seen()

func _branch_chosen(_id: String, _direction: int) -> void:
	if _fork_narration_started: _mark_fork_guidance_seen()

func _mark_fork_guidance_seen() -> void:
	if _fork_guidance_seen: return
	# This presentation flag never overwrites a safe position with a connector midpoint.
	if store.save_metadata({"fork_guidance_seen":true}):
		_fork_guidance_seen = true

## Absolute-position label, used only by the boot error screen before the world exists.
func _label(text: String, rect: Rect2, parent: Control, font_size = 24) -> Label:
	var label := Brass.label(text, font_size)
	label.position = rect.position
	label.size = rect.size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(label)
	return label

## Adds an action to the open dialog's footer. Outside a dialog, rect places it absolutely.
func _button(id: String, text: String, rect: Rect2, callback: Callable, parent: Control) -> Button:
	var primary: bool = id in PRIMARY_ACTIONS or (id == "menu" and mode == "complete")
	var b := W.PlateButton.new(text, "primary" if primary else "plate")
	b.custom_minimum_size = Vector2(maxf(220.0, rect.size.x * 0.8), 56)
	b.pressed.connect(callback)
	if parent.has_meta("footer"):
		var footer: HBoxContainer = parent.get_meta("footer")
		footer.add_child(b)
		if primary or footer.get_child_count() == 2: b.grab_focus.call_deferred()
	else:
		b.position = rect.position
		b.size = rect.size
		parent.add_child(b)
		b.grab_focus.call_deferred()
	ui_buttons[id] = b
	return b

## Top-centre brass notice for save errors.
func _toast(text: String) -> Label:
	var holder := CenterContainer.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	holder.offset_top = 28
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(holder)
	var frame := W.Frame.new(Vector2(30, 16), 10)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(frame)
	var row := Brass.hbox(14)
	frame.add_child(row)
	var gear := W.GearIcon.new(10, 9, 0.0)
	gear.color = Brass.EMBER
	row.add_child(gear)
	var label := Brass.label(text, Brass.SIZE_BODY, Brass.TEXT, false)
	row.add_child(label)
	label.tree_exiting.connect(holder.queue_free)
	return label

func _update_hud() -> void:
	hp_changed.emit(int(run.get("hp", HP_MAX)), HP_MAX)
	_update_mana_gauge()

func mana_available() -> float:
	return clampf(float(run.get("mana", 1.0)), 0.0, 1.0)

func _update_mana_gauge() -> void:
	if is_instance_valid(status_bar):
		var reserved := cast_mana if not drag_card.is_empty() else 0.0
		status_bar.set_mana(mana_available(), reserved, run.get("authority_unlocked", false))

func begin_drag(id: String) -> bool:
	if suspended or mode != "explore" or not drag_card.is_empty() or not world.temporal.can_cast(id) or mana_available() < CardConfig.INITIAL_MANA: return false
	cast_mana = CardConfig.INITIAL_MANA
	drag_card = id
	world.world_time_scale = Brass.settings().drag_time_scale()
	return true

func _process(delta: float) -> void:
	if suspended or mode != "explore" or not run.get("authority_unlocked", false): return
	if not drag_card.is_empty():
		cast_mana = minf(mana_available(), cast_mana + delta * CardConfig.CHARGE_PER_SECOND)
	elif mana_available() < 1.0:
		run.mana = minf(1.0, mana_available() + delta * CardConfig.MANA_REGEN)
	_update_mana_gauge()

func release_drag(point: Vector2) -> bool:
	if drag_card.is_empty(): return false
	var id := drag_card
	var target: String = world.temporal.target_at_point(point)
	# Restore immediately, before card callbacks can open a modal or write progress.
	drag_card = ""
	world.world_time_scale = 1.0
	var previous_mana := mana_available()
	var success := false
	if mode == "explore" and not suspended and not target.is_empty():
		run.mana = maxf(0.0, previous_mana - cast_mana)
		success = world.temporal.apply_card(id, target, cast_mana)
		if not success: run.mana = previous_mana
	if success:
		world.play_player_action("cast")
	_update_mana_gauge()
	if is_instance_valid(hand): hand.finish(id, success)
	return success

func cancel_drag() -> void:
	var id := drag_card
	drag_card = ""
	if world != null:
		world.world_time_scale = 1.0
		world.temporal.cancel_selection()
	if is_instance_valid(hand): hand.finish(id, false)

func _exit_tree() -> void:
	cancel_drag()

func _card_applied(card_id: String, target: String, _category: String) -> void:
	if target != "musheng": return
	var previous: Dictionary = attitude.npcs.duplicate(true)
	var result: Dictionary = attitude.apply(target, CardConfig.CARDS[card_id].nature.npc)
	var gifts: Array = attitude.claim_gift(target)
	if not _persist_attitude([], gifts):
		attitude.npcs = previous
		return
	world.set_npc_hostile(bool(attitude.entry(target).hostile))
	if result.changed and is_instance_valid(hand): hand.show_reaction(result.tier)

func _persist_attitude(evidence: Array = [], gifts: Array = []) -> bool:
	var candidate := run.duplicate(true)
	attitude.save_into(candidate)
	var safe := checkpoint.duplicate(true)
	attitude.save_into(safe)
	var all_evidence: Array = store.data.get("evidence", []).duplicate()
	for item in evidence:
		if not item in all_evidence: all_evidence.append(item)
	var log: Array = candidate.get("gifts_received", []).duplicate()
	for item in gifts:
		if not item in log: log.append(item)
	candidate.gifts_received = log
	safe.gifts_received = log.duplicate()
	if not store.commit_exploration(candidate, safe, {"evidence": all_evidence}):
		last_error = store.last_error
		return false
	run = candidate
	checkpoint = safe
	world.apply_run(run)
	_update_hud()
	return true

func _clear_dialog() -> void:
	if is_instance_valid(dialog):
		canvas.remove_child(dialog)
		dialog.queue_free()
	dialog = null
	ui_buttons.clear()

## Freezes the world for a menu or dialog, keeping the current camera composition.
func _freeze() -> void:
	if is_instance_valid(fork_guidance): fork_guidance.hide()
	_jump = false
	world.set_movement_input(0, false)
	cancel_drag()
	if is_instance_valid(battle_hud): battle_hud.visible = false
	if is_instance_valid(tutorial): tutorial.visible = false
	world.set_paused(true)
	world.camera.enabled = true
	world.camera.force_update_scroll()

func _panel(title: String, body: String = "") -> Control:
	_clear_dialog()
	_freeze()
	dialog = Control.new()
	dialog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dialog.mouse_filter = Control.MOUSE_FILTER_STOP
	canvas.add_child(dialog)
	var dim = ColorRect.new()
	dim.color = Color(Brass.INK_SUNK, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dialog.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dialog.add_child(center)
	var frame := W.Frame.new(Vector2(52, 40))
	frame.custom_minimum_size = Vector2(1000, 0)
	center.add_child(frame)
	var col := Brass.vbox(22)
	frame.add_child(col)
	col.add_child(W.header(title))
	if not body.is_empty():
		var text := Brass.label(body, Brass.SIZE_BODY + 2)
		text.custom_minimum_size = Vector2(880, 56)
		text.add_theme_constant_override("line_spacing", 9)
		col.add_child(text)
	col.add_child(W.Rule.new())
	var footer := Brass.hbox(18)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_child(spacer)
	col.add_child(footer)
	dialog.set_meta("footer", footer)
	return dialog

func _resume_dialog() -> void:
	_clear_dialog()
	stack.clear()
	mode = _pause_return if mode == "pause" else "explore"
	_jump = false
	world.set_movement_input(0, false)
	world.set_paused(false)
	if is_instance_valid(tutorial): tutorial.visible = not bool(tutorial.presentation_state().get("complete", false))
	if is_instance_valid(battle_hud): battle_hud.visible = true
	_build_hud()

func retry_checkpoint() -> void:
	var candidate = checkpoint.duplicate(true)
	if not _commit(candidate): return
	world.configure(run)
	_authority_resolved_hits.clear()
	world.reset_enemy_encounters()
	for target_id in world.temporal.get_presentation().targets:
		world.temporal.reset_target_history(target_id)
	_resume_dialog()

func _authority_enemy_hit(_enemy_id: String, attack_id: String, damage: int) -> void:
	if mode != "explore" or suspended or damage <= 0:
		return
	if _authority_resolved_hits.has(attack_id): return
	_authority_resolved_hits[attack_id] = true
	run.hp = maxi(0,int(run.get("hp",50))-damage)
	world.play_player_action("hurt")
	_update_hud()
	if int(run.hp) == 0:
		mode = "defeat"
		var panel = _panel("重整脚步", "已获得的卡牌与记录仍然保留。")
		_button("retry","返回检查点",Rect2(425,645,290,58),retry_checkpoint,panel)
		_button("menu","主界面",Rect2(745,645,270,58),leave_to_menu,panel)

func _interact(id: String) -> void:
	if mode != "explore": return
	if id == "testimony":
		if not attitude.can_interact("musheng"): return
		if int(attitude.entry("musheng").value) <= -20:
			mode = "dialog"
			var cold = _panel("暮笙", "……现在没什么可说的。")
			_button("continue", "继续探索", Rect2(860,655,340,55), _resume_dialog, cold)
			return
		var previous: Dictionary = attitude.npcs.duplicate(true)
		var rewards: Dictionary = attitude.interaction_rewards("musheng")
		if not _persist_attitude(rewards.evidence, rewards.gifts):
			attitude.npcs = previous
			return
	if id == "stalled_device":
		_show_device()
		return
	if id.begins_with("supply_") or id == "rest":
		_show_authority_inspection(id)
		return
	if id == "final_dial": _show_dial(); return
	var candidate = run.duplicate(true)
	_position_into(candidate)
	if not id in candidate.interactions: candidate.interactions.append(id)
	var evidence: Array = store.data.get("evidence",[]).duplicate()
	if id.begins_with("bridge_") and "bridge_before" in candidate.interactions and "bridge_after" in candidate.interactions and not "断桥刻痕" in evidence: evidence.append("断桥刻痕")
	if id == "testimony" and not "值守名单" in evidence: evidence.append("值守名单")
	if id == "anchor_key" and not "锚的钥匙" in evidence: evidence.append("锚的钥匙")
	if id in ["bridge_before","bridge_after"]: candidate.time_slice = "before" if id == "bridge_before" else "after"
	if not _commit(candidate,{"evidence":evidence}): return
	if id in ["bridge_before","bridge_after"] and world.has_method("set_time_slice"):
		world.set_time_slice("before" if id == "bridge_before" else "after")
	var entries = {
		"tutorial_lantern":["观测灯","提灯仍在风中轻晃。石阶沿前方分成上下两条通路，最终重新汇合。"],
		"bridge_before":["落日前","石桥仍然完好，撤离提灯在桥上等待。这一片黄昏还没有抵达钟鸣。"],
		"bridge_after":["钟鸣后","石桥已经断裂，撤离提灯摔碎。救援的失败是既成经历；观察切片不会改写它。"],
		"testimony":["暮笙的证词","观测员暮笙记得每一次循环。她启动时间锚，是想留住没有失去任何人的黄昏。\n\n《观测环刻录》：桥先断，钟后响。\n《暮笙手记》：钟先响，众人想看完星升。\n\n已取得值守名单。两份记录仍待核对。"],
		"anchor_key":["锚的钥匙","克洛诺斯：从这一刻起，我将作为考官。刻度、锚定、残响——让我看见你如何继续前进、保留状态、保存记忆。\n\n已取得锚的钥匙。时间锚可被单体攻击击破。"]}
	if not entries.has(id): return
	if id == "testimony" and int(attitude.entry("musheng").value) >= 20:
		entries[id][1] += "\n\n" + NpcAttitude.EXTRA
	mode = "dialog"
	var p = _panel(entries[id][0],entries[id][1])
	if id.begins_with("bridge_") and int(store.data.get("visits",0))>1:
		_button("anchored","观察锚定时",Rect2(220,655,350,55),_show_anchored_slice,p)
	_button("continue","继续探索",Rect2(860,655,340,55),_resume_dialog,p)

func _show_device(completed = false) -> void:
	mode = "device_complete" if completed else "device"
	var restored: bool = bool(run.get("authority_unlocked", false))
	var body = "装置已恢复运转。时间：静止、时间：加速、时间：倒转三张时间权柄已收录。" if restored else "装置的刻度停滞。校准后可以恢复运转，并取得三张时间权柄。"
	if not restored and int(run.get("authority_tutorial_step", 0)) < 2:
		body = "装置的刻度停滞。先完成靠近与跳跃练习，再尝试校准。"
	var p = _panel("装置修复完成" if completed else "已恢复的装置" if restored else "停摆装置", body)
	if not restored and int(run.get("authority_tutorial_step", 0)) >= 2:
		_button("repair_device", "校准并修复", Rect2(220,655,350,55), _confirm_device_repair, p)
	_button("continue", "继续探索" if restored else "返回", Rect2(860,655,340,55), _resume_dialog, p)

func _confirm_device_repair() -> void:
	if mode != "device": return
	if _repair_device(): _show_device(true)

func _show_authority_inspection(id: String) -> void:
	mode = "inspection"
	var title = "补给点"
	var body = "补给架静静留在原处。月璃可以观察这里的陈设。"
	if id == "rest":
		title = "钟楼休整处"
		body = "钟楼下的休整处安静而稳固。稍作停留后，可以继续探索。"
	elif id == "final_dial":
		title = "钟楼表盘"
		body = "巨大的指针停在黄昏的刻度上。表盘等待后续的探索。"
	var p = _panel(title, body)
	_button("continue", "继续探索", Rect2(860,655,340,55), _resume_dialog, p)

func _show_anchored_slice() -> void:
	var candidate = run.duplicate(true)
	candidate.time_slice = "anchored"
	if not _commit(candidate): return
	if world.has_method("set_time_slice"): world.set_time_slice("anchored")
	var p = _panel("锚定时", "暮笙的手停在撤离钟的刻度前，时间锚已经启动。\n\n这一切片说明锚在循环中的存在，不能单独裁定两份记录的先后关系。")
	_button("continue","继续探索",Rect2(860,655,340,55),_resume_dialog,p)

func _show_dial() -> void:
	if not "boss" in run.completed:
		_show_authority_inspection("final_dial")
		return
	mode = "ending"
	var p = _panel("拨向明天", "暮笙与月璃站在指针旁。\n\n“我们还是没能救回那一次失去。”\n“但他们终于可以过完黄昏，认真道别，然后走进夜色。”\n\n失去的经历不会被改写。")
	_button("dial","拨针 · 迎来第一个夜晚",Rect2(710,655,480,55),_show_records,p)

func _show_records() -> void:
	var candidate = run.duplicate(true)
	_position_into(candidate)
	candidate.chapter_night = true
	candidate.pending_ending = "record"
	if not _commit(candidate): return
	mode = "ending"
	if world.has_method("set_chapter_night"): world.set_chapter_night(true)
	if not str(store.data.get("record_choice","")).is_empty(): select_record(str(store.data.record_choice)); return
	var p = _panel("带走一份原件", "《观测环刻录》：桥先断，钟后响。\n《暮笙手记》：钟先响，众人想看完星升。\n\n另一份由洛笺保留不完整摘录。选择保存后不可改写。")
	_button("record_observatory","保留《观测环刻录》",Rect2(240,630,440,65),func(): select_record("观测环刻录"),p)
	_button("record_musheng","保留《暮笙手记》",Rect2(760,630,440,65),func(): select_record("暮笙手记"),p)

func select_record(record: String) -> bool:
	if not record in ["观测环刻录","暮笙手记"] or not "boss" in run.completed: return false
	var candidate = run.duplicate(true)
	_position_into(candidate)
	candidate.active = false
	candidate.pending_ending = ""
	if not _commit(candidate,{"record_choice":record,"chapter_completed":true}): return false
	mode = "complete"
	var p = _panel("失刻星台 · 第一章完成", "星台结束了黄昏的循环。克洛诺斯认可月璃对时间的进阶掌握。\n\n带回原件：《%s》。\n\n魔法、空间、生命、以太、真我五个中层权柄区域开放。后续章节尚未制作。" % store.data.record_choice)
	_button("menu","返回主界面",Rect2(825,645,360,60),leave_to_menu,p)
	return true

func show_pause() -> void:
	_pause_return = mode
	mode = "pause"
	_clear_dialog()
	_freeze()
	var dash := PauseDashboard.new()
	var authority := 3 if bool(run.get("authority_unlocked", false)) else 0
	dash.configure({"chapter": "第一章 · 失刻星台", "region": Map.NAMES[clampi(world.current_region, 0, Map.NAMES.size() - 1)],
		"hp": int(run.get("hp", HP_MAX)), "hp_max": HP_MAX, "evidence": store.data.get("evidence", []).size(), "evidence_total": EVIDENCE_TOTAL,
		"authority": authority, "authority_total": 3},
		_pause_actions())
	stack.push(dash)

func _pause_actions() -> Dictionary:
	var actions := {"resume": _resume_dialog, "settings": show_settings, "menu": leave_to_menu}
	if _pause_return == "explore": actions.journal = show_journal
	return actions

func show_settings() -> void:
	var s := SettingsScreen.new()
	s.close_requested.connect(close_settings)
	stack.push(s)

func close_settings() -> void:
	if not stack.is_empty() and stack.top() is SettingsScreen: stack.pop()

func show_journal() -> void:
	stack.clear()
	mode = "journal"
	var text = "赠礼\n"+"、".join(run.get("gifts_received",[]))+"\n\n已证实\n"+"、".join(store.data.get("evidence",[]))+"\n\n转述 / 待核对\n《观测环刻录》：桥先断，钟后响。\n《暮笙手记》：钟先响，众人想看完星升。\n\n观察时间切片不会改写救援的失败。"
	var p = _panel("探索手札",text)
	_button("continue","继续探索",Rect2(865,655,360,55),_resume_dialog,p)

func leave_to_menu() -> void:
	if mode == "pause": _resume_dialog()
	if mode not in ["defeat","opening"]: _save_checkpoint()
	suspend_session()
	return_to_menu.emit()

func suspend_session() -> void:
	if suspended: return
	cancel_drag()
	suspended = true
	hud.visible = false
	overlay_layer.visible = false
	if world != null:
		world.set_paused(true)
		world.visible = false
	if is_instance_valid(opening): opening.set_process(false)
	get_viewport().canvas_transform = Transform2D.IDENTITY

func resume_session() -> void:
	suspended = false
	hud.visible = true
	overlay_layer.visible = true
	if world != null:
		world.visible = true
		world.set_paused(mode != "explore")
	if is_instance_valid(opening): opening.set_process(true)

func presentation_state() -> Dictionary:
	return {"mode":mode,"run":run.duplicate(true),"suspended":suspended,"drag_card":drag_card,"world":world.presentation_state() if world != null else {},"last_error":last_error}

func _build_hud() -> void:
	cancel_drag()
	if is_instance_valid(battle_hud):
		canvas.remove_child(battle_hud)
		battle_hud.queue_free()
	battle_hud = Control.new()
	battle_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	battle_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(battle_hud)
	card_buttons.clear()
	status_bar = StatusBar.new()
	battle_hud.add_child(status_bar)
	_place_status_bar()
	battle_hud.resized.connect(_place_status_bar)
	hp_changed.connect(status_bar.set_hp)
	status_bar.set_region(Map.NAMES[clampi(world.current_region, 0, Map.NAMES.size() - 1)])
	hand = DragHand.new()
	battle_hud.add_child(hand)
	hand.configure(self)
	hand.visible = bool(run.get("authority_unlocked", false))
	if run.get("authority_unlocked", false): card_buttons = hand.faces
	_update_hud()

func _place_status_bar() -> void:
	if is_instance_valid(status_bar) and is_instance_valid(battle_hud):
		status_bar.position = Vector2(22, 18)

func _repair_device() -> bool:
	if run.get("authority_unlocked",false) or int(run.get("authority_tutorial_step",0)) < 2: return false
	var candidate = run.duplicate(true)
	_position_into(candidate)
	candidate.authority_tutorial_step = 3
	candidate.authority_unlocked = true
	if not "stalled_device" in candidate.interactions: candidate.interactions.append("stalled_device")
	if not store.unlock_time_authority(candidate,candidate):
		last_error = store.last_error
		if not is_instance_valid(save_notice): save_notice = _toast("装置尚未修复，请重试。")
		return false
	run = store.data.exploration_run.duplicate(true)
	checkpoint = store.data.exploration_checkpoint.duplicate(true)
	last_error = ""
	if is_instance_valid(save_notice): save_notice.queue_free(); save_notice = null
	world.apply_run(run)
	tutorial.configure(3)
	_build_hud()
	return true
