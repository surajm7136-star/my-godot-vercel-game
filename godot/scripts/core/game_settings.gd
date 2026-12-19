extends Node
## Autoload "GameSettings". Persistent player settings stored in user://settings.cfg.
## Applies graphics, frame cap, audio and render-scale options.
## Sensitivity values are read by the camera and touch widgets at runtime.

signal settings_changed

const SAVE_PATH := "user://settings.cfg"
const SECTION := "settings"

const DEFAULTS := {
	"graphics_quality": 1,      # 0 = Low (30 FPS cap), 1 = Medium, 2 = High
	"shadow_quality": 1,        # 0 = 1024 shadow map, 1 = 2048, 2 = 4096
	"resolution_scale": 1.0,    # 3D render scale, 0.5 to 1.0
	"camera_sensitivity": 1.0,  # mouse orbit multiplier
	"touch_sensitivity": 1.0,   # touch drag orbit multiplier
	"master_volume": 0.8,       # 0.0 to 1.0
	"invert_y": false,          # invert vertical camera orbit
}

const BOUNDS := {
	"graphics_quality": [0, 2],
	"shadow_quality": [0, 2],
	"resolution_scale": [0.5, 1.0],
	"camera_sensitivity": [0.2, 3.0],
	"touch_sensitivity": [0.2, 3.0],
	"master_volume": [0.0, 1.0],
}

const SHADOW_SIZES := [1024, 2048, 4096]

var _values: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_values = DEFAULTS.duplicate()
	_ensure_audio_buses()
	load_settings()
	apply_all()


## Clamps a value to its allowed range and converts it to the key's type.
## Static and pure, so it can be unit-tested without the autoload running.
static func sanitize_value(key: String, value):
	if not DEFAULTS.has(key):
		return null
	var default_value = DEFAULTS[key]
	if BOUNDS.has(key):
		var bounds: Array = BOUNDS[key]
		if typeof(default_value) == TYPE_INT:
			return clampi(int(value), int(bounds[0]), int(bounds[1]))
		return clampf(float(value), float(bounds[0]), float(bounds[1]))
	if typeof(default_value) == TYPE_BOOL:
		return bool(value)
	return value


func get_value(key: String):
	return _values.get(key, DEFAULTS.get(key))


func set_value(key: String, value) -> void:
	var clean = sanitize_value(key, value)
	if clean == null:
		return
	_values[key] = clean
	apply_all()
	settings_changed.emit()


## Pushes every setting to the engine. Safe to call repeatedly.
func apply_all() -> void:
	var quality: int = int(get_value("graphics_quality"))
	Engine.max_fps = 30 if quality == 0 else 60

	var shadow_index: int = int(get_value("shadow_quality"))
	RenderingServer.directional_shadow_atlas_set_size(SHADOW_SIZES[shadow_index], true)

	get_viewport().scaling_3d_scale = float(get_value("resolution_scale"))

	var master := AudioServer.get_bus_index("Master")
	var linear := maxf(float(get_value("master_volume")), 0.0001)
	AudioServer.set_bus_volume_db(master, linear_to_db(linear))


func save_settings() -> void:
	var cfg := ConfigFile.new()
	for key in _values:
		cfg.set_value(SECTION, key, _values[key])
	var err := cfg.save(SAVE_PATH)
	if err != OK:
		push_warning("GameSettings: could not save settings (error %d)." % err)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	for key in DEFAULTS:
		if cfg.has_section_key(SECTION, key):
			_values[key] = sanitize_value(key, cfg.get_value(SECTION, key))


## Creates the Music and SFX buses (routed to Master) if they do not exist yet.
func _ensure_audio_buses() -> void:
	for bus_name in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")
