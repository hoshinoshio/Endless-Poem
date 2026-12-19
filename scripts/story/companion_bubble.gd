extends Control

const Brass = preload("res://scripts/ui/brass/brass.gd")
const W = preload("res://scripts/ui/brass/brass_widgets.gd")
const FONT = preload("res://assets/fonts/SourceHanSansSC-Regular.otf")
var session
var speech: Label
var banner: Label
var notice: Label
var objective: PanelContainer
var objective_text: Label
var key_hint: Label
var key_hint_alpha := 0.0
var pending: Array = []
var speech_time := 0.0
var banner_time := 0.0
var notice_time := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	speech = _label(22, HORIZONTAL_ALIGNMENT_CENTER)
	banner = _label(32, HORIZONTAL_ALIGNMENT_CENTER)
	notice = _label(19, HORIZONTAL_ALIGNMENT_RIGHT)
	objective = W.Frame.new(Vector2(20, 8), 10)
	objective.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(objective)
	objective_text = Brass.label("", 19, Brass.BRASS_HI)
	objective_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	objective_text.mouse_filter = MOUSE_FILTER_IGNORE
	objective.add_child(objective_text)
	objective.hide()
	key_hint = _label(19, HORIZONTAL_ALIGNMENT_CENTER)
	key_hint.add_theme_color_override("font_color", Brass.BRASS_HI)

func _label(font_size: int, alignment: int) -> Label:
	var label := Label.new()
	label.horizontal_alignment = alignment
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_outline_color", Color("#160e17"))
	label.add_theme_constant_override("outline_size", 8)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	label.hide()
	return label

func speak(rows: Array, priority := false) -> void:
	if priority:
		pending.clear()
		speech_time = 0.0
	pending.append_array(rows)

func enter_area(title: String) -> void:
	banner.text = title
	banner_time = 3.0

func journal_update(value: String) -> void:
	notice.text = value
	notice_time = 4.0

func _process(delta: float) -> void:
	if not is_instance_valid(session.world): return
	var active: bool = session.mode in ["explore", "focus_cast"]
	if active:
		speech_time -= delta
		banner_time -= delta
		notice_time -= delta
		if speech_time <= 0.0 and not pending.is_empty():
			var row: Array = pending.pop_front()
			speech.text = "%s  ·  %s" % row
			speech_time = clampf(row[1].length() * 0.065, 2.0, 6.0)
	var player: Vector2 = get_global_transform().affine_inverse() * (session.world.get_global_transform_with_canvas() * session.world.player.position)
	var width := minf(size.x - 40, 590)
	speech.size.x = width
	speech.position = Vector2(clampf(player.x - width / 2, 20, size.x - width - 20), clampf(player.y - 270, 190, size.y - 420))
	banner.position = Vector2(size.x * 0.25, 92)
	banner.size.x = size.x * 0.5
	notice.position = Vector2(size.x * 0.56, 112)
	notice.size.x = size.x * 0.42
	speech.visible = active and speech_time > 0.0
	banner.visible = active and banner_time > 0.0
	notice.visible = active and notice_time > 0.0
	_update_exploration_hints(delta, player)
	queue_redraw()

func _update_exploration_hints(delta: float, feet: Vector2) -> void:
	var enabled: bool = Brass.settings().hints_enabled() and session.mode == "explore" and not session.suspended
	var available_width := size.x - 472.0 - 24.0
	objective.visible = enabled and available_width > 0.0 and banner_time <= 0.0 and notice_time <= 0.0 \
		and session.fork_guidance.narration_remaining <= 0.0
	if objective.visible:
		var goal: String = session.flow.objective_text()
		objective_text.text = goal
		var text_width := FONT.get_string_size(goal, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		var width := minf(available_width, ceilf(text_width) + 52.0)
		objective.size = Vector2(width, 0)
		objective.position = Vector2(clampf((size.x - width) * 0.5, 472.0, size.x - width - 24.0), 18.0)
	if not enabled:
		key_hint_alpha = 0.0
		key_hint.hide()
		return
	var prompt: String = session.flow.key_hint_text()
	if not prompt.is_empty(): key_hint.text = prompt
	key_hint_alpha = move_toward(key_hint_alpha, 0.0 if prompt.is_empty() else 1.0, delta * 3.5)
	key_hint.modulate.a = key_hint_alpha
	key_hint.visible = key_hint_alpha > 0.0
	key_hint.size.x = minf(400.0, size.x - 40.0)
	key_hint.position = Vector2(clampf(feet.x - key_hint.size.x * 0.5, 20.0, size.x - key_hint.size.x - 20.0), feet.y + 18.0)

func _draw() -> void:
	if session == null or session.mode != "focus_cast" or not is_instance_valid(session.hand): return
	var inverse := get_global_transform().affine_inverse()
	var card: Rect2 = inverse * session.hand.focus_card_rect()
	var target: Rect2 = inverse * session.world.story_props.screen_rect("pendulum_blades")
	var vertical := [0.0, size.y, clampf(target.position.y - 18, 0, size.y), clampf(target.end.y + 18, 0, size.y), clampf(card.position.y - 16, 0, size.y), clampf(card.end.y + 16, 0, size.y)]
	vertical.sort()
	for i in range(vertical.size() - 1):
		var top: float = vertical[i]
		var bottom: float = vertical[i + 1]
		var mid := (top + bottom) * 0.5
		var cuts := [Vector2(0, 0), Vector2(size.x, size.x)]
		for rect in [target.grow(18), card.grow(16)]:
			if mid >= rect.position.y and mid <= rect.end.y:
				cuts.append(Vector2(clampf(rect.position.x, 0, size.x), clampf(rect.end.x, 0, size.x)))
		cuts.sort_custom(func(a, b): return a.x < b.x)
		var edge := 0.0
		for cut: Vector2 in cuts:
			if cut.x > edge: draw_rect(Rect2(edge, top, cut.x - edge, bottom - top), Color(0.025, 0.018, 0.04, 0.67))
			edge = maxf(edge, cut.y)
	draw_rect(target.grow(10), Color("#f4c27a"), false, 2.0)
	draw_rect(card.grow(8), Color("#f4c27a"), false, 2.0)
	var guide_width := minf(size.x - 60.0, 780.0)
	var guide := Rect2((size.x - guide_width) * 0.5, 147, guide_width, 98)
	draw_style_box(Brass.box(Color("#241a23"), Color("#ba9262"), 8), guide)
	draw_string(FONT, guide.position + Vector2(20, 36), "聚焦教学 1/2   拖动【时间：静止】瞄准铜刃", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("#ffe0a6"))
	draw_string(FONT, guide.position + Vector2(20, 74), "拖牌慢放 · 按住扩大光圈 · 松手施放 · 右键 / Esc 取消", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color("#efddc8"))
