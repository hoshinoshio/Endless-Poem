extends Control
signal action_requested(action: String)
## Title screen. The painting covers the screen; the title and actions keep to the
## left edge, the portrait to the lower right, both scaled from a 1440 × 900 design.
const MenuEnvironment = preload("res://scripts/ui/menu_environment.gd")
const CelestialButton = preload("res://scripts/ui/menu_a_button.gd")
const Brass = preload("res://scripts/ui/brass/brass.gd")
const DESIGN := Vector2(1440, 900)
const ACTIONS := [["new", "新的探索"], ["continue", "继续探索"], ["authority", "显现权柄"], ["journal", "探索手札"], ["settings", "设置"], ["quit", "退出游戏"]]
const LIST_TOP := 388.0
const LIST_STEP := 76.0
var buttons: Dictionary = {}
var background: Control
var portrait_texture: TextureRect
var title_texture: TextureRect
var theme_mode = "A"
var _canvas: Control
var _portrait_canvas: Control
var _rail: _Rail
var _title_fallback: Label
var _entry_elapsed := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background = MenuEnvironment.new()
	background.name = "ArchitecturalBackground"
	add_child(background)
	_portrait_canvas = _design_canvas()
	_canvas = _design_canvas()
	portrait_texture = _texture(_asset("menu_a_reference_portrait.png", "moonli_prayer_v1.png"), Rect2(378, -23, 1235, 926), _portrait_canvas)
	# Soft shade so the silver lettering keeps its contrast on bright parts of the painting.
	_canvas.add_child(_Shade.new())
	title_texture = _texture(_asset("menu_a_reference_title.png", "title_logo_silver.png"), Rect2(55, 92, 535, 255), _canvas)
	var font := _title_font()
	_title_fallback = Label.new()
	_title_fallback.text = "未尽之诗"
	_title_fallback.position = Vector2(80, 147)
	_title_fallback.add_theme_font_override("font", font)
	_title_fallback.add_theme_font_size_override("font_size", 76)
	_title_fallback.add_theme_color_override("font_color", Color("e5edf6"))
	_title_fallback.visible = title_texture.texture == null
	_canvas.add_child(_title_fallback)
	_rail = _Rail.new()
	_rail.position = Vector2(30, LIST_TOP - 8)
	_rail.size = Vector2(12, LIST_STEP * (ACTIONS.size() - 1) + 74)
	_canvas.add_child(_rail)
	for i in range(ACTIONS.size()):
		var key: String = ACTIONS[i][0]
		var control = CelestialButton.new()
		control.name = key.capitalize() + "Button"
		control.featured = key == "new"
		control.text = ACTIONS[i][1]
		control.position = Vector2(58, LIST_TOP + i * LIST_STEP)
		control.size = Vector2(340, 62)
		control.alignment = HORIZONTAL_ALIGNMENT_LEFT
		control.add_theme_font_override("font", font)
		control.add_theme_font_size_override("font_size", 30)
		control.add_theme_color_override("font_color", Color("d4dceb"))
		control.add_theme_color_override("font_hover_color", Brass.BRASS_HI)
		control.add_theme_color_override("font_focus_color", Brass.BRASS_HI)
		control.add_theme_color_override("font_hover_pressed_color", Brass.BRASS_HI)
		control.add_theme_color_override("font_pressed_color", Color("f6e3b4"))
		control.add_theme_color_override("font_disabled_color", Color("66758b"))
		control.pressed.connect(func(): action_requested.emit(key))
		buttons[key] = control
		_canvas.add_child(control)
	resized.connect(_layout)
	_layout()

func _design_canvas() -> Control:
	var c := Control.new()
	c.size = DESIGN
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	return c

func _title_font() -> Font:
	var serif_names := PackedStringArray(["SimSun", "Songti SC", "Source Han Serif SC", "Noto Serif CJK SC"])
	var system_fonts := OS.get_system_fonts()
	for family in serif_names:
		if family in system_fonts:
			var serif := SystemFont.new()
			serif.font_names = serif_names
			serif.fallbacks = [Brass.FONT]
			return serif
	return Brass.FONT

## Keyboard entry point: the first available action.
func focus_default() -> void:
	for pair in ACTIONS:
		var b: Button = buttons[pair[0]]
		if not b.disabled:
			b.grab_focus()
			return

func _process(delta: float) -> void:
	_entry_elapsed = minf(_entry_elapsed + delta, 0.5)
	_canvas.modulate.a = lerpf(0.8, 1.0, smoothstep(0.0, 0.5, _entry_elapsed))
	var lit := -1
	for i in ACTIONS.size():
		if buttons[ACTIONS[i][0]].is_lit(): lit = i
	_rail.target = -1.0 if lit < 0 else 8.0 + lit * LIST_STEP + 28.0
	_rail.advance(delta)

func _asset(preferred: String, fallback: String) -> String:
	var path := "res://assets/menu/" + preferred
	return path if ResourceLoader.exists(path) else "res://assets/menu/" + fallback

func _texture(path: String, rect: Rect2, parent: Control) -> TextureRect:
	var node = TextureRect.new()
	node.position = rect.position
	node.size = rect.size
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(path): node.texture = load(path)
	parent.add_child(node)
	return node

func _layout() -> void:
	if not is_instance_valid(_canvas): return
	var factor = minf(size.x / DESIGN.x, size.y / DESIGN.y)
	var spare: Vector2 = size - DESIGN * factor
	# Wide screens: the menu moves toward the left edge, the portrait toward the right.
	_canvas.scale = Vector2.ONE * factor
	_canvas.position = Vector2(spare.x * 0.18, spare.y * 0.5)
	_portrait_canvas.scale = Vector2.ONE * factor
	_portrait_canvas.position = Vector2(spare.x * 0.82, spare.y)

func set_continue_available(available: bool) -> void:
	buttons["continue"].disabled = not available
	buttons["continue"].tooltip_text = "继续已保存的探索。战斗中退出时，从遭遇前的检查点恢复。" if available else "尚无正在进行的探索。请选择新的探索。"

func presentation_state() -> Dictionary:
	return {"theme": theme_mode, "portrait_fixed": true, "logical_size": DESIGN, "canvas_scale": _canvas.scale, "portrait_rect": portrait_texture.get_global_rect(), "background": background.presentation_state()}

## Left-side shade behind the title and actions.
class _Shade extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		position = Vector2(-400, 0)
		size = Vector2(1060, 900)
	func _draw() -> void:
		var pts := PackedVector2Array([Vector2(0, 0), Vector2(size.x, 0), Vector2(size.x, size.y), Vector2(0, size.y)])
		var dark := Color(0.02, 0.03, 0.07, 0.55)
		draw_polygon(pts, PackedColorArray([dark, Color(dark, 0.0), Color(dark, 0.0), dark]))

## Brass escapement rail: a slider rides to the hovered or focused action.
class _Rail extends Control:
	var target := -1.0
	var y := -1.0
	var alpha := 0.0
	var angle := 0.0
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func advance(delta: float) -> void:
		if target >= 0.0:
			y = target if y < 0.0 else lerpf(y, target, minf(1.0, delta * 12.0))
			angle += delta * 2.0
		alpha = move_toward(alpha, 1.0 if target >= 0.0 else 0.0, delta * 4.0)
		queue_redraw()
	func _draw() -> void:
		var x := size.x * 0.5
		draw_line(Vector2(x, 0), Vector2(x, size.y), Color(Brass.BRASS_LINE, 0.55), 1.0, true)
		for p in [0.0, size.y]: draw_circle(Vector2(x, p), 2.5, Color(Brass.BRASS, 0.7))
		if alpha <= 0.0 or y < 0.0: return
		var c := Vector2(x, y)
		draw_line(c - Vector2(0, 22), c + Vector2(0, 22), Color(Brass.BRASS_HI, 0.8 * alpha), 2.0, true)
		draw_circle(c, 6.0, Color(Brass.INK_DEEP, alpha))
		Brass.gear(self, c, 6.5, 8, angle, Color(Brass.BRASS_HI, alpha), 1.2, 0, true)
