extends RefCounted

const Data = preload("res://scripts/story/chapter1_story_data.gd")
const LateFlow = preload("res://scripts/story/chapter1_late_flow.gd")
const Map = preload("res://scripts/exploration/chapter_map.gd")
var session
var state
var world
var late
var room_wait := 0.0

func configure(coordinator) -> void:
	session = coordinator
	state = session.story
	world = session.world
	late = LateFlow.new()
	late.configure(session)

func start() -> void:
	if state.flags.get("prologue_pact_done", false):
		_resume_exploration()
		return
	var rows: Array = Data.SCENES.pact.duplicate()
	if int(session.store.data.get("intro_refusal_count", 0)) == 3:
		var position := rows.size() - 2
		for row in Data.SCENES.refusal_callback:
			rows.insert(position,row)
			position += 1
	session.dialogue_rows(rows, func(_choice):
		state.flags.prologue_pact_done = true
		session.persist_story()
		_resume_exploration())

func _resume_exploration() -> void:
	if is_instance_valid(world.story_props.actors.get("chronos")): world.story_props.actors.chronos.hide()
	if "stop" in state.unlocked_cards and state.items.has("fixed_wedge") and not state.puzzles.get("blades_stopped", false) and absf(world.player.position.x - 2600.0) < 550.0:
		session.focus_cast()

func objective_text() -> String:
	if state.chapter_completed: return "前往星门启程"
	if state.pending_ending == "record": return "前往观测环石桌择一份原件"
	if state.flags.get("judgment_passed", false): return "在大钟护盖前拨针跨入戌初"
	if state.flags.get("aftershock", false) and str(state.evaluate_judgment()).begins_with("fail_"):
		return "打开魔法书，沿手札批注补齐物证与托付"
	if "clock_master_key" in state.items: return "前往主钟坛接受克洛诺斯试炼相考校"
	if "rewind_hairspring" in state.items: return "登上观测环高台与报时前廊查清真相"
	if "winding_spring" in state.items: return "前往事故断桥、桥拱检修坊与沉钟回收井"
	if state.puzzles.get("blades_stopped", false): return "前往望港灯廊与恒温滴漏塔找回催刻发条"
	if "fixed_wedge" in state.items: return "定住铜刃，穿过折光止摆室"
	if state.puzzles.get("lead_box", false): return "登上二层廊桥校准折光镜，拉下止动销拔出定刻楔"
	if state.flags.get("fork_exit", false) or state.flags.get("pendulum_entered", false):
		return "进入下方检修沟，寻找减缓铜刃的办法"
	return "沿着外缘断阶向前查看"

func key_hint_text() -> String:
	var x: float = world.player.position.x
	if x < 560 and not session.moved_from_start and not state.flags.get("intro_lamp_seen", false) and not state.flags.get("question_bridge_cause", false):
		return "[A / D] 移动 · [Shift] 奔跑"
	if x >= 1180 and x <= 1460 and not session.used_first_fork and not state.flags.get("fork_exit", false):
		return "[Space] 跳跃 · [W / S] 选路"
	return ""

func _once(flag: String, scene: String) -> bool:
	if state.flags.get(flag, false): return false
	state.flags[flag] = true
	if not scene.is_empty(): session.bubble_scene(scene)
	session.persist_story()
	return true

func advance(delta: float) -> void:
	var at: Vector2 = world.player.position
	late.advance(delta)
	if at.x >= 910 and _once("question_bridge_cause", "vista"):
		session.bubble.journal_update("「事故时序」新增问题 · 桥为什么会断？")
		if at.x <= 1080: world.start_bridge_vista()
	if at.x >= 1270 and at.x < 1870: _once("outer_fork", "fork")
	if at.x >= 1850 and at.x < 1965: _once("fork_exit", "fork_exit")
	if at.x >= 1960 and at.x < 2860:
		_once("pendulum_entered", "pendulum_entry")
		if not state.items.has("fixed_wedge"):
			room_wait += delta
			if room_wait > 25.0:
				room_wait = 0.0
				if not state.puzzles.get("lead_box", false):
					session.hint("检修沟里那个大铅箱可以压住左边踏板。靠近按 E 推过去试试？")
				elif world.story_props.blade_pause_length() < 1.8:
					session.hint("二层有两面折光镜，把夕阳引向主轴的簧片。")
	if at.x >= 2820 and at.x <= 2980 and not state.clues.has("seismograph") and _once("paper_reminder", ""):
		session.hint("等等月璃！刚才被刀口挡住的墙根好像有个纸卷柜，趁现在冻住铜刃去翻翻看吧，说不定有关于断桥的线索！")
	if at.x > 2940 and at.x < 3240: _once("narrow_bridge", "narrow_bridge")
	if at.x >= 3240 and at.x < 6000 and _once("lamp_arrival", "lamp_arrival" if state.puzzles.get("narrow_frozen",false) else ""):
		if not state.puzzles.get("narrow_frozen",false): session.hint("前方就是望港灯廊了。灯柱下好像有人。")
		session.bubble.enter_area(Map.NAMES[1])
		session.status_bar.set_region(Map.NAMES[1])
	if at.x > 6090 and at.x < 8500 and _once("tower_arrival", "tower"):
		session.bubble.enter_area(Map.NAMES[2])
	if at.x > 14370 and at.x < 14800 and at.y > 2290: _once("dock_arrival", "dock")
	for id in Map.HUBS:
		var point: Vector2 = Map.HUBS[id]
		if absf(at.x - point.x) <= 115 and absf(at.y - point.y) <= 70:
			if id != "pendulum" or state.puzzles.get("blades_stopped", false): session.visit(id)

func talk_cenyu() -> void:
	var npc: Dictionary = state.npc_story.cenyu
	if npc.abused:
		session.dialogue("cenyu_abuse")
		return
	var opening: Array = []
	if npc.guarded: opening.append(["岑羽", "我听着。你把手放下些，离灯近一点。"])
	if npc.resolved:
		var farewell := "岑羽还在扶着灯罩，等接第一班夜航灯。"
		if "evac_plan" in state.clues:
			farewell += "月璃摊开撤离预案图。他看了眼窗外的断桥，沉默着点了点头。"
		opening.append(["望港灯台", farewell])
		_resolved_visit("cenyu", opening)
	elif not npc.talked:
		npc.talked = true
		session.persist_story()
		var opts := {"apologize": "为先前的惊吓致歉", "leave": "稍后再来"} if npc.needs_amends else {}
		session.dialogue_rows(opening + Data.SCENES.cenyu_intro, func(choice):
			if choice == "apologize": _apologize("cenyu"), opts)
	elif state.puzzles.get("lamp_lit", false) and ("telegram_full" in state.clues or "dock_log" in state.clues):
		var has_telegram: bool = "telegram_full" in state.clues
		var label := "交予岑羽核对电报" if has_telegram else "交予岑羽核对离港簿"
		var offer := "滚筒后半截打印出来了。我们把两截接起来。" if has_telegram else "我从泊位带来了离港簿。看最后一栏。"
		if npc.needs_amends: offer = "先前拿牌惊着你了，对不住。" + offer
		var opts := {"show": label}
		if npc.needs_amends: opts["apologize"] = "先为先前的惊吓致歉"
		opts["leave"] = "稍后再来"
		session.dialogue_rows(opening + [["月璃", offer]], func(choice):
			if choice == "apologize": _apologize("cenyu")
			elif choice == "show" and session.resolve_npc("cenyu", ["beacon_timing_plate"]):
				var record: Array = Data.SCENES.cenyu_telegram if has_telegram else Data.SCENES.cenyu_dock
				var rows: Array = record + Data.SCENES.cenyu_resolve
				if "evac_plan" in state.clues:
					rows.insert(record.size() + 1, ["望港灯廊", "月璃指了指撤离预案图上的下山道。岑羽顺着那条线望向断桥，许久才低下头，点了一点。"])
				session.dialogue_rows(rows), opts)
	else:
		var cue := "岑羽手里只有电报的前半截。收报室在灯台底层。" if state.puzzles.get("lamp_lit", false) else "等光束扫到末灯芯，再轻按静止。"
		if npc.needs_amends:
			session.dialogue_rows(opening + [["洛笺", cue]], func(choice):
				if choice == "apologize": _apologize("cenyu"), {"apologize": "为先前的惊吓致歉", "leave": "稍后再来"})
		else:
			_prompt(opening, cue)

func talk_huaijin() -> void:
	var npc: Dictionary = state.npc_story.huaijin
	if npc.abused:
		session.dialogue("forge_abuse")
		return
	var opening: Array = []
	if npc.guarded: opening.append(["怀瑾", "站在炉边说吧。那张冻人的牌先收起来。"])
	var options := {}
	if "lantern_glove" in state.clues and not npc.glove_returned:
		options["glove"] = "交还烧焦的皮手套"
	if state.puzzles.get("bolt_delivered", false) and not state.puzzles.get("glass_restored", false):
		options["glass"] = "请怀瑾重整灯罩碎片"
	if npc.resolved and not npc.needs_amends and options.is_empty():
		_resolved_visit("huaijin", opening + [["怀瑾", "带着铜箍断栓，沿山道去观测环找暮笙。"]])
		return
	if not npc.resolved and state.puzzles.get("forge_warm", false):
		if not npc.talked:
			npc.talked = true
			session.persist_story()
			opening.append_array(Data.SCENES.huaijin_intro)
		elif "load_bearing_bolt" in state.items and not state.puzzles.get("bolt_delivered", false):
			options["show"] = "交予怀瑾查验断栓"
		elif npc.delusion_agreed and state.puzzles.get("bolt_probed", false):
			options["truth"] = "告诉怀瑾倒转的边界"
		elif "bolt_crystal" in state.clues and ("seismograph" in state.clues or "bridge_log" in state.clues):
			if opening.is_empty() and options.is_empty():
				_resolve_huaijin()
				return
			options["verify"] = "一起核对断栓与旧记录"
	if npc.needs_amends: options["apologize"] = "为先前的惊吓致歉"
	var cue := "怀瑾想看看井底那截主桥承重栓。"
	if npc.resolved: cue = "铜箍合着呢。上山时替我捎句话。"
	elif not state.puzzles.get("forge_warm", false): cue = "炉火透不出一点暖气。旁边那架水轮还转得动。"
	elif state.puzzles.get("bolt_probed", false): cue = "稳住悬臂放大镜，再拿纸卷或检修日志对照茬口。"
	elif state.puzzles.get("glass_restored", false): cue = "断栓就在桌边，拿倒转试试。"
	elif state.puzzles.get("bolt_delivered", false): cue = "错过碎灯的几息，我可以再摆一次。"
	if options.is_empty():
		_prompt(opening, cue)
		return
	options["leave"] = "稍后再来"
	var respond := func(choice):
		match choice:
			"glove": return_glove()
			"glass", "show":
				world.story_props.shatter_glass()
				session.persist_story()
			"truth": bolt_choice()
			"verify": _resolve_huaijin()
			"apologize": _apologize("huaijin")
	session.dialogue_rows(opening + [["怀瑾", cue]], respond, options)

func _resolve_huaijin() -> void:
	var needs_amends: bool = state.npc_story.huaijin.needs_amends
	if session.resolve_npc("huaijin", ["banded_bolt", "maintenance_key"]):
		var rows: Array = [["月璃", "先前拿牌惊着你了，对不住。来看看这道老纹。"]] if needs_amends else []
		if "seismograph" in state.clues and "bridge_log" in state.clues:
			rows.append(["洛笺", "纸卷上越格的震针，和日志里左二墩发闷的是同一次。镜里这道发乌的晶纹，从三月前就留在里面了。"])
		elif "seismograph" in state.clues:
			rows.append(["洛笺", "星震纸卷上那道越格的笔痕是三月前的。镜里发乌的晶纹在新裂口底下，伤是从那时带来的。"])
		else:
			rows.append(["洛笺", "日志上记的是三月前那场星震后的第三日，左二墩发闷。看镜里发乌那道纹，它是更早留下的。"])
		session.dialogue_rows(rows + Data.SCENES.huaijin_resolve)

func _prompt(rows: Array, cue: String) -> void:
	if rows.is_empty(): session.hint(cue)
	else: session.dialogue_rows(rows + [["洛笺", cue]])

func _resolved_visit(id: String, rows: Array) -> void:
	var options := {}
	if state.npc_story[id].needs_amends: options = {"apologize":"为先前的惊吓致歉", "leave":"稍后再来"}
	session.dialogue_rows(rows, func(choice):
		if choice == "apologize": _apologize(id), options)

func _apologize(id: String) -> void:
	if not session.amends_npc(id): return
	var reply := "记得下一回，灯亮起来以前，先问我一声。" if id == "cenyu" else "行。手稳一点，咱们还有路要走。"
	session.dialogue_rows([["月璃", "先前不该拿时间牌惊吓你。对不住。"], ["岑羽" if id == "cenyu" else "怀瑾", reply]])

func return_glove() -> void:
	var npc: Dictionary = state.npc_story.huaijin
	if npc.abused or npc.glove_returned or not "lantern_glove" in state.clues: return
	npc.glove_returned = true
	if session.persist_story(): session.dialogue("glove_return")
	else: npc.glove_returned = false

func bolt_choice() -> void:
	var npc: Dictionary = state.npc_story.huaijin
	if npc.resolved or npc.abused: return
	session.dialogue_rows(Data.SCENES.bolt_boundary, func(choice):
		npc.delusion_agreed = choice == "promise"
		if not npc.delusion_agreed and not npc.needs_amends: npc.guarded = false
		session.persist_story()
		session.bubble_scene("bolt_delusion" if npc.delusion_agreed else "bolt_truth", true),
		{"truth":"告诉怀瑾实情", "promise":"先答应以后把桥退回去"})

func npc_cast(id: String, card: String) -> void:
	var result: Dictionary = session.attitude.apply(id, session.CardConfig.CARDS[card].nature.npc)
	session.hand.show_reaction(result.tier, id)
	if session.attitude.entry(id).hostile and not state.npc_story[id].abused:
		state.npc_story[id].abused = true
		if id == "huaijin":
			state.puzzles.forge_warm = false
			if absf(world.player.position.x - 12450) < 290:
				world.set_player_position(Vector2(12190, 1900))
			session.bubble_scene("forge_abuse", true)
		elif id == "cenyu":
			session.bubble_scene("cenyu_abuse", true)
		else:
			session.hint(session.attitude.MUSHENG_LINES["敌对"], true, "暮笙")
	elif id == "musheng" and card == "stop":
		session.hint(session.attitude.MUSHENG_LINES["警惕"], true, "暮笙")
	session.persist_story()
