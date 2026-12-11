extends RefCounted
## Lightweight persistent progress tracker for Dragon Warrior (Web IndexedDB / Desktop user://).

const SAVE_PATH := "user://dragon_warrior_progress.json"

static var _loaded := false
static var _data: Dictionary = {}


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	_data = {
		"cleared": {"maze": {}, "dm": {}, "doom": {}},
		"last": {},
	}
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) == TYPE_DICTIONARY:
		var cl = parsed.get("cleared", {})
		if typeof(cl) == TYPE_DICTIONARY:
			for m in ["maze", "dm", "doom"]:
				if typeof(cl.get(m, null)) == TYPE_DICTIONARY:
					_data["cleared"][m] = cl[m]
		var last = parsed.get("last", {})
		if typeof(last) == TYPE_DICTIONARY:
			_data["last"] = last


static func _save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(_data))
	f.close()


static func record_clear(mode: String, level_id: int, time_sec: float = -1.0) -> void:
	_ensure_loaded()
	if not _data["cleared"].has(mode):
		_data["cleared"][mode] = {}
	var key := str(level_id)
	var cur: Dictionary = _data["cleared"][mode].get(key, {})
	if typeof(cur) != TYPE_DICTIONARY:
		cur = {}
	cur["cleared"] = true
	if time_sec >= 0.0:
		var prev := float(cur.get("best_time", -1.0))
		if prev < 0.0 or time_sec < prev:
			cur["best_time"] = snappedf(time_sec, 0.1)
	_data["cleared"][mode][key] = cur
	_save()


static func is_cleared(mode: String, level_id: int) -> bool:
	_ensure_loaded()
	var bucket = _data["cleared"].get(mode, {})
	if typeof(bucket) != TYPE_DICTIONARY:
		return false
	var rec = bucket.get(str(level_id), null)
	return typeof(rec) == TYPE_DICTIONARY and bool(rec.get("cleared", false))


static func get_best_time(mode: String, level_id: int) -> float:
	_ensure_loaded()
	var bucket = _data["cleared"].get(mode, {})
	if typeof(bucket) != TYPE_DICTIONARY:
		return -1.0
	var rec = bucket.get(str(level_id), null)
	if typeof(rec) != TYPE_DICTIONARY:
		return -1.0
	return float(rec.get("best_time", -1.0))


static func count_cleared(mode: String, level_ids: Array) -> int:
	_ensure_loaded()
	var n := 0
	for id in level_ids:
		if is_cleared(mode, int(id)):
			n += 1
	return n


static func set_last_played(mode: String, level_id: int, difficulty: String = "normal") -> void:
	_ensure_loaded()
	_data["last"] = {
		"mode": mode,
		"level_id": level_id,
		"difficulty": difficulty,
	}
	_save()


static func get_last_played() -> Dictionary:
	_ensure_loaded()
	var last = _data.get("last", {})
	return last if typeof(last) == TYPE_DICTIONARY else {}


static func format_time(sec: float) -> String:
	if sec < 0.0:
		return "--:--"
	var total := maxi(0, int(round(sec)))
	return "%02d:%02d" % [int(total / 60), total % 60]
