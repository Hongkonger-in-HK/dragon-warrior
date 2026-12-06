extends SceneTree
## Physical rebuild smoke. Expect SMOKE_DW_PHYSICAL_OK
## Godot --headless --path /workspace/dragon-warrior -s res://scripts/smoke_physical.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("SMOKE_DW_PHYSICAL_START")
	var packed: PackedScene = load("res://scenes/main.tscn")
	if packed == null:
		push_error("SMOKE_FAIL: main.tscn")
		quit(1)
		return
	var main: Node = packed.instantiate()
	root.add_child(main)
	current_scene = main
	for i in 30:
		await process_frame

	var ok := true
	var data = load("res://scripts/easy_maze_data.gd")
	if data.GRID < 24:
		push_error("SMOKE_FAIL: GRID < 24")
		ok = false
	else:
		print("SMOKE_OK GRID=", data.GRID)

	var tiles := [
		"LevelRoot/LevelEasy/Tiles/TileNW",
		"LevelRoot/LevelEasy/Tiles/TileNE",
		"LevelRoot/LevelEasy/Tiles/TileSW",
		"LevelRoot/LevelEasy/Tiles/TileSE",
	]
	for p in tiles:
		var n := main.get_node_or_null(p)
		if n == null:
			push_error("SMOKE_FAIL: missing ", p)
			ok = false
			continue
		if n.get_node_or_null("StatueMarker") == null:
			push_error("SMOKE_FAIL: no StatueMarker on ", p)
			ok = false
		else:
			print("SMOKE_OK marker ", p, " at ", n.get_node("StatueMarker").global_position)
		var walls := n.get_node_or_null("Walls")
		if walls == null or walls.get_child_count() < 1:
			push_error("SMOKE_FAIL: no Walls on ", p)
			ok = false
		else:
			print("SMOKE_OK walls ", p, " count=", walls.get_child_count())
		if n.get_node_or_null("Floor") == null:
			push_error("SMOKE_FAIL: no Floor on ", p)
			ok = false

	var level := main.get_node_or_null("LevelRoot/LevelEasy")
	if level == null or level.get_node_or_null("WorldGround") == null:
		push_error("SMOKE_FAIL: WorldGround missing")
		ok = false
	else:
		print("SMOKE_OK WorldGround")
	if level == null or level.get_node_or_null("WorldBounds") == null:
		push_error("SMOKE_FAIL: WorldBounds missing")
		ok = false
	else:
		print("SMOKE_OK WorldBounds children=", level.get_node("WorldBounds").get_child_count())

	var dragon: CharacterBody3D = main.get_node_or_null("LevelRoot/LevelEasy/Entities/Dragon") as CharacterBody3D
	if dragon == null or dragon.global_position.z < 15.0:
		push_error("SMOKE_FAIL: dragon entrance")
		ok = false
	else:
		print("SMOKE_OK entrance spawn z=", dragon.global_position.z)

	var gate := main.get_node_or_null("LevelRoot/LevelEasy/Tiles/TileNE/Castle/CastleGate")
	var csg := main.get_node_or_null("LevelRoot/LevelEasy/Tiles/TileNE/Castle/CSG")
	if gate == null or csg == null or csg.get_node_or_null("GateHole") == null:
		push_error("SMOKE_FAIL: south single GateHole / CastleGate")
		ok = false
	else:
		print("SMOKE_OK single south GateHole; gate at ", gate.global_position)
		# Gate should be south of castle center (+Z in world ≈ larger Z if facing south)
		var castle_n: Node3D = main.get_node("LevelRoot/LevelEasy/Tiles/TileNE/Castle") as Node3D
		if gate.position.z <= 0.0:
			push_error("SMOKE_FAIL: gate not on +Z (south) local")
			ok = false
		else:
			print("SMOKE_OK gate local +Z=", gate.position.z)

	var touch := main.get_node_or_null("TouchControls")
	if touch == null:
		push_error("SMOKE_FAIL: TouchControls")
		ok = false
	else:
		var left := touch.get_node_or_null("Root/LeftStick")
		var right := touch.get_node_or_null("Root/RightStick")
		if left == null or right == null:
			push_error("SMOKE_FAIL: sticks missing")
			ok = false
		else:
			if (left as Control).focus_mode != Control.FOCUS_NONE:
				push_error("SMOKE_FAIL: LeftStick focus")
				ok = false
			else:
				print("SMOKE_OK LeftStick FOCUS_NONE")
			if (right as Control).focus_mode != Control.FOCUS_NONE:
				push_error("SMOKE_FAIL: RightStick focus")
				ok = false
			else:
				print("SMOKE_OK RightStick FOCUS_NONE")

	for action in ["move_forward", "move_back", "move_left", "move_right"]:
		if not InputMap.has_action(action):
			push_error("SMOKE_FAIL: InputMap ", action)
			ok = false

	if dragon:
		var start: Vector3 = dragon.global_position
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		Input.action_press("move_forward")
		for i in 20:
			await physics_frame
		Input.action_release("move_forward")
		for i in 5:
			await physics_frame
		var delta_move: float = start.distance_to(dragon.global_position)
		print("SMOKE_OK WASD unlocked mouse delta=", delta_move, " mode=", Input.mouse_mode)
		if delta_move < 0.25:
			push_error("SMOKE_FAIL: WASD did not move")
			ok = false
		else:
			print("SMOKE_OK WASD without mouse capture drives motion")

	var gm := main.get_tree().get_first_node_in_group("game_manager")
	if gate and dragon and gm and gm.has_method("on_castle_gate_entered"):
		gm.on_castle_gate_entered(dragon)
		await process_frame
		if gm.has_method("is_in_cutscene") and gm.is_in_cutscene():
			print("SMOKE_OK gate → cutscene")
		else:
			push_error("SMOKE_FAIL: gate cutscene")
			ok = false

	if ok:
		print("SMOKE_DW_PHYSICAL_OK")
		quit(0)
	else:
		print("SMOKE_DW_PHYSICAL_FAIL")
		quit(1)
