extends RefCounted
const Map = preload("res://scripts/exploration/chapter_map.gd")
var paths := Map.fork_paths()
var selected: Dictionary = {}
var jumping := false

var active: Dictionary = {}
var manual_axis := 0.0

func proximity(position: Vector2, grounded: bool) -> Dictionary:
	if not grounded or not active.is_empty(): return {"visible":false}
	var nearest: Dictionary = {"visible":false}
	var distance := 180.0
	for path in paths:
		var points: PackedVector2Array = path.points
		for side in [0,1]:
			var endpoint: Vector2 = points[0] if side == 0 else points[-1]
			var along := 1.0 if side == 0 else -1.0
			var x := clampf(position.x,points[0].x,points[-1].x)
			var surface := Map.surface_y(points,x)
			var on_ramp := selected.has(path.id) and absf(position.x-endpoint.x)<310.0 and absf(position.y-surface)<32.0
			var gap: float = position.distance_to(endpoint)
			if on_ramp: gap = absf(position.x-endpoint.x)*0.4
			if gap >= distance: continue
			# Nested routes join the parent surface at their endpoints.
			if not str(path.parent).is_empty() and not selected.has(path.parent) and not selected.has(path.id): continue
			if not on_ramp and absf(position.y-endpoint.y)>35.0: continue
			distance = gap
			nearest = {"visible":true,"id":str(path.id),"world_position":endpoint-Vector2(0,220),"up_label":str(path.label),"down_label":"返回下层廊桥" if not str(path.parent).is_empty() else "下层道路","parent":path.parent,"points":points,"side":side,"on_ramp":on_ramp,"along":along}
	return nearest

func begin(hint: Dictionary, direction: int, position: Vector2) -> bool:
	if not hint.get("visible",false) or direction not in [-1,1]: return false
	var points: PackedVector2Array = hint.points
	var side: int = hint.side
	var endpoint: Vector2 = points[0] if side == 0 else points[-1]
	if direction == 1 and not hint.on_ramp:
		# Explicit lower choice follows the common ground rather than a ramp.
		active = {"id":hint.id,"direction":direction,"target_x":endpoint.x+float(hint.along)*330.0,"axis":float(hint.along),"lower":true}
		select(hint.parent)
	else:
		var target_x: float = endpoint.x if direction == 1 else endpoint.x+float(hint.along)*280.0
		active = {"id":hint.id,"direction":direction,"target_x":target_x,"axis":signf(target_x-position.x),"lower":direction == 1}
		select(hint.id)
	return true

# During descent only the highest deck below the feet can catch this jump.
# Keep horizontal control live, including a reversal while airborne.
func landing_route(position: Vector2) -> String:
	var best := ""
	var top := INF
	for path in paths:
		var y := Map.surface_y(path.points,position.x)
		if y >= position.y-1.0 and y < top:
			top = y
			best = path.id
	return best

func select(id: String) -> bool:
	if selected.has(id) or (id.is_empty() and selected.is_empty()): return false
	selected.clear()
	if not id.is_empty(): selected[id] = true
	return true

func adopt_position(position: Vector2) -> void:
	active.clear()
	jumping = false
	var closest := absf(Map.ground_y(position.x)-position.y)
	var id := ""
	for path in paths:
		var gap := absf(Map.surface_y(path.points,position.x)-position.y)
		if gap < minf(closest,45.0):
			closest = gap
			id = path.id
	select(id)

func capture() -> Dictionary:
	return {"active":active.duplicate(),"manual_axis":manual_axis,"selected":selected.duplicate(),"jumping":jumping}

func restore(value: Dictionary) -> void:
	active = value.get("active",{}).duplicate()
	manual_axis = value.get("manual_axis",0.0)
	selected = value.get("selected",{}).duplicate()
	jumping = value.get("jumping",false)
