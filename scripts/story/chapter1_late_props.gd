extends Node2D

const Chime = preload("res://scripts/story/chapter1_chime.gd")
const Map = preload("res://scripts/exploration/chapter_map.gd")
const Strips = preload("res://scripts/visuals/prop_strips.gd")
const FONT = preload("res://assets/fonts/SourceHanSansSC-Regular.otf")
const HOTSPOTS := {
	"musheng": [16600, 1900, "与暮笙说话"],
	"observatory_desk": [17140, 1900, "检视石桌文书"],
	"evac_board": [17580, 1900, "翻看撤离预案图"],
	"telescope": [15255, 1900, "观测基准引航星"],
	"star_sketch": [15830, 1730, "拾取观星描线纸"],
	"chime_ladder": [18410, 1900, "攀上回廊短梯"],
	"chime_machine": [18900, 1900, "取出报时滚印纸带"],
	"signal_fork": [19800, 1900, "打开三音铜簧暗格"],
	"anchor_plaque": [20100, 1900, "读时间锚启动铭牌"],
	"chronos_trial": [22150, 1900, "向试炼相应战"],
	"clock_cover": [23200, 1900, "检视大钟护盖"],
	"night_gate": [23850, 1900, "走到星门前"],
}

# Layout uses the same 1:1 projection as the chapter camera. The copper leaf is
# 120 px from the left edge of Musheng's 144 px wide casting rectangle.
const TARGETS := {
	"ring_cloud": [15180, 1570, 140, 44, "镜筒上方的暮云"],
	"telescope": [15255, 1748, 88, 56, "微垂的镜筒"],
	"astrolabe_leaf": [16408, 1770, 64, 68, "失控星盘铜叶"],
	"musheng_lantern": [16860, 1770, 56, 74, "寒风里的黄铜提灯"],
	"brazier_paper": [17375, 1745, 58, 55, "穿堂风里的废稿"],
	"brazier_ash": [17375, 1837, 76, 44, "陈年冷灰"],
	"evac_board": [17580, 1748, 125, 98, "告示板遮布"],
	"chime_window_disc": [18315, 1750, 70, 94, "报时窗左盘"],
	"chime_ticket_wheel": [18470, 1750, 70, 94, "送签右轮"],
	"chime_machine": [18900, 1765, 108, 93, "敲钟机慢轴"],
	"reed_a": [19670, 1758, 47, 78, "低音铜簧"],
	"reed_b": [19800, 1758, 47, 78, "中音铜簧"],
	"reed_c": [19930, 1758, 47, 78, "高音铜簧"],
	"anchor_plaque": [20100, 1770, 100, 72, "时间锚启动铭牌"],
}
const REED_PERIODS := {"reed_a": 4.0, "reed_b": 2.65, "reed_c": 1.75}
const FALL_PERIOD := 5.4
const FALL_AT := 3.1
const REWIND_WINDOW := 1.8

var world
var story
var session
var clock := {}
var cloud_gap := 0.0
var window_aligned := false
var chime_revisit := false
var accelerated_reed := ""
var chime := Chime.new()
var cover_open := false
var farewell := ""
var shot_actor: Node2D
var shot_actor_position: Vector2
var shot_actor_rotation: float
var shot_tween: Tween

func configure(chapter_world, state, coordinator) -> void:
	world = chapter_world
	story = state
	session = coordinator
	add_child(chime)
	for id in TARGETS:
		clock[id] = 0.0
		var scene := "item" if id == "brazier_paper" else "scene"
		var recent := _recent.bind(id) if id in ["brazier_paper", "anchor_plaque"] else Callable()
		world.temporal.register_target(id, TARGETS[id][4], screen_rect.bind(id), _capture.bind(id),
			_restore.bind(id), _advance_local.bind(id), scene, id != "brazier_ash", recent)
	world.temporal.card_applied.connect(_card_applied)
	world.temporal.boundary_probed.connect(_boundary_probe)
	refresh_chime_variant()

func refresh_chime_variant() -> void:
	var revisit: bool = int(session.store.data.get("visits", 0)) > 1 or not story.record_choice.is_empty() or story.flags.get("aftershock", false)
	if revisit == chime_revisit: return
	chime_revisit = revisit
	world.temporal.set_target_label("chime_window_disc", "左侧铜绞盘" if revisit else TARGETS.chime_window_disc[4])
	world.temporal.set_target_label("chime_ticket_wheel", "右侧配重摆锤" if revisit else TARGETS.chime_ticket_wheel[4])
	queue_redraw()

func _phase(id: String) -> float:
	return fposmod(clock[id], FALL_PERIOD)

func _recent(id: String) -> bool:
	if id == "anchor_plaque" and story.puzzles.get("plaque_cleared", false): return false
	var phase := _phase(id)
	return phase >= FALL_AT and phase < FALL_AT + REWIND_WINDOW

func _paper_position() -> Vector2:
	var phase := _phase("brazier_paper")
	if phase >= FALL_AT: return Vector2(17375, 1795)
	var progress := smoothstep(1.45, FALL_AT, phase)
	return Vector2(17288, 1680).lerp(Vector2(17375, 1795), progress)

func _capture(id: String) -> Dictionary:
	var center := _center(id)
	if id == "anchor_plaque" and _phase(id) < FALL_AT:
		center.y -= 74.0 * (1.0 - smoothstep(2.45, FALL_AT, _phase(id)))
	return {"clock": clock[id], "trace_position": center}

func _restore(frame: Dictionary, id: String) -> void:
	clock[id] = frame.clock

func _advance_local(delta: float, id: String) -> void:
	clock[id] += delta

func _center(id: String) -> Vector2:
	if id == "brazier_paper": return _paper_position()
	var row: Array = TARGETS[id]
	var point := Vector2(row[0], row[1])
	if id == "ring_cloud":
		point.x += 45.0 * sin(float(clock[id]) * 0.8)
	return point

func _target_visible(id: String) -> bool:
	if world.focus_cast: return false
	match id:
		"ring_cloud": return cloud_gap <= 0.0
		"brazier_paper": return not "singed_draft" in story.items
		"anchor_plaque": return not story.puzzles.get("plaque_cleared", false)
		_: return true

func screen_rect(id: String) -> Rect2:
	if not _target_visible(id): return Rect2()
	var row: Array = TARGETS[id]
	var size := Vector2(row[2], row[3])
	return world._screen_rect(Rect2(_center(id) - size * 0.5, size))

func _stopped(id: String) -> bool:
	return world.temporal.get_target_mode(id) == "stop"

func _disc_open() -> bool:
	return fposmod(clock.chime_window_disc, 2.8) < 0.78

func _reed_phase(id: String) -> float:
	var offsets := {"reed_a": 0.04, "reed_b": 0.39, "reed_c": 0.72}
	return fposmod(clock[id] / REED_PERIODS[id] + offsets[id], 1.0)

func _phases_close(a: String, b: String, tolerance: float) -> bool:
	return absf(wrapf(_reed_phase(a) - _reed_phase(b), -0.5, 0.5)) <= tolerance

func _reed_pair(tolerance: float) -> bool:
	return _phases_close("reed_a", "reed_b", tolerance) or _phases_close("reed_a", "reed_c", tolerance) or _phases_close("reed_b", "reed_c", tolerance)

func advance(delta: float) -> void:
	refresh_chime_variant()
	cloud_gap = maxf(0.0, cloud_gap - delta)
	if not _stopped("chime_window_disc"): window_aligned = false
	if not accelerated_reed.is_empty():
		if world.temporal.get_target_mode(accelerated_reed) != "fast_forward":
			accelerated_reed = ""
		elif _phases_close("reed_a", "reed_b", 0.16) and _phases_close("reed_b", "reed_c", 0.16):
			_open_reeds()
	queue_redraw()

func available(id: String) -> bool:
	match id:
		"musheng": return not world.chapter_night and not story.flags.get("judgment_passed", false)
		"observatory_desk":
			return story.pending_ending == "record" or not ["musheng_notes", "observatory_log", "duty_roster"].all(func(clue): return clue in story.clues)
		"evac_board": return _stopped(id) and not "evac_plan" in story.clues
		"telescope": return cloud_gap > 0.0 and _stopped(id) and not "red_filter" in story.relics
		"star_sketch":
			return not "star_sketch" in story.items or (world.chapter_night and not "last_star" in story.relics)
		"chime_ladder": return story.puzzles.get("chime_ladder_down", false)
		"chime_machine": return story.puzzles.get("chime_tape_ready", false) and not "chime_tape" in story.clues
		"signal_fork": return story.puzzles.get("reed_niche_open", false) and not "signal_fork" in story.relics
		"anchor_plaque": return story.puzzles.get("plaque_cleared", false) and not "anchor_plaque" in story.clues
		"chronos_trial": return not world.chapter_night
		"clock_cover": return not world.chapter_night or story.pending_ending == "record"
		"night_gate": return story.chapter_completed and world.chapter_night
		_: return false

func interact(id: String) -> void:
	if not available(id): return
	match id:
		"musheng": session.flow.late.talk_musheng()
		"observatory_desk":
			if story.pending_ending == "record": session.flow.late.resume_record()
			else: session.flow.late.inspect_desk()
		"evac_board": _inspect_clue("evac_plan")
		"telescope":
			if session.collect("red_filter"): session.hint("滤片后，引航星红得只剩一点。")
		"star_sketch":
			if not "star_sketch" in story.items:
				if session.collect("star_sketch"): session.hint("纸角扎了个小小的针孔，旁边还空着。")
			elif world.chapter_night: session.flow.late.offer_last_star()
		"chime_ladder": session.travel(Vector2(18610, 1730))
		"chime_machine": _inspect_clue("chime_tape")
		"signal_fork": session.collect("signal_fork")
		"anchor_plaque": _inspect_clue("anchor_plaque")
		"chronos_trial", "clock_cover": session.flow.late.enter_altar(id)
		"night_gate": session.flow.late.gate_dialogue()

func _inspect_clue(id: String) -> void:
	var clue: Dictionary = session.Data.CLUES[id]
	if session.collect(id): session.dialogue_rows([[clue.name, clue.detail]])

func _latch(id: String) -> bool:
	if story.puzzles.get(id, false): return false
	story.puzzles[id] = true
	if session.persist_story(): return true
	story.puzzles.erase(id)
	return false

func _open_reeds() -> void:
	accelerated_reed = ""
	if _latch("reed_niche_open"):
		chime.play_note(329.63, 0.7, 0.29)
		session.hint("三簧合鸣，侧龛暗格开了。")

func _card_applied(card: String, id: String, _category: String) -> void:
	if not TARGETS.has(id): return
	match id:
		"astrolabe_leaf":
			if card == "stop" and not _stopped("musheng"):
				session.flow.late.help_musheng("leaf_secured", "慢些就好了……多谢。")
		"musheng_lantern":
			if card == "fast_forward":
				session.flow.late.help_musheng("lantern_warmed", session.attitude.MUSHENG_LINES["友善"])
		"brazier_paper":
			if card == "reverse":
				if _phase(id) < FALL_AT:
					if session.collect("singed_draft"): session.hint("刚落火的纸页回到炭盆边，焦痕还在。")
				else: session.hint("还差一点。等风再来，给倒转多蓄些魔力。")
		"evac_board":
			if card == "stop" and not "evac_plan" in story.clues: session.hint("遮布定住了。[E] 翻看撤离预案。")
		"ring_cloud":
			if card == "fast_forward":
				cloud_gap = 5.0
				session.hint("暮云散开了一道口。稳住镜筒看看。")
		"chime_machine":
			if card == "fast_forward" and _latch("chime_tape_ready"):
				session.hint("慢轴送出了最后一截纸带。[E] 取出。")
		"anchor_plaque":
			if card == "reverse":
				if _phase(id) < FALL_AT and _latch("plaque_cleared"):
					session.hint("锈渣退开，底下有一块铭牌。")
				elif not story.puzzles.get("plaque_cleared", false):
					session.hint("还有字被压着。等下一次落锈，多蓄一会儿再倒转。")
		"chime_window_disc":
			if card == "stop":
				window_aligned = _disc_open() and not _stopped("chime_ticket_wheel")
				if window_aligned:
					session.hint("绞盘开缝对上了，让配重摆锤把绳扣送过去。" if chime_revisit else "开缝对上了，送一张白签穿过去。")
				elif _stopped("chime_ticket_wheel"):
					session.hint("配重摆锤也冻住了。等它恢复后，用小圈单按绞盘。" if chime_revisit else "送签右轮也冻住了。等它恢复后，用小圈单按左盘。", true)
				else:
					session.hint("绞盘的开缝还没对上。等横槽转平，再轻按静止。" if chime_revisit else "报时窗还没转到开缝。等刻槽转平再轻按静止。", true)
		"chime_ticket_wheel":
			if card in ["fast_forward", "reverse"] and window_aligned and _stopped("chime_window_disc") and _latch("chime_ladder_down"):
				chime.play_note(523.25, 0.55, 0.28)
				session.hint("摆锤带过绳扣，回廊短梯落了下来。" if chime_revisit else "白签撞响铃舌，回廊短梯落了下来。")
		"reed_a", "reed_b", "reed_c":
			if card == "stop" and _stopped("reed_a") and _stopped("reed_b") and _stopped("reed_c") and _reed_pair(0.13):
				_open_reeds()
			elif card == "fast_forward" and id == world.temporal.selected_target:
				accelerated_reed = id

func _boundary_probe(_card: String, id: String) -> void:
	if id == "brazier_ash":
		session.hint("这层灰早就冷透了。看那张刚落火的纸，边缘还亮着。", true)

func stage_farewell(id: String, look_at := Vector2.ZERO) -> void:
	release_shot()
	farewell = id
	var subject := look_at
	if not id.is_empty():
		shot_actor = world.story_props.actors.get(id)
		var foot: Vector2 = {"cenyu": Vector2(4200, 1900), "huaijin": Vector2(9760, 1900),
			"musheng": Map.ANCHORS.musheng}[id]
		subject = foot - Vector2(0, 210)
		if is_instance_valid(shot_actor):
			shot_actor_position = shot_actor.position
			shot_actor_rotation = shot_actor.rotation
			shot_actor.position = foot
			shot_actor.visible = true
			shot_tween = create_tween()
			match id:
				"cenyu": shot_tween.tween_property(shot_actor, "rotation", 0.21, 0.7)
				"huaijin": shot_tween.tween_property(shot_actor, "rotation", 0.12, 0.45)
				"musheng": shot_tween.tween_property(shot_actor, "modulate:a", 0.0, 2.8).set_delay(0.6)
	world.view_story_shot(subject)
	queue_redraw()

func release_shot() -> void:
	farewell = ""
	if is_instance_valid(shot_actor):
		if shot_tween != null: shot_tween.kill()
		shot_actor.position = shot_actor_position
		shot_actor.rotation = shot_actor_rotation
		shot_actor.modulate.a = 1.0
		shot_actor.visible = not world.chapter_night
		shot_actor = null
	world.view_story_shot(world.player.position + Vector2(100, -170))
	queue_redraw()

func _draw() -> void:
	if not is_instance_valid(world): return
	var view_x: float = world.camera.position.x
	_draw_altar(view_x)
	_draw_farewell()
	for id in TARGETS:
		if absf(view_x - float(TARGETS[id][0])) < 900.0: _draw_target(id)
	if absf(view_x - 17140.0) < 850.0:
		var desk := Vector2(17140, 1900)
		draw_rect(Rect2(desk - Vector2(76, 86), Vector2(152, 18)), Color("#9d847a"))
		for leg in [-1, 1]:
			draw_rect(Rect2(desk + Vector2(leg * 50 - 7, -68), Vector2(14, 68)), Color("#685553"))
		draw_rect(Rect2(desk - Vector2(50, 105), Vector2(92, 19)), Color("#bb9471"))
		draw_rect(Rect2(desk - Vector2(24, 115), Vector2(53, 12)), Color("#f8dbae"))
	if absf(view_x - 15830.0) < 750.0:
		var window := Vector2(15830, 1730)
		draw_rect(Rect2(window - Vector2(52, 138), Vector2(104, 120)), Color("#56465a"), false, 9)
		var star := window - Vector2(-21, 107)
		draw_circle(star, 4 if world.chapter_night else 1.5, Color("#e5ebff"))
	if absf(view_x - 18400.0) < 850.0 and story.puzzles.get("chime_ladder_down", false):
		for x in [18389, 18429]:
			draw_line(Vector2(x, 1740), Vector2(x, 1900), Color("#aa7950"), 7)
		for y in range(1748, 1900, 22):
			draw_line(Vector2(18389, y), Vector2(18429, y), Color("#d2a374"), 5)
	if absf(view_x - 23850.0) < 800.0 and story.chapter_completed:
		var gate := Vector2(23850, 1745)
		draw_circle(gate, 102, Color(0.43, 0.55, 0.91, 0.13))
		draw_arc(gate, 101, 0, TAU, 72, Color("#bdc9f0"), 6, true)
		draw_arc(gate, 83, world.elapsed * 0.5, world.elapsed * 0.5 + 4.8, 48, Color("#eed4a8"), 2, true)

func _draw_target(id: String) -> void:
	var at := _center(id)
	var tint := Color("#b78960") if not _stopped(id) else Color("#b5e5ed")
	var phase: float = clock[id]
	match id:
		"astrolabe_leaf":
			draw_arc(at, 34, 0, TAU, 32, tint, 5, true)
			var angle := 0.3 if story.puzzles.get("leaf_secured", false) else phase * 7.0
			draw_line(at - Vector2.from_angle(angle) * 29, at + Vector2.from_angle(angle) * 29, tint, 8, true)
			draw_line(at + Vector2(0, 34), at + Vector2(0, 130), tint.darkened(0.26), 7)
		"musheng_lantern":
			var warm: bool = story.puzzles.get("lantern_warmed", false)
			Strips.draw(self, "lamp_lit", int(phase * 6.0), at + Vector2(0, 34), Vector2(0.5, 1), Color.WHITE if warm else Color("#8a807e"), 1.4)
			draw_circle(at, 32 if warm else 11, Color(1, 0.66, 0.24, 0.3 if warm else 0.11))
		"brazier_ash":
			draw_arc(at, 36, 0.0, PI, 24, tint, 9, true)
			draw_line(at - Vector2(36, 1), at + Vector2(36, 1), Color("#847778"), 8)
			draw_line(at + Vector2(0, 33), at + Vector2(0, 63), tint, 6)
		"brazier_paper":
			if not _target_visible(id): return
			_page(at, Color("#f3cd95"))
			if _recent(id): draw_circle(at + Vector2(2, 10), 18, Color(1, 0.35, 0.13, 0.45))
		"ring_cloud":
			if _target_visible(id):
				for i in range(-2, 3):
					draw_circle(at + Vector2(i * 24, sin(i) * 8), 28, Color(0.76, 0.75, 0.87, 0.27))
		"telescope":
			var angle := -0.62 + sin(phase * 1.8) * 0.16
			draw_line(at + Vector2(0, 38), at + Vector2(0, 150), tint.darkened(0.35), 7)
			draw_line(at - Vector2.from_angle(angle) * 36, at + Vector2.from_angle(angle) * 44, tint, 26, true)
			draw_circle(at + Vector2.from_angle(angle) * 44, 15, Color("#a76b75"))
		"evac_board":
			draw_rect(Rect2(at - Vector2(61, 46), Vector2(122, 92)), Color("#5d4d49"))
			_page(at + Vector2(2, 7), Color("#dab890"))
			draw_rect(Rect2(at - Vector2(62, 47), Vector2(124, 16 if _stopped(id) else 65 + sin(phase * 4.0) * 24)), tint)
		"chime_window_disc", "chime_ticket_wheel", "chime_machine":
			var lit := id == "chime_window_disc" and _disc_open()
			var angle := 0.0 if _disc_open() and id == "chime_window_disc" else phase * 2.2
			if chime_revisit and id != "chime_machine":
				_draw_chime_revisit(id, at, angle, tint, lit)
			else:
				draw_arc(at, 36, 0, TAU, 36, tint, 7, true)
				draw_line(at - Vector2.from_angle(angle) * 31, at + Vector2.from_angle(angle) * 31, Color("#f9dc99") if lit else tint, 7, true)
				if id == "chime_ticket_wheel" and story.puzzles.get("chime_ladder_down", false): _page(at - Vector2(106, 4), Color("#f9e9cf"))
			if id == "chime_window_disc" and story.puzzles.get("service_lamp_lit", false):
				draw_line(at - Vector2(47, 0), at + Vector2(47, 0), Color("#eed08c"), 2)
				for side in [-1, 1]:
					draw_line(at + Vector2(side * 45, -5), at + Vector2(side * 45, 5), Color("#eed08c"), 2)
			if id == "chime_machine" and story.puzzles.get("chime_tape_ready", false): _page(at + Vector2(29, 39), Color("#eacd9f"))
		"reed_a", "reed_b", "reed_c":
			var tip := at + Vector2(sin(_reed_phase(id) * TAU) * 21, 41)
			draw_line(at - Vector2(0, 34), tip, tint, 9, true)
			draw_circle(tip, 8, Color("#f1d8a1") if _reed_pair(0.13) else tint)
			if id == "reed_b" and story.puzzles.get("reed_niche_open", false):
				draw_rect(Rect2(at + Vector2(-30, 64), Vector2(60, 30)), Color("#312835"))
				draw_arc(at + Vector2(0, 77), 12, 0, PI, 16, tint, 3, true)
		"anchor_plaque":
			draw_rect(Rect2(at - Vector2(54, 37), Vector2(108, 74)), tint)
			for i in 4:
				draw_line(at + Vector2(-36, -20 + i * 11), at + Vector2(35, -20 + i * 11), tint.darkened(0.55), 2)
			var fall := _phase(id)
			if not story.puzzles.get("plaque_cleared", false) and fall >= 2.45:
				var distance := 75.0 * (1.0 - smoothstep(2.45, FALL_AT, fall))
				for i in 7:
					draw_circle(at + Vector2(-43 + 14 * i, 7 + sin(i * 3) * 14 - distance), 14, Color("#6b483e"))

func _draw_chime_revisit(id: String, at: Vector2, angle: float, tint: Color, open: bool) -> void:
	if id == "chime_window_disc":
		for side in [-1, 1]:
			draw_line(at + Vector2(side * 31, -31), at + Vector2(side * 31, 35), tint.darkened(0.35), 6)
		draw_circle(at, 26, Color("#554038"))
		for ring in [18.0, 24.0, 30.0]: draw_arc(at, ring, 0, TAU, 32, tint, 2, true)
		var slot := Vector2.from_angle(angle) * 32.0
		draw_line(at - slot, at + slot, Color("#f9dc99") if open else Color("#2f252e"), 6, true)
		draw_line(at + Vector2(30, 24), at + Vector2(60, 34), Color("#cfac75"), 3, true)
	else:
		var hinge := at - Vector2(0, 36)
		var bob := hinge + Vector2(sin(angle) * 20, 62)
		draw_line(hinge - Vector2(27, 0), hinge + Vector2(27, 0), tint.darkened(0.25), 7, true)
		draw_line(hinge, bob, tint, 5, true)
		draw_circle(bob, 14, tint)
		draw_arc(bob, 11, 0, TAU, 24, Color("#f0d2a4"), 2, true)
		if story.puzzles.get("chime_ladder_down", false):
			draw_arc(at - Vector2(44, 1), 9, 0, TAU, 20, Color("#dfba87"), 3, true)

func _page(at: Vector2, color: Color) -> void:
	draw_rect(Rect2(at - Vector2(17, 12), Vector2(34, 24)), color)
	draw_line(at - Vector2(11, 3), at + Vector2(11, -3), color.darkened(0.42), 2)

func _draw_altar(view_x: float) -> void:
	if absf(view_x - 22900.0) > 1000.0: return
	var hub := Map.ANCHORS.tower_clock + Vector2(0, 30)
	var night: bool = world.chapter_night
	var passed: bool = story.flags.get("judgment_passed", false)
	var glow := Color("#e7ca95") if passed else Color("#6f5c70")
	for i in 3:
		var mark := hub + Vector2(-108 + i * 108, 185)
		draw_circle(mark, 11, glow)
		if not night:
			draw_line(mark + Vector2(0, 19), mark + Vector2((1 - i) * 81, 270), Color("#574658"), 6)
	if cover_open or night:
		draw_arc(hub + Vector2(184, -49), 143, -1.55, 1.8, 48, Color(0.73, 0.89, 0.92, 0.42), 4, true)
	else:
		draw_arc(hub, 146, 0, TAU, 60, Color(0.73, 0.89, 0.92, 0.32), 4, true)
	var lock := Vector2(23200, 1757)
	draw_rect(Rect2(lock - Vector2(25, 14), Vector2(50, 28)), glow)
	draw_circle(lock, 7, Color("#382733"))

func _draw_farewell() -> void:
	match farewell:
		"cenyu":
			var lamp := Vector2(4285, 1745)
			draw_circle(lamp, 54, Color(1, 0.72, 0.29, 0.23))
			Strips.draw(self, "lamp_lit", 0, lamp + Vector2(0, 35), Vector2(0.5, 1), Color.WHITE, 1.55)
		"huaijin":
			Strips.draw(self, "lantern_smashed", 0, Vector2(9670, 1900))
			Strips.draw(self, "lamp_lit", 0, Vector2(9820, 1850), Vector2(0.5, 1), Color.WHITE, 1.45)
		"musheng":
			_page(Map.ANCHORS.musheng + Vector2(-32, -83), Color("#ac855f"))
