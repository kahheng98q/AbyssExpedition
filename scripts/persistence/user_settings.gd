class_name UserSettings
extends RefCounted

const LIVE_PATH := "user://settings.json"
const TEST_PATH := "user://tests/user_settings.json"
const DISPLAY_MODES := ["windowed_1x", "windowed_2x", "windowed_3x", "fullscreen"]
const DISPLAY_LABELS := {
	"windowed_1x": "1x  (640x360)",
	"windowed_2x": "2x  (1280x720)",
	"windowed_3x": "3x  (1920x1080)",
	"fullscreen": "Fullscreen",
}
const DISPLAY_SIZES := {
	"windowed_1x": Vector2i(640, 360),
	"windowed_2x": Vector2i(1280, 720),
	"windowed_3x": Vector2i(1920, 1080),
}

static var _state: Dictionary = {}
static var _loaded_path: String = ""

static func defaults() -> Dictionary:
	return {
		"master_volume": 1.0,
		"music_volume": 0.70,
		"sfx_volume": 1.0,
		"muted": false,
		"display_mode": "windowed_2x",
		"show_damage_numbers": true,
		"show_offscreen_pointers": true,
		"show_milestone_banners": true,
		"show_dash_indicator": true,
	}

static func storage_path(path_override: String = "") -> String:
	if not path_override.is_empty(): return path_override
	return TEST_PATH if ProfileStore.test_mode else LIVE_PATH

static func sanitize(raw: Dictionary) -> Dictionary:
	var out: Dictionary = defaults()
	if raw.is_empty(): return out
	for key in ["master_volume", "music_volume", "sfx_volume"]:
		if raw.has(key) and (raw[key] is float or raw[key] is int):
			var v: float = float(raw[key])
			if is_finite(v): out[key] = clampf(v, 0.0, 1.0)
	for key in ["muted", "show_damage_numbers", "show_offscreen_pointers", "show_milestone_banners", "show_dash_indicator"]:
		if raw.has(key) and raw[key] is bool:
			out[key] = raw[key]
	if raw.has("display_mode") and raw["display_mode"] is String and String(raw["display_mode"]) in DISPLAY_MODES:
		out["display_mode"] = String(raw["display_mode"])
	return out

static func current() -> Dictionary:
	if _state.is_empty():
		_state = defaults()
	return _state

static func flag(key: String, fallback: bool = true) -> bool:
	return bool(current().get(key, fallback))

static func volume(key: String, fallback: float = 1.0) -> float:
	return clampf(float(current().get(key, fallback)), 0.0, 1.0)

static func load_settings(path_override: String = "") -> Dictionary:
	var path: String = storage_path(path_override)
	_loaded_path = path
	_state = defaults()
	if FileAccess.file_exists(path):
		var file := FileAccess.open(path, FileAccess.READ)
		if file != null:
			var text: String = file.get_as_text()
			file.close()
			var parsed = JSON.parse_string(text)
			if parsed is Dictionary:
				_state = sanitize(parsed)
	return _state.duplicate(true)

static func save_settings(data: Dictionary = {}, path_override: String = "") -> bool:
	var path: String = storage_path(path_override)
	if not data.is_empty():
		_state = sanitize(data)
	else:
		_state = sanitize(current())
	_loaded_path = path
	var dir_path: String = path.get_base_dir()
	if not dir_path.is_empty():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir_path))
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null: return false
	file.store_string(JSON.stringify(_state, "\t"))
	file.flush()
	file.close()
	return true

static func set_value(key: String, value, persist: bool = true, path_override: String = "") -> Dictionary:
	var updated: Dictionary = current().duplicate(true)
	updated[key] = value
	_state = sanitize(updated)
	if persist:
		save_settings(_state, path_override)
	return _state.duplicate(true)

static func reset_defaults(persist: bool = true, path_override: String = "") -> Dictionary:
	_state = defaults()
	if persist:
		save_settings(_state, path_override)
	return _state.duplicate(true)

static func _linear_to_bus_db(linear: float) -> float:
	var clamped: float = clampf(linear, 0.0, 1.0)
	if clamped <= 0.001: return -80.0
	return clampf(linear_to_db(clamped), -80.0, 0.0)

static func apply_audio() -> void:
	var s: Dictionary = current()
	var master_idx: int = AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		AudioServer.set_bus_volume_db(master_idx, _linear_to_bus_db(float(s.master_volume)))
		# Mute strictly on Master so CombatSFX / ChoiceSFX remain unmuted for CombatAudioDefinition.validate().
		AudioServer.set_bus_mute(master_idx, bool(s.muted))
	var music_idx: int = AudioServer.get_bus_index("Music")
	if music_idx >= 0:
		AudioServer.set_bus_volume_db(music_idx, _linear_to_bus_db(float(s.music_volume)))
		AudioServer.set_bus_mute(music_idx, false)
	var sfx_db: float = _linear_to_bus_db(float(s.sfx_volume))
	for bus_name in ["CombatSFX", "ChoiceSFX"]:
		var idx: int = AudioServer.get_bus_index(bus_name)
		if idx >= 0:
			AudioServer.set_bus_volume_db(idx, sfx_db)

static func apply_display(window: Window, allow_in_test: bool = false) -> void:
	if window == null or DisplayServer.get_name() == "headless": return
	if ProfileStore.test_mode and not allow_in_test: return
	var mode: String = String(current().get("display_mode", "windowed_2x"))
	if mode == "fullscreen":
		if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		var target_size: Vector2i = DISPLAY_SIZES.get(mode, Vector2i(1280, 720))
		if DisplayServer.window_get_size() != target_size:
			DisplayServer.window_set_size(target_size)
			var screen_rect: Rect2i = DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
			if screen_rect.size.x >= target_size.x and screen_rect.size.y >= target_size.y:
				var centered: Vector2i = screen_rect.position + (screen_rect.size - target_size) / 2
				DisplayServer.window_set_position(centered)
