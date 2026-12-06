extends SceneTree
## Display Levels 6–10 (internal 10–14) smoke.
## Expect SMOKE_DW_2D_LEVEL6_OK … LEVEL10_OK
## Godot --headless --path /workspace/dragon-warrior -s res://scripts/smoke_2d_levels_6_10.gd

const Data = preload("res://scripts/maze_2d_data.gd")
const Tex = preload("res://scripts/maze_2d_tex.gd")

## display → config
const LEVELS := {
	6: {
		"id": 10,
		"dir": "S",
		"frows": [18, 22],
		"fcols": [7, 11],
		"lm": {"dwarf": [3, 3], "knight": [3, 16], "orc": [16, 3], "elf": [26, 16]},
		"next": 11,
		"win": [20, 9],
	},
	7: {
		"id": 11,
		"dir": "N",
		"frows": [20, 24],
		"fcols": [18, 22],
		"lm": {"elf": [13, 3], "dwarf": [13, 16], "knight": [26, 3], "orc": [26, 26]},
		"next": 12,
		"win": [22, 20],
	},
	8: {
		"id": 12,
		"dir": "N",
		"frows": [7, 11],
		"fcols": [18, 22],
		"lm": {"dwarf": [3, 3], "orc": [13, 26], "elf": [26, 3], "knight": [26, 16]},
		"next": 13,
		"win": [9, 20],
	},
	9: {
		"id": 13,
		"dir": "S",
		"frows": [18, 22],
		"fcols": [7, 11],
		"lm": {"elf": [3, 13], "knight": [13, 16], "orc": [16, 3], "dwarf": [16, 26]},
		"next": 14,
		"win": [20, 9],
	},
	10: {
		"id": 14,
		"dir": "W",
		"frows": [7, 11],
		"fcols": [7, 11],
		"lm": {"orc": [3, 13], "dwarf": [3, 16], "knight": [26, 3], "elf": [26, 26]},
		"next": 15,
		"win": [9, 9],
	},
}


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("SMOKE_DW_2D_LEVELS_6_10_START")
	var all_ok := true

	if Data.LEVEL_COUNT < 14:
		push_error("SMOKE_FAIL: LEVEL_COUNT < 14")
		all_ok = false
	else:
		print("SMOKE_OK LEVEL_COUNT=%d" % Data.LEVEL_COUNT)

	# Next chain 10→11→12→13→14→15 (L10 continues to L11)
	for pair in [[10, 11], [11, 12], [12, 13], [13, 14], [14, 15]]:
		Data.select_level(int(pair[0]))
		if not Data.has_next_level() or Data.next_level_id() != int(pair[1]):
			push_error("SMOKE_FAIL: next after %d want %d" % [pair[0], pair[1]])
			all_ok = false
		else:
			print("SMOKE_OK next %d→%d" % [pair[0], pair[1]])

	var packed: PackedScene = load("res://scenes/maze_2d/maze_2d.tscn")
	if packed == null:
		push_error("SMOKE_FAIL: maze_2d.tscn")
		_finish(false)
		return

	for disp in [6, 7, 8, 9, 10]:
		var ok := true
		var cfg: Dictionary = LEVELS[disp]
		var id: int = int(cfg["id"])
		print("SMOKE_DW_2D_LEVEL%d_START" % disp)
		Data.select_level(id)
		if Data.level_id != id or Data.display_level_number() != disp:
			push_error("SMOKE_FAIL: L%d id/display" % disp)
			ok = false
		else:
			print("SMOKE_OK L%d id=%d" % [disp, id])

		var matrix: Array = Data.load_matrix()
		if matrix.size() != 30 or int(matrix[29][13]) != 0:
			push_error("SMOKE_FAIL: L%d matrix/entrance" % disp)
			ok = false
		else:
			print("SMOKE_OK L%d matrix+entrance" % disp)

		var lm: Dictionary = cfg["lm"]
		for key in lm:
			var want: Array = lm[key]
			if not Data.LANDMARKS.has(key):
				push_error("SMOKE_FAIL: L%d missing %s" % [disp, key])
				ok = false
				continue
			var info: Dictionary = Data.LANDMARKS[key]
			var r: int = int(info["row"])
			var c: int = int(info["col"])
			if r != int(want[0]) or c != int(want[1]):
				push_error("SMOKE_FAIL: L%d %s at (%d,%d)" % [disp, key, r, c])
				ok = false
			elif Data.can_walk(matrix, r, c):
				push_error("SMOKE_FAIL: L%d statue %s walkable" % [disp, key])
				ok = false
			elif not Tex.file_ok(str(info["path"])):
				push_error("SMOKE_FAIL: L%d tex %s" % [disp, key])
				ok = false
			else:
				print("SMOKE_OK L%d statue %s (%d,%d)" % [disp, key, r, c])

		var fr: Array = cfg["frows"]
		var fc: Array = cfg["fcols"]
		if Data.FORTRESS_ROW0 != int(fr[0]) or Data.FORTRESS_ROW1 != int(fr[1]):
			push_error("SMOKE_FAIL: L%d fortress rows" % disp)
			ok = false
		elif Data.FORTRESS_COL0 != int(fc[0]) or Data.FORTRESS_COL1 != int(fc[1]):
			push_error("SMOKE_FAIL: L%d fortress cols" % disp)
			ok = false
		elif Data.FORTRESS_ENTRANCE != str(cfg["dir"]):
			push_error("SMOKE_FAIL: L%d entrance want %s got %s" % [disp, cfg["dir"], Data.FORTRESS_ENTRANCE])
			ok = false
		else:
			print("SMOKE_OK L%d fortress %s rows%s cols%s" % [disp, cfg["dir"], fr, fc])

		var fort_ok := true
		for r in range(Data.FORTRESS_ROW0, Data.FORTRESS_ROW1 + 1):
			for c in range(Data.FORTRESS_COL0, Data.FORTRESS_COL1 + 1):
				if not Data.can_walk(matrix, r, c):
					fort_ok = false
					ok = false
		if fort_ok:
			print("SMOKE_OK L%d fortress walkable" % disp)
		else:
			push_error("SMOKE_FAIL: L%d fortress cells" % disp)

		var want_next: int = int(cfg["next"])
		if want_next == 0:
			if Data.has_next_level():
				push_error("SMOKE_FAIL: L%d should hide Next" % disp)
				ok = false
			else:
				print("SMOKE_OK L%d Next hidden" % disp)
		else:
			if not Data.has_next_level() or Data.next_level_id() != want_next:
				push_error("SMOKE_FAIL: L%d next want %d" % [disp, want_next])
				ok = false
			else:
				print("SMOKE_OK L%d next→%d" % [disp, want_next])

		var scene: Node2D = packed.instantiate()
		root.add_child(scene)
		current_scene = scene
		for i in 20:
			await process_frame

		var cell: Array = scene.get_dragon_row_col()
		if int(cell[0]) != 29 or int(cell[1]) != 13:
			push_error("SMOKE_FAIL: L%d spawn" % disp)
			ok = false
		else:
			print("SMOKE_OK L%d spawn" % disp)

		var win_rc: Array = cfg["win"]
		if not scene.debug_set_cell(int(win_rc[0]), int(win_rc[1]), true):
			push_error("SMOKE_FAIL: L%d place win cell" % disp)
			ok = false
		else:
			for i in 5:
				await process_frame
			if not scene.won:
				push_error("SMOKE_FAIL: L%d win" % disp)
				ok = false
			else:
				print("SMOKE_OK L%d win at (%d,%d)" % [disp, win_rc[0], win_rc[1]])

		scene.queue_free()
		for i in 5:
			await process_frame

		if ok:
			print("SMOKE_DW_2D_LEVEL%d_OK" % disp)
		else:
			print("SMOKE_DW_2D_LEVEL%d_FAIL" % disp)
			all_ok = false

	Data.select_level(1)
	_finish(all_ok)


func _finish(ok: bool) -> void:
	if ok:
		print("SMOKE_DW_2D_LEVELS_6_10_OK")
		quit(0)
	else:
		print("SMOKE_DW_2D_LEVELS_6_10_FAIL")
		quit(1)
