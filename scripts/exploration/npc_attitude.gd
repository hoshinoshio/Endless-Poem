extends RefCounted
## All timers use world seconds. Export is JSON-safe exploration_run data.
const CHANGES = {"harm": -40, "debuff": -25, "neutral": -5, "buff": 15}
const MUSHENG_LINES := {
	"敌对": "连这点停留都要夺走吗……离大钟远一点。",
	"警惕": "别把我也冻进刻度里……求你，至少让我醒着记住他们。",
	"中立": "名册先放这儿。风小些了，我再接着写。",
	"友善": "提灯暖起来了……原来被人推着往前走一步，没有那么可怕。",
	"信赖": "如果是你的话……把黄昏交给你，我好像可以松手了。带上这面表盖，替我去看看明天的夜空。",
}
const EXTRA = "前震起来时，我为了擦净钟舌上震落的星尘耽搁了片刻。我一直不敢算清：到底是那片刻耽搁了大家，还是石桥在钟响前就已经断了。"
const GIFT = "无针的银面表盖"
var npcs: Dictionary = {}
static func tier(value: int) -> String:
	if value <= -60: return "敌对"
	if value <= -20: return "警惕"
	if value < 20: return "中立"
	if value < 60: return "友善"
	return "信赖"
func entry(id: String) -> Dictionary:
	if not npcs.has(id): npcs[id] = {"value": 0, "buff_remaining": 0.0, "intel_received": false, "gifts_received": [], "hostile": false}
	return npcs[id]
func load_run(run: Dictionary) -> void:
	npcs = run.get("npc_attitudes", {}).duplicate(true)
func save_into(run: Dictionary) -> void:
	run.npc_attitudes = npcs.duplicate(true)
func advance(delta: float) -> void:
	for id in npcs: npcs[id].buff_remaining = maxf(0.0, float(npcs[id].buff_remaining) - delta)
func apply(id: String, nature: String) -> Dictionary:
	var npc := entry(id)
	var before := tier(int(npc.value))
	if not CHANGES.has(nature): return {"changed": false, "tier": before}
	if nature == "buff":
		if float(npc.buff_remaining) > 0.000001: return {"changed": false, "tier": before}
		npc.buff_remaining = 60.0
	npc.value = clampi(int(npc.value) + int(CHANGES[nature]), -100, 100)
	var after := tier(int(npc.value))
	if after == "敌对": npc.hostile = true
	return {"changed": before != after, "tier": after}
# Callers latch each distinct, helpful story action before awarding it.
func reward_help(id: String) -> void:
	var npc := entry(id)
	npc.value = mini(100, int(npc.value) + 20)

func can_interact(id: String) -> bool:
	return not bool(entry(id).hostile)
func soften_after_retry(id: String) -> void:
	var npc := entry(id)
	npc.hostile = false
	if npc.value < -20: npc.value = -20
	npc.buff_remaining = 0.0

func claim_gift(id: String) -> Array:
	var npc := entry(id)
	if not can_interact(id) or int(npc.value) < 60 or GIFT in npc.gifts_received: return []
	npc.gifts_received.append(GIFT)
	return [GIFT]
func interaction_rewards(id: String) -> Dictionary:
	var npc := entry(id)
	var rewards := {"evidence": [], "gifts": []}
	if not can_interact(id): return rewards
	if int(npc.value) >= 20 and not npc.intel_received:
		npc.intel_received = true
		rewards.evidence.append(EXTRA)
	rewards.gifts = claim_gift(id)
	return rewards
