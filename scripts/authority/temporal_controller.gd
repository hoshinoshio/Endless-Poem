extends RefCounted
signal boundary_probed(card_id: String, target_id: String)
signal card_applied(card_id: String, target_id: String, category: String)
const Config = preload("res://scripts/authority/time_card_config.gd")
var fast_forward_multiplier: float = Config.CARDS.fast_forward.multiplier
var history_limit: int = Config.HISTORY_LIMIT
var unlocked_cards: Array[String] = []
var is_unlocked: bool:
	get: return not unlocked_cards.is_empty()
var paused := false
var selected_card := ""
var selected_target := ""
var world_clock := 0.0
var cooldowns := {"stop": 0.0, "fast_forward": 0.0, "reverse": 0.0}
var _targets: Dictionary = {}
var project_world_point: Callable
func _init(config: Dictionary = {}) -> void:
	history_limit = maxi(1, int(config.get("history_limit", Config.HISTORY_LIMIT)))
	fast_forward_multiplier = maxf(1.0, float(config.get("fast_forward_multiplier", fast_forward_multiplier)))

static func card_catalog() -> Array:
	return [
		{"id": "stop", "title": "时间：静止", "icon": "pause", "authority": "time", "description": "催动魔力，凝住目标周围的时间。"},
		{"id": "fast_forward", "title": "时间：加速", "icon": "forward", "authority": "time", "description": "催动魔力，加快目标周围的时间。"},
		{"id": "reverse", "title": "时间：倒转", "icon": "reverse", "authority": "time", "description": "催动魔力，让目标周围的时间倒流。"},
	]

func register_target(id: String, label: String, screen_rect: Callable, capture: Callable, restore: Callable, advance_local: Callable, category: String = "scene", rewindable: bool = true, has_recent_change: Callable = Callable()) -> bool:
	if id.is_empty() or _targets.has(id) or not Config.CATEGORIES.has(category) or not screen_rect.is_valid() or not capture.is_valid() or not restore.is_valid() or not advance_local.is_valid(): return false
	_targets[id] = {"label": label, "category": category, "rect": screen_rect, "capture": capture, "restore": restore, "advance": advance_local, "mode": "normal", "remaining": 0.0, "clock": 0.0, "sample": 0.0, "history": [], "rewindable": rewindable, "has_recent_change": has_recent_change}
	_record(_targets[id])
	return true
func unregister_target(id: String) -> void:
	_targets.erase(id)
	if selected_target == id: selected_target = ""

func set_target_label(id: String, label: String) -> void:
	if _targets.has(id): _targets[id].label = label
func set_category(id: String, category: String) -> void:
	if _targets.has(id) and Config.CATEGORIES.has(category): _targets[id].category = category
func set_unlocked(value: bool) -> void:
	# Standalone authority previews expose the full hand.
	unlocked_cards.assign(Config.CARDS.keys() if value else [])
	if not value:
		cancel_selection()
		for id in _targets: reset_target(id)
func set_paused(value: bool) -> void:
	paused = value
func can_cast(card_id: String) -> bool:
	return card_id in unlocked_cards and not paused and float(cooldowns.get(card_id, 0.0)) <= 0.0
func select_card(card_id: String) -> bool:
	if not can_cast(card_id): return false
	selected_card = card_id
	return true
func select_target(id: String) -> bool:
	if not apply_card(selected_card, id): return false
	selected_target = id
	return true
func affected_targets(id: String, mana: float) -> Array[String]:
	var affected: Array[String] = []
	if not _targets.has(id): return affected
	affected.append(id)
	var primary: Rect2 = _targets[id].rect.call()
	if not primary.has_area(): return affected
	var center := primary.get_center()
	var radius := Config.cast_radius(mana)
	for other in _targets:
		if other == id: continue
		var rect: Rect2 = _targets[other].rect.call()
		if rect.has_area() and center.distance_to(center.clamp(rect.position, rect.end)) <= radius:
			affected.append(other)
	return affected

func apply_card(card_id: String, id: String, mana: float = 1.0) -> bool:
	if not can_cast(card_id) or not _targets.has(id) or not is_finite(mana) or mana <= 0.0: return false
	if card_id == "reverse":
		var target: Dictionary = _targets[id]
		if not target.rewindable:
			boundary_probed.emit(card_id, id)
			return false
		if target.has_recent_change.is_valid() and not target.has_recent_change.call(): return false
	mana = minf(mana, 1.0)
	var affected := affected_targets(id, mana)
	if card_id == "reverse":
		affected = affected.filter(func(other):
			var target: Dictionary = _targets[other]
			return target.rewindable and (not target.has_recent_change.is_valid() or target.has_recent_change.call()))
	cooldowns[card_id] = Config.CARDS[card_id].cooldown
	selected_target = id
	# Finish the whole area before dispatching events so paired targets see one cast.
	for other in affected:
		_apply_effect(card_id, other, mana)
	for other in affected:
		if _targets.has(other):
			card_applied.emit(card_id, other, _targets[other].category)
	return true

func _apply_effect(card_id: String, id: String, mana: float) -> void:
	var target: Dictionary = _targets[id]
	var config: Dictionary = Config.CARDS[card_id]
	target.mode = "normal" if card_id == "reverse" else card_id
	target.remaining = config.duration * mana
	if card_id == "reverse":
		var history: Array = target.history
		var wanted := world_clock - float(config.rewind) * mana
		while history.size() > 1 and float(history.back().time) > wanted: history.pop_back()
		if not history.is_empty():
			var frame: Dictionary = history.back()
			target.clock = frame.clock
			target.restore.call(_copy_state(frame.state))

func cancel_selection() -> void:
	selected_card = ""
	selected_target = ""
func reset_target(id: String) -> bool:
	if not _targets.has(id): return false
	_targets[id].mode = "normal"
	_targets[id].remaining = 0.0
	return true
func get_target_mode(id: String) -> String:
	return str(_targets[id].mode) if _targets.has(id) else ""
func reset_target_history(id: String) -> void:
	if not reset_target(id): return
	_targets[id].clock = 0.0
	_targets[id].history = []
	_targets[id].sample = 0.0
	_record(_targets[id])

func reset_room_history() -> void:
	for id in _targets: reset_target_history(id)

func _copy_state(value: Variant) -> Variant:
	return value.duplicate(true) if value is Dictionary or value is Array else value
func _record(target: Dictionary) -> void:
	if not target.rewindable: return
	var snapshot: Variant = _copy_state(target.capture.call())
	target.history.append({"time": world_clock, "clock": target.clock, "state": snapshot})
	while target.history.size() > history_limit: target.history.pop_front()
func advance(delta: float) -> void:
	if paused or delta <= 0.0 or not is_finite(delta): return
	# Fixed upper sampling interval retains at least three world seconds even during slow-mo.
	var left := delta
	while left > 0.000001 and not paused:
		var step := minf(left, Config.HISTORY_INTERVAL)
		world_clock += step
		for card_id in cooldowns: cooldowns[card_id] = maxf(0.0, float(cooldowns[card_id]) - step)
		for id in _targets:
			if paused: break
			var target: Dictionary = _targets[id]
			var affected := minf(step, float(target.remaining))
			var local_delta := step
			if target.mode == "stop": local_delta -= affected
			elif target.mode == "fast_forward": local_delta += affected * (fast_forward_multiplier - 1.0)
			target.remaining = maxf(0.0, float(target.remaining) - step)
			if target.remaining <= 0.000001: target.mode = "normal"
			if local_delta > 0.000001:
				target.advance.call(local_delta)
				target.clock += local_delta
			target.sample += step
			if target.sample >= Config.HISTORY_INTERVAL - 0.000001:
				target.sample = maxf(0.0, float(target.sample) - Config.HISTORY_INTERVAL)
				_record(target)
		left -= step
func target_at_point(point: Vector2) -> String:
	var best := ""
	var priority := 99
	for id in _targets:
		var target: Dictionary = _targets[id]
		var rank: int = Config.PRIORITY[target.category]
		if rank < priority and target.rect.call().has_point(point):
			best = id
			priority = rank
	return best
func rewind_preview(id: String, mana: float) -> Dictionary:
	if not _targets.has(id): return {"rewindable": false, "recent": false, "points": PackedVector2Array()}
	var target: Dictionary = _targets[id]
	var recent: bool = target.rewindable and (not target.has_recent_change.is_valid() or target.has_recent_change.call())
	var points := PackedVector2Array()
	if recent and project_world_point.is_valid():
		var limit := world_clock - Config.CARDS.reverse.rewind * mana
		for frame in target.history:
			if frame.time + Config.HISTORY_INTERVAL < limit or not frame.state is Dictionary: continue
			var point: Variant = frame.state.get("trace_position", null)
			if point is Vector2:
				var projected: Vector2 = project_world_point.call(point)
				if points.is_empty() or not projected.is_equal_approx(points[-1]): points.append(projected)
	return {"rewindable": target.rewindable, "recent": recent, "points": points}

func get_presentation() -> Dictionary:
	var targets := {}
	for id in _targets:
		var target: Dictionary = _targets[id]
		targets[id] = {"label": target.label, "category": target.category, "mode": target.mode, "remaining": target.remaining, "local_clock": target.clock, "history_count": target.history.size(), "screen_rect": target.rect.call(), "selected": selected_target == id}
	return {"unlocked": is_unlocked, "paused": paused, "selected_card": selected_card, "selected_target": selected_target, "targets": targets, "cooldowns": cooldowns.duplicate(), "demo_config": {"fast_forward_multiplier": fast_forward_multiplier, "history_limit": history_limit}}
