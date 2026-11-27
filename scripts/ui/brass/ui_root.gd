extends Control
## Root for a UI layer. Fills the viewport and applies the player's UI scale to the
## UI only; the world underneath keeps its own camera scale.
## Keeps at least MIN_AREA logical units so large scales never push panels off screen.
const MIN_AREA := Vector2(1240, 780)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	get_viewport().size_changed.connect(fit)
	var settings := get_node_or_null("/root/Settings")
	if settings != null: settings.changed.connect(func(key: String): if key == "display/ui_scale": fit())
	fit()

func ui_factor() -> float:
	var settings := get_node_or_null("/root/Settings")
	var wanted: float = settings.ui_scale() if settings != null else 1.0
	var area := get_viewport_rect().size
	return minf(wanted, maxf(1.0, minf(area.x / MIN_AREA.x, area.y / MIN_AREA.y))) if wanted > 1.0 else wanted

func fit() -> void:
	var s := ui_factor()
	position = Vector2.ZERO
	scale = Vector2(s, s)
	size = get_viewport_rect().size / s
