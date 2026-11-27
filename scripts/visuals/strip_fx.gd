extends Node2D
## One-shot strip effect. Optionally travels from its position to `destination` and chains `then` on arrival.
## Advanced by the world's simulation delta so pause and drag slow-mo apply to it too.
const Strips = preload("res://scripts/visuals/prop_strips.gd")
var strip := ""
var fps := 14.0
var elapsed := 0.0
var loop_until := 0.0
var destination := Vector2.INF
var travel_time := 0.0
var _origin := Vector2.ZERO
var then: Callable

static func spawn(parent: Node, name: String, at: Vector2, frames_per_second := 14.0) -> Node2D:
	var fx = load("res://scripts/visuals/strip_fx.gd").new()
	fx.strip = name
	fx.fps = frames_per_second
	fx.position = at
	fx.z_index = 40
	fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	parent.add_child(fx)
	return fx

func fly_to(target: Vector2, seconds: float, arrival: Callable) -> void:
	_origin = position
	destination = target
	travel_time = maxf(0.05,seconds)
	loop_until = seconds
	then = arrival
	rotation = (target-position).angle()

func advance(delta: float) -> void:
	elapsed += delta
	if destination != Vector2.INF:
		position = _origin.lerp(destination,clampf(elapsed/travel_time,0,1))
		if elapsed >= travel_time:
			if then.is_valid(): then.call()
			queue_free()
	elif elapsed*fps >= Strips.frame_count(strip):
		queue_free()
	queue_redraw()

func _draw() -> void:
	var count := Strips.frame_count(strip)
	if count == 0: return
	var index := floori(elapsed*fps)
	index = posmod(index,count) if elapsed < loop_until else mini(index,count-1)
	Strips.draw(self,strip,index,Vector2.ZERO,Vector2(0.5,0.5))
