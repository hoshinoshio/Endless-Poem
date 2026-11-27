extends Node
## Player settings (autoload "Settings"). Saved to user://settings.cfg and applied on change.
signal changed(key: String)
const PATH := "user://settings.cfg"
const DEFAULTS := {
	"display/window_mode": "windowed",
	"display/ui_scale": 100,
	"display/vsync": true,
	"audio/master": 80,
	"audio/music": 80,
	"audio/sfx": 80,
	"gameplay/drag_slowmo": 5,
	"gameplay/hints": true,
}
const AUDIO_BUSES := {"audio/master": "Master", "audio/music": "Music", "audio/sfx": "SFX"}
var _values: Dictionary = DEFAULTS.duplicate()

func _init() -> void:
	var file := ConfigFile.new()
	if file.load(PATH) == OK:
		for key in DEFAULTS:
			var parts: PackedStringArray = key.split("/")
			var v = file.get_value(parts[0], parts[1], DEFAULTS[key])
			if typeof(v) == typeof(DEFAULTS[key]) or (typeof(v) in [TYPE_INT, TYPE_FLOAT] and typeof(DEFAULTS[key]) in [TYPE_INT, TYPE_FLOAT]):
				_values[key] = v

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_buses()
	for key in _values: _apply(key)

func value(key: String):
	return _values.get(key, DEFAULTS.get(key))

func set_value(key: String, v) -> void:
	if not DEFAULTS.has(key) or _values.get(key) == v: return
	_values[key] = v
	_apply(key)
	_save()
	changed.emit(key)

func reset(keys: Array) -> void:
	for key in keys: set_value(key, DEFAULTS[key])

func ui_scale() -> float:
	return clampf(float(value("display/ui_scale")) / 100.0, 0.8, 1.4)

## World time scale while a time card is being dragged.
func drag_time_scale() -> float:
	return clampf(float(value("gameplay/drag_slowmo")) / 100.0, 0.02, 0.3)

func hints_enabled() -> bool:
	return bool(value("gameplay/hints"))

func _apply(key: String) -> void:
	match key:
		"display/window_mode":
			if DisplayServer.get_name() == "headless": return
			var mode: int = {"windowed": DisplayServer.WINDOW_MODE_WINDOWED, "fullscreen": DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN, "borderless": DisplayServer.WINDOW_MODE_FULLSCREEN}.get(str(value(key)), DisplayServer.WINDOW_MODE_WINDOWED)
			if DisplayServer.window_get_mode() != mode: DisplayServer.window_set_mode(mode)
		"display/vsync":
			if DisplayServer.get_name() == "headless": return
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if bool(value(key)) else DisplayServer.VSYNC_DISABLED)
		_:
			if AUDIO_BUSES.has(key):
				var bus := AudioServer.get_bus_index(AUDIO_BUSES[key])
				if bus < 0: return
				var linear := clampf(float(value(key)) / 100.0, 0.0, 1.0)
				AudioServer.set_bus_mute(bus, linear <= 0.0)
				AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(linear, 0.0001)))

## Music and SFX buses route into Master so future players can pick a bus by name.
func _ensure_buses() -> void:
	for name in ["Music", "SFX"]:
		if AudioServer.get_bus_index(name) >= 0: continue
		AudioServer.add_bus()
		var index := AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, name)
		AudioServer.set_bus_send(index, "Master")

func _save() -> void:
	var file := ConfigFile.new()
	for key in _values:
		var parts: PackedStringArray = key.split("/")
		file.set_value(parts[0], parts[1], _values[key])
	file.save(PATH)
