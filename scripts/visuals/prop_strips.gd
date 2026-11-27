extends RefCounted
## Horizontal frame strips from assets/props_v2 (three.js renders, Krea-2 refined, palette-snapped).
## Every strip is native pixel art shown at DISPLAY_SCALE with nearest filtering.
const MANIFEST := "res://assets/props_v2/manifest.json"
const DISPLAY_SCALE := 3.0
static var _strips: Dictionary = {}
static var _textures: Dictionary = {}

static func _load() -> void:
	if not _strips.is_empty() or not FileAccess.file_exists(MANIFEST): return
	var data = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	if data is Dictionary: _strips = data.get("strips",{})

static func has(name: String) -> bool:
	_load()
	return _strips.has(name) and ResourceLoader.exists(str(_strips[name].path))

static func texture(name: String) -> Texture2D:
	if not has(name): return null
	if not _textures.has(name): _textures[name] = load(str(_strips[name].path))
	return _textures[name]

static func frame_count(name: String) -> int:
	return int(_strips[name].frames) if has(name) else 0

static func frame_size(name: String) -> Vector2:
	if not has(name): return Vector2.ZERO
	return Vector2(float(_strips[name].frame[0]),float(_strips[name].frame[1]))

static func region(name: String, index: int) -> Rect2:
	var size := frame_size(name)
	return Rect2(Vector2(size.x*posmod(index,maxi(1,frame_count(name))),0),size)

## Draws one frame on `canvas` with `anchor` (0..1 of the frame) placed at `at`.
static func draw(canvas: CanvasItem, name: String, index: int, at: Vector2, anchor := Vector2(0.5,1.0), modulate := Color.WHITE, scale := DISPLAY_SCALE) -> void:
	var tex := texture(name)
	if tex == null: return
	var size := frame_size(name)*scale
	canvas.draw_texture_rect_region(tex,Rect2(at-size*anchor,size),region(name,index),modulate)
