extends SceneTree
## Easy Levels 2–5 (internal ids 6–9) smoke. Expect SMOKE_DW_2D_EASY_LEVELS_OK
## Godot --headless --path /workspace/dragon-warrior -s res://scripts/smoke_2d_easy_levels.gd

const Data = preload("res://scripts/maze_2d_data.gd")
const Tex = preload("res://scripts/maze_2d_tex.gd")

## display → {id, entrance, fortress rows/cols, landmarks}
const LEVELS := {
	2: {
		"id": 6,
		"dir": "W",
		"frows": [20, 24],
		"fcols": [20, 24],
		"lm": {"knight": [13, 3], "elf": [13, 16], "dwarf": [26, 3], "orc": [16, 26]},
	},
	3: {
		"id": 7,
		"dir": "S",
		"frows": [5, 9],
		"fcols": [7, 11],
		"lm": {"orc": [3, 3], "knight": [3, 16], "dwarf": [26, 13], "elf": [16, 26]},
	},
	4: {
		"id": 8,
		"dir": "E",
		"frows": [18, 22],
		"fcols": [18, 22],
		"lm": {"knight": [13, 3], "elf": [3, 16], "dwarf": [26, 3], "orc": [26, 16]},
	},
	5: {
		"id": 9,
		"dir": "N",
		"frows": [7, 11],
		"fcols": [5, 9],
		"lm": {"orc": [13, 13], "knight": [13, 16], "dwarf": [16, 13], "elf": [16, 16]},
	},
}


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("SMOKE_DW_2D_EASY_LEVELS_START")
	var ok := true

	if Data.LEVEL_COUNT < 9:
		push_error("SMOKE_FAIL: LEVEL_COUNT < 9")
		ok = false
	else:
		print("SMOKE_OK LEVEL_COUNT=%d" % Data.LEVEL_COUNT)

	# Next chain easy: 1→6→7→8→9→10→… (Easy L5 continues to display L6)
	var chain := [[1, 6], [6, 7], [7, 8], [8, 9], [9, 10]]
	for pair in chain:
		Data.select_level(int(pair[0]))
		if not Data.has_next_level() or Data.next_level_id() != int(pair[1]):
			push_error("SMOKE_FAIL: next after %d want %d got %s/%s" % [
				pair[0], pair[1], Data.has_next_level(), Data.next_level_id()
			])
			ok = false
		else:
			print("SMOKE_OK next %d→%d" % [pair[0], pair[1]])
	Data.select_level(9)
	if not Data.has_next_level() or Data.next_level_id() != 10:
		push_error("SMOKE_FAIL: Easy L5 should Next→L6 (id10)")
		ok = false
	else:
		print("SMOKE_OK Easy L5 Next→10")

	# Legacy hard ids 2–5 retired from menu/Next/DISPLAY (data files may remain).
	for bad_id in [2, 3, 4, 5]:
		if Data.DISPLAY_NUMBERS.has(bad_id) or bad_id in Data.MENU_ORDER:
			push_error("SMOKE_FAIL: hard id %d still in DISPLAY/MENU" % bad_id)
			ok = false
		else:
			print("SMOKE_OK hard id %d retired from DISPLAY/MENU" % bad_id)
	Data.select_level(34)
	if Data.has_next_level():
		push_error("SMOKE_FAIL: display L30 should hide Next")
		ok = false
	else:
		print("SMOKE_OK display L30 Next hidden")

	var packed: PackedScene = load("res://scenes/maze_2d/maze_2d.tscn")
	if packed == null:
		push_error("SMOKE_FAIL: maze_2d.tscn")
		_finish(false)
		return

	for disp in [2, 3, 4, 5]:
		var cfg: Dictionary = LEVELS[disp]
		var id: int = int(cfg["id"])
		Data.select_level(id)
		if Data.display_level_number() != disp:
			push_error("SMOKE_FAIL: Easy L%d display got %d" % [disp, Data.display_level_number()])
			ok = false
			continue
		print("SMOKE_OK Easy L%d id=%d" % [disp, id])

		var matrix: Array = Data.load_matrix()
		if matrix.size() != 30:
			push_error("SMOKE_FAIL: Easy L%d matrix" % disp)
			ok = false
			continue
		if int(matrix[29][13]) != 0:
			push_error("SMOKE_FAIL: Easy L%d entrance" % disp)
			ok = false
		else:
			print("SMOKE_OK Easy L%d entrance (29,13)" % disp)

		var lm: Dictionary = cfg["lm"]
		for key in lm:
			var want: Array = lm[key]
			if not Data.LANDMARKS.has(key):
				push_error("SMOKE_FAIL: Easy L%d missing %s" % [disp, key])
				ok = false
				continue
			var info: Dictionary = Data.LANDMARKS[key]
			var r: int = int(info["row"])
			var c: int = int(info["col"])
			if r != int(want[0]) or c != int(want[1]):
				push_error("SMOKE_FAIL: Easy L%d %s at (%d,%d) want (%s,%s)" % [disp, key, r, c, want[0], want[1]])
				ok = false
			elif Data.can_walk(matrix, r, c):
				push_error("SMOKE_FAIL: Easy L%d statue %s walkable" % [disp, key])
				ok = false
			else:
				print("SMOKE_OK Easy L%d statue %s (%d,%d)" % [disp, key, r, c])

		var fr: Array = cfg["frows"]
		var fc: Array = cfg["fcols"]
		if Data.FORTRESS_ROW0 != int(fr[0]) or Data.FORTRESS_ROW1 != int(fr[1]):
			push_error("SMOKE_FAIL: Easy L%d fortress rows" % disp)
			ok = false
		elif Data.FORTRESS_COL0 != int(fc[0]) or Data.FORTRESS_COL1 != int(fc[1]):
			push_error("SMOKE_FAIL: Easy L%d fortress cols" % disp)
			ok = false
		elif Data.FORTRESS_ENTRANCE != str(cfg["dir"]):
			push_error("SMOKE_FAIL: Easy L%d dir want %s got %s" % [disp, cfg["dir"], Data.FORTRESS_ENTRANCE])
			ok = false
		else:
			print("SMOKE_OK Easy L%d fortress %s rows%d-%d cols%d-%d" % [
				disp, cfg["dir"], fr[0], fr[1], fc[0], fc[1]
			])

		# Instantiate + win at fortress center
		var scene: Node2D = packed.instantiate()
		root.add_child(scene)
		current_scene = scene
		for i in 20:
			await process_frame
		var mid_r: int = int((int(fr[0]) + int(fr[1])) / 2)
		var mid_c: int = int((int(fc[0]) + int(fc[1])) / 2)
		if scene.has_method("debug_set_cell"):
			scene.debug_set_cell(mid_r, mid_c, true)
			for i in 10:
				await process_frame
			if not scene.won:
				push_error("SMOKE_FAIL: Easy L%d win not triggered" % disp)
				ok = false
			else:
				print("SMOKE_OK Easy L%d win at (%d,%d)" % [disp, mid_r, mid_c])
		scene.queue_free()
		for i in 5:
			await process_frame

	# Legacy hard data files untouched: Easy L2 matrix ≠ former L32 JSON
	Data.select_level(6)
	var easy2: Array = Data.load_matrix()
	var hard_path := "res://data/maze_30x30_level2_jacky.json"
	if not FileAccess.file_exists(hard_path):
		push_error("SMOKE_FAIL: missing legacy hard L2 json")
		ok = false
	else:
		var hf := FileAccess.open(hard_path, FileAccess.READ)
		var hdata = JSON.parse_string(hf.get_as_text())
		hf = null
		var hard32: Array = hdata["matrix"] if typeof(hdata) == TYPE_DICTIONARY and hdata.has("matrix") else hdata
		var same := true
		for r in 30:
			for c in 30:
				if int(easy2[r][c]) != int(hard32[r][c]):
					same = false
					break
			if not same:
				break
		if same:
			push_error("SMOKE_FAIL: Easy L2 matrix identical to legacy hard L2 json — data collision?")
			ok = false
		else:
			print("SMOKE_OK Easy L2 matrix distinct from legacy hard L2 json")

	Data.select_level(1)
	_finish(ok)


func _finish(ok: bool) -> void:
	if ok:
		print("SMOKE_DW_2D_EASY_LEVELS_OK")
		quit(0)
	else:
		print("SMOKE_DW_2D_EASY_LEVELS_FAIL")
		quit(1)
