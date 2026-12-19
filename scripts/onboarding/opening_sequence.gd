extends Control

const Chime = preload("res://scripts/story/chapter1_chime.gd")
signal accepted
const FONT = preload("res://assets/fonts/SourceHanSansSC-Regular.otf")
const Data = preload("res://scripts/story/chapter1_story_data.gd")
const FIRST = Data.INTRO.first
const SECOND = Data.INTRO.second
const SURVIVOR = Data.INTRO.survivor
const QUESTION = Data.INTRO.question
var allow_skip := false
var refusal_count := 0
var _skip_hold := 0.0
var _transition := 0.0
var _third_at := 0.0
var _sky: Control

class IntroSky extends Control:
	var sequence: Control
	func _draw() -> void:
		for i in 12:
			var a := Vector2(size.x*(0.05 + (i%6)*0.16), size.y*(0.16 + (i/6.0)*0.059))
			var b := a + Vector2(160+27*(i%4), sin(i*2.0)*180)
			var off := clampf((sequence._time-0.6-i*0.49)*2.0,0,1)
			var ink := Color(0.33,0.46,0.65,0.26).lerp(Color(0.55,0.13,0.14,0.62),sin(off*PI))
			ink.a *= 1.0-off
			draw_dashed_line(a,b,ink,1.0,7.0)
			draw_circle(a,2.0,ink)
		var center := size*0.5
		var amount: float = sequence._transition
		if amount > 0:
			var extent := size.x * 0.52 * smoothstep(0.0,0.65,amount)
			draw_line(center-Vector2(extent,0),center+Vector2(extent,0),Color("#edbc6b"),6)
			for i in range(-24,25):
				var x := float(i)*extent/24
				draw_line(center+Vector2(x,-12),center+Vector2(x,12),Color("#ffdf9a"),2)
			draw_rect(Rect2(Vector2.ZERO,size),Color(1,0.95,0.82,smoothstep(0.44,1.0,amount)))
		elif sequence._time >= 5:
			draw_circle(center,3.0,Color(1.0,0.7,0.26,0.7))
var buttons: Dictionary = {}
var _canvas: Control
var _first: Label
var _second: Label
var _survivor: Label
var _question: Label
var _refusal: Label
var _pieces: Array = []
var _time = 0.0
var _phase = "awakening"
var _lock_until = 0.0
var _accepted = false
var _chime := Chime.new()
var _opening_tick := false

func _ready() -> void:
	add_child(_chime)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var black = ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(black)
	_canvas = Control.new()
	_canvas.size = Vector2(1440, 900)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_canvas)
	_sky = IntroSky.new()
	_sky.sequence = self
	_sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_sky)
	_sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if allow_skip: _label("长按空格 / 左键跳过", 795, 21)
	_first = _label(FIRST, 340, 45)
	_second = _label(SECOND, 435, 45)
	_survivor = _label(SURVIVOR, 407, 38)
	_question = _label(QUESTION, 340, 44)
	_refusal = _label("", 335, 35)
	_refusal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_button("yes", "是，带我去看看", Rect2(414, 480, 300, 65), _accept)
	_button("no", "否", Rect2(755, 480, 200, 65), _show_refusal)
	_button("accept_refusal", "好吧，看来我也没得选", Rect2(350, 480, 350, 65), _accept)
	_button("refuse_again", "但是，我拒绝", Rect2(740, 480, 350, 65), _refuse_again)
	resized.connect(_layout)
	_layout()
	_update_presentation()

func _label(text: String, y: float, font_size: int) -> Label:
	var label = Label.new()
	label.text = text
	label.position = Vector2(100, y)
	label.size = Vector2(1240, 80)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color("e3e8ef"))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(label)
	return label

func _button(key: String, text: String, rect: Rect2, callback: Callable) -> void:
	var button = Button.new()
	button.text = text
	button.position = rect.position
	button.size = rect.size
	button.add_theme_font_override("font", FONT)
	button.add_theme_font_size_override("font_size", 26)
	button.add_theme_color_override("font_color", Color("dae3ef"))
	for mode in ["normal", "hover", "pressed", "focus", "disabled"]:
		var style = StyleBoxFlat.new()
		style.bg_color = Color(0.2, 0.25, 0.32, 0.13 if mode in ["hover", "focus"] else 0.0)
		style.border_width_bottom = 1
		style.border_color = Color(0.8, 0.86, 0.95, 0.7 if mode in ["hover", "focus"] else 0.27)
		button.add_theme_stylebox_override(mode, style)
	button.pressed.connect(func():
		if button.visible and not button.disabled and _time >= _lock_until and not _accepted:
			callback.call())
	_canvas.add_child(button)
	buttons[key] = button

func _layout() -> void:
	if not is_instance_valid(_canvas): return
	var factor = minf(size.x / 1440.0, size.y / 900.0)
	_canvas.scale = Vector2.ONE * factor
	_canvas.position = (size - Vector2(1440, 900) * factor) * 0.5

func _process(delta: float) -> void:
	if allow_skip and not _accepted and (Input.is_physical_key_pressed(KEY_SPACE) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)):
		_skip_hold += delta
		if _skip_hold >= 0.95: _accept(true)
	else:
		_skip_hold = 0.0
	advance(delta)

func advance(delta: float) -> void:
	if delta <= 0.0: return
	if _accepted:
		if _transition >= 1.0: return
		_transition = minf(1.0, _transition + delta / 0.82)
		_sky.queue_redraw()
		if _transition >= 1.0: accepted.emit()
		return
	_sky.queue_redraw()
	_time += delta
	if not _opening_tick and _phase == "awakening" and _time >= 0.24 and _skip_hold == 0.0:
		_opening_tick = true
		_chime.play_note(118.0, 0.32, 0.19)
	if _phase not in ["question", "refusal"]:
		if _time >= 12.5:
			_phase = "question"
			_lock_until = _time + 0.35
		elif _time >= 7.0: _phase = "survivor"
		elif _time >= 5.0:
			_phase = "fracture"
			if _pieces.is_empty():
				_fracture_text(FIRST, 340)
				_fracture_text(SECOND, 435)
		elif _time >= 2.2: _phase = "collapse"
	_update_presentation()

func _fracture_text(text: String, y: float, center := 720.0, scale := 1.0, group := "intro") -> void:
	var glyph_width := 45.0 * scale
	var slice_height := 20.0 * scale
	var left := center - text.length() * glyph_width * 0.5
	for index in range(text.length()):
		for slice in range(3):
			var clip = Control.new()
			clip.clip_contents = true
			clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			clip.size = Vector2(glyph_width, slice_height)
			var origin = Vector2(left + index * glyph_width, y + 11 + slice * slice_height)
			clip.position = origin
			var glyph = Label.new()
			glyph.text = text[index]
			glyph.position = Vector2(0, -slice * slice_height)
			glyph.add_theme_font_override("font", FONT)
			glyph.add_theme_font_size_override("font_size", roundi(glyph_width))
			glyph.add_theme_color_override("font_color", Color("e3e8ef"))
			clip.add_child(glyph)
			_canvas.add_child(clip)
			_pieces.append({"node": clip, "origin": origin, "index": index, "slice": slice, "group": group})

func _update_presentation() -> void:
	_first.visible = _phase in ["awakening", "collapse"]
	_second.visible = _phase == "collapse"
	_first.modulate.a = clampf(_time / 1.3, 0, 1)
	_second.modulate.a = clampf((_time - 2.2) / 1.3, 0, 1)
	for piece in _pieces:
		var node: Control = piece.node
		var is_refusal: bool = piece.group == "refusal"
		var start := _third_at + 0.48 if is_refusal else 5.0
		var progress := clampf((_time - start) / (0.47 if is_refusal else 2.0), 0, 1)
		node.visible = (_phase == "refusal" and _time >= start and progress < 1.0) if is_refusal else _phase == "fracture"
		var direction = -1.0 if (piece.index + piece.slice) % 2 == 0 else 1.0
		node.position = piece.origin + Vector2(direction * progress * (22 + piece.slice * 24), progress * progress * (35 + piece.index * 7))
		node.scale.x = 1.0 + direction * progress * 0.28
		node.modulate.a = 1.0 - progress
	_survivor.visible = _phase == "survivor"
	_survivor.modulate.a = minf(clampf((_time - 7.0) / 1.2, 0, 1), clampf((12.5 - _time) / 1.3, 0, 1))
	_question.visible = _phase == "question"
	_question.modulate.a = clampf((_time - 12.5) / 1.1, 0, 1)
	_refusal.visible = _phase == "refusal"
	buttons.yes.visible = _phase == "question"
	buttons.no.visible = _phase == "question"
	buttons.accept_refusal.visible = _phase == "refusal"
	var third_animation := refusal_count == 3 and _time < _third_at + 0.95
	_refusal.text = Data.INTRO.refusals[3 if refusal_count == 3 and not third_animation else maxi(0, refusal_count - 1)]
	buttons.refuse_again.visible = _phase == "refusal" and (refusal_count < 3 or (third_animation and _time < _third_at + 0.48))
	buttons.refuse_again.modulate.a = clampf((_third_at + 0.95 - _time) / 0.55, 0, 1) if third_animation else 1.0
	buttons.accept_refusal.text = "好吧，那就走吧" if refusal_count == 3 and not third_animation else "好吧，看来我也没得选"
	buttons.accept_refusal.position.x = 545 if refusal_count >= 3 and not third_animation else 350
	for button in buttons.values():
		button.disabled = _accepted or _time < _lock_until

func _show_refusal() -> void:
	_phase = "refusal"
	_refuse_again()

func _refuse_again() -> void:
	if refusal_count >= 3: return
	refusal_count += 1
	if refusal_count == 3:
		_third_at = _time
		_chime.play_note(630.0, 0.48, 0.18)
		_fracture_text(buttons.refuse_again.text, 485.0, 915.0, 26.0 / 45.0, "refusal")
	_lock_until = _time + (0.95 if refusal_count == 3 else 0.35)
	_update_presentation()

func _accept(skipped := false) -> void:
	if _accepted: return
	if skipped: _chime.stop()
	else: _chime.play_note(82.4, 0.82, 0.38)
	_accepted = true
	_phase = "accepted"
	_update_presentation()
	_transition = 0.001

func presentation_state() -> Dictionary:
	var visible_buttons: Array = []
	for key in buttons:
		if buttons[key].visible: visible_buttons.append(key)
	return {"phase": _phase, "elapsed": _time, "refusal_count": refusal_count, "accepted": _accepted, "visible_buttons": visible_buttons, "fragment_count": _pieces.size(), "texts": [FIRST, SECOND, SURVIVOR, QUESTION], "interaction_locked": _time < _lock_until}
