extends Control
## Contextual wayfinding only; the world remains responsible for route selection.
const NARRATION := "石廊在这里分开了。按 W 进入内侧高路，按 S 走下路。也可以直接跳跃，落到脚下最高的可达石廊。"
const FONT = preload("res://assets/fonts/SourceHanSansSC-Regular.otf")
const Brass = preload("res://scripts/ui/brass/brass.gd")
var hint: Panel
var up_text: Label
var down_text: Label
var narration: Panel
var narration_text: Label
var narration_remaining := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hint = _panel(Vector2(190,86))
	up_text = _label("",Vector2(13,8),Vector2(164,31),hint,20)
	down_text = _label("",Vector2(13,46),Vector2(164,31),hint,20)
	narration = _panel(Vector2(880,122))
	narration.position = Vector2(280,50)
	narration_text = _label(NARRATION,Vector2(24,17),Vector2(832,90),narration,22)
	narration_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	narration_text.add_theme_constant_override("line_spacing",7)
	hint.hide()
	narration.hide()

func _panel(dimensions: Vector2) -> Panel:
	var node := Panel.new()
	node.size = dimensions
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := Brass.box(Color(Brass.INK, 0.9), Brass.BRASS, 3)
	box.shadow_color = Color(0, 0, 0, 0.35)
	box.shadow_size = 6
	node.add_theme_stylebox_override("panel",box)
	add_child(node)
	return node

func _label(text: String, origin: Vector2, dimensions: Vector2, parent: Control, font_size: int) -> Label:
	var node := Label.new()
	node.text = text
	node.position = origin
	node.size = dimensions
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_theme_font_override("font",FONT)
	node.add_theme_font_size_override("font_size",font_size)
	node.add_theme_color_override("font_color",Brass.TEXT)
	parent.add_child(node)
	return node

func begin_narration() -> void:
	narration_remaining = 12.0
	narration.modulate.a = 0.0
	narration.show()

func advance(delta: float, context: Dictionary, screen_position: Vector2, active: bool) -> void:
	visible = active
	if not active: return
	hint.visible = bool(context.get("visible",false)) and Brass.settings().hints_enabled()
	narration.position = Vector2((size.x - narration.size.x) * 0.5, 40)
	if hint.visible:
		hint.position = Vector2(clampf(screen_position.x+55,20,size.x-hint.size.x-20),clampf(screen_position.y-255,200,size.y-320))
		up_text.text = "W  " + str(context.up_label)
		down_text.text = "S  " + str(context.down_label)
		up_text.visible = not str(context.get("up_label","上行")).is_empty()
		down_text.visible = not str(context.get("down_label","下行")).is_empty()
	if narration_remaining > 0.0:
		narration_remaining = maxf(0.0,narration_remaining-delta)
		narration.modulate.a = minf(clampf((12.0-narration_remaining)/0.45,0,1),clampf(narration_remaining/0.7,0,1))
		narration.visible = narration_remaining > 0.0

func presentation_state() -> Dictionary:
	return {"visible":visible,"hint_visible":hint.visible and visible,"narration_visible":narration.visible and visible,"narration":narration_text.text,"remaining":narration_remaining,"up":up_text.text,"down":down_text.text}
