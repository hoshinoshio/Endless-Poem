extends Control
## Approved A observatory. Covers the whole screen at any aspect; the star layer is
## authored on 1440 × 900 and mapped with the same cover transform as the painting.
const BACKGROUND_PATH = "res://assets/menu/menu_a_reference_background.png"
const FALLBACK_PATH = "res://assets/menu/night_terrace.png"
const DESIGN := Vector2(1440, 900)
const SkyGlints = preload("res://scripts/ui/menu_a_sky.gd")
var _elapsed := 0.0
var _terrace: TextureRect
var _sky
var _loaded_path := ""

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var base = ColorRect.new()
	base.color = Color("080f20")
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base)
	_terrace = TextureRect.new()
	_terrace.name = "NightTerrace"
	_terrace.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_terrace.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_terrace.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_terrace.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_loaded_path = BACKGROUND_PATH if ResourceLoader.exists(BACKGROUND_PATH) else FALLBACK_PATH
	if ResourceLoader.exists(_loaded_path): _terrace.texture = load(_loaded_path)
	add_child(_terrace)
	_sky = SkyGlints.new()
	_sky.size = DESIGN
	add_child(_sky)
	resized.connect(_layout)
	_layout()

func _layout() -> void:
	if not is_instance_valid(_sky): return
	var f := maxf(size.x / DESIGN.x, size.y / DESIGN.y)
	_sky.scale = Vector2(f, f)
	_sky.position = (size - DESIGN * f) * 0.5

func _process(delta: float) -> void:
	advance(delta)

func advance(delta: float) -> void:
	if delta <= 0.0: return
	_elapsed += delta
	if is_instance_valid(_sky):
		_sky.elapsed = _elapsed
		_sky.queue_redraw()

func presentation_state() -> Dictionary:
	return {"environment": "night_terrace", "art_direction": "A_gothic_observatory", "background_path": _loaded_path, "background_loaded": is_instance_valid(_terrace) and _terrace.texture != null, "elapsed": _elapsed, "floor_motion": Vector2.ZERO, "anomalies": [], "constellation_lines": [], "star_count": _sky.stars.size() if is_instance_valid(_sky) else 0}
