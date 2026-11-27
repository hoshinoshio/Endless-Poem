extends Control
## Overlay screens as a stack. Only the top screen takes mouse and keyboard focus;
## the screen below gets its focus back when the top one closes.
## A screen may define `first_focus() -> Control` and `on_back() -> bool` (true = handled).
signal changed
var underlay: Control
var screens: Array[Control] = []
var _focus_memory: Array = []

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func push(screen: Control) -> Control:
	var owner_focus := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	_focus_memory.append(weakref(owner_focus) if owner_focus != null else null)
	var below := top()
	if below == null: below = underlay
	if below != null: _set_live(below, false)
	screens.append(screen)
	add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_focus_screen.call_deferred(screen)
	changed.emit()
	return screen

func pop() -> void:
	if screens.is_empty(): return
	var screen: Control = screens.pop_back()
	var memory = _focus_memory.pop_back()
	remove_child(screen)
	screen.queue_free()
	var live := top()
	if live == null: live = underlay
	if live != null: _set_live(live, true)
	var restore: Control = memory.get_ref() if memory != null else null
	if is_instance_valid(restore) and restore.is_visible_in_tree(): restore.grab_focus()
	elif live != null: _focus_screen(live)
	changed.emit()

func clear() -> void:
	while not screens.is_empty(): pop()

func top() -> Control:
	return screens.back() if not screens.is_empty() else null

func is_empty() -> bool:
	return screens.is_empty()

## Esc: let the top screen consume it first, otherwise close it.
func back() -> bool:
	var screen := top()
	if screen == null: return false
	if screen.has_method("on_back") and screen.on_back(): return true
	pop()
	return true

func _set_live(screen: Control, live: bool) -> void:
	if not is_instance_valid(screen): return
	screen.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED if live else Control.FOCUS_BEHAVIOR_DISABLED
	screen.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED if live else Control.MOUSE_BEHAVIOR_DISABLED

func _focus_screen(screen: Control) -> void:
	if not is_instance_valid(screen) or not screen.is_inside_tree(): return
	var target: Control = screen.first_focus() if screen.has_method("first_focus") else null
	if target == null: target = _first_focusable(screen)
	if target != null: target.grab_focus()

static func _first_focusable(node: Node) -> Control:
	for child in node.get_children():
		if child is Control and child.is_visible_in_tree():
			if child.focus_mode == Control.FOCUS_ALL and not (child is BaseButton and child.disabled): return child
			var found := _first_focusable(child)
			if found != null: return found
	return null
