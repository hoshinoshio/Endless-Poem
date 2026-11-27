extends Control
## Esc pause dashboard: a stopped brass clock with three sub-dials, beside the pause menu.
## configure() takes the numbers to show and the callbacks for each action.
const Brass = preload("res://scripts/ui/brass/brass.gd")
const W = preload("res://scripts/ui/brass/brass_widgets.gd")
var buttons: Dictionary = {}
var dial: ClockDial
var _info: Dictionary = {}
var _actions: Dictionary = {}

func configure(info: Dictionary, actions: Dictionary) -> void:
	_info = info
	_actions = actions

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := _Vignette.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var row := Brass.hbox(64)
	center.add_child(row)
	dial = ClockDial.new()
	dial.info = _info
	row.add_child(dial)
	var frame := W.Frame.new(Vector2(40, 36))
	frame.custom_minimum_size = Vector2(430, 0)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(frame)
	var col := Brass.vbox(14)
	frame.add_child(col)
	col.add_child(Brass.label(str(_info.get("chapter", "")), Brass.SIZE_NOTE, Brass.BRASS, false))
	col.add_child(W.header(str(_info.get("region", "暂歇"))))
	col.add_child(Brass.label("世界停在这一刻。整理好手中的记录，再继续前进。", Brass.SIZE_NOTE, Brass.TEXT_MUTED))
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	col.add_child(gap)
	var entries := [["resume", "继续探索", "primary"], ["journal", "探索手札", "plate"], ["settings", "设置", "plate"], ["menu", "返回主界面", "plate"]]
	var n := 0
	for e in entries:
		if not _actions.has(e[0]): continue
		n += 1
		var b := W.PlateButton.new(e[1], e[2], Brass.roman(n))
		b.custom_minimum_size = Vector2(0, 56)
		b.pressed.connect(_actions[e[0]])
		col.add_child(b)
		buttons[e[0]] = b
	col.add_child(W.Rule.new())
	var hint := Brass.hbox(10)
	hint.add_child(_KeyHint.new("Esc"))
	hint.add_child(Brass.label("继续探索", Brass.SIZE_NOTE, Brass.TEXT_MUTED, false))
	col.add_child(hint)
	get_viewport().size_changed.connect(_fit)
	_fit()

func _fit() -> void:
	var area: Vector2 = get_parent().size if get_parent() is Control else get_viewport_rect().size
	var d := clampf(minf(area.y * 0.74, (area.x - 560.0) * 0.9), 380.0, 620.0)
	dial.custom_minimum_size = Vector2(d, d)

func first_focus() -> Control:
	return buttons.get("resume")

class _Vignette extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED: queue_redraw()
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(Brass.INK_SUNK, 0.62))
		# Darken the edges so the dial reads as lit from the centre.
		for i in 6:
			var g := float(i) * 26.0
			draw_rect(Rect2(Vector2(g, g), size - Vector2(g, g) * 2.0), Color(Brass.INK_SUNK, 0.07), false, 26.0)

class _KeyHint extends Control:
	var key := ""
	func _init(k: String) -> void:
		key = k
		custom_minimum_size = Vector2(56, 30)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		Brass.keycap(self, Rect2(Vector2.ZERO, size))
		draw_string(Brass.FONT, Vector2(0, 21), key, HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, Brass.TEXT)

## The stopped clock. Hands rest at 6:47, the dusk the observatory is caught in;
## the second hand trembles on one tick because time is held, not gone.
## Sub-dials sit where the hands never sweep: top, right and lower right.
class ClockDial extends Control:
	var info: Dictionary = {}
	var t := 0.0
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
	func _process(delta: float) -> void:
		t += delta
		queue_redraw()
	func _draw() -> void:
		var c := size * 0.5
		var R := minf(size.x, size.y) * 0.5 - 6.0
		var f := Brass.FONT
		# Movement behind the face: three meshing gears turning slowly.
		Brass.gear(self, c + Vector2(-R * 0.78, -R * 0.62), R * 0.42, 22, t * 0.05, Color(Brass.BRASS_LINE, 0.35), 1.5, 6, true)
		Brass.gear(self, c + Vector2(R * 0.86, R * 0.5), R * 0.36, 18, -t * 0.064, Color(Brass.BRASS_LINE, 0.35), 1.5, 5, true)
		Brass.gear(self, c + Vector2(R * 0.62, -R * 0.86), R * 0.22, 12, t * 0.1, Color(Brass.BRASS_LINE, 0.3), 1.2, 4, true)
		# Bezel: knurled outer rim, polished ring, inner groove.
		draw_circle(c, R + 4, Color(0, 0, 0, 0.35))
		draw_circle(c, R, Brass.BRASS_DK)
		draw_arc(c, R - 5, 0, TAU, 128, Brass.BRASS_MID, 8, true)
		draw_arc(c, R - 3, PI * 0.95, PI * 1.85, 64, Color(Brass.BRASS_HI, 0.8), 2, true)
		for i in 120:
			var a := TAU * i / 120.0
			draw_line(c + Vector2.from_angle(a) * (R - 1), c + Vector2.from_angle(a) * (R - 6), Color(Brass.BRASS_DK, 0.9), 1.0, true)
		var face_r := R - 12
		draw_circle(c, face_r, Brass.INK_DEEP)
		draw_circle(c, face_r * 0.97, Brass.INK)
		draw_circle(c, face_r * 0.62, Color(Brass.INK_RAISED, 0.55))
		draw_arc(c, face_r - 1, 0, TAU, 128, Brass.BRASS, 1.5, true)
		# Minute track and Roman hours.
		for i in 60:
			var a := TAU * i / 60.0 - PI / 2
			var long := i % 5 == 0
			draw_line(c + Vector2.from_angle(a) * (face_r - 8), c + Vector2.from_angle(a) * (face_r - (22.0 if long else 14.0)), Brass.BRASS if long else Color(Brass.BRASS_LINE, 0.9), 2.0 if long else 1.0, true)
		var numeral_size := int(clampf(R * 0.085, 18, 30))
		for h in range(1, 13):
			var a := TAU * h / 12.0 - PI / 2
			var p := c + Vector2.from_angle(a) * (face_r - 22 - numeral_size * 0.95)
			draw_string(f, p + Vector2(-numeral_size, numeral_size * 0.36), Brass.roman(h), HORIZONTAL_ALIGNMENT_CENTER, numeral_size * 2, numeral_size, Brass.TEXT)
		# Sub-dials: life, evidence, authority.
		var sub_r := face_r * 0.2
		var hp_ratio := float(info.get("hp", 0)) / maxf(1.0, float(info.get("hp_max", 1)))
		_subdial(_at(c, 0.0, face_r * 0.48), sub_r, "生命", "%d/%d" % [info.get("hp", 0), info.get("hp_max", 0)], hp_ratio, Brass.EMBER if hp_ratio < 0.3 else Brass.PATINA)
		_subdial(_at(c, 80.0, face_r * 0.5), sub_r, "证据", "%d/%d" % [info.get("evidence", 0), info.get("evidence_total", 0)], float(info.get("evidence", 0)) / maxf(1.0, float(info.get("evidence_total", 1))), Brass.BRASS_HI)
		var auth := int(info.get("authority", 0))
		_subdial(_at(c, 140.0, face_r * 0.5), sub_r, "权柄", "%d/%d" % [auth, info.get("authority_total", 3)] if auth > 0 else "未得", float(auth) / maxf(1.0, float(info.get("authority_total", 3))), Brass.TIME_BLUE)
		# Hands at 6:47.
		var minute_a := TAU * 47.0 / 60.0 - PI / 2
		var hour_a := TAU * (6.0 + 47.0 / 60.0) / 12.0 - PI / 2
		_hand(c, hour_a, face_r * 0.5, 5.0, Brass.BRASS_HI)
		_hand(c, minute_a, face_r * 0.74, 3.5, Brass.BRASS_HI)
		var tremble := sin(t * 9.0) * 0.012 * (0.6 + 0.4 * sin(t * 1.7))
		var second_a := TAU * 40.0 / 60.0 - PI / 2 + tremble
		draw_line(c - Vector2.from_angle(second_a) * face_r * 0.16, c + Vector2.from_angle(second_a) * face_r * 0.84, Brass.EMBER, 1.5, true)
		draw_circle(c + Vector2.from_angle(second_a) * face_r * 0.64, 4.0, Brass.EMBER)
		draw_circle(c, 9, Brass.BRASS_MID)
		draw_circle(c, 5, Brass.BRASS_HI)
		draw_circle(c, 2, Brass.INK_DEEP)
	## Point at clock angle (degrees clockwise from XII) and distance from the centre.
	func _at(c: Vector2, degrees: float, distance: float) -> Vector2:
		var a := deg_to_rad(degrees)
		return c + Vector2(sin(a), -cos(a)) * distance
	func _hand(c: Vector2, a: float, length: float, width: float, color: Color) -> void:
		var dir := Vector2.from_angle(a)
		var tail := c - dir * length * 0.18
		var ring := c + dir * length * 0.72
		draw_line(tail, ring - dir * 7, Color(0, 0, 0, 0.45), width + 2, true)
		draw_line(tail, ring - dir * 7, color, width, true)
		draw_arc(ring, 7, 0, TAU, 24, color, 2.0, true)
		var tip := c + dir * length
		var side := dir.orthogonal() * width
		draw_colored_polygon(PackedVector2Array([ring + dir * 7 + side, tip, ring + dir * 7 - side]), color)
	func _subdial(at: Vector2, r: float, title: String, value_text: String, ratio: float, accent: Color) -> void:
		draw_circle(at, r + 3, Brass.BRASS_DK)
		draw_circle(at, r, Brass.INK_DEEP)
		draw_arc(at, r, 0, TAU, 64, Brass.BRASS_MID, 1.5, true)
		# Gauge arc over the top half; the lower half holds the label and value.
		var start := PI
		var sweep := PI
		for i in 11:
			var a := start + sweep * i / 10.0
			draw_line(at + Vector2.from_angle(a) * (r - 3), at + Vector2.from_angle(a) * (r - (9.0 if i % 5 == 0 else 6.0)), Brass.BRASS_LINE, 1.0, true)
		if ratio > 0.0:
			draw_arc(at, r - 13, start, start + sweep * clampf(ratio, 0, 1), 48, Color(accent, 0.9), 3.5, true)
		var needle := start + sweep * clampf(ratio, 0, 1)
		draw_line(at, at + Vector2.from_angle(needle) * (r - 10), Brass.BRASS_HI, 2.0, true)
		draw_line(at + Vector2(-r + 6, 0), at + Vector2(r - 6, 0), Color(Brass.BRASS_LINE, 0.6), 1.0, true)
		draw_circle(at, 3.5, Brass.BRASS_HI)
		var fs := int(clampf(r * 0.3, 18, 22))
		draw_string(Brass.FONT, at + Vector2(-r, r * 0.42 + 4), title, HORIZONTAL_ALIGNMENT_CENTER, r * 2, fs, Brass.BRASS)
		draw_string(Brass.FONT, at + Vector2(-r, r * 0.84 + 2), value_text, HORIZONTAL_ALIGNMENT_CENTER, r * 2, fs, Brass.TEXT)
