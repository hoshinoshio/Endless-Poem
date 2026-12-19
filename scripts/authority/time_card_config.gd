extends RefCounted
## Stage B greybox values. Tune here; these are not final combat balance.
const CATEGORIES = {"hero": "主角", "monster": "怪物", "npc": "NPC", "item": "道具", "scene": "场景"}
const PRIORITY = {"hero": 1, "monster": 2, "npc": 3, "item": 4, "scene": 5}
const CARDS = {
	"stop": {"title": "时间：静止", "duration": 2.0, "cooldown": 6.0, "multiplier": 0.0, "preview": "注入魔力以延长停顿、扩大范围", "nature": {"hero": "debuff", "monster": "debuff", "npc": "debuff", "item": "neutral", "scene": "neutral"}},
	"fast_forward": {"title": "时间：加速", "duration": 4.0, "cooldown": 8.0, "multiplier": 2.0, "preview": "注入魔力以延长加速、扩大范围", "nature": {"hero": "buff", "monster": "buff", "npc": "buff", "item": "neutral", "scene": "neutral"}},
	"reverse": {"title": "时间：倒转", "duration": 0.0, "cooldown": 10.0, "rewind": 3.0, "preview": "注入魔力以回溯更远、扩大范围", "nature": {"hero": "neutral", "monster": "neutral", "npc": "neutral", "item": "neutral", "scene": "neutral"}},
}
const HISTORY_INTERVAL = 1.0 / 30.0
const HISTORY_LIMIT = 128 # More than 3 seconds at 30 samples per world second.
const DRAG_TIME_SCALE = 0.05

# Fraction of casting power channelled for this spell.
const LIGHT_HOLD_GRACE := 0.35
const INITIAL_MANA := 0.25
const MANA_REGEN := 0.08
const CHARGE_PER_SECOND := 0.55
const FULL_CAST_RADIUS := 185.0

static func cast_radius(mana: float) -> float:
	return FULL_CAST_RADIUS * clampf(mana, 0.0, 1.0)
