extends RefCounted
## Brass-clockwork UI language: one colour set, one theme and the vector ornaments
## every screen draws with. Everything is drawn, never bitmapped, so it stays sharp
## at any stretch or UI scale.
const FONT = preload("res://assets/fonts/SourceHanSansSC-Regular.otf")

# Surfaces: every panel, sub-card and plate uses these and nothing else.
const INK_DEEP = Color("0b0e15")
const INK = Color("141922")
const INK_RAISED = Color("1d232e")
const INK_SUNK = Color("090b11")
# Brass, from polished edge to shadowed groove.
const BRASS_HI = Color("f1d79c")
const BRASS = Color("caa262")
const BRASS_MID = Color("a57a42")
const BRASS_DK = Color("5e3f17")
const BRASS_LINE = Color("8a6630")
# Text.
const TEXT = Color("efe4cc")
const TEXT_MUTED = Color("b5a88c")
# Accents.
const PATINA = Color("82c4b2")
const EMBER = Color("e2774b")
const TIME_BLUE = Color("9cc8ea")

const SIZE_TITLE = 34
const SIZE_HEADING = 24
const SIZE_BODY = 20
const SIZE_NOTE = 18

static var _theme: Theme

## The Settings autoload. Tool scripts run without autoloads, so create it on demand.
static func settings() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	var node := tree.root.get_node_or_null("Settings")
	if node == null:
		node = load("res://scripts/ui/settings.gd").new()
		node.name = "Settings"
		tree.root.add_child.call_deferred(node)
	return node

static func theme() -> Theme:
	if _theme != null: return _theme
	var t := Theme.new()
	t.default_font = FONT
	t.default_font_size = SIZE_BODY
	t.set_color("font_color", "Label", TEXT)
	t.set_color("default_color", "RichTextLabel", TEXT)
	t.set_font_size("normal_font_size", "RichTextLabel", SIZE_BODY)
	t.set_constant("line_separation", "RichTextLabel", 6)
	t.set_constant("line_spacing", "Label", 5)
	# Plain Buttons that are not BrassButtons still read as brass plates.
	t.set_stylebox("normal", "Button", box(INK_RAISED, BRASS_LINE))
	t.set_stylebox("hover", "Button", box(Color("2a2e33"), BRASS))
	t.set_stylebox("pressed", "Button", box(INK_SUNK, BRASS_HI))
	t.set_stylebox("disabled", "Button", box(INK, Color(BRASS_LINE, 0.4)))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", BRASS_HI)
	t.set_color("font_focus_color", "Button", BRASS_HI)
	t.set_color("font_pressed_color", "Button", BRASS_HI)
	t.set_color("font_disabled_color", "Button", Color(TEXT_MUTED, 0.5))
	var tip := box(INK_DEEP, BRASS, 3)
	tip.content_margin_left = 14
	tip.content_margin_right = 14
	tip.content_margin_top = 9
	tip.content_margin_bottom = 9
	t.set_stylebox("panel", "TooltipPanel", tip)
	t.set_color("font_color", "TooltipLabel", TEXT)
	t.set_font_size("font_size", "TooltipLabel", SIZE_NOTE)
	# Scroll bars: a thin brass rail.
	var rail := box(Color(INK_SUNK, 0.8), Color(BRASS_LINE, 0.35), 3)
	rail.content_margin_left = 3
	rail.content_margin_right = 3
	var grab := box(BRASS_MID, BRASS, 3)
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		t.set_stylebox(state, "VScrollBar", grab if state == "grabber" else box(BRASS, BRASS_HI, 3))
	t.set_stylebox("scroll", "VScrollBar", rail)
	_theme = t
	return t

static func box(bg: Color, border: Color, radius := 2, width := 1) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = bg
	b.border_color = border
	b.set_border_width_all(width)
	b.set_corner_radius_all(radius)
	b.content_margin_left = 16
	b.content_margin_right = 16
	b.content_margin_top = 8
	b.content_margin_bottom = 8
	b.anti_aliasing = true
	return b

static func label(text: String, font_size := SIZE_BODY, color := TEXT, wrap := true) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	if wrap: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func margin(child: Control, h := 0, v := 0) -> MarginContainer:
	var m := MarginContainer.new()
	for side in ["left", "right"]: m.add_theme_constant_override("margin_" + side, h)
	for side in ["top", "bottom"]: m.add_theme_constant_override("margin_" + side, v)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if child != null: m.add_child(child)
	return m

static func vbox(gap := 12) -> VBoxContainer:
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", gap)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b

static func hbox(gap := 12) -> HBoxContainer:
	var b := HBoxContainer.new()
	b.add_theme_constant_override("separation", gap)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b

static func roman(n: int) -> String:
	return ["", "Ⅰ", "Ⅱ", "Ⅲ", "Ⅳ", "Ⅴ", "Ⅵ", "Ⅶ", "Ⅷ", "Ⅸ", "Ⅹ", "Ⅺ", "Ⅻ"][clampi(n, 0, 12)]

# ---------------------------------------------------------------- ornaments

## Octagon with cut corners: the silhouette of every plate and panel.
static func bevel(rect: Rect2, cut: float) -> PackedVector2Array:
	var p := rect.position
	var e := rect.end
	return PackedVector2Array([
		Vector2(p.x + cut, p.y), Vector2(e.x - cut, p.y), Vector2(e.x, p.y + cut), Vector2(e.x, e.y - cut),
		Vector2(e.x - cut, e.y), Vector2(p.x + cut, e.y), Vector2(p.x, e.y - cut), Vector2(p.x, p.y + cut)])

static func closed(points: PackedVector2Array) -> PackedVector2Array:
	var out := points.duplicate()
	out.append(points[0])
	return out

## Vertical gradient fill for a convex polygon.
static func fill_gradient(ci: CanvasItem, points: PackedVector2Array, top: Color, bottom: Color) -> void:
	var y0 := INF
	var y1 := -INF
	for v in points:
		y0 = minf(y0, v.y)
		y1 = maxf(y1, v.y)
	var colors := PackedColorArray()
	for v in points: colors.append(top.lerp(bottom, (v.y - y0) / maxf(1.0, y1 - y0)))
	ci.draw_polygon(points, colors)

## Brass stroke lit from the upper left: bright on top-left edges, dark on bottom-right.
static func brass_stroke(ci: CanvasItem, points: PackedVector2Array, width := 2.0, alpha := 1.0) -> void:
	var c := Vector2.ZERO
	for v in points: c += v
	c /= points.size()
	var loop := closed(points)
	var colors := PackedColorArray()
	for v in loop:
		var d := (v - c).normalized().dot(Vector2(-0.7, -0.7))
		var col := BRASS.lerp(BRASS_HI, clampf(d, 0.0, 1.0)) if d > 0.0 else BRASS.lerp(BRASS_DK, clampf(-d, 0.0, 1.0) * 0.8)
		colors.append(Color(col, alpha))
	ci.draw_polyline_colors(loop, colors, width, true)

static func rivet(ci: CanvasItem, at: Vector2, r := 3.0) -> void:
	ci.draw_circle(at, r + 1.0, Color(INK_SUNK, 0.9))
	ci.draw_circle(at, r, BRASS_MID)
	ci.draw_circle(at - Vector2(r, r) * 0.3, r * 0.45, BRASS_HI)

## Gear outline. teeth = count, depth = tooth height in px.
static func gear_points(center: Vector2, radius: float, teeth: int, rotation := 0.0, depth := -1.0) -> PackedVector2Array:
	if depth < 0.0: depth = maxf(2.0, radius * 0.16)
	var pts := PackedVector2Array()
	var step := TAU / teeth
	for i in teeth:
		var a := rotation + i * step
		var inner := radius - depth
		pts.append(center + Vector2.from_angle(a - step * 0.30) * inner)
		pts.append(center + Vector2.from_angle(a - step * 0.17) * radius)
		pts.append(center + Vector2.from_angle(a + step * 0.17) * radius)
		pts.append(center + Vector2.from_angle(a + step * 0.30) * inner)
	return pts

static func gear(ci: CanvasItem, center: Vector2, radius: float, teeth: int, rotation: float, color: Color, width := 1.5, spokes := 4, filled := false) -> void:
	var pts := gear_points(center, radius, teeth, rotation)
	if filled: ci.draw_colored_polygon(pts, Color(color, color.a * 0.18))
	ci.draw_polyline(closed(pts), color, width, true)
	var hub := radius * 0.62
	ci.draw_arc(center, hub, 0, TAU, 48, color, width, true)
	ci.draw_arc(center, radius * 0.16, 0, TAU, 20, color, width, true)
	for i in spokes:
		var a := rotation + i * TAU / spokes
		ci.draw_line(center + Vector2.from_angle(a) * radius * 0.16, center + Vector2.from_angle(a) * hub, color, width, true)

## Engraved divider: line, centre lozenge, end dots.
static func rule(ci: CanvasItem, from: Vector2, to: Vector2, color := BRASS_LINE) -> void:
	var mid := (from + to) * 0.5
	var gap := 14.0
	ci.draw_line(from, mid - Vector2(gap, 0), color, 1.0, true)
	ci.draw_line(mid + Vector2(gap, 0), to, color, 1.0, true)
	var lz := PackedVector2Array([mid + Vector2(0, -5), mid + Vector2(8, 0), mid + Vector2(0, 5), mid + Vector2(-8, 0)])
	ci.draw_colored_polygon(lz, Color(color, 0.35))
	ci.draw_polyline(closed(lz), BRASS, 1.0, true)
	ci.draw_circle(from, 2.0, color)
	ci.draw_circle(to, 2.0, color)

## Clock-edge tick ruler along a horizontal line, like the card frame's lower edge.
static func ticks(ci: CanvasItem, from: Vector2, length: float, spacing := 7.0, color := BRASS_LINE) -> void:
	var count := int(length / spacing)
	for i in count + 1:
		var h := 5.0 if i % 5 == 0 else 2.5
		var x := from.x + i * spacing
		ci.draw_line(Vector2(x, from.y), Vector2(x, from.y - h), Color(color, 0.8), 1.0, true)

## The standard panel: ink body, double brass line, rivets, tick ruler.
static func panel_frame(ci: CanvasItem, rect: Rect2, cut := 16.0, opacity := 0.96) -> void:
	var outer := bevel(rect, cut)
	ci.draw_polygon(bevel(rect.grow(6), cut + 3), PackedColorArray([Color(0, 0, 0, 0.28)]))
	fill_gradient(ci, outer, Color(INK_RAISED, opacity), Color(INK_DEEP, opacity))
	brass_stroke(ci, outer, 2.0)
	var inner := rect.grow(-7)
	ci.draw_polyline(closed(bevel(inner, cut - 4)), Color(BRASS_LINE, 0.75), 1.0, true)
	for corner in [inner.position + Vector2(cut, cut) * 0.55, Vector2(inner.end.x, inner.position.y) + Vector2(-cut, cut) * 0.55,
			inner.end - Vector2(cut, cut) * 0.55, Vector2(inner.position.x, inner.end.y) + Vector2(cut, -cut) * 0.55]:
		rivet(ci, corner, 2.6)
	if rect.size.x > 160:
		ticks(ci, Vector2(rect.position.x + cut + 18, rect.end.y - 7), rect.size.x - (cut + 18) * 2)

## Keyboard key drawn as a small brass-rimmed plate.
static func keycap(ci: CanvasItem, rect: Rect2) -> void:
	var pts := bevel(rect, 5)
	fill_gradient(ci, pts, Color("2b2f36"), INK_SUNK)
	brass_stroke(ci, pts, 1.5)
	ci.draw_line(rect.position + Vector2(6, 3), Vector2(rect.end.x - 6, rect.position.y + 3), Color(BRASS_HI, 0.25), 1.0, true)
