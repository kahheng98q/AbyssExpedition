class_name RunRecords
extends RefCounted

const LIVE_PATH := "user://records.json"
const TEST_PATH := "user://tests/run_records.json"

static var _cache: Dictionary = {}
static var _loaded_path: String = ""

static func empty() -> Dictionary:
	return {
		"total_runs": 0,
		"victories": 0,
		"best_victory_ticks": -1,
		"best_kills": 0,
		"best_level": 0,
		"cleared_heroes": [],
		"per_hero": {},
	}

static func storage_path(path_override: String = "") -> String:
	if not path_override.is_empty(): return path_override
	return TEST_PATH if ProfileStore.test_mode else LIVE_PATH

static func sanitize(raw: Dictionary) -> Dictionary:
	var out: Dictionary = empty()
	if raw.is_empty(): return out
	out["total_runs"] = maxi(0, int(raw.get("total_runs", 0)))
	out["victories"] = maxi(0, int(raw.get("victories", 0)))
	var bvt: int = int(raw.get("best_victory_ticks", -1))
	out["best_victory_ticks"] = bvt if bvt >= 0 else -1
	out["best_kills"] = maxi(0, int(raw.get("best_kills", 0)))
	out["best_level"] = maxi(0, int(raw.get("best_level", 0)))
	var cleared: Array = []
	if raw.get("cleared_heroes") is Array:
		for item in raw.cleared_heroes:
			var hid := String(item)
			if not hid.is_empty() and not cleared.has(hid):
				cleared.append(hid)
	cleared.sort()
	out["cleared_heroes"] = cleared
	var per_hero: Dictionary = {}
	if raw.get("per_hero") is Dictionary:
		for key in raw.per_hero:
			var entry = raw.per_hero[key]
			if entry is Dictionary:
				var bt: int = int(entry.get("best_ticks", -1))
				per_hero[String(key)] = {
					"runs": maxi(0, int(entry.get("runs", 0))),
					"clears": maxi(0, int(entry.get("clears", 0))),
					"best_ticks": bt if bt >= 0 else -1,
					"best_kills": maxi(0, int(entry.get("best_kills", 0))),
				}
	out["per_hero"] = per_hero
	return out

static func load_records(path_override: String = "") -> Dictionary:
	var path: String = storage_path(path_override)
	_loaded_path = path
	_cache = empty()
	if FileAccess.file_exists(path):
		var file := FileAccess.open(path, FileAccess.READ)
		if file != null:
			var text: String = file.get_as_text()
			file.close()
			var parsed = JSON.parse_string(text)
			if parsed is Dictionary:
				_cache = sanitize(parsed)
	return _cache.duplicate(true)

static func save_records(data: Dictionary = {}, path_override: String = "") -> bool:
	var path: String = storage_path(path_override)
	if not data.is_empty():
		_cache = sanitize(data)
	elif _cache.is_empty():
		_cache = empty()
	_loaded_path = path
	var dir_path: String = path.get_base_dir()
	if not dir_path.is_empty():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir_path))
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null: return false
	file.store_string(JSON.stringify(_cache, "\t"))
	file.flush()
	file.close()
	return true

static func current(path_override: String = "") -> Dictionary:
	var path: String = storage_path(path_override)
	if _cache.is_empty() or _loaded_path != path:
		return load_records(path_override)
	return _cache.duplicate(true)

static func reset(path_override: String = "", persist: bool = true) -> Dictionary:
	_cache = empty()
	_loaded_path = storage_path(path_override)
	if persist: save_records(_cache, path_override)
	return _cache.duplicate(true)

static func record_run(summary: Dictionary, path_override: String = "") -> Dictionary:
	var flags := {"new_best_time": false, "new_best_kills": false, "first_hero_clear": false}
	var outcome: String = String(summary.get("outcome", ""))
	if outcome != "victory" and outcome != "defeat":
		return flags
	var rec: Dictionary = current(path_override)
	var hero_id: String = String(summary.get("hero", "")).to_lower()
	var ticks: int = maxi(0, int(summary.get("ticks", 0)))
	var kills: int = maxi(0, int(summary.get("kills", 0)))
	var level: int = maxi(1, int(summary.get("level", 1)))
	rec["total_runs"] = int(rec.total_runs) + 1
	if kills > int(rec.best_kills):
		if int(rec.best_kills) > 0:
			flags["new_best_kills"] = true
		rec["best_kills"] = kills
	if level > int(rec.best_level):
		rec["best_level"] = level
	var per_hero: Dictionary = rec.per_hero
	var hero_entry: Dictionary = per_hero.get(hero_id, {"runs": 0, "clears": 0, "best_ticks": -1, "best_kills": 0})
	hero_entry["runs"] = int(hero_entry.get("runs", 0)) + 1
	if kills > int(hero_entry.get("best_kills", 0)):
		hero_entry["best_kills"] = kills
	if outcome == "victory":
		rec["victories"] = int(rec.victories) + 1
		var prev_best: int = int(rec.best_victory_ticks)
		if prev_best < 0 or ticks < prev_best:
			if prev_best >= 0:
				flags["new_best_time"] = true
			rec["best_victory_ticks"] = ticks
		if not hero_id.is_empty():
			var cleared: Array = rec.cleared_heroes
			if not cleared.has(hero_id):
				cleared.append(hero_id)
				cleared.sort()
				flags["first_hero_clear"] = true
			hero_entry["clears"] = int(hero_entry.get("clears", 0)) + 1
			var prev_hero_best: int = int(hero_entry.get("best_ticks", -1))
			if prev_hero_best < 0 or ticks < prev_hero_best:
				hero_entry["best_ticks"] = ticks
	if not hero_id.is_empty():
		per_hero[hero_id] = hero_entry
	save_records(rec, path_override)
	return flags

static func hero_record(hero_id: String, path_override: String = "") -> Dictionary:
	var rec: Dictionary = current(path_override)
	var per_hero: Dictionary = rec.get("per_hero", {})
	return per_hero.get(hero_id.to_lower(), {"runs": 0, "clears": 0, "best_ticks": -1, "best_kills": 0})

static func format_ticks(ticks: int) -> String:
	if ticks < 0: return "--:--"
	var seconds: int = ticks / 60
	return "%02d:%02d" % [seconds / 60, seconds % 60]

static func summary_line(total_heroes: int = 7, path_override: String = "") -> String:
	var rec: Dictionary = current(path_override)
	if int(rec.get("total_runs", 0)) <= 0:
		return "No expeditions recorded yet"
	var parts: PackedStringArray = []
	var bvt: int = int(rec.get("best_victory_ticks", -1))
	if bvt >= 0:
		parts.append("Best %s" % format_ticks(bvt))
	parts.append("Max %d kills" % int(rec.get("best_kills", 0)))
	var clears: int = rec.get("cleared_heroes", []).size()
	parts.append("%d/%d cleared" % [clears, total_heroes])
	return "  ·  ".join(parts)
