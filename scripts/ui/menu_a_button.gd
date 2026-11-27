extends Button
## Title-screen action: silver lettering on the approved art, trimmed in brass.
## A small clock-gear turns its hand toward the entry when hovered or focused.
const Brass = preload("res://scripts/ui/brass/brass.gd")
var featured := false
var highlight := 0.0
var press_amount := 0.0
var _turn := 0.0
var _pointer_inside := false

func _ready() -> void:
	highlight = 0.3 if featured else 0.0
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(func(): _pointer_inside = true)
	mouse_exited.connect(func(): _pointer_inside = false)
	for state in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		var empty := StyleBoxEmpty.new()
		empty.content_margin_left = 66.0
		empty.content_margin_bottom = 10.0
		add_theme_stylebox_override(state, empty)

func is_lit() -> bool:
	return not disabled and (_pointer_inside or has_focus())

func _process(delta: float) -> void:
	var target := 1.0 if is_lit() else (0.3 if featured and not disabled else 0.0)
	highlight = move_toward(highlight, target, delta * 5.5)
	press_amount = move_toward(press_amount, 1.0 if is_pressed() else 0.0, delta * 12.0)
	_turn = lerpf(_turn, (PI * 0.5 if is_lit() else 0.0), minf(1.0, delta * 7.0))
	queue_redraw()

func _draw() -> void:
	var fade := 0.3 if disabled else 1.0
	var c := Vector2(27.0, size.y * 0.5 - 3.0 + press_amount * 2.0)
	var r := 13.0 + highlight * 2.0
	# Warm halo behind the gear when lit.
	if highlight > 0.01:
		for i in range(4, 0, -1):
			draw_circle(c, r + i * 4.0, Color(Brass.BRASS_HI, highlight * 0.018))
	var gear_col := Color(Brass.BRASS.lerp(Brass.BRASS_HI, highlight), (0.7 + 0.3 * highlight) * fade)
	draw_circle(c, r - 3.0, Color(Brass.INK_DEEP, 0.75 * fade))
	Brass.gear(self, c, r, 12, _turn * 0.35, gear_col, 1.4, 0, false)
	draw_arc(c, r - 5.0, 0, TAU, 32, Color(gear_col, 0.6 * fade), 1.0, true)
	# Clock hand swings from rest to point at the label.
	var hand := Vector2.from_angle(-PI * 0.5 + _turn)
	draw_line(c, c + hand * (r - 6.0), Color(Brass.BRASS_HI, fade), 2.0, true)
	draw_circle(c, 2.2, Color(Brass.BRASS_HI, fade))
	# Brass underline with a clock-edge ruler and an end lozenge.
	var y := size.y - 7.0 + press_amount * 2.0
	var x0 := 60.0
	var x1 := size.x - 18.0
	var line_col := Color(Color("c9d3e4").lerp(Brass.BRASS_HI, highlight), (0.42 + highlight * 0.5) * fade)
	draw_line(Vector2(x0, y), Vector2(x1, y), line_col, 1.0 + highlight * 0.6, true)
	var lit_to := lerpf(x0, x1, highlight)
	if highlight > 0.01:
		draw_line(Vector2(x0, y), Vector2(lit_to, y), Color(Brass.BRASS_HI, 0.12 * highlight), 6.0, true)
		var count := int((lit_to - x0) / 9.0)
		for i in count:
			var tx := x0 + i * 9.0
			draw_line(Vector2(tx, y - 1), Vector2(tx, y - (5.0 if i % 5 == 0 else 3.0)), Color(Brass.BRASS, 0.75 * highlight), 1.0, true)
	var tip := Vector2(x1 + 4, y)
	var lz := PackedVector2Array([tip + Vector2(0, -5), tip + Vector2(6, 0), tip + Vector2(0, 5), tip + Vector2(-6, 0)])
	if highlight > 0.5: draw_colored_polygon(lz, Color(Brass.BRASS_HI, (highlight - 0.5) * 0.8))
	draw_polyline(Brass.closed(lz), line_col, 1.0, true)
	# Focus without hover: corner bracket so the keyboard player always sees where they are.
	if has_focus() and not _pointer_inside and not disabled:
		var b := Color(Brass.BRASS_HI, 0.9)
		draw_polyline(PackedVector2Array([Vector2(x0 - 8, 8), Vector2(x0 - 8, 0), Vector2(x0, 0)]), b, 1.5, true)
