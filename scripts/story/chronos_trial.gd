extends Node2D

const FONT = preload("res://assets/fonts/SourceHanSansSC-Regular.otf")
const Card = preload("res://scripts/authority/time_card_config.gd")
const EXAMINER := Vector2(22150, 1900)
const BLADES := Vector2(22295, 1785)
const PENDULUM := Vector2(22470, 1735)
const PYLON := Vector2(22510, 1900)
const WISP_ROOT := Vector2(22775, 1748)
const WISP_IDS := ["trial_wisps", "trial_wisps_2", "trial_wisps_3"]
const WISP_OFFSETS := [Vector2.ZERO, Vector2(-120, 21), Vector2(120, -18)]
const RING_TIME := 8.0
const WISP_WINDOW := 1.8

var world
var session
var stage := 0
var registered: Array[String] = []
var local_times := {}
var windup := 0.0
var pendulum_swing := false
var anchor_broken := false
var wave := -1.0
var wisps_collected: Array[String] = []
var blade_contact := 0.0
var won: Callable

func configure(chapter_world, coordinator, on_win: Callable) -> void:
	world = chapter_world
	session = coordinator
	won = on_win
	world.temporal.card_applied.connect(_card_applied)

func active() -> bool:
	return stage != 0

func start() -> void:
	if active(): return
	wisps_collected.clear()
	blade_contact = 0.0
	stage = 1
	_arm("trial_blades", "飞旋表盘碎刃", Vector2(156, 128))
	world.temporal.cooldowns.stop = 0.0
	session.ensure_mana(0.55)
	session.hint("初刻 · 止水。凝住飞刃，靠近刃隙或试炼相按 E。", true, "克洛诺斯")

func exit() -> void:
	stage = 0
	_clear_targets()
	queue_redraw()

func _clear_targets() -> void:
	for id in registered: world.temporal.unregister_target(id)
	registered.clear()
	local_times.clear()

func _arm(id: String, label: String, size: Vector2, rewindable := false) -> void:
	local_times[id] = 0.0
	var recent := _wisp_available.bind(id) if id in WISP_IDS else Callable()
	world.temporal.register_target(id, label, _screen_rect.bind(id, size), _capture.bind(id),
		_restore.bind(id), _advance_local.bind(id), "scene", rewindable, recent)
	registered.append(id)

func _screen_rect(id: String, size: Vector2) -> Rect2:
	if id in WISP_IDS and (id in wisps_collected or wave < 0.0 or wave >= WISP_WINDOW): return Rect2()
	return world._screen_rect(Rect2(_center(id) - size * 0.5, size))

func _capture(id: String) -> Dictionary:
	return {"time": local_times[id], "trace_position": _center(id)}

func _restore(frame: Dictionary, id: String) -> void:
	local_times[id] = frame.time

func _advance_local(delta: float, id: String) -> void:
	local_times[id] += delta

func _wisp_available(id: String) -> bool:
	return stage == 3 and anchor_broken and wave >= 0.0 and wave < WISP_WINDOW and not id in wisps_collected

func _center(id: String) -> Vector2:
	match id:
		"trial_blades": return BLADES
		"trial_pendulum": return PENDULUM
		"trial_anchor_pylon": return PYLON - Vector2(0, 81)
		_:
			var offset: Vector2 = WISP_OFFSETS[WISP_IDS.find(id)]
			var drift := Vector2(offset.x * 0.14, -14.0) * minf(float(local_times[id]), WISP_WINDOW)
			return WISP_ROOT + offset + drift

func movement_scale() -> float:
	return 0.53 if stage == 2 and absf(world.player.position.x - EXAMINER.x) < 600.0 else 1.0

func advance(delta: float) -> void:
	if not active(): return
	var at: Vector2 = world.player.position
	if at.x < 21500 or at.x > 23450:
		exit()
		return
	match stage:
		1:
			blade_contact = maxf(0.0, blade_contact - delta)
			if blade_contact == 0.0 and world.temporal.get_target_mode("trial_blades") != "stop" and at.distance_to(BLADES + Vector2(0, 115)) < 75.0:
				blade_contact = 1.9
				session.trial_hit(3)
				session.hint("碎刃逼近了。等刃流停住再走。", true)
		2:
			windup += delta
			if pendulum_swing and float(local_times.trial_pendulum) > 0.6:
				_begin_third()
			elif windup >= RING_TIME:
				windup = 0.0
				session.trial_hit(5)
				world.temporal.cooldowns.fast_forward = 0.0
				session.ensure_mana(0.55)
				session.hint("重钟震过脚下。护身障正重新聚拢。", true)
		3:
			if anchor_broken and wisps_collected.size() < WISP_IDS.size():
				wave += delta
				if wave >= WISP_WINDOW and world.temporal.cooldowns.reverse <= 0.0: _begin_wave()
	queue_redraw()

func prompt_at(at: Vector2) -> String:
	match stage:
		1:
			if at.distance_to(EXAMINER) < 122.0: return "trial_break_blades"
			if at.distance_to(BLADES + Vector2(0, 115)) < 122.0: return "trial_blade_gap"
		2:
			if at.distance_to(EXAMINER) < 135.0: return "trial_break_shield"
		3:
			if not anchor_broken and at.distance_to(PYLON) < 130.0: return "trial_break_pylon"
			if wisps_collected.size() == WISP_IDS.size() and absf(at.x - WISP_ROOT.x) < 330.0: return "trial_confirm"
	return ""

func prompt_position(id: String) -> Vector2:
	match id:
		"trial_break_pylon": return PYLON
		"trial_blade_gap": return BLADES + Vector2(0, 115)
		"trial_confirm": return WISP_ROOT + Vector2(0, 152)
		_: return EXAMINER

func prompt_label(id: String) -> String:
	match id:
		"trial_break_pylon": return "击断回血锚桩"
		"trial_break_shield": return "抢近击碎护身障"
		"trial_confirm": return "收起三缕微光"
		_: return "借刃隙破招"

func interact(id: String) -> void:
	if id != prompt_at(world.player.position): return
	match id:
		"trial_break_blades", "trial_blade_gap":
			if world.temporal.get_target_mode("trial_blades") == "stop":
				world.play_player_action("cast")
				_begin_second()
			else: session.hint("刃隙还没稳住。先定住碎刃，再贴近。", true)
		"trial_break_shield":
			if world.temporal.get_target_mode("player") == "fast_forward":
				world.play_player_action("cast")
				_begin_third()
			else: session.hint("慢场在拽脚。催动铜摆，或加速自己再抢近。", true)
		"trial_break_pylon":
			anchor_broken = true
			world.play_player_action("cast")
			world.temporal.unregister_target("trial_anchor_pylon")
			registered.erase("trial_anchor_pylon")
			for index in WISP_IDS.size():
				_arm(WISP_IDS[index], "居民记忆微光 · " + str(index + 1), Vector2(42, 61), true)
			world.temporal.cooldowns.reverse = 0.0
			_begin_wave()
		"trial_confirm": won.call()

func _begin_second() -> void:
	_clear_targets()
	stage = 2
	windup = 0.0
	pendulum_swing = false
	_arm("trial_pendulum", "生锈的破障铜摆", Vector2(103, 132))
	world.temporal.cooldowns.fast_forward = 0.0
	session.ensure_mana(0.55)
	session.hint("二刻 · 奔流。重钟在蓄势。让坛边铜摆撞开护身障，或加速自己抢近。", true, "克洛诺斯")

func _begin_third() -> void:
	_clear_targets()
	stage = 3
	anchor_broken = false
	wave = -1.0
	_arm("trial_anchor_pylon", "回血锚桩", Vector2(71, 142))
	session.hint("三刻 · 拾遗。靠近锚桩按 E 断开回流，再倒转收住散逸的微光。", true, "克洛诺斯")

func _begin_wave() -> void:
	wave = 0.0
	for id in WISP_IDS:
		if id in wisps_collected: continue
		local_times[id] = 0.0
		world.temporal.reset_target_history(id)
	session.ensure_mana(1.0)
	session.hint("微光散开了 · 已收拢 %d/3。蓄满同收，也可逐缕拾回。" % wisps_collected.size(), true)

func _card_applied(card: String, id: String, _category: String) -> void:
	if not id in registered: return
	if stage == 1 and card == "stop":
		session.hint("刃隙开了。[E] 借力破招。", true)
	elif stage == 2 and id == "trial_pendulum" and card == "fast_forward":
		pendulum_swing = true
		local_times[id] = 0.0
	elif card == "reverse" and _wisp_available(id):
		wisps_collected.append(id)
		if wisps_collected.size() == WISP_IDS.size():
			won.call()
		else:
			session.hint("已收拢 %d/3 缕。等余光再次散开。" % wisps_collected.size(), true)

func _draw() -> void:
	if not active(): return
	var brass := Color("#eac78b")
	var blue := Color("#b3e0ef")
	match stage:
		1:
			var angle := float(local_times.trial_blades) * 5.7
			var tint := blue if world.temporal.get_target_mode("trial_blades") == "stop" else brass
			for i in 5:
				var turn := angle + float(i) * TAU / 5.0
				var tip := BLADES + Vector2.from_angle(turn) * 65.0
				draw_arc(tip, 26, turn - 0.8, turn + 0.8, 14, tint, 6, true)
		2:
			var charge := EXAMINER - Vector2(0, 237)
			draw_arc(charge, 79, PI, TAU, 36, Color("#74516d"), 9, true)
			draw_arc(charge, 79, PI, PI + PI * clampf(windup / RING_TIME, 0.01, 1.0), 36, brass, 9, true)
			draw_arc(EXAMINER - Vector2(0, 115), 102, 0, TAU, 48, blue, 4, true)
			draw_line(EXAMINER - Vector2(260, 5), PENDULUM + Vector2(155, 160), Color(0.57, 0.68, 0.93, 0.45), 5)
			var pivot := PENDULUM - Vector2(0, 60)
			var tip := PENDULUM + Vector2(-310 * clampf(float(local_times.trial_pendulum) / 0.6, 0, 1), 38) if pendulum_swing else PENDULUM + Vector2(0, 38)
			draw_line(pivot, tip, brass.darkened(0.28), 12, true)
			draw_circle(tip, 24, brass)
		3:
			if not anchor_broken:
				var head := PYLON - Vector2(0, 155)
				draw_line(PYLON, head, brass, 16, true)
				draw_circle(head, 21, blue)
			else:
				for id in WISP_IDS:
					if not _wisp_available(id): continue
					var point := _center(id)
					draw_circle(point, 19, Color(0.61, 0.78, 0.94, 0.3))
					draw_circle(point, 7, blue)
				var status := "收拢微光  %d / 3" % wisps_collected.size()
				if wisps_collected.size() < WISP_IDS.size() and wave >= WISP_WINDOW:
					status = "余光蓄聚中 %.1fs · %d / 3" % [maxf(0.0, float(world.temporal.cooldowns.reverse)), wisps_collected.size()]
				draw_string(FONT, WISP_ROOT - Vector2(115, 58), status, HORIZONTAL_ALIGNMENT_CENTER, 230, 18, blue)
