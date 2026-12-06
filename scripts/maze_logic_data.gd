extends RefCounted
class_name MazeLogicData
## Phase 1 — Logical 7×7 tiles ONLY (0=Wall, 1=Path). No visual strip widths here.
## Spec: Docs/specs/maze-logic-visual-split-locked.md

const LOGIC_PATH := "res://data/maze_logic_tiles.json"
const GRID := 7
const CENTER_R := 3
const CENTER_C := 3

static var _cache: Dictionary = {}


static func _load() -> Dictionary:
	if not _cache.is_empty():
		return _cache
	var abs_p := ProjectSettings.globalize_path(LOGIC_PATH)
	var f := FileAccess.open(abs_p, FileAccess.READ)
	if f == null:
		f = FileAccess.open(LOGIC_PATH, FileAccess.READ)
	if f == null:
		push_error("[MazeLogicData] cannot open ", LOGIC_PATH)
		return {}
	_cache = JSON.parse_string(f.get_as_text())
	f.close()
	return _cache


static func get_tile(key: String) -> Array:
	## Returns deep-copied 7×7 Array of Arrays (ints).
	var data := _load()
	var tiles: Dictionary = data.get("tiles", {})
	if not tiles.has(key):
		push_error("[MazeLogicData] unknown tile ", key)
		return []
	var src: Array = tiles[key]
	var out: Array = []
	for r in src:
		var row: Array = []
		for c in r:
			row.append(int(c))
		out.append(row)
	return out


static func all_keys() -> Array:
	return ["NW", "NE", "SW", "SE"]


static func statue_cell(key: String) -> Vector2i:
	var data := _load()
	var sc: Dictionary = data.get("statue_cells", {})
	if not sc.has(key):
		return Vector2i(3, 3)
	var a: Array = sc[key]
	return Vector2i(int(a[0]), int(a[1]))  # row, col


static func castle_pad_cells() -> Array:
	## [r0,r1,c0,c1] on NE tile
	var data := _load()
	return data.get("castle_pad_cells_NE", [1, 3, 2, 5])
