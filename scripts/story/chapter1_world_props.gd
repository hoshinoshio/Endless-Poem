extends Node2D

const Data = preload("res://scripts/story/chapter1_story_data.gd")
const LateProps = preload("res://scripts/story/chapter1_late_props.gd")
const Map = preload("res://scripts/exploration/chapter_map.gd")
const Pixel = preload("res://scripts/visuals/pixel_actor.gd")
const Strips = preload("res://scripts/visuals/prop_strips.gd")
const Brass = preload("res://scripts/ui/brass/brass.gd")
const FONT = preload("res://assets/fonts/SourceHanSansSC-Regular.otf")

# Feet positions are used for E interactions. Spell rectangles are in world pixels.
const HOTSPOTS := {
	"intro_lamp":[540,1900,"观察停摆引路灯"], "lead_box":[2100,2010,"推动铅箱"],
	"pendulum_ladder":[2200,2010,"攀上二层廊桥"], "mirror_left":[2260,1620,"校准左折光镜"],
	"mirror_right":[2410,1620,"校准右折光镜"], "pin":[2530,1634,"拉备用止动销"],
	"wedge":[2530,1634,"拔出定刻楔"], "paper":[2770,1900,"拉开纸卷柜"],
	"cenyu":[4135,1900,"与岑羽说话"], "lamp_reset":[4010,1900,"拉转灯复位柄"],
	"telegram":[4750,2070,"取电报后半截"], "beacon":[5135,1590,"翻应急信标呼叫簿"],
	"spare_wick":[4990,1860,"查看备用灯芯去向"], "wind_duct":[6600,1680,"补云母板"],
	"fan_reset":[7120,1900,"拉风门复位柄"], "spring":[7570,1900,"取催刻发条"],
	"lift":[8270,1740,"搭乘齿轨吊篮"], "lift_return":[9120,1900,"乘吊篮返回滴漏塔"], "bridge_before":[9520,1900,"查看落日前切片"],
	"bridge_after":[9740,1900,"查看钟鸣后切片"], "bridge_far":[10730,1900,"切换桥上时刻"],
	"bridge_anchor":[10890,1900,"查看锚定时切片"], "ribbons":[9870,1900,"比对桥栏彩带"],
	"bridge_marks":[9640,1900,"拓印桥口刻痕"], "glove":[10020,2091,"查看撤离灯架底座"],
	"huaijin":[12450,1900,"与怀瑾说话"], "tool_log":[12870,1900,"翻主桥检修日志"],
	"glass_replay":[12730,1900,"请怀瑾重演碎灯"], "magnifier":[13170,1900,"验看断栓茬口"],
	"return_glove":[12305,1900,"交还烧焦皮手套"], "hairspring":[13975,2200,"摘取逆刻游丝"],
	"well_reset":[13770,2480,"摇动折桥复位柄"], "well_exit":[14185,2170,"沿井壁登梯"],
	"well_return":[14235,1900,"从井口下到船坞侧道"], "dock_log":[14635,2420,"翻船坞离港簿"],
	"ring_hub":[15550,1900,"查看已到达的快捷近道"],
	"back_pendulum":[2880,1900,"经近道返回观测环"], "back_lamp":[4530,1900,"经近道返回观测环"],
	"back_tower":[8045,1900,"经近道返回观测环"], "back_bridge":[9370,1900,"经近道返回观测环"],
	"back_forge":[12200,1900,"经近道返回观测环"], "back_dock":[14755,2420,"经近道返回观测环"],
	"back_corridor":[18760,1900,"经近道返回观测环"],
}
const TARGETS := {
	"pendulum_blades":[2600,1550,200,230,"双弧形铜刃"],
	"port_debris":[102,1775,58,45,"石栏碎屑"], "pedestal":[2685,1815,65,70,"止摆室底座"],
	"rivet":[2320,1495,44,48,"上廊悬钉"], "rotating_lamp":[4295,1730,42,77,"邻柱转灯"],
	"end_lamp_wick":[4437,1730,44,70,"末灯芯"], "telegraph_roller":[4750,1945,105,54,"收报滚筒"],
	"beacon_counter":[5085,1470,73,65,"百息计数轮"], "service_lamp":[5170,1730,40,62,"中层检修灯"],
	"loose_slab":[6395,1715,113,26,"下坠松石板"], "broken_shutter":[7300,1710,85,112,"破百叶窗"],
	"warm_fan":[7450,1710,60,74,"暖风叶轮"], "cog_lift":[8270,1630,100,83,"齿轨吊篮"],
	"counterweight":[7730,1560,62,65,"陀螺配重箱"], "lamp_cloud":[7860,1380,100,52,"暮云"],
	"reed":[7060,1800,42,38,"暗渠苇籽"], "bridge_ribbon":[9870,1738,94,55,"桥栏观礼彩带"],
	"bridge_lantern_stand":[9920,1980,70,86,"撤离灯架"], "bridge_seal":[10080,1998,39,38,"滚落铅封"],
	"broken_bridge_edge":[10065,1820,105,77,"断桥茬口"],
	"beast_left":[10340,2060,56,68,"左兽首"], "beast_right":[10488,2060,56,68,"右兽首"],
	"forge_wheel":[12610,1735,82,84,"水轮鼓风炉"], "tool_cabinet":[12870,1765,88,95,"工具柜沙时锁"],
	"glass_lantern":[12730,1814,58,76,"琉璃怀灯"], "broken_bolt":[13005,1820,82,36,"主桥承重断栓"],
	"magnifier_arm":[13170,1738,75,68,"悬臂放大镜"],
	"well_winch":[13520,2030,94,68,"折桥卷扬机"], "well_steam":[13715,2050,56,78,"井壁蒸汽口"],
	"well_bridge":[13775,2190,205,40,"水下折桥"], "dock_rope":[14660,2290,112,44,"泊位断缆"],
	"cenyu":[4135,1817,76,164,"岑羽"], "huaijin":[12450,1820,80,160,"怀瑾"],
	"musheng":[16600,1810,144,170,"暮笙"],
}
const BOUNDARIES := ["broken_bridge_edge", "broken_bolt"]
const ITEMS := ["port_debris","rivet","bridge_ribbon","bridge_seal","glass_lantern","dock_rope","reed"]
const WINDOWED := ["port_debris", "bridge_lantern_stand", "bridge_seal", "glass_lantern", "well_bridge", "dock_rope"]
const NPCS := {
	"cenyu":["observer",Vector2(4135,1900),Color(1,0.85,0.57),"守灯学徒 · 岑羽"],
	"huaijin":["instrument",Vector2(12450,1900),Color(1,0.67,0.49),"校钟匠 · 怀瑾"],
	"musheng":["musheng",Map.ANCHORS.musheng,Color.WHITE,"守钟观测员 · 暮笙"],
	"chronos":["boss",Vector2(380,1900),Color(1,0.88,0.70),"克洛诺斯"],
	"boss":["boss",Map.ANCHORS.boss,Color(0.8,0.72,0.98),"克洛诺斯 · 试炼相"],
}

var world
var story
var session
var late: Node2D
var actors := {}
var clock := {}
var transient := {}
var p: Dictionary:
	get: return story.puzzles
var well_deck: CollisionShape2D
var slab_deck: CollisionShape2D
var exit_gate: CollisionShape2D
var blade_warning := 0.0
var night_beacon_time := 0.0
var slab_body: StaticBody2D
var blade_was_paused := false
var pin_break_time := 0.0
var wick_walk_time := 0.0
var enemy_dissolves: Array[Dictionary] = []
const WICK_WALK_DURATION := 2.4
const WICK_RACK := Vector2(5160, 1505)

func configure(chapter_world, state, coordinator) -> void:
	world = chapter_world
	story = state
	session = coordinator
	night_beacon_time = float(session.run.get("night_beacon_time", 0.0))
	for id in NPCS:
		var row: Array = NPCS[id]
		var actor := Pixel.new()
		if not actor.configure_key(row[0]):
			actor.free()
			continue
		actor.position = row[1]
		actor.modulate = row[2]
		add_child(actor)
		actors[id] = actor
	if actors.has("chronos") and story.flags.get("prologue_pact_done", false): actors.chronos.hide()
	for id in TARGETS:
		clock[id] = 0.0
		var category := "npc" if id in story.npc_story else "item" if id in ITEMS else "scene"
		world.temporal.register_target(id, TARGETS[id][4], screen_rect.bind(id), _capture.bind(id), _restore.bind(id), _advance_local.bind(id), category, not id in BOUNDARIES, _recent.bind(id) if id in WINDOWED else Callable())
	late = LateProps.new()
	add_child(late)
	late.configure(world, story, session)
	well_deck = _collision(Rect2(13555, 2160, 330, 32), "well_bridge", true)
	slab_deck = _collision(Rect2(6345, 1720, 100, 24), "loose_slab", true)
	slab_body = slab_deck.get_parent()
	exit_gate = _collision(Rect2(2690, 1450, 26, 455), "pendulum_gate", false)
	if story.flags.get("well_away", false): transient.fold_fallen = not p.get("fold_recovered", false)
	_sync_geometry()

func _collision(rect: Rect2, id: String, one_way: bool) -> CollisionShape2D:
	var body := StaticBody2D.new()
	body.set_meta("terrain_id", id)
	body.position = rect.get_center()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	shape.one_way_collision = one_way
	body.add_child(shape)
	add_child(body)
	return shape

func _sync_geometry() -> void:
	if not is_instance_valid(exit_gate): return
	exit_gate.set_deferred("disabled", p.get("blades_stopped", false))
	well_deck.set_deferred("disabled", not bool(p.get("well_bridge_open", false)) or transient.get("fold_fallen", false))
	slab_deck.set_deferred("disabled", not _stopped("loose_slab"))
	slab_body.set_deferred("position", _center("loose_slab") + Vector2(0,12))

func _stopped(id: String) -> bool:
	return world.temporal.get_target_mode(id) == "stop"

func _capture(id: String) -> Dictionary:
	return {"clock":clock[id], "fallen":transient.get("fold_fallen", false), "trace_position":_center(id)}

func _restore(frame: Dictionary, id: String) -> void:
	clock[id] = frame.clock
	if id == "well_bridge": transient.fold_fallen = frame.fallen

func _advance_local(delta: float, id: String) -> void:
	clock[id] += delta
	if id in actors and absf(actors[id].position.x - world.player.position.x) < 980: actors[id].advance(delta)

func _recent(id: String) -> bool:
	match id:
		"glass_lantern": return transient.has("glass_at") and world.temporal.world_clock - transient.glass_at <= 2.0
		"well_bridge": return transient.has("fold_at") and world.temporal.world_clock - transient.fold_at <= 1.8
		"dock_rope", "port_debris": return fposmod(clock[id], 3.8) < 1.8
		_: return world.time_slice == "after" and clock[id] < 1.8

func _center(id: String) -> Vector2:
	var row: Array = TARGETS[id]
	var center := Vector2(row[0], row[1])
	match id:
		"loose_slab":
			center.y += fposmod(clock.get(id, 0.0), 1.9) * 66.0
		"bridge_lantern_stand", "bridge_seal":
			if world.time_slice == "after": center += Vector2(55,35) * minf(float(clock.get(id, 0.0)),1.8)
		"glass_lantern":
			if transient.has("glass_at"): center.y += minf(48.0, maxf(0.0, world.temporal.world_clock - transient.glass_at)*190.0)
		"well_bridge":
			if transient.get("fold_fallen", false):
				var elapsed: float = world.temporal.world_clock - float(transient.get("fold_at", -5.0))
				center += Vector2(30,115) * clampf(0.20 + elapsed*1.7, 0.0, 1.0)
		"dock_rope":
			if transient.get("rope_returned", false): center.x -= 35
			else: center.x += 32 * fposmod(clock.get(id, 0.0), 3.8)
		"port_debris":
			center.x += fposmod(clock.get(id, 0.0), 3.8) * 23
	return center

func visible_target(id: String) -> bool:
	if session.mode == "focus_cast": return id == "pendulum_blades"
	if id in story.npc_story and (world.chapter_night or story.npc_story[id].abused or (id == "musheng" and story.flags.get("judgment_passed", false))): return false
	match id:
		"bridge_ribbon": return world.time_slice == "before"
		"bridge_lantern_stand", "bridge_seal", "broken_bridge_edge": return world.time_slice == "after"
		"broken_bolt": return p.get("glass_restored", false)
		"glass_lantern": return transient.has("glass_at") and not p.get("glass_restored", false)
		"magnifier_arm": return p.get("bolt_probed", false)
		"well_bridge": return p.get("well_bridge_open", false)
		"beacon_counter": return not world.chapter_night
		"service_lamp": return p.get("wick_choice", "") == "middle"
		_: return true

func screen_rect(id: String) -> Rect2:
	if not visible_target(id): return Rect2()
	var row: Array = TARGETS[id]
	var bounds := Vector2(row[2], row[3])
	return world._screen_rect(Rect2(_center(id) - bounds * 0.5, bounds))

func _flag(id: String) -> void:
	p[id] = true

func advance(delta: float) -> void:
	var at: Vector2 = world.player.position
	var pinned_blades: bool = p.get("pin", false) and not "fixed_wedge" in story.items
	var paused_blades := blade_pause()
	if paused_blades and not blade_was_paused and not pinned_blades and not _stopped("pendulum_blades") and absf(at.x - 2500.0) < 700.0:
		late.chime.play_note(880.0, 0.21, 0.21)
	blade_was_paused = paused_blades
	wick_walk_time = maxf(0.0, wick_walk_time - delta)
	for i in range(enemy_dissolves.size() - 1, -1, -1):
		enemy_dissolves[i].time += delta
		if enemy_dissolves[i].time >= 0.75: enemy_dissolves.remove_at(i)
	for id in story.npc_story:
		if actors.has(id):
			actors[id].visible = not world.chapter_night and not story.npc_story[id].abused
			if id == "musheng":
				actors[id].position = Vector2(23000, 1900) if story.flags.get("judgment_passed", false) else Map.ANCHORS.musheng
	if actors.has("boss"):
		actors.boss.visible = not world.chapter_night
	if world.chapter_night: _advance_night_beacon(delta)
	if p.get("blades_stopped",false) and not story.clues.has("seismograph") and not _stopped("pendulum_blades") and at.x > 2660 and at.x < 2880 and not transient.get("thaw_noted",false):
		transient.thaw_noted = true
		session.hint("呀，解冻了！等魔力涨回来一点再冻它一次！", true)
	if p.get("window_latched", false) and p.get("duct_sealed", false) and not p.get("sand_full", false):
		transient.sand = float(transient.get("sand", 0.0)) + delta
		if transient.sand >= 3.6:
			_flag("sand_full")
			session.persist_story()
	if story.items.has("rewind_hairspring") and not story.flags.get("well_away", false) and at.x < 13875 and at.x > 13790 and at.y > 2110 and at.y < 2310:
		story.flags.well_away = true
		transient.fold_at = world.temporal.world_clock
		transient.fold_fallen = true
		p.fold_recovered = false
		session.persist_story()
		world.temporal.cooldowns.reverse = 0.0
		session.ensure_mana(0.65)
		session.hint("铁桥刚脱扣！可用倒转把桥板退回脚下。")
	if at.y < 1635 and at.x > 4700 and at.x < 4900:
		transient.upper_brick = world.temporal.world_clock
	if at.y > 1825 and at.y < 1910 and at.x > 4880 and at.x < 4960 and transient.get("self_rewound", false):
		if world.temporal.world_clock - float(transient.get("upper_brick", -10.0)) < 2.0:
			session.collect("vermilion_tinder")
	blade_warning = maxf(0.0, blade_warning-delta)
	if not p.get("pin", false) and blade_warning == 0 and absf(at.x-2570)<82 and at.y < 1640 and not blade_pause():
		blade_warning = 1.5
		world.set_player_position(Vector2(2450,1620))
		session.hint("呜哇，数错拍子了！一、二、三、四——等它顿住再跳！",true,"月璃")
	_sync_geometry()
	queue_redraw()

func start_wick_walk() -> void:
	wick_walk_time = WICK_WALK_DURATION
	queue_redraw()

func _process(delta: float) -> void:
	# The pin breaks just before the focus tutorial pauses exploration.
	if pin_break_time <= 0.0: return
	pin_break_time = maxf(0.0, pin_break_time - delta)
	queue_redraw()

func _advance_night_beacon(delta: float) -> void:
	var tick := floori(night_beacon_time / 100.0)
	night_beacon_time += delta
	if floori(night_beacon_time / 100.0) > tick and absf(world.player.position.x - 5085.0) < 710.0:
		late.chime.play_note(394.0, 0.51, 0.28)
		session.hint("应急信标轻响了一声。", false, "望港灯台")

func blade_pause() -> bool:
	return fposmod(clock.pendulum_blades, 1.32 + blade_pause_length()) >= 1.32

func blade_pause_length() -> float:
	return 1.8 if p.get("mirror_left", false) and p.get("mirror_right", false) else 0.45

func lamp_aligned() -> bool:
	return fposmod(clock.rotating_lamp, 2.2) <= 0.65

func shutter_closed() -> bool:
	return fposmod(clock.broken_shutter, 2.1) <= 0.68

func nearest(at: Vector2) -> String:
	if session.flow.late != null and session.flow.late.trial.active():
		return session.flow.late.trial.prompt_at(at)
	var best := ""
	var score := 126.0
	for id in HOTSPOTS.keys() + late.HOTSPOTS.keys():
		if not available(id): continue
		var delta := hotspot_position(id) - at
		if absf(delta.y) > 63.0: continue
		var distance := delta.length()
		if distance < score:
			best = id
			score = distance
	if session.can_interact():
		if best.is_empty(): score = INF
		for id in world.previews:
			var enemy_id: String = "enemy_" + id
			if not _can_disperse(enemy_id, at): continue
			var distance := at.distance_to(hotspot_position(enemy_id))
			if distance < score:
				best = enemy_id
				score = distance
	return best

func hotspot_position(id: String) -> Vector2:
	if id.begins_with("enemy_"):
		var actor: Node2D = world.previews.get(id.trim_prefix("enemy_"))
		return actor.position if actor != null else Vector2.ZERO
	var row: Array = HOTSPOTS.get(id, late.HOTSPOTS.get(id, []))
	if not row.is_empty(): return Vector2(row[0], row[1])
	return session.flow.late.trial.prompt_position(id)

func hotspot_label(id: String) -> String:
	if id.begins_with("enemy_"): return "击散失刻残像"
	var row: Array = HOTSPOTS.get(id, late.HOTSPOTS.get(id, []))
	return row[2] if not row.is_empty() else session.flow.late.trial.prompt_label(id)

func available(id: String) -> bool:
	if id.begins_with("enemy_"): return _can_disperse(id, world.player.position)
	if late.HOTSPOTS.has(id): return late.available(id)
	if id.begins_with("back_"): return "ring" in story.visited_hubs and id.trim_prefix("back_") in story.visited_hubs
	match id:
		"lead_box": return not p.get(id, false)
		"pendulum_ladder": return p.get("lead_box", false)
		"mirror_left", "mirror_right": return p.get("lead_box", false) and not p.get(id,false)
		"pin": return p.get("mirror_left", false) and p.get("mirror_right", false) and not p.get("pin", false) and not story.items.has("fixed_wedge")
		"wedge": return p.get("pin", false) and not story.items.has("fixed_wedge")
		"paper": return p.get("blades_stopped", false) and _stopped("pendulum_blades") and not story.clues.has("seismograph")
		"lamp_reset": return _stopped("rotating_lamp") or transient.get("wick_frost", false)
		"telegram": return p.get("telegram_ready", false) and not story.clues.has("telegram_full")
		"beacon": return (_stopped("beacon_counter") or world.chapter_night) and not story.clues.has("beacon_log")
		"spare_wick": return not p.has("wick_choice")
		"wind_duct": return (p.get("slab_used", false) or _stopped("loose_slab")) and not p.get("duct_sealed", false)
		"fan_reset": return transient.get("fan_frost", false) or _stopped("broken_shutter")
		"spring": return p.get("sand_full", false) and not story.items.has("winding_spring")
		"lift", "lift_return": return p.get("lift_ready", false)
		"bridge_before": return world.time_slice != "before" or not p.get("bridge_before", false)
		"bridge_after": return world.time_slice != "after" or not p.get("bridge_after", false)
		"bridge_anchor": return not story.ending_tier.is_empty() and world.time_slice != "anchored"
		"ribbons": return world.time_slice == "after" and p.get("read_names", false) and not story.clues.has("ribbons")
		"bridge_marks": return p.get("bridge_before", false) and p.get("bridge_after", false) and not story.clues.has("bridge_marks")
		"glove": return world.time_slice == "after" and transient.get("lantern_held", false) and not story.clues.has("lantern_glove")
		"tool_log": return p.get("tool_unlocked", false) and not story.clues.has("bridge_log")
		"glass_replay": return p.get("bolt_delivered", false) and not p.get("glass_restored", false) and not _recent("glass_lantern")
		"magnifier": return p.get("bolt_probed", false) and transient.get("lens_held", false) and not story.clues.has("bolt_crystal")
		"return_glove": return story.clues.has("lantern_glove") and not story.npc_story.huaijin.glove_returned and not story.npc_story.huaijin.abused
		"hairspring": return p.get("well_bridge_open", false) and p.get("steam_sealed", false) and not story.items.has("rewind_hairspring")
		"dock_log": return transient.get("rope_returned", false) and not story.clues.has("dock_log")
		_: return true

func _can_disperse(id: String, at: Vector2) -> bool:
	if not session.can_interact() or world.paused or world.focus_cast: return false
	var bare_id := id.trim_prefix("enemy_")
	if bare_id == "canal_patrol" and not p.get("sluice_open", false): return false
	var actor: Node2D = world.previews.get(bare_id)
	if actor == null or not actor.is_visible_in_tree() or bare_id in world.run.get("completed", []) or not _stopped(id): return false
	var offset := hotspot_position(id) - at
	return absf(offset.y) <= 70.0 and offset.length_squared() <= 150.0 * 150.0

func interact(id: String) -> void:
	if session.flow.late != null and session.flow.late.trial.active():
		session.flow.late.trial.interact(id)
		return
	if id.begins_with("enemy_"):
		if nearest(world.player.position) != id: return
		var center := hotspot_position(id) - Vector2(0, 95)
		if session.disperse_enemy(id.trim_prefix("enemy_")):
			enemy_dissolves.append({"center": center, "time": 0.0})
			queue_redraw()
		return
	if late.HOTSPOTS.has(id):
		late.interact(id)
		return
	if not available(id): return
	if id.begins_with("back_"):
		session.travel(Map.HUBS.ring)
		return
	match id:
		"intro_lamp":
			story.flags.intro_lamp_seen = true
			session.bubble_scene("intro_lamp")
		"lead_box":
			_flag("lead_box")
			session.bubble_scene("lead_box")
		"pendulum_ladder":
			world.set_player_position(Vector2(2225, 1620))
		"mirror_left", "mirror_right":
			_flag(id)
			session.bubble_scene("mirrors_done" if p.get("mirror_left", false) and p.get("mirror_right", false) else "mirror_first")
		"pin":
			if blade_pause(): _flag("pin")
			else: session.hint("一、二、三、四——等它顿住再拉销。")
		"wedge":
			if session.unlock("stop", "fixed_wedge"):
				pin_break_time = 0.72
				late.chime.play_note(720.0, 0.34, 0.32)
				queue_redraw()
				session.bubble_scene("wedge")
				session.bubble_scene("pin_break")
				session.focus_cast()
		"paper":
			if session.collect("seismograph"):
				session.dialogue("paper", func(_choice): session.show_journal(true))
		"lamp_reset":
			transient.wick_frost = false
			_reset_stop(["rotating_lamp", "end_lamp_wick"])
		"cenyu": session.talk_cenyu()
		"telegram": session.collect("telegram_full")
		"beacon":
			if session.collect("beacon_log"): session.bubble_scene("beacon")
		"spare_wick": session.choose_wick()
		"wind_duct": _flag("duct_sealed")
		"fan_reset":
			transient.fan_frost = false
			_reset_stop(["broken_shutter", "warm_fan"])
		"spring":
			if session.unlock("fast_forward", "winding_spring"): session.bubble_scene("tower_spring")
		"lift":
			session.visit("tower")
			session.travel(Map.HUBS.bridge)
		"lift_return":
			session.travel(Map.HUBS.tower)
		"bridge_before", "bridge_after", "bridge_far", "bridge_anchor":
			var next := "before" if id == "bridge_before" else "anchored" if id == "bridge_anchor" else "before" if id == "bridge_far" and world.time_slice == "after" else "after"
			switch_slice(next)
		"ribbons": session.collect("ribbons")
		"bridge_marks": session.collect("bridge_marks")
		"glove": session.collect("lantern_glove")
		"huaijin": session.talk_huaijin()
		"tool_log": session.collect("bridge_log")
		"glass_replay": shatter_glass()
		"magnifier":
			if session.collect("bolt_crystal"): session.talk_huaijin()
		"return_glove": session.flow.return_glove()
		"hairspring":
			if session.unlock("reverse", "rewind_hairspring", ["load_bearing_bolt", "pocket_watch"]):
				session.ensure_mana(0.80)
				session.bubble_scene("well_take")
		"well_reset":
			transient.fold_fallen = false
			_flag("fold_recovered")
			transient.erase("fold_at")
			_flag("well_bridge_open")
			world.temporal.reset_target_history("well_bridge")
		"well_exit": session.travel(Vector2(14255,1900))
		"well_return": session.travel(Vector2(14360,2330))
		"dock_log": session.collect("dock_log")
		"ring_hub": session.choose_hub()
	_sync_geometry()
	session.persist_story()

func _reset_stop(ids: Array) -> void:
	for id in ids: world.temporal.reset_target_history(id)
	world.temporal.cooldowns.stop = 0.0

func switch_slice(next: String) -> void:
	world.set_time_slice(next)
	p.slice = next
	_flag("bridge_" + next)
	for id in ["bridge_lantern_stand", "bridge_seal", "bridge_ribbon"]: clock[id] = 0.0
	world.temporal.reset_room_history()
	transient.lantern_held = false
	session.bubble_scene("bridge_after" if next == "after" else "bridge_anchored" if next == "anchored" else "bridge_before")

func shatter_glass() -> void:
	_flag("bolt_delivered")
	world.temporal.reset_target_history("glass_lantern")
	transient.glass_at = world.temporal.world_clock
	world.temporal.cooldowns.reverse = 0.0
	session.ensure_mana(0.70)
	session.hint("琉璃怀灯刚跌碎。趁碎片还在刻度内，试试倒转。", true)

func card_applied(card: String, id: String, _category: String) -> void:
	if id in story.npc_story:
		if id == world.temporal.selected_target or (id == "musheng" and card == "stop"):
			session.npc_cast(id, card)
		return
	match id:
		"pendulum_blades":
			if card == "stop":
				_flag("blades_stopped")
				session.finish_focus()
		"rotating_lamp":
			if card != "stop": return
			if _stopped("end_lamp_wick"):
				transient.wick_frost = true
				session.hint("灯芯也结霜了。可以拉复位柄，再用小圈试一次。", true)
			elif lamp_aligned() and not p.get("lamp_lit", false):
				_flag("lamp_lit")
				session.attitude.apply("cenyu", "buff")
				session.bubble_scene("cenyu_lit", true)
			elif not p.get("lamp_lit", false):
				session.hint("光束还没扫到末灯芯。拉复位柄，等光束对准再轻按静止。", true)
		"loose_slab":
			if card == "stop": _flag("slab_used")
		"broken_shutter":
			if card != "stop": return
			if _stopped("warm_fan"):
				transient.fan_frost = true
				session.hint("暖风叶轮也停了。拉风门复位柄，再等窗扇合拢。", true)
			elif shutter_closed():
				_flag("window_latched")
				transient.fan_frost = false
			elif not p.get("window_latched", false):
				session.hint("窗扇还没合拢。拉风门复位柄，等窗扇闭合再轻按静止。", true)
		"telegraph_roller":
			if card == "fast_forward": _flag("telegram_ready")
		"cog_lift":
			if card == "fast_forward": _flag("lift_ready")
		"bridge_ribbon":
			if card == "stop" and world.time_slice == "before": _flag("read_names")
		"bridge_lantern_stand":
			if card in ["stop", "reverse"] and _recent(id): transient.lantern_held = true
		"bridge_seal":
			if card in ["stop", "reverse"] and _recent(id): session.collect("lead_seal")
		"beast_left":
			if card == "reverse": transient.left_offset = true
		"beast_right":
			if card == "fast_forward" and transient.get("left_offset", false): session.collect("door_ring")
		"forge_wheel":
			if card == "fast_forward" and not story.npc_story.huaijin.abused:
				_flag("forge_warm")
				if not p.get("forge_warmed_before", false):
					_flag("forge_warmed_before")
					session.attitude.apply("huaijin", "buff")
			elif card == "stop" and world.temporal.selected_target == id: session.npc_cast("huaijin", card)
		"tool_cabinet":
			if card == "fast_forward": _flag("tool_unlocked")
		"well_winch":
			if card == "fast_forward":
				_flag("well_bridge_open")
				transient.fold_fallen = false
		"well_steam":
			if card == "stop":
				if fposmod(clock[id], 2.45) < 1.35: _flag("steam_sealed")
				else: session.hint("汽还没断。等阀门收回去，再把它定住。", true)
		"well_bridge":
			if card == "reverse":
				transient.erase("fold_at")
				transient.fold_fallen = false
				_flag("fold_recovered")
		"dock_rope":
			if card == "reverse": transient.rope_returned = true
		"glass_lantern":
			if card == "reverse" and _recent(id):
				transient.erase("glass_at")
				_flag("glass_restored")
				world.temporal.cooldowns.reverse = 0.0
				session.ensure_mana(0.30)
				session.dialogue("glass_restored")
		"magnifier_arm":
			if card != "stop" or world.temporal.selected_target != id: return
			if world.temporal.get_target_mode("broken_bolt") == "stop":
				session.hint("断栓也一起冻住了。等恢复后，用小圈单独稳住放大镜。", true)
			else:
				transient.lens_held = true
		"port_debris":
			if card == "reverse": session.collect("port_pass")
		"pedestal":
			if card == "fast_forward": session.collect("timing_reed")
		"rivet":
			if card == "stop": session.collect("weightless_rivet")
		"service_lamp":
			if card == "fast_forward" and p.get("wick_choice", "") == "middle":
				if not p.get("service_lamp_lit", false):
					_flag("service_lamp_lit")
					if not session.persist_story():
						p.erase("service_lamp_lit")
						return
					session.hint("火苗稳住了。灯罩里显出报时窗齿槽的重合标号。")
			return
		"player":
			if card == "reverse": transient.self_rewound = true
		"counterweight":
			if card == "fast_forward": transient.weight_raised = true
			if card == "stop" and transient.get("weight_raised", false): transient.weight_still = true
		"lamp_cloud":
			if card == "stop" and transient.get("weight_still", false): session.collect("heading_note")
		"enemy_narrow_bridge":
			if card == "stop": _flag("narrow_frozen")
		"enemy_canal_patrol":
			if card == "stop" and world._enemy_states.canal_patrol.state in ["windup", "strike"]:
				_flag("sluice_open")
		"reed":
			if card == "fast_forward" and p.get("sluice_open", false): session.collect("reed_seed")
	_sync_geometry()
	session.persist_story()

func boundary_probe(_card: String, id: String) -> void:
	if id == "broken_bridge_edge":
		session.bubble_scene("bridge_boundary", true)
	elif id == "broken_bolt":
		_flag("bolt_probed")
		session.bolt_choice()
		session.persist_story()

func _draw() -> void:
	if world == null or world.player == null: return
	var at: Vector2 = world.camera.position
	_draw_room_details(at)
	if absf(at.x - 960.0) < 1050.0: _draw_vista()
	if absf(at.x - 10100.0) < 1600.0: _draw_bridge()
	for id in TARGETS:
		if absf(at.x - float(TARGETS[id][0])) > 880 or not visible_target(id) and not id in ["pendulum_blades", "beacon_counter"] or id in NPCS: continue
		_draw_device(id)
	_draw_dissolves()
	for id in actors:
		var actor: Node2D = actors[id]
		if not actor.visible: continue
		var anchor: Vector2 = actor.position - Vector2(0,205)
		var label: String = NPCS[id][3]
		draw_rect(Rect2(anchor + Vector2(-105,-22), Vector2(210,32)), Color("#30252b"))
		draw_string(FONT, anchor + Vector2(-102,2), label, HORIZONTAL_ALIGNMENT_CENTER, 204, 17, Color("#f4cc86"))
	if story.flags.get("prologue_pact_done", false):
		var shoulder := at + Vector2(-51, -129 + sin(world.elapsed * 3.4) * 9)
		draw_circle(shoulder, 18, Color(0.98,0.70,0.30,0.15))
		draw_colored_polygon(PackedVector2Array([shoulder+Vector2(-12,-8),shoulder+Vector2(9,-12),shoulder+Vector2(12,8),shoulder+Vector2(-9,11)]),Color("#ffe4a2"))
		draw_line(shoulder+Vector2(-2,-8),shoulder+Vector2(1,8),Color("#bc824d"),2)
	if absf(at.x - 7310) < 800:
		for i in 3:
			var amount := 1.0 if p.get("sand_full", false) else clampf(float(transient.get("sand", 0.0)) / 1.2 - i, 0.0, 1.0)
			var base := Vector2(7520+i*34, 1665)
			draw_rect(Rect2(base,Vector2(22,36)),Color("#604232"))
			draw_rect(Rect2(base+Vector2(3,34-30*amount),Vector2(16,30*amount)),Color("#deb173"))
	if absf(at.x-13800) < 1000:
		draw_rect(Rect2(13380,2430,710,51),Color(0.17,0.38,0.46,0.62))
		for i in 4:
			var glow := Vector2(13970,2150) + Vector2.from_angle(world.elapsed*1.5+i*TAU/4.0)*Vector2(50,24)
			draw_circle(glow,6,Color("#9ce8e6"))
	if well_deck != null and not well_deck.disabled: draw_rect(Rect2(13555,2160,330,20), Color("#957467"))

func _draw_device(id: String) -> void:
	var center := _center(id)
	var phase: float = clock[id]
	var tint := Color("#b48757")
	if _stopped(id): tint = Color("#a5ddea")
	match id:
		"pendulum_blades":
			_draw_pendulum(center, tint)
		"telegraph_roller":
			var housing := Brass.bevel(Rect2(center - Vector2(52, 25), Vector2(104, 50)), 6)
			draw_colored_polygon(housing, Color("#3b353a"))
			Brass.brass_stroke(self, housing)
			draw_line(center - Vector2(39, 4), center + Vector2(39, -4), tint, 26, true)
			for i in range(-2, 3):
				var x := float(i) * 16.0
				draw_line(center + Vector2(x, -13), center + Vector2(x, 5), tint.darkened(0.45), 2)
			if p.get("telegram_ready", false):
				var paper := center + Vector2(10, 8)
				_plaque(paper, [Vector2(-18, 0), Vector2(28, 0), Vector2(44, 22), Vector2(43, 53), Vector2(0, 46)], Color("#ecd4a5"))
				for i in 3: draw_line(paper + Vector2(i * 4, 18 + i * 9), paper + Vector2(30 + i * 2, 20 + i * 9), Color("#775a51"), 1.5)
			else:
				for i in 4:
					draw_line(center + Vector2(-39 + i * 23, -12), center + Vector2(-32 + i * 23, -20), Color("#c4deeb"), 2)
		"cog_lift":
			for side in [-1, 1]:
				var rail := center + Vector2(side * 45, 0)
				draw_line(rail - Vector2(0, 92), rail + Vector2(0, 49), tint.darkened(0.35), 4)
				for i in 7: draw_line(rail + Vector2(-4, -43 + i * 12), rail + Vector2(4, -43 + i * 12), tint, 2)
				draw_line(center - Vector2(0, 75), center + Vector2(side * 37, -20), Color("#dbbf9c"), 3, true)
			_plaque(center, [Vector2(-44, -20), Vector2(44, -20), Vector2(35, 32), Vector2(-35, 32)], Color("#63534d"))
			for i in range(-2, 3):
				draw_line(center + Vector2(i * 15, -14), center + Vector2(i * 13, 26), tint, 3)
			Brass.gear(self, center - Vector2(0, 48), 16, 10, phase * 2, tint, 2.0)
		"tool_cabinet":
			draw_rect(Rect2(center - Vector2(44, 47), Vector2(88, 94)), Color("#5a4031"))
			for side in [-1, 1]:
				var door := Rect2(center + Vector2(side * 21 - 19, -43), Vector2(38, 86))
				draw_rect(door, tint.darkened(0.38), false, 2)
				draw_line(door.position + Vector2(6, 4), door.end - Vector2(5, 4), Color("#76523e"), 2)
				Brass.rivet(self, center + Vector2(side * 34, -34))
				Brass.rivet(self, center + Vector2(side * 34, 34))
			_hourglass(center, 13.0, Color("#ffdba0") if p.get("tool_unlocked", false) else tint)
		"broken_bolt":
			for side in [-1, 1]:
				var end := center + Vector2(side * 25, 0)
				draw_line(end - Vector2(13, 0), end + Vector2(13, 0), tint, 21)
				for i in range(-1, 2):
					var x := float(i) * 7.0
					draw_line(end + Vector2(x - 3, -9), end + Vector2(x + 3, 9), tint.darkened(0.39), 2)
			draw_polyline(PackedVector2Array([center + Vector2(-4, -10), center + Vector2(2, -4), center + Vector2(-3, 3), center + Vector2(5, 12)]), Color("#392c44"), 4, true)
		"magnifier_arm":
			var lens := center + Vector2(sin(phase * 4.0) * 13.0, cos(phase * 4.0) * 3.0)
			var pivot := center + Vector2(34, -34)
			draw_line(pivot, lens, tint, 7, true)
			Brass.rivet(self, pivot, 5.0)
			draw_circle(lens, 24, Color(0.59, 0.82, 0.91, 0.28))
			draw_arc(lens, 25, 0, TAU, 36, tint, 5, true)
			draw_arc(lens, 17, 3.6, 5.0, 14, Color("#f6eccd"), 2, true)
			if _stopped(id): draw_line(lens + Vector2(-12, 20), _center("broken_bolt") + Vector2(6, -4), Color(0.82, 0.90, 0.83, 0.25), 4, true)
		"loose_slab":
			var rim := Brass.bevel(Rect2(center - Vector2(56, 12), Vector2(112, 24)), 6)
			if not _stopped(id):
				draw_line(center + Vector2(-47, 22), center + Vector2(45, 25), Color(tint, 0.24), 9, true)
				draw_line(center + Vector2(-42, 38), center + Vector2(39, 41), Color(tint, 0.12), 5, true)
			draw_colored_polygon(rim, Color("#6a5b65"))
			draw_polyline(Brass.closed(rim), tint, 2, true)
			draw_polyline(PackedVector2Array([center + Vector2(-25, -11), center + Vector2(-4, -1), center + Vector2(-16, 2), center + Vector2(8, 11)]), Color("#3c303a"), 3, true)
		"well_bridge":
			for side in [-1, 1]:
				var tip := center + Vector2(side * 100, -19 if transient.get("fold_fallen", false) else 0)
				draw_line(center, tip, Color("#5d4c45"), 15, true)
				var brace := tip + Vector2(-side * 20, 22)
				draw_polyline(PackedVector2Array([tip, brace, center + Vector2(side * 9, 0)]), tint, 3, true)
				for i in 4: Brass.rivet(self, center.lerp(tip, (i + 1) / 5.0), 2.0)
			Brass.gear(self, center, 13, 8, 0.0, tint, 2.0)
		"dock_rope":
			var post := Vector2(TARGETS[id][0] - 38, center.y)
			_plaque(post, [Vector2(-11, 28), Vector2(-9, -19), Vector2(12, -20), Vector2(13, 28)], Color("#805b46"))
			draw_arc(post - Vector2(0, 8), 13, -0.3, TAU - 0.3, 25, tint, 4, true)
			var swell := sin(phase * 3.0) * 11.0
			var tail := center + Vector2(43, swell)
			draw_polyline(PackedVector2Array([post, post + Vector2(17, 5), center + Vector2(-1, 14), center + Vector2(23, swell * 0.5), tail]), Color("#d2ae77"), 5, true)
			for i in 3: draw_line(tail, tail + Vector2(9, -4 + i * 4), tint, 1.5, true)
		"beast_left", "beast_right":
			_draw_beast(center, id == "beast_left", tint)
		"counterweight":
			var frame := Brass.bevel(Rect2(center - Vector2(30, 31), Vector2(60, 62)), 8)
			draw_colored_polygon(frame, Color("#40373c"))
			Brass.brass_stroke(self, frame)
			Brass.gear(self, center, 23, 12, phase * (3.1 if transient.get("weight_raised", false) else 0.8), tint, 2.0)
			draw_line(center - Vector2(0, 62), center - Vector2(0, 31), tint, 4, true)
		"lamp_cloud":
			for i in range(-2, 3):
				var puff := center + Vector2(i * 18 + sin(phase * 0.8) * 8, sin(i * 2.0 + phase) * 7)
				draw_circle(puff, 17 + (2 - absi(i)) * 4, Color("#89829666"))
			if _stopped(id): draw_arc(center, 24, 3.3, 6.2, 18, Color(tint, 0.65), 2, true)
		"port_debris":
			for i in 5:
				var chip := center + Vector2(-25 + i * 12, sin(i * 7.0) * 11)
				_plaque(chip, [Vector2(-7, 5), Vector2(-3, -6), Vector2(7, -4), Vector2(5, 6)], tint.darkened(i * 0.10))
		"pedestal":
			_plaque(center, [Vector2(-25, -33), Vector2(23, -33), Vector2(31, 33), Vector2(-30, 33)], Color("#6d5750"))
			draw_line(center + Vector2(-12, 8), center + Vector2(12, 8), Color("#312333"), 9, true)
			draw_line(center + Vector2(-14, 14), center + Vector2(14, 14), tint, 2, true)
			Brass.rivet(self, center - Vector2(0, 22))
		"rivet":
			var pin := center + Vector2(0, sin(phase * 3.0) * 5)
			draw_line(pin - Vector2(7, 14), pin + Vector2(7, 12), Color("#a08baf") if not _stopped(id) else tint, 8, true)
			_plaque(pin, [Vector2(-18, -11), Vector2(-10, -21), Vector2(5, -20), Vector2(10, -10), Vector2(-1, -3)], Color("#625571"))
			draw_arc(center, 24, 0.3, 2.6, 16, Color(tint, 0.36), 2, true)
		"reed":
			_plaque(center + Vector2(0, 12), [Vector2(-26, -6), Vector2(-15, -12), Vector2(4, -9), Vector2(21, -5), Vector2(26, 6), Vector2(-25, 6)], Color("#596361"))
			draw_circle(center + Vector2(0, 6), 5, Color("#d9ad68"))
			if "reed_seed" in story.relics:
				draw_line(center + Vector2(0, 8), center + Vector2(4, -17), Color("#a7be77"), 3, true)
				_plaque(center, [Vector2(3, -8), Vector2(11, -18), Vector2(18, -21), Vector2(13, -10)], Color("#b5c986"))
		"service_lamp":
			var lit: bool = p.get("service_lamp_lit", false)
			draw_line(center + Vector2(0, 30), center + Vector2(0, 130), tint.darkened(0.28), 6)
			if lit: draw_circle(center, 38, Color(1.0, 0.66, 0.26, 0.23))
			_plaque(center, [Vector2(-10, -28), Vector2(10, -28), Vector2(20, 12), Vector2(14, 26), Vector2(-14, 26), Vector2(-20, 12)], Color("#6a503c"))
			draw_line(center + Vector2(0, -10), center + Vector2(0, 14), Color("#ffdc92") if lit else Color("#34313a"), 10, true)
		"rotating_lamp":
			var wick := _center("end_lamp_wick")
			var tip := wick + Vector2(0,0 if lamp_aligned() else sin(clock[id]*3.0)*170)
			draw_colored_polygon(PackedVector2Array([center,tip+Vector2(0,-19),tip+Vector2(0,19)]),Color(1,0.74,0.29,0.24))
			draw_line(center+Vector2(0,130),center,tint,9)
			draw_circle(center,22,tint)
		"end_lamp_wick":
			var lit: bool = p.get("lamp_lit",false) and not transient.get("wick_frost",false)
			draw_line(center+Vector2(0,155),center,tint,8)
			draw_circle(center,17,Color("#ffcc6b") if lit else tint.darkened(0.5))
			if lit: draw_circle(center,34,Color(1,0.62,0.22,0.22))
		"well_steam":
			draw_arc(center,25,0,TAU,26,tint,6)
			if fposmod(clock[id],2.45) >= 1.35 and not p.get("steam_sealed",false):
				for i in 3:
					draw_circle(center - Vector2(i*23+10, i*9), 10.0+i*5, Color(0.78,0.86,0.92,0.17))
		"broken_shutter":
			draw_rect(Rect2(center-Vector2(35,55),Vector2(70,110)),tint,false,5)
			for i in 5:
				var line := center+Vector2(-30,-39+i*19)
				draw_line(line,line+Vector2(60,0 if shutter_closed() or p.get("window_latched",false) else 10),tint,7)
		"warm_fan", "forge_wheel", "beacon_counter", "well_winch":
			if id == "forge_wheel" and p.get("forge_warm",false):
				draw_circle(center+Vector2(0,63),32,Color(1,0.39,0.13,0.5))
			draw_arc(center,30,0,TAU,25,tint,5)
			var angle: float = clock[id] * 2.0
			if id == "beacon_counter" and world.chapter_night:
				var night_beacon_tick := floori(night_beacon_time / 100.0)
				angle = night_beacon_tick * TAU / 12.0
				draw_string(FONT, center + Vector2(-28, 57), "%03d" % (night_beacon_tick * 100), HORIZONTAL_ALIGNMENT_CENTER, 56, 16, tint)
			for i in 4:
				draw_line(center,center+Vector2.from_angle(angle+i*PI/2)*28,tint,5)
		"bridge_ribbon":
			Strips.draw(self, "ribbon", int(clock[id]*9), center, Vector2(0.5,0.5), Color.WHITE, 1.5)
		"bridge_lantern_stand":
			Strips.draw(self,"lantern_smashed",0,center+Vector2(0,30))
		"broken_bridge_edge", "bridge_seal":
			draw_rect(Rect2(center-Vector2(16,8),Vector2(32,16)),tint)
		"glass_lantern":
			for i in 4:
				var chip := center + Vector2(-25+19*i,sin(i)*13)
				draw_colored_polygon(PackedVector2Array([chip+Vector2(-7,4),chip+Vector2(0,-10),chip+Vector2(8,3)]),Color("#abd9d4"))

func _plaque(center: Vector2, offsets: Array, fill: Color) -> void:
	var points := PackedVector2Array()
	for offset: Vector2 in offsets: points.append(center + offset)
	draw_colored_polygon(points, fill)
	draw_polyline(Brass.closed(points), fill.lightened(0.32), 2, true)

func _hourglass(at: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array([at + Vector2(-radius, -radius), at + Vector2(radius, -radius),
		at + Vector2(-radius, radius), at + Vector2(radius, radius), at + Vector2(-radius, -radius)])
	draw_polyline(points, color, 2, true)

func _draw_beast(center: Vector2, left: bool, tint: Color) -> void:
	var facing := 1.0 if left else -1.0
	var offset := 0.0
	if left and transient.get("left_offset", false): offset = -9.0
	if not left and "door_ring" in story.relics: offset = 9.0
	draw_line(center + Vector2(0, 14), center + Vector2(facing * 74, 14 + offset), Color("#69534a"), 8, true)
	_plaque(center, [Vector2(-facing * 27, 25), Vector2(-facing * 22, -13), Vector2(-facing * 10, -31),
		Vector2(facing * 16, -19), Vector2(facing * 28, -3), Vector2(facing * 24, 8), Vector2(0, 3),
		Vector2(facing * 19, 23), Vector2(facing * 3, 29)], tint.darkened(0.25))
	draw_circle(center + Vector2(facing * 10, -12), 4, Color("#f2ce7d"))
	for i in 3:
		var tooth := center + Vector2(facing * (10 + i * 6), 4 + offset)
		draw_line(tooth, tooth + Vector2(0, 8), Color("#e6c182"), 3, true)

func _draw_pendulum(center: Vector2, tint: Color) -> void:
	var phase := fposmod(clock.pendulum_blades, 1.32 + blade_pause_length())
	var has_wedge: bool = not "fixed_wedge" in story.items
	var pinned: bool = p.get("pin", false) and has_wedge
	var still := blade_pause() or pinned or _stopped("pendulum_blades")
	var swing := sin(minf(phase, 1.32) * TAU / 0.66) * 0.65 if not pinned else 0.0
	var reach := 160.0 if p.get("lead_box", false) else 225.0
	for side in [-1, 1]:
		var hinge := center + Vector2(side * 44, -74)
		var angle: float = PI / 2.0 + side * swing
		var tip := hinge + Vector2.from_angle(angle) * reach
		var metal := tint
		if not still:
			draw_arc(hinge, reach, angle - 0.45, angle + 0.45, 20, Color("#e27c45a0"), 13, true)
			metal = Color("#d98a59")
		else:
			draw_arc(hinge, 19, 0, TAU, 22, Color("#fae1a1"), 3, true)
		draw_line(hinge, tip, metal.darkened(0.34), 15, true)
		draw_arc(tip, 50, angle - 1.35, angle + 1.35, 24, metal, 14, true)
		draw_arc(tip, 56, angle - 1.2, angle + 1.2, 24, metal.lightened(0.45), 3, true)
		Brass.rivet(self, hinge, 6.0)
	if has_wedge:
		var wedge := center + Vector2(0, 36)
		draw_circle(wedge, 24 + sin(world.elapsed * 4.0) * 3, Color("#fdd27740"))
		_plaque(wedge, [Vector2(-15, -10), Vector2(15, -13), Vector2(5, 17), Vector2(-4, 15)], Color("#f8d693"))
	if pinned:
		var latch := center + Vector2(-70, -40)
		draw_line(latch - Vector2(0, 30), latch + Vector2(0, 21), Color("#f8cd86"), 10, true)
		draw_line(latch + Vector2(-11, 14), latch + Vector2(12, 14), Color("#59443d"), 5, true)
		for i in 3:
			var drop := center + Vector2(-21 + i * 19, -17 + sin(i * 4.0) * 22)
			_plaque(drop, [Vector2(-5, 2), Vector2(0, -11), Vector2(5, 2), Vector2(0, 7)], Color("#c1dbe5"))
	if pin_break_time > 0.0:
		var progress := 1.0 - pin_break_time / 0.72
		var latch := center + Vector2(-70, -40)
		for i in 14:
			var spark := latch + Vector2.from_angle(i * 2.4) * (32.0 + i * 6.0) * progress + Vector2(0, 95 * progress * progress)
			draw_line(spark, spark + Vector2.from_angle(i + progress * 8.0) * (4 + i % 4),
				Color(Color("#ffda9a").lerp(Color("#c97e48"), float(i % 3) / 3.0), 1.0 - progress), 3, true)

func _draw_dissolves() -> void:
	for effect in enemy_dissolves:
		var progress := float(effect.time) / 0.75
		var center: Vector2 = effect.center
		_hourglass(center - Vector2(0, 24 * progress), 15.0, Color(1, 0.78, 0.36, 1.0 - progress))
		for i in 19:
			var angle := 2.4 * i
			var fleck := center + Vector2.from_angle(angle) * ((16.0 + i * 3.0) * progress + 5.0) - Vector2(0, 48 * progress)
			draw_circle(fleck, 1.5 + i % 3, Color(1, 0.79 + (i % 3) * 0.07, 0.39, 1.0 - progress))

func _draw_room_details(at: Vector2) -> void:
	if absf(at.x - 540) < 800:
		Strips.draw(self, "lamp_unlit", 0, Vector2(540,1900))
		draw_circle(Vector2(540,1726), 5.0, Color("#f6a25b"))
	if absf(at.x - 2400) < 950:
		var lead := Vector2(2042 if p.get("lead_box",false) else 2110,1978)
		draw_rect(Rect2(2030,2000,190,7),Color("#8c7363"))
		draw_rect(Rect2(lead-Vector2(31,25),Vector2(62,50)),Color("#665a63"))
		draw_rect(Rect2(lead-Vector2(31,25),Vector2(62,50)),Color("#b09680"), false, 3)
		for y in range(1640,1980,26):
			draw_line(Vector2(2183,y),Vector2(2222,y),Color("#bd9265") if p.get("lead_box",false) else Color("#5e565c"),5)
		for id in ["mirror_left","mirror_right"]:
			var point := hotspot_position(id)-Vector2(0,59)
			draw_line(point+Vector2(-18,-24),point+Vector2(18,24),Color("#e9d0a8"),10,true)
			if p.get(id,false): draw_line(point,Vector2(2600,1462),Color(1,0.68,0.27,0.42),5,true)
		if not p.get("blades_stopped",false):
			draw_rect(Rect2(2690,1450,26,454),Color("#654834"))
			for y in range(1470,1900,34): draw_line(Vector2(2684,y),Vector2(2722,y),Color("#a58253"),6)
		var chest := Rect2(2741,1842,79,55)
		draw_rect(chest,Color("#523f38"))
		draw_rect(chest,Color("#aa824f"),false,4)
		draw_circle(chest.get_center(),6,Color("#ecba70"))
	if absf(at.x - WICK_RACK.x) < 850 and p.get("wick_choice", "") == "upper":
		_draw_wick_walk()
	if absf(at.x - 12730) < 900 and not transient.has("glass_at"):
		Strips.draw(self,"lantern_intact",0,Vector2(12730,1850))
	if absf(at.x - 9120) < 850 and p.get("lift_ready", false):
		draw_rect(Rect2(9088,1765,64,135),Color("#4f3e38"),false,6)
		draw_line(Vector2(9120,1765),Vector2(8980,1675),Color("#aa8558"),3)
	if absf(at.x - 10100) < 1400:
		draw_string(FONT,Vector2(9500,1600),{"before":"落日前","after":"钟鸣后","anchored":"锚定时"}[world.time_slice],
			HORIZONTAL_ALIGNMENT_LEFT,-1,26,Color("#e2c294"))
		if world.time_slice == "after":
			for i in 2: draw_line(Vector2(9600+i*22,1899),Vector2(9700+i*20,1890),Color("#483437"),4)
	for id in ["cenyu","huaijin"]:
		if not story.npc_story[id].abused or at.distance_to(hotspot_position(id)) > 800: continue
		var door := Rect2(hotspot_position(id)-Vector2(62,166),Vector2(124,166))
		draw_rect(door,Color("#352831"))
		draw_rect(door,Color("#8c684b"),false,6)

func _draw_wick_walk() -> void:
	draw_line(WICK_RACK + Vector2(0, 85), WICK_RACK, Color("#995f3d"), 6)
	draw_circle(WICK_RACK, 30, Color("#fbd08235"))
	draw_circle(WICK_RACK, 8, Color("#ffe5a1"))
	var progress := 1.0 - wick_walk_time / WICK_WALK_DURATION
	var ribbon := WICK_RACK + Vector2(7, 33)
	var gleam := Color(1.0, 0.82, 0.48, smoothstep(0.73, 1.0, progress))
	draw_arc(ribbon + Vector2(-4, -3), 5, 0, TAU, 14, gleam, 2, true)
	draw_arc(ribbon + Vector2(4, 1), 5, 0, TAU, 14, gleam, 2, true)
	draw_line(ribbon, ribbon + Vector2(6, 18), gleam, 2, true)
	if wick_walk_time <= 0.0: return
	var walk := smoothstep(0.0, 0.74, progress)
	var bow := sin(PI * smoothstep(0.71, 0.94, progress))
	var stride := sin(walk * TAU * 4.0) * 14.0
	var fade := smoothstep(0.0, 0.10, progress) * (1.0 - smoothstep(0.82, 1.0, progress))
	var feet := Vector2(lerpf(4937.0, WICK_RACK.x, walk), 1590)
	var shade := Color(0.31, 0.23, 0.31, fade * 0.9)
	var hem := feet - Vector2(0, 24)
	var shoulder := feet + Vector2(10 * bow, -62 + 6 * bow)
	draw_line(hem + Vector2(-4, -4), feet + Vector2(stride, -absf(stride) * 0.3), shade, 8, true)
	draw_line(hem + Vector2(4, -4), feet - Vector2(stride, absf(stride) * 0.15), shade, 8, true)
	draw_colored_polygon(PackedVector2Array([shoulder - Vector2(10, 4), shoulder + Vector2(10, 0),
		hem + Vector2(15, 4), hem - Vector2(16, 0)]), shade)
	draw_circle(shoulder + Vector2(3 + 8 * bow, -13 + 7 * bow), 10, shade)
	draw_line(shoulder + Vector2(9, 4), hem + Vector2(10 - stride * 0.6, -3), shade, 6, true)
	draw_line(shoulder + Vector2(10, 1), hem + Vector2(14, 1), Color(1.0, 0.77, 0.41, fade * 0.52), 2, true)

func _draw_vista() -> void:
	var center := Vector2(985,1490)
	var tint := Color(0.62,0.53,0.56,0.62)
	Strips.draw(self,"bridge_left",0,center,Vector2(0.5,1),tint,0.84)
	Strips.draw(self,"bridge_right",0,center+Vector2(8,8),Vector2(0.5,1),tint,0.84)
	Strips.draw(self,"ribbon",int(world.elapsed*8),center+Vector2(-64,-70),Vector2(0.5,1),tint,0.52)
	Strips.draw(self,"ribbon",0,center+Vector2(59,-68),Vector2(0.5,1),tint,0.52)

func _draw_bridge() -> void:
	var center := Vector2(10100,2185)
	Strips.draw(self,"bridge_pier",0,Vector2(10100,2210))
	if world.time_slice == "after":
		Strips.draw(self,"bridge_left",0,center+Vector2(-10,0))
		Strips.draw(self,"bridge_right",0,center+Vector2(14,40))
		Strips.draw(self,"ribbon",0,Vector2(9770,1810),Vector2(0.5,1),Color.WHITE,1.25)
	else:
		var tint := Color(1,1,1,0.6) if world.time_slice == "anchored" else Color.WHITE
		Strips.draw(self,"bridge_whole",0,center,Vector2(0.5,1),tint)
		Strips.draw(self,"lantern_intact",0,Vector2(9670,1910))
