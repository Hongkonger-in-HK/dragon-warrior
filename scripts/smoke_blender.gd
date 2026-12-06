extends SceneTree
## Logic/visual split smoke. Expect SMOKE_DW_BLENDER_OK
## Godot --headless --path /workspace/dragon-warrior -s res://scripts/smoke_blender.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("SMOKE_DW_BLENDER_START")
	var ok := true
	var Logic = preload("res://scripts/maze_logic_data.gd")
	var Rotator = preload("res://scripts/maze_matrix_rotator.gd")
	var Master = preload("res://scripts/maze_master_grid.gd")

	# --- Phase 1: four 7×7 arrays ---
	for key in Logic.all_keys():
		var m: Array = Logic.get_tile(key)
		if m.size() != 7 or (m[0] as Array).size() != 7:
			push_error("SMOKE_FAIL: logic tile size ", key)
			ok = false
		else:
			print("SMOKE_OK logic 7x7 ", key)

	# --- Rotator: 4× CW returns original; center stable ---
	var sample: Array = Logic.get_tile("NW")
	var r1: Array = Rotator.rotate_90_cw(sample)
	var r4: Array = Rotator.rotate_n_cw(sample, 4)
	var same := true
	for r in range(7):
		for c in range(7):
			if int(r4[r][c]) != int(sample[r][c]):
				same = false
	if not same:
		push_error("SMOKE_FAIL: rotator 4×CW != identity")
		ok = false
	else:
		print("SMOKE_OK rotator 4xCW identity")
	if int(sample[3][3]) != 1:
		push_error("SMOKE_FAIL: center (3,3) should be path")
		ok = false
	else:
		print("SMOKE_OK rotator center (3,3) path")
	# one CW should differ (unless fully symmetric)
	var differed := false
	for r in range(7):
		for c in range(7):
			if int(r1[r][c]) != int(sample[r][c]):
				differed = true
	print("SMOKE_OK rotator 1xCW applied differed=", differed)

	# --- 14×14 stitch ---
	var tiles := {}
	for key in Logic.all_keys():
		tiles[key] = Logic.get_tile(key)
	var master: Array = Master.stitch(tiles)
	if master.size() != 14 or (master[0] as Array).size() != 14:
		push_error("SMOKE_FAIL: master not 14x14")
		ok = false
	else:
		var paths := 0
		for row in master:
			for c in row:
				if int(c) == 1:
					paths += 1
		print("SMOKE_OK master 14x14 path_cells=", paths)
		if Master.is_blocked(master, 0, 0) == false and int(master[0][0]) == 0:
			pass
		print("SMOKE_OK master block API corner_blocked=", Master.is_blocked(master, 0, 0))

	# --- Phase 2 strips 0.7 / 2.4 ---
	var pf := FileAccess.open(ProjectSettings.globalize_path("res://data/maze_physical_strips.json"), FileAccess.READ)
	if pf == null:
		push_error("SMOKE_FAIL: maze_physical_strips.json")
		ok = false
	else:
		var pd: Dictionary = JSON.parse_string(pf.get_as_text())
		pf.close()
		var ww: float = float(pd.get("wall_strip_m", 0))
		var pp: float = float(pd.get("path_strip_m", 0))
		if abs(ww - 0.7) > 0.001 or abs(pp - 2.4) > 0.001:
			push_error("SMOKE_FAIL: strips W=", ww, " P=", pp, " want 0.7/2.4")
			ok = false
		else:
			print("SMOKE_OK strip constants W=", ww, " P=", pp)
		var strips: Array = pd.get("strips", [])
		var want := [0.7, 2.4, 0.7, 2.4, 0.7, 2.4, 0.7]
		var sok := strips.size() == 7
		var ssum := 0.0
		if sok:
			for i in range(7):
				if abs(float(strips[i]) - float(want[i])) > 0.001:
					sok = false
				ssum += float(strips[i])
		if not sok or abs(ssum - 10.0) > 0.001:
			push_error("SMOKE_FAIL: strips ", strips)
			ok = false
		else:
			print("SMOKE_OK strips ", strips, " sum=", ssum)
		var edges: Array = pd.get("edges", [])
		var want_e := [0.0, 0.7, 3.1, 3.8, 6.2, 6.9, 9.3, 10.0]
		var eok := edges.size() == 8
		if eok:
			for i in range(8):
				if abs(float(edges[i]) - float(want_e[i])) > 0.001:
					eok = false
		if not eok:
			push_error("SMOKE_FAIL: edges ", edges)
			ok = false
		else:
			print("SMOKE_OK edges ", edges)

	# --- Assets ---
	for path in [
		"res://assets/maze/Tile_Pink.gltf",
		"res://assets/maze/Tile_Yellow.gltf",
		"res://assets/maze/Tile_Blue.gltf",
		"res://assets/maze/Tile_Red.gltf",
		"res://assets/maze/Maze_Frame.gltf",
	]:
		var abs_p := ProjectSettings.globalize_path(path)
		if not FileAccess.file_exists(abs_p):
			push_error("SMOKE_FAIL: missing ", path)
			ok = false
		else:
			var GltfLoader = preload("res://scripts/gltf_loader.gd")
			var n: Node3D = GltfLoader.load_scene(path)
			if n == null:
				push_error("SMOKE_FAIL: load ", path)
				ok = false
			else:
				print("SMOKE_OK mesh ", path)
				n.free()

	# --- Scene assembly ---
	var packed: PackedScene = load("res://scenes/main.tscn")
	if packed == null:
		push_error("SMOKE_FAIL: main.tscn")
		quit(1)
		return
	var main: Node = packed.instantiate()
	root.add_child(main)
	current_scene = main
	for i in 50:
		await process_frame

	var gm := main.get_tree().get_first_node_in_group("game_manager")
	if gm == null or not gm.get("master_grid"):
		# master_grid may be empty array which is truthy-check wrong
		pass
	if gm == null:
		push_error("SMOKE_FAIL: game_manager")
		ok = false
	else:
		var mg: Array = gm.get_master_grid() if gm.has_method("get_master_grid") else []
		if mg.size() != 14:
			push_error("SMOKE_FAIL: gm master size ", mg.size())
			ok = false
		else:
			print("SMOKE_OK GameManager master 14x14")

	for key in ["TileNW", "TileNE", "TileSW", "TileSE"]:
		var n := main.get_node_or_null("LevelRoot/LevelEasy/Tiles/" + key)
		if n == null or n.get_node_or_null("BlenderTile") == null:
			push_error("SMOKE_FAIL: visual ", key)
			ok = false
			continue
		print("SMOKE_OK BlenderTile ", key)
		if n.get_node_or_null("StatueMarker") == null:
			push_error("SMOKE_FAIL: Marker3D ", key)
			ok = false
		else:
			print("SMOKE_OK Marker3D ", key)
		var gp: Vector3 = n.global_position
		if abs(abs(gp.x) - 5.0) > 0.2 or abs(abs(gp.z) - 5.0) > 0.2:
			push_error("SMOKE_FAIL: snap ", key, " ", gp)
			ok = false
		else:
			print("SMOKE_OK snap ", key, " ", gp)
		# pivot in-place + logic sync
		var before: Vector3 = n.global_position
		if n.has_method("rotate_cw_sync"):
			n.rotate_cw_sync()
			await process_frame
			if before.distance_to(n.global_position) > 0.05:
				push_error("SMOKE_FAIL: rotate flung ", key)
				ok = false
			else:
				print("SMOKE_OK logic+visual rotate-in-place ", key, " quarters=", n.rotation_quarters)
			# rotate back 3× to restore
			n.rotate_cw_sync()
			n.rotate_cw_sync()
			n.rotate_cw_sync()
			await process_frame
		else:
			n.rotate_y(PI * 0.5)
			await process_frame
			if before.distance_to(n.global_position) > 0.05:
				push_error("SMOKE_FAIL: rotate flung ", key)
				ok = false
			else:
				print("SMOKE_OK rotate-in-place ", key)
			n.rotate_y(-PI * 0.5)

	var level := main.get_node_or_null("LevelRoot/LevelEasy")
	if level == null or level.get_node_or_null("MazeFrame") == null:
		push_error("SMOKE_FAIL: MazeFrame")
		ok = false
	else:
		print("SMOKE_OK MazeFrame")
	if level == null or level.get_node_or_null("EntranceArea") == null:
		push_error("SMOKE_FAIL: EntranceArea")
		ok = false
	else:
		print("SMOKE_OK EntranceArea")
	if level and level.get_node_or_null("WorldGround") and level.get_node_or_null("WorldBounds"):
		print("SMOKE_OK WorldGround+Bounds")
	else:
		push_error("SMOKE_FAIL: bounds")
		ok = false

	var dragon: CharacterBody3D = main.get_node_or_null("LevelRoot/LevelEasy/Entities/Dragon") as CharacterBody3D
	if dragon == null or dragon.global_position.z < 7.0:
		push_error("SMOKE_FAIL: entrance spawn")
		ok = false
	else:
		print("SMOKE_OK entrance z=", dragon.global_position.z)

	var gate := main.get_node_or_null("LevelRoot/LevelEasy/Tiles/TileNE/Castle/CastleGate")
	var csg := main.get_node_or_null("LevelRoot/LevelEasy/Tiles/TileNE/Castle/CSG")
	if gate == null or csg == null or csg.get_node_or_null("GateHole") == null:
		push_error("SMOKE_FAIL: south gate")
		ok = false
	else:
		print("SMOKE_OK south gate")

	var touch := main.get_node_or_null("TouchControls")
	if touch:
		var left := touch.get_node_or_null("Root/LeftStick")
		var right := touch.get_node_or_null("Root/RightStick")
		if left and right and (left as Control).focus_mode == Control.FOCUS_NONE:
			print("SMOKE_OK dual sticks FOCUS_NONE")
		else:
			push_error("SMOKE_FAIL: sticks")
			ok = false

	if dragon:
		var start: Vector3 = dragon.global_position
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		Input.action_press("move_forward")
		for i in 25:
			await physics_frame
		Input.action_release("move_forward")
		for i in 5:
			await physics_frame
		var delta_move: float = start.distance_to(dragon.global_position)
		print("SMOKE_OK WASD delta=", delta_move)
		if delta_move < 0.2:
			push_error("SMOKE_FAIL: WASD no move")
			ok = false
		else:
			print("SMOKE_OK walkable / WASD without mouse capture")

	if ok:
		print("SMOKE_DW_BLENDER_OK")
		quit(0)
	else:
		print("SMOKE_DW_BLENDER_FAIL")
		quit(1)
