extends SceneTree
## Level 4 matrix / statues / fortress / fog / search smoke. Expect SMOKE_DW_2D_LEVEL4_OK
## Godot --headless --path /workspace/dragon-warrior -s res://scripts/smoke_2d_level4.gd

const Data = preload("res://scripts/maze_2d_data.gd")
const Tex = preload("res://scripts/maze_2d_tex.gd")

const EXPECT_LM := {
	"dwarf": [13, 3],
	"orc": [3, 26],
	"elf": [16, 13],
	"knight": [26, 26],
}


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("SMOKE_DW_2D_LEVEL4_START")
	var ok := true
	Data.select_level(4)

	if Data.level_id != 4:
		push_error("SMOKE_FAIL: level_id != 4")
		ok = false
	else:
		print("SMOKE_OK level_id=4")
	if Data.display_level_number(4) != 34:
		push_error("SMOKE_FAIL: display want 34 got %d" % Data.display_level_number(4))
		ok = false
	else:
		print("SMOKE_OK display Level 34")


	if Data.LEVEL_COUNT < 9:
		push_error("SMOKE_FAIL: LEVEL_COUNT < 9")
		ok = false
	else:
		print("SMOKE_OK LEVEL_COUNT=%d" % Data.LEVEL_COUNT)

	var matrix: Array = Data.load_matrix()
	if matrix.size() != 30 or (matrix[0] as Array).size() != 30:
		push_error("SMOKE_FAIL: L4 matrix not 30x30")
		ok = false
	else:
		print("SMOKE_OK L4 matrix 30x30")

	if int(matrix[29][13]) != 0:
		push_error("SMOKE_FAIL: entrance not path")
		ok = false
	else:
		print("SMOKE_OK entrance (29,13)")

	for key in EXPECT_LM:
		var want: Array = EXPECT_LM[key]
		if not Data.LANDMARKS.has(key):
			push_error("SMOKE_FAIL: missing landmark %s" % key)
			ok = false
			continue
		var info: Dictionary = Data.LANDMARKS[key]
		var r: int = int(info["row"])
		var c: int = int(info["col"])
		if r != int(want[0]) or c != int(want[1]):
			push_error("SMOKE_FAIL: %s at (%d,%d) want (%s,%s)" % [key, r, c, want[0], want[1]])
			ok = false
		elif Data.can_walk(matrix, r, c):
			push_error("SMOKE_FAIL: statue %s should block" % key)
			ok = false
		elif not Tex.file_ok(str(info["path"])):
			push_error("SMOKE_FAIL: missing tex %s" % info["path"])
			ok = false
		else:
			print("SMOKE_OK statue ", key, " (", r, ",", c, ")")

	if Data.FORTRESS_ROW0 != 7 or Data.FORTRESS_ROW1 != 11:
		push_error("SMOKE_FAIL: fortress rows %d-%d" % [Data.FORTRESS_ROW0, Data.FORTRESS_ROW1])
		ok = false
	else:
		print("SMOKE_OK fortress rows 7-11")
	if Data.FORTRESS_COL0 != 20 or Data.FORTRESS_COL1 != 24:
		push_error("SMOKE_FAIL: fortress cols %d-%d" % [Data.FORTRESS_COL0, Data.FORTRESS_COL1])
		ok = false
	else:
		print("SMOKE_OK fortress cols 20-24")
	if Data.FORTRESS_ENTRANCE != "W":
		push_error("SMOKE_FAIL: FORTRESS_ENTRANCE want W got %s" % Data.FORTRESS_ENTRANCE)
		ok = false
	else:
		print("SMOKE_OK FORTRESS_ENTRANCE=W")
	var req: String = Data.fortress_sprite_path()
	if req != Data.FORTRESS_SPRITE_W:
		push_error("SMOKE_FAIL: fortress path want _w got %s" % req)
		ok = false
	elif not Tex.file_ok(req):
		push_error("SMOKE_FAIL: missing west fortress %s" % req)
		ok = false
	else:
		print("SMOKE_OK fortress sprite _w present")
	var fort_ok := true
	for r in range(Data.FORTRESS_ROW0, Data.FORTRESS_ROW1 + 1):
		for c in range(Data.FORTRESS_COL0, Data.FORTRESS_COL1 + 1):
			if not Data.can_walk(matrix, r, c):
				push_error("SMOKE_FAIL: fortress cell (%d,%d)" % [r, c])
				fort_ok = false
				ok = false
	if fort_ok:
		print("SMOKE_OK fortress 5x5 walkable")

	if Data.statue_key_at(13, 3) != "dwarf":
		push_error("SMOKE_FAIL: (13,3) should be dwarf in L4")
		ok = false
	else:
		print("SMOKE_OK L4 NW dwarf (13,3)")

	if not Data.has_next_level(4):
		push_error("SMOKE_FAIL: has_next_level(4) should be true (→L35)")
		ok = false
	else:
		print("SMOKE_OK has_next_level(4)=true →L35")

	Data.select_level(3)
	if not Data.has_next_level():
		push_error("SMOKE_FAIL: select_level(3) should have next")
		ok = false
	else:
		print("SMOKE_OK select_level(3) has_next=true")

	Data.select_level(4)
	var packed: PackedScene = load("res://scenes/maze_2d/maze_2d.tscn")
	if packed == null:
		push_error("SMOKE_FAIL: maze_2d.tscn")
		_finish(false)
		return
	var scene: Node2D = packed.instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 25:
		await process_frame

	if Data.level_id != 4 or int(scene.level_index) != 3:
		push_error("SMOKE_FAIL: runtime level mismatch id=%d idx=%s" % [Data.level_id, scene.level_index])
		ok = false
	else:
		print("SMOKE_OK runtime level_index=3")

	var cell: Array = scene.get_dragon_row_col()
	if int(cell[0]) != 29 or int(cell[1]) != 13:
		push_error("SMOKE_FAIL: spawn got (%s,%s)" % [cell[0], cell[1]])
		ok = false
	else:
		print("SMOKE_OK spawn (29,13)")

	if int(scene.FOG_RADIUS) != 1:
		push_error("SMOKE_FAIL: fog R")
		ok = false
	else:
		print("SMOKE_OK fog R=1")

	# Search orc at (3,26): stand (3,25), face east
	if not scene.debug_set_cell(3, 25, true):
		push_error("SMOKE_FAIL: cannot stand beside orc")
		ok = false
	else:
		scene.debug_set_facing(0, 1)
		var sk: String = scene.try_search()
		if sk != "orc":
			push_error("SMOKE_FAIL: Search expected orc got '%s'" % sk)
			ok = false
		else:
			var brick: Dictionary = Data.STATUE_BRICKS["orc"]
			var explored := true
			for r in range(int(brick["r0"]), int(brick["r1"]) + 1):
				for c in range(int(brick["c0"]), int(brick["c1"]) + 1):
					if int(scene.fog[r][c]) == scene.FOG_UNKNOWN:
						explored = false
			if not explored:
				push_error("SMOKE_FAIL: orc brick not fully explored")
				ok = false
			else:
				print("SMOKE_OK Search reveals orc NE brick")

	# Win at L4 fortress rows 7–11 cols 20–24
	if not scene.debug_set_cell(9, 22, true):
		push_error("SMOKE_FAIL: place fortress")
		ok = false
	else:
		for i in 5:
			await process_frame
		if not scene.won:
			push_error("SMOKE_FAIL: L4 win")
			ok = false
		else:
			print("SMOKE_OK win at L4 fortress (9,22)")

	if scene.dpad_root == null:
		push_error("SMOKE_FAIL: dpad missing")
		ok = false
	else:
		print("SMOKE_OK dpad present")

	if not scene.has_next_level:
		push_error("SMOKE_FAIL: L34 should have next (→L35)")
		ok = false
	else:
		print("SMOKE_OK L34 has next Level 35")

	Data.select_level(1)
	_finish(ok)


func _finish(ok: bool) -> void:
	if ok:
		print("SMOKE_DW_2D_LEVEL4_OK")
		quit(0)
	else:
		print("SMOKE_DW_2D_LEVEL4_FAIL")
		quit(1)
