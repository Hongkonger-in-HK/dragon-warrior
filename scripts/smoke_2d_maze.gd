extends SceneTree
## 2D maze v0 smoke. Expect SMOKE_DW_2D_OK
## Godot --headless --path /workspace/dragon-warrior -s res://scripts/smoke_2d_maze.gd

const Data = preload("res://scripts/maze_2d_data.gd")
const Tex = preload("res://scripts/maze_2d_tex.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("SMOKE_DW_2D_START")
	var ok := true

	var matrix: Array = Data.load_matrix()
	if matrix.size() != 30 or (matrix[0] as Array).size() != 30:
		push_error("SMOKE_FAIL: matrix not 30x30")
		ok = false
	else:
		print("SMOKE_OK matrix 30x30")

	if int(matrix[Data.SPAWN_ROW][Data.SPAWN_COL]) != 0:
		push_error("SMOKE_FAIL: spawn not path")
		ok = false
	else:
		print("SMOKE_OK spawn path (29,13)")

	# Wall blocks
	if Data.can_walk(matrix, 29, 12):
		push_error("SMOKE_FAIL: wall (29,12) should block")
		ok = false
	else:
		print("SMOKE_OK wall blocks (29,12)")

	# Bound / south exit from entrance
	if Data.can_walk(matrix, 30, 13):
		push_error("SMOKE_FAIL: out of bounds south should block")
		ok = false
	else:
		print("SMOKE_OK bound south of entrance blocked")
	if Data.can_walk(matrix, -1, 0) or Data.can_walk(matrix, 0, -1) or Data.can_walk(matrix, 0, 30):
		push_error("SMOKE_FAIL: OOB should block")
		ok = false
	else:
		print("SMOKE_OK all OOB blocked")

	# Four landmarks on path
	for key in Data.LANDMARKS:
		var info: Dictionary = Data.LANDMARKS[key]
		var r: int = int(info["row"])
		var c: int = int(info["col"])
		# Fog8: statues are walls (unwalkable)
		if Data.can_walk(matrix, r, c):
			push_error("SMOKE_FAIL: statue %s should be blocked" % key)
			ok = false
		var tex_path: String = info["path"]
		if not Tex.file_ok(tex_path):
			push_error("SMOKE_FAIL: missing landmark tex %s" % tex_path)
			ok = false
		else:
			print("SMOKE_OK statue blocked ", key, " (", r, ",", c, ")")

	# Fortress range walkable + sprite
	for r in range(Data.FORTRESS_ROW0, Data.FORTRESS_ROW1 + 1):
		for c in range(Data.FORTRESS_COL0, Data.FORTRESS_COL1 + 1):
			if not Data.can_walk(matrix, r, c):
				push_error("SMOKE_FAIL: fortress cell (%d,%d)" % [r, c])
				ok = false
	if not Tex.file_ok(Data.FORTRESS_SPRITE):
		push_error("SMOKE_FAIL: fortress sprite")
		ok = false
	else:
		print("SMOKE_OK fortress 5x5 rows5-9 cols20-24")

	if not Tex.file_ok(Data.DRAGON_SPRITE):
		push_error("SMOKE_FAIL: dragon sprite")
		ok = false
	else:
		print("SMOKE_OK dragon sprite")

	# Instantiate scene
	var packed: PackedScene = load("res://scenes/maze_2d/maze_2d.tscn")
	if packed == null:
		push_error("SMOKE_FAIL: maze_2d.tscn")
		ok = false
		_finish(ok)
		return
	var scene: Node2D = packed.instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 20:
		await process_frame

	var cell: Array = scene.get_dragon_row_col()
	if int(cell[0]) != 29 or int(cell[1]) != 13:
		push_error("SMOKE_FAIL: dragon not at spawn got (%s,%s)" % [cell[0], cell[1]])
		ok = false
	else:
		print("SMOKE_OK runtime spawn (29,13)")

	# Simulate step into wall — should fail
	var blocked: bool = not scene._try_step(0, -1)  # toward (29,12) wall
	if not blocked:
		# maybe open? check
		if scene.dragon_col == 12:
			push_error("SMOKE_FAIL: stepped into wall")
			ok = false
		else:
			print("SMOKE_OK step into wall rejected")
	else:
		print("SMOKE_OK step into wall rejected")

	# Simulate walk into fortress → win
	var fr := Data.FORTRESS_ROW0 + 2
	var fc := Data.FORTRESS_COL0 + 2
	if not scene.debug_set_cell(fr, fc, true):
		push_error("SMOKE_FAIL: could not place in fortress")
		ok = false
	else:
		for i in 5:
			await process_frame
		if not scene.won:
			push_error("SMOKE_FAIL: win not triggered in fortress")
			ok = false
		else:
			print("SMOKE_OK win at fortress (", fr, ",", fc, ")")

	_finish(ok)


func _finish(ok: bool) -> void:
	if ok:
		print("SMOKE_DW_2D_OK")
		quit(0)
	else:
		print("SMOKE_DW_2D_FAIL")
		quit(1)
