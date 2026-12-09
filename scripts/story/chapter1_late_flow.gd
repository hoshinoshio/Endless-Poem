extends RefCounted

const Map = preload("res://scripts/exploration/chapter_map.gd")
const Trial = preload("res://scripts/story/chronos_trial.gd")
const Ending = preload("res://scripts/story/chapter1_ending.gd")

const JUDGMENTS := {
	"fail_abuse": "刚捡着几格刻度就拿去冻台上的人，谁敢把入夜的钥匙交到你手里？",
	"fail_delusion": "你也想替他们把太阳留住，或者把塌掉的桥退回去？那留在这儿就够了，用不着带走权柄。",
	"fail_incomplete": "你只会让齿轮停下或转快，还不知道这座星台为什么停在酉时。去底下看明白了，再来拨这根针。",
}
const ALTAR_SAFE := Vector2(22825, 1900)
const DESK_RECORDS := ["musheng_notes", "observatory_log", "duty_roster"]

var session
var world
var state
var trial: Node2D
var ending

func configure(coordinator) -> void:
	session = coordinator
	world = session.world
	state = session.story
	trial = Trial.new()
	world.add_child(trial)
	trial.configure(world, session, _win_trial)
	ending = Ending.new()
	ending.configure(session)

func advance(delta: float) -> void:
	world.story_props.late.advance(delta)
	trial.advance(delta)

func inspect_desk() -> void:
	var previous: Array = state.clues.duplicate()
	var rows: Array = []
	for id in DESK_RECORDS:
		var entry: Dictionary = session.Data.CLUES[id]
		rows.append([entry.name, entry.detail])
		if not id in state.clues: state.clues.append(id)
	rows.append_array([
		["月璃", "手记上「钟先响」描得很重。可底下这份先打了断桥的刻点，后面才是钟。"],
		["洛笺", "刻针每过一刻就往前打一格。手记里擦钟舌的那一笔却很轻。两份都收好，我把先后和她记得的事分别写进书里。"],
	])
	if not session.persist_story():
		state.clues = previous
		return
	session.bubble.journal_update("手札已收录 · 石桌文书")
	session.dialogue_rows(rows)

func help_musheng(flag: String, reply: String) -> void:
	if state.puzzles.get(flag, false): return
	var entry: Dictionary = session.attitude.entry("musheng")
	var before: int = entry.value
	state.puzzles[flag] = true
	session.attitude.reward_help("musheng")
	if not session.persist_story():
		state.puzzles.erase(flag)
		entry.value = before
		return
	session.hand.show_reaction(session.attitude.tier(entry.value), "musheng")
	session.hint(reply, true, "暮笙" if not state.npc_story.musheng.abused else "洛笺")

func talk_musheng() -> void:
	var npc: Dictionary = state.npc_story.musheng
	var attitude: Dictionary = session.attitude.entry("musheng")
	var tier: String = session.attitude.tier(attitude.value)
	if npc.abused:
		session.dialogue_rows([["暮笙", session.attitude.MUSHENG_LINES["敌对"]]])
		return
	var rows: Array = []
	if npc.guarded: rows.append(["暮笙", "我从这儿听。先把牌收起来，好吗？"])
	elif tier != "信赖" or npc.resolved:
		rows.append(["暮笙", session.attitude.MUSHENG_LINES[tier]])
	var first := not bool(npc.talked)
	if first:
		if not session.collect("musheng_confession"): return
		npc.talked = true
		session.persist_story()
		rows.append_array([
			["观测环高台", "暮笙抬头看了一眼没落下去的太阳。她面前的提灯已经添过油，灯芯黑得只剩一点。"],
			["暮笙", "同一条彩带又挂回去了。桥上的人一回都没记住。我每回都记得，连他们系错的结也认得。"],
			["暮笙", "时间锚是我开的。从酉初三刻到酉正二刻末，一到头，就又把人拽回桥还没断的时候。"],
		])
	if int(attitude.value) >= 20 and not attitude.intel_received:
		attitude.intel_received = true
		if session.persist_story(): rows.append(["暮笙", session.attitude.EXTRA])
		else: attitude.intel_received = false
	var options := {}
	if "singed_draft" in state.items and not state.puzzles.get("draft_returned", false):
		options["draft"] = "交还半焦的废稿"
	if npc.needs_amends: options["apologize"] = "向暮笙致歉"
	if npc.resolved:
		if not npc.needs_amends: rows.append(["暮笙", "主匙在你手里。过了考官那一关，我们在大钟前见。"])
	else:
		rows.append(["暮笙", "外头航路断了。桥上的人一回到酉时，还会问我今晚能看见几颗星。我每次都说，等钟响了就知道。"])
		rows.append(["暮笙", "你真要我把针拨过去？他们说完这句话，接着往哪儿走？"])
		if state.can_musheng_hand_key():
			options["evidence"] = "摆出实证与托付"
		elif "observatory_log" in state.clues or ("chime_tape" in state.clues and "pocket_watch" in state.clues):
			rows.append(["洛笺", "钟和桥的先后有了刻点。先回山下看看，还有谁肯把自己的东西托给我们。"])
		else:
			rows.append(["洛笺", "去石桌底下找机器刻录，或把报时纸带与井底怀表对一对。等时刻对得上，再带山下的托付来。"])
		options["agree"] = "也许停在黄昏也挺好"
	if not options.is_empty(): options["leave"] = "稍后再来"
	session.dialogue_rows(rows, _musheng_choice, options)

func _musheng_choice(choice: String) -> void:
	match choice:
		"draft":
			help_musheng("draft_returned", "火只舔掉了一个角。原来我还能接着写。")
		"agree":
			var npc: Dictionary = state.npc_story.musheng
			var previous: bool = npc.delusion_agreed
			npc.delusion_agreed = true
			if session.persist_story():
				session.dialogue_rows([["暮笙", "……那这把主匙，还是先留在我这儿吧。"]])
			else: npc.delusion_agreed = previous
		"evidence": _deliver_key()
		"apologize":
			if session.amends_npc("musheng"):
				session.dialogue_rows([["月璃", "先前拿静止冻住你，对不住。那几息也该由你自己记着。"],
					["暮笙", "我记着呢。过会儿，我们一块儿去看钟。"]])

func _deliver_key() -> void:
	if not state.can_musheng_hand_key(): return
	var npc: Dictionary = state.npc_story.musheng
	var rows: Array = []
	if npc.needs_amends: rows.append(["月璃", "先前冻住你，对不住。今天这几页，我们一起看。"])
	if npc.delusion_agreed: rows.append(["月璃", "我先前应得太轻了。看看这几处刻点，再决定要不要留在酉时。"])
	if "observatory_log" in state.clues:
		rows.append(["月璃", "这是压在底下的刻录。酉正二刻初，应力针断。钟响的印记在它后面，隔着几息。"])
	else:
		rows.append(["月璃", "你看这只井底怀表，针卡在酉正二刻刚过一点。把它跟报时纸带一对，钟声迟了几息。"])
	var beacon: bool = "beacon_timing_plate" in state.items
	var bolt: bool = "banded_bolt" in state.items
	if beacon and bolt:
		rows.append(["观测环高台", "校时牌压住了纸角。暮笙把第三样东西从纸上拾起来，用指腹沿铜箍摸到了接缝。"])
		rows.append(["月璃", "岑羽答应守头一班夜灯。你师父让我叫你下山，别再替那些石头罚站。"])
		rows.append(["暮笙", "这箍的接口朝里。他教我的第一课就是这么收边。"])
	elif beacon:
		rows.append(["月璃", "岑羽请我把校时牌送来。他已经把末灯扶正，正等着交第一班夜。"])
		var bridge_record := "断栓深处有三月前那场星震留下的晶纹。" if "bolt_crystal" in state.clues else "三月前的星震纸卷和检修日志都记下了桥墩的旧伤。"
		rows.append(["洛笺", bridge_record])
		rows.append(["暮笙", "让岑羽等这么多回……原来他还肯接夜里的班。"])
	else:
		rows.append(["月璃", "你师父托我把这个带上来。铜箍还是温的。他把大锤放下了，叫你别替那些石头罚站。"])
		var dock_record := "电报后半截有封航令，驳船依令空载离港。" if "telegram_full" in state.clues else "离港簿上写着，酉初二刻，驳船就空载出港了。"
		rows.append(["洛笺", dock_record])
		rows.append(["暮笙", "他还肯让我下山吗？……我走的时候，那盏炉灯还没亮。"])
	if "evac_plan" in state.clues:
		rows.append(["月璃", "要是早敲一刻，撤离的人也得从这一个桥口过去。你看，图上没有第二条下山道。"])
		rows.append(["观测环高台", "暮笙沿着撤离图描到山脚。笔尖停在桥口，她慢慢把笔放平。"])
	rows.append_array([
		["暮笙", "我每次擦完钟舌，都想快一点。下一回太阳一抬起来，我还是先去拿那块布。"],
		["观测环高台", "她解下腰间磨亮齿面的主匙，连同卸了针的银面表盖一并放进月璃手心。手松开后，她把空钥匙圈收进了袖口。"],
		["暮笙", "表盖你也拿着。等你过了考官那一关，我陪你把这一夜拨开。"],
	])
	if session.resolve_npc("musheng", ["clock_master_key", "silver_cover"]):
		session.dialogue_rows(rows)

func enter_altar(id: String) -> void:
	if state.chapter_completed or world.chapter_night:
		if state.pending_ending == "record": resume_record()
		return
	if state.flags.get("judgment_passed", false):
		if id == "clock_cover": ending.offer_cover()
		else: session.hint("暮笙去大钟护盖前等你了。")
		return
	if state.trial_combat_passed:
		_judge()
		return
	if state.unlocked_cards.size() != 3:
		session.dialogue_rows([["克洛诺斯", "定刻楔、催刻发条、逆刻游丝。有刻度还散在山下，带它们一起来。"]])
		return
	session.dialogue_rows([
		["主钟坛", "试炼相抬起双针。长针抵住钟面的落日红线，短针在他掌中轻叩三次。"],
		["克洛诺斯", "定刻楔、催刻发条、逆刻游丝。初刻止水，二刻奔流，三刻拾遗。带着你一路用过的本事来。"],
		["月璃", "三刻之后，我把书给你看。"],
	], func(_choice):
		if id == "clock_cover":
			world.set_player_position(Trial.EXAMINER - Vector2(95, 0))
			world.camera.force_update_scroll()
			world.temporal.reset_room_history()
		trial.start())

func _win_trial() -> void:
	state.trial_combat_passed = true
	if not session.commit_story_at(ALTAR_SAFE):
		state.trial_combat_passed = false
		return
	trial.exit()
	_judge()

func _judge() -> void:
	var verdict: String = state.evaluate_judgment()
	var rows: Array = [
		["翻书问心", "试炼相收起双针，把魔法书摊在钟面前。随着书页翻开，灯台、断桥、观测环的三道刻度锁浮出来。"],
		["克洛诺斯", "过招到此为止。把你收下的记录放稳，也想一想，谁肯把手里的东西托给你。"],
	]
	if JUDGMENTS.has(verdict):
		rows.append(["克洛诺斯", JUDGMENTS[verdict]])
		session.dialogue_rows(rows, func(_choice): _return_to_ring())
		return
	var previous: Dictionary = state.metadata()
	state.ending_tier = "perfect" if verdict == "pass_perfect" else "normal"
	state.flags["judgment_passed"] = true
	if not session.commit_story_at(ALTAR_SAFE):
		state.load_save(session.store.data.merged(previous, true))
		return
	rows.append(["翻书问心", "三锁齐鸣，最远的一声从桥口折回。书页上的三道光纹随声合拢。" if verdict == "pass_perfect"
		else "三锁次第咬合，末一声过后，护盖前的链条松了下来。书页上的三道光纹也合拢了。"])
	rows.append(["克洛诺斯", "塌掉的桥接不回来，但困在傍晚的人总得走完这一天。钥匙在你手里，去开盖吧。"])
	world.story_props.late.chime.play_note(261.63, 1.1, 0.32)
	session.dialogue_rows(rows)

func _return_to_ring() -> void:
	var previous: Dictionary = state.metadata()
	var attitudes: Dictionary = session.attitude.npcs.duplicate(true)
	state.apply_retry_aftershock()
	for id in state.npc_story: session.attitude.soften_after_retry(id)
	if not "ring" in state.visited_hubs: state.visited_hubs.append("ring")
	if not session.commit_story_at(Map.HUBS.ring):
		state.load_save(session.store.data.merged(previous, true))
		session.attitude.npcs = attitudes
		return
	world.story_props.late.refresh_chime_variant()
	session.arrive_at(Map.HUBS.ring)
	world.story_props.late.chime.play_note(98.0, 0.95, 0.38)
	session.hint("大钟沉沉震了一声。我们回到观测环了。过招已经记下，空栏旁有去处。刚才闹僵的人也肯开一道门缝了。", true)

func resume_record() -> void:
	ending.resume_record()

func offer_last_star() -> void:
	ending.offer_last_star()

func gate_dialogue() -> void:
	ending.gate_dialogue()
