extends RefCounted
## Brass widgets. Each draws itself from the shared tokens in brass.gd.
const Brass = preload("res://scripts/ui/brass/brass.gd")

## Panel body with double brass line, rivets and tick ruler. Lay out children inside it.
class Frame extends PanelContainer:
	var cut := 16.0
	var opacity := 0.96
	func _init(padding := Vector2(44, 34), corner := 16.0) -> void:
		cut = corner
		var s := StyleBoxEmpty.new()
		s.content_margin_left = padding.x
		s.content_margin_right = padding.x
		s.content_margin_top = padding.y
		s.content_margin_bottom = padding.y
		add_theme_stylebox_override("panel", s)
		mouse_filter = Control.MOUSE_FILTER_STOP
	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED: queue_redraw()
	func _draw() -> void:
		Brass.panel_frame(self, Rect2(Vector2.ZERO, size), cut, opacity)

## Engraved horizontal divider.
class Rule extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(0, 14)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED: queue_redraw()
	func _draw() -> void:
		Brass.rule(self, Vector2(3, size.y * 0.5), Vector2(size.x - 3, size.y * 0.5))

## Small turning gear used beside headings and in the status bar.
class GearIcon extends Control:
	var radius := 12.0
	var teeth := 10
	var speed := 0.0
	var color := Brass.BRASS
	var angle := 0.0
	func _init(r := 12.0, n := 10, spin := 0.0) -> void:
		radius = r
		teeth = n
		speed = spin
		custom_minimum_size = Vector2(r, r) * 2.0 + Vector2(4, 4)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _ready() -> void:
		set_process(speed != 0.0)
	func _process(delta: float) -> void:
		angle += delta * speed
		queue_redraw()
	func _draw() -> void:
		Brass.gear(self, size * 0.5, radius, teeth, angle, color, 1.5, 4, true)

## Title row: turning gear, title text, engraved rule beneath.
static func header(title: String, font_size := Brass.SIZE_TITLE) -> VBoxContainer:
	var col := Brass.vbox(10)
	var row := Brass.hbox(14)
	row.add_child(GearIcon.new(font_size * 0.42, 10, 0.25))
	var l := Brass.label(title, font_size, Brass.TEXT, false)
	l.name = "Title"
	row.add_child(l)
	col.add_child(row)
	col.add_child(Rule.new())
	return col

## The plate behind a PlateButton. Drawn behind the parent so the Button's own text sits on top.
class _Plate extends Control:
	var button
	func _draw() -> void:
		button.draw_plate(self)

## Brass plate button. kind: "plate" (default), "primary" (polished brass), "quiet" (underline only).
class PlateButton extends Button:
	var kind := "plate"
	var numeral := ""
	var hover := 0.0
	var spin := 0.0
	var _plate: _Plate
	func _init(caption := "", variant := "plate", roman := "") -> void:
		text = caption
		kind = variant
		numeral = roman
		focus_mode = Control.FOCUS_ALL
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		custom_minimum_size = Vector2(180, 54)
		add_theme_font_size_override("font_size", Brass.SIZE_BODY)
		var left := 54.0 if kind != "quiet" else 40.0
		if not numeral.is_empty(): left += 26.0
		for state in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
			var e := StyleBoxEmpty.new()
			e.content_margin_left = left
			e.content_margin_right = 28
			e.content_margin_top = 6
			e.content_margin_bottom = 8
			add_theme_stylebox_override(state, e)
		var ink := Brass.INK_DEEP if kind == "primary" else Brass.TEXT
		var lit := Brass.INK_DEEP if kind == "primary" else Brass.BRASS_HI
		add_theme_color_override("font_color", ink)
		add_theme_color_override("font_hover_color", lit)
		add_theme_color_override("font_focus_color", lit)
		add_theme_color_override("font_pressed_color", lit)
		add_theme_color_override("font_hover_pressed_color", lit)
		add_theme_color_override("font_disabled_color", Color(Brass.TEXT_MUTED, 0.45))
		_plate = _Plate.new()
		_plate.button = self
		_plate.show_behind_parent = true
		_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(_plate, false, Node.INTERNAL_MODE_FRONT)
		for s in [mouse_entered, mouse_exited, focus_entered, focus_exited, button_down, button_up]:
			s.connect(_wake)
		toggled.connect(func(_on: bool): _wake())
	func _ready() -> void:
		set_process(false)
	func _wake() -> void:
		set_process(true)
		_plate.queue_redraw()
	func hot() -> bool:
		return not disabled and (is_hovered() or has_focus())
	func _process(delta: float) -> void:
		hover = move_toward(hover, 1.0 if hot() else 0.0, delta * 6.0)
		if hot(): spin += delta * 1.8
		_plate.queue_redraw()
		if not hot() and hover <= 0.0: set_process(false)
	func draw_plate(ci: Control) -> void:
		var r := Rect2(Vector2.ZERO, size)
		var down := get_draw_mode() in [DRAW_PRESSED, DRAW_HOVER_PRESSED]
		var selected := toggle_mode and button_pressed
		var fade := 0.42 if disabled else 1.0
		var body := Brass.bevel(r.grow(-1), 10)
		if kind == "primary":
			var top := Brass.BRASS_HI.lerp(Color("fff0c8"), hover * 0.6)
			Brass.fill_gradient(ci, body, Color(top, fade), Color(Brass.BRASS_MID.lerp(Brass.BRASS, hover), fade))
			Brass.brass_stroke(ci, body, 1.5, fade)
			ci.draw_line(Vector2(12, 3), Vector2(size.x - 12, 3), Color(1, 1, 1, 0.35 * fade), 1.0, true)
		elif kind == "plate":
			var warm := Color("332c22")
			var top := Brass.INK_RAISED.lerp(warm, maxf(hover * 0.75, 1.0 if selected else 0.0))
			if down: top = Brass.INK_SUNK
			Brass.fill_gradient(ci, body, Color(top, 0.94 * fade), Color(Brass.INK_DEEP, 0.94 * fade))
			Brass.brass_stroke(ci, body, 1.5 if not selected else 2.0, (0.55 + 0.45 * maxf(hover, 1.0 if selected else 0.0)) * fade)
			ci.draw_line(Vector2(12, 4), Vector2(size.x - 12, 4), Color(Brass.BRASS_HI, (0.05 + 0.12 * hover) * fade), 1.0, true)
		else:
			var y := size.y - 6.0
			ci.draw_line(Vector2(38, y), Vector2(size.x - 14, y), Color(Brass.BRASS_LINE.lerp(Brass.BRASS_HI, hover), (0.6 + 0.4 * hover) * fade), 1.0 + hover, true)
		# Gear medallion on the left: idle gears rest, hovered gears turn.
		var c := Vector2(27.0 if kind != "quiet" else 18.0, size.y * 0.5 + (1.0 if down else 0.0))
		var gear_col := Brass.INK_DEEP if kind == "primary" else Brass.BRASS.lerp(Brass.BRASS_HI, hover)
		Brass.gear(ci, c, 10.0 + hover * 1.5, 9, spin, Color(gear_col, (0.75 + 0.25 * hover) * fade), 1.3, 3, kind != "primary")
		if selected: ci.draw_circle(c, 3.0, Brass.PATINA)
		if not numeral.is_empty():
			var f: Font = get_theme_font("font")
			var col := Brass.INK_DEEP if kind == "primary" else Brass.BRASS.lerp(Brass.BRASS_HI, hover)
			ci.draw_string(f, Vector2(c.x + 20, size.y * 0.5 + 7), numeral, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(col, fade))
		# Keyboard focus: corner brackets, distinct from the hover glow.
		if has_focus() and not disabled:
			var b := Brass.BRASS_HI if kind != "primary" else Brass.INK_DEEP
			var g := 3.0
			var l := 10.0
			for corner in [Vector2(g, g), Vector2(size.x - g, g), Vector2(size.x - g, size.y - g), Vector2(g, size.y - g)]:
				var sx := 1.0 if corner.x < size.x * 0.5 else -1.0
				var sy := 1.0 if corner.y < size.y * 0.5 else -1.0
				ci.draw_polyline(PackedVector2Array([corner + Vector2(0, sy * l), corner, corner + Vector2(sx * l, 0)]), b, 1.5, true)

## Lever switch for on/off settings.
class Lever extends Button:
	var knob := 0.0
	func _init() -> void:
		toggle_mode = true
		focus_mode = Control.FOCUS_ALL
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		custom_minimum_size = Vector2(92, 38)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		for state in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		toggled.connect(func(_on): set_process(true))
	func _ready() -> void:
		knob = 1.0 if button_pressed else 0.0
	func _process(delta: float) -> void:
		knob = move_toward(knob, 1.0 if button_pressed else 0.0, delta * 7.0)
		queue_redraw()
		if knob == (1.0 if button_pressed else 0.0): set_process(false)
	func _notification(what: int) -> void:
		if what in [NOTIFICATION_MOUSE_ENTER, NOTIFICATION_MOUSE_EXIT, NOTIFICATION_FOCUS_ENTER, NOTIFICATION_FOCUS_EXIT]: queue_redraw()
	func _draw() -> void:
		var r := Rect2(Vector2(2, 5), size - Vector2(4, 10))
		var track := Brass.bevel(r, r.size.y * 0.5 - 2)
		Brass.fill_gradient(self, track, Brass.INK_SUNK, Brass.INK_RAISED)
		if knob > 0.0:
			var lit := Rect2(r.position, Vector2(r.size.x * (0.35 + 0.65 * knob), r.size.y))
			draw_polygon(Brass.bevel(lit.grow(-3), lit.size.y * 0.5 - 4), PackedColorArray([Color(Brass.PATINA, 0.28 * knob)]))
		Brass.brass_stroke(self, track, 1.5, 1.0 if is_hovered() or has_focus() else 0.75)
		var f: Font = get_theme_font("font")
		draw_string(f, Vector2(r.position.x + 14, r.get_center().y + 6), "开", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(Brass.TEXT, knob))
		draw_string(f, Vector2(r.end.x - 30, r.get_center().y + 6), "关", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(Brass.TEXT_MUTED, 1.0 - knob))
		var kx := lerpf(r.position.x + r.size.y * 0.5, r.end.x - r.size.y * 0.5, knob)
		var c := Vector2(kx, r.get_center().y)
		draw_circle(c, r.size.y * 0.5 + 1, Brass.INK_DEEP)
		Brass.gear(self, c, r.size.y * 0.5 + 1, 10, knob * PI, Brass.BRASS_HI if has_focus() else Brass.BRASS, 1.5, 3, true)

## Horizontal slider drawn as a brass rail with a gear grabber.
class Dial extends HSlider:
	const GRAB := 30.0
	var _hover := false
	func _init(lo := 0.0, hi := 100.0, step_size := 1.0) -> void:
		min_value = lo
		max_value = hi
		step = step_size
		focus_mode = Control.FOCUS_ALL
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		custom_minimum_size = Vector2(280, 38)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var blank := ImageTexture.create_from_image(Image.create(int(GRAB), int(GRAB), false, Image.FORMAT_RGBA8))
		for icon in ["grabber", "grabber_highlight", "grabber_disabled", "tick"]: add_theme_icon_override(icon, blank)
		var groove := StyleBoxEmpty.new()
		groove.content_margin_top = 4
		groove.content_margin_bottom = 4
		add_theme_stylebox_override("slider", groove)
		add_theme_stylebox_override("grabber_area", StyleBoxEmpty.new())
		add_theme_stylebox_override("grabber_area_highlight", StyleBoxEmpty.new())
		add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		value_changed.connect(func(_v): queue_redraw())
	func _notification(what: int) -> void:
		if what == NOTIFICATION_MOUSE_ENTER: _hover = true
		elif what == NOTIFICATION_MOUSE_EXIT: _hover = false
		if what in [NOTIFICATION_MOUSE_ENTER, NOTIFICATION_MOUSE_EXIT, NOTIFICATION_FOCUS_ENTER, NOTIFICATION_FOCUS_EXIT, NOTIFICATION_RESIZED]: queue_redraw()
	func _draw() -> void:
		var ratio := 0.0 if max_value == min_value else (value - min_value) / (max_value - min_value)
		var y := size.y * 0.5
		var x0 := GRAB * 0.5
		var x1 := size.x - GRAB * 0.5
		var rail := Rect2(Vector2(x0, y - 4), Vector2(x1 - x0, 8))
		var groove := Brass.bevel(rail, 3)
		Brass.fill_gradient(self, groove, Brass.INK_SUNK, Brass.INK_RAISED)
		var gx := lerpf(x0, x1, ratio)
		if gx > x0 + 2:
			var lit := Brass.bevel(Rect2(rail.position + Vector2(1, 1), Vector2(gx - x0, 6)), 2)
			Brass.fill_gradient(self, lit, Brass.BRASS_HI, Brass.BRASS_MID)
		draw_polyline(Brass.closed(groove), Color(Brass.BRASS_LINE, 0.9), 1.0, true)
		for i in 11:
			var tx := lerpf(x0, x1, i / 10.0)
			draw_line(Vector2(tx, y + 8), Vector2(tx, y + (13.0 if i % 5 == 0 else 10.5)), Color(Brass.BRASS_LINE, 0.9), 1.0, true)
		var hot := has_focus() or _hover
		var c := Vector2(gx, y)
		draw_circle(c, 12, Brass.INK_DEEP)
		Brass.gear(self, c, 12.5, 12, ratio * TAU, Brass.BRASS_HI if hot else Brass.BRASS, 1.6, 4, true)
		draw_circle(c, 3.0, Brass.BRASS_HI)
