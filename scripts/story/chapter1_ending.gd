extends RefCounted

const DESK := Vector2(17140, 1900)
const COVER := Vector2(23200, 1900)
const BOOKMARK := "brass_bookmark"
const RECORDS := {
	"observatory_log": {
		"title": "《观测环刻录》",
		"contrast": "机器逐刻打点，先桥断，后钟鸣。刻点精确，纸上没有人声。",
		"excerpt": "酉正二刻初，主桥应力针断。……",
	},
	"musheng_notes": {
		"title": "《暮笙手记》",
		"contrast": "钟和桥的先后记岔了。涂改下还留着擦钟舌那一刻的字。",
		"excerpt": "我擦了擦钟舌。……大家还在桥上等星升。",
	},
}
const FAREWELLS := {
	"cenyu": [
		["望港灯台", "夜航灯在岑羽手里晃了一下。他护着灯芯等风过去，把挂钩推到了底。"],
		["岑羽", "戌初，望港末灯已点。"],
		["望港灯台", "空船坞传回一声水响。岑羽脱下帽子，朝泊位低头鞠了一躬。"],
	],
	"huaijin": [
		["断桥桥头", "怀瑾把新箍过的提灯放在石栏上，紧挨横倒的撤离灯架。栏外的碎石已经看不清了。"],
		["怀瑾", "靠里一点。都看得到台阶吗？"],
		["断桥桥头", "他侧身让出窄路，等最后一双脚过去，才把扶着灯的手收回来。"],
	],
	"musheng": [
		["观测环高台", "暮笙合上手记，指腹在封皮上压了一会儿。桥栏仅剩的几条彩带在夜风里慢慢展开。"],
		["暮笙", "晚安。走台阶的时候，记得贴着灯走。"],
		["观测环高台", "第一颗星落在她留过掌印的石栏上。回廊转暗，那里已经空了。"],
	],
}
const PERFECT_NOTE := "灾前十余日，外域中转信标已失去回音。撤离图上只有主桥一条下山道，驳船在钟响前早已空载离港。主桥断时，怀瑾横过灯架拦住后面的人。桥这头剩下的彩带，和名册上余下的名字对得上。——洛笺"

var session
var world
var state
var cover_open := false

func configure(coordinator) -> void:
	session = coordinator
	world = session.world
	state = session.story

func offer_cover() -> void:
	if not state.flags.get("judgment_passed", false) or not "clock_master_key" in state.items or world.chapter_night: return
	cover_open = true
	world.story_props.late.cover_open = true
	world.story_props.late.stage_farewell("", COVER - Vector2(90, 270))
	session.dialogue_rows([
		["主钟坛", "主匙的齿面吻住锁孔。玻璃护盖掀开时，落了灰的铜轴磨出一声短响。"],
		["暮笙", "每回都走到这道红线。我只记得它前头的声音。你来，我替你扶着盖子。"],
		["月璃", "好。等长针越过去，我们听头一声夜钟。"],
	],
		func(choice):
			if choice == "turn": _turn_to_night()
			else: world.story_props.late.release_shot(),
		{"turn": "开盖 · 亲手拨针跨入戌初", "leave": "在钟前歇一歇"})

func _turn_to_night() -> void:
	if not cover_open or not state.flags.get("judgment_passed", false) or not "clock_master_key" in state.items or world.chapter_night: return
	var previous: Dictionary = state.metadata()
	state.pending_ending = "record"
	state.perfect_epilogue = state.perfect_epilogue or state.ending_tier == "perfect"
	if not session.commit_story_at(DESK, true):
		state.load_save(session.store.data.merged(previous, true))
		world.story_props.late.release_shot()
		return
	world.set_chapter_night(true)
	world.story_props.late.chime.play_note(146.83, 1.9, 0.48)
	var cast: Array = []
	for id in FAREWELLS:
		if state.npc_story[id].resolved: cast.append(id)
	session.dialogue_rows([
		["戌初", "月璃捏住长针，推过红线。铜轮顿了一下，下一齿咬了上去。"],
		["主钟坛", "暮笙撑着护盖站直。第一声夜钟传过断桥，远处的灯从山脚一盏一盏亮起来。"],
		["暮笙", "……原来戌初这一声，比我记的要低些。"],
	],
		func(_choice): _farewell(cast, 0))

func _farewell(cast: Array, index: int) -> void:
	if index >= cast.size():
		world.story_props.late.release_shot()
		if "star_sketch" in state.items and not "last_star" in state.relics:
			_offer_last_star(resume_record)
		else: resume_record()
		return
	var id: String = cast[index]
	world.story_props.late.stage_farewell(id)
	session.dialogue_rows(FAREWELLS[id], func(_choice): _farewell(cast, index + 1))

func offer_last_star() -> void:
	_offer_last_star(Callable())

func _offer_last_star(after: Callable) -> void:
	if not world.chapter_night or not "star_sketch" in state.items or "last_star" in state.relics:
		if after.is_valid(): after.call()
		return
	world.story_props.late.stage_farewell("", Vector2(15830, 1580))
	session.dialogue_rows([["洛笺", "矮窗右上一点亮了。描线纸上的针孔，正好对得上。"]],
		func(choice):
			if choice == "mark": session.collect("last_star")
			world.story_props.late.release_shot()
			if after.is_valid(): after.call(),
		{"mark": "对着矮窗补描最后一星", "leave": "把纸收好"})

func resume_record() -> void:
	if state.pending_ending != "record" or not world.chapter_night: return
	session.arrive_at(DESK)
	if RECORDS.has(state.record_choice):
		_finish_record(state.record_choice)
		return
	var options := {}
	for id in RECORDS: options[id] = RECORDS[id].title
	options["leave"] = "稍后决定"
	var choose := func(choice):
		if RECORDS.has(choice): _confirm_record(choice)
	session.dialogue_rows([["洛笺", "石桌上两份原件只能带走一份。你来挑，我抄下另一份上你想留住的几行。"]],
		choose, options, RECORDS.values())

func _confirm_record(id: String) -> void:
	var response := "这排刻点得留着。下一个人来问那晚发生了什么，可以沿着它往回查。"
	if id == "musheng_notes":
		response = "连这道涂改也留着吧。她是怎么一笔一笔写到这里的，抄下来就看不见了。"
	session.dialogue_rows([
		["月璃", response],
		["洛笺", "带走%s原件？夹入书签后，这一页便定下了。" % RECORDS[id].title],
	],
		func(choice):
			if choice == "keep": _finish_record(id)
			else: resume_record(),
		{"keep": "确认带走原件", "back": "再看一遍"})

func _finish_record(id: String) -> void:
	var previous: Dictionary = state.metadata()
	var locked: String = session.store.data.get("record_choice", "")
	state.record_choice = locked if RECORDS.has(locked) else id
	state.pending_ending = ""
	state.chapter_completed = true
	if not BOOKMARK in state.bookmarks: state.bookmarks.append(BOOKMARK)
	if not session.commit_story_at(DESK, true):
		state.load_save(session.store.data.merged(previous, true))
		return
	session.bubble.journal_update("夹入黄铜书签 · 其一")
	world.story_props.late.refresh_chime_variant()
	world.story_props.late.stage_farewell("", Vector2(5075, 1420))
	world.story_props.late.chime.play_note(394.0, 0.51, 0.28)
	session.dialogue_rows([["望港灯台", "应急信标每满百息轻呼一声。铜轮往前跳了一格，停在新的数字上。"]],
		func(_choice):
			world.story_props.late.stage_farewell("", Vector2(23800, 1680))
			gate_dialogue())

func gate_dialogue() -> void:
	if not state.chapter_completed: return
	session.dialogue_rows([
		["星门", "门向夜色里重新敞开。月璃合上书，黄铜书签落在拇指下。"],
		["克洛诺斯", "第一条赌约，现在可以读给你听了。停在昨天的世界，不算救下。"],
		["月璃", "这一声钟，我会带着。下一扇门在哪儿？"],
		["克洛诺斯", "成片封航的星域里，还有六处试炼之地。从这里往前，去敲下一扇门吧。"],
	], func(_choice): world.story_props.late.release_shot())
