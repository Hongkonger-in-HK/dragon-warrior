extends SceneTree
## Pack 2 FIX smoke: traced maze, sealed bounds, WASD without mouse capture, dual sticks.
## Godot --headless --path /workspace/dragon-warrior -s res://scripts/smoke_pack2.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("SMOKE_DW_PACK2_FIX_START")
	var packed: PackedScene = load("res://scenes/main.tscn")
	if packed == null:
		push_error("SMOKE_FAIL: main.tscn failed to load")
		quit(1)
		return
	var main: Node = packed.instantiate()
	root.add_child(main)
	current_scene = main
	for i in 25:
		await process_frame

	var ok := true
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
		var marker := n.get_node_or_null("StatueMarker")
		if marker == null:
			push_error("SMOKE_FAIL: no StatueMarker on ", p)
			ok = false
		var walls := n.get_node_or_null("Walls")
		if walls == null or walls.get_child_count() < 1:
			push_error("SMOKE_FAIL: no Walls on ", p)
			ok = false
		else:
			print("SMOKE_OK tile ", p, " walls=", walls.get_child_count(), " marker=", marker.global_position if marker else null)
		var floor_n := n.get_node_or_null("Floor")
		if floor_n == null:
			push_error("SMOKE_FAIL: no Floor on ", p)
			ok = false

	# World bounds + ground
	var level := main.get_node_or_null("LevelRoot/LevelEasy")
	if level == null:
		push_error("SMOKE_FAIL: LevelEasy missing")
		ok = false
	else:
		if level.get_node_or_null("WorldGround") == null:
			push_error("SMOKE_FAIL: WorldGround missing")
			ok = false
		else:
			print("SMOKE_OK WorldGround present")
		if level.get_node_or_null("WorldBounds") == null:
			push_error("SMOKE_FAIL: WorldBounds missing")
			ok = false
		else:
			print("SMOKE_OK WorldBounds present children=", level.get_node("WorldBounds").get_child_count())

	var dragon: CharacterBody3D = main.get_node_or_null("LevelRoot/LevelEasy/Entities/Dragon") as CharacterBody3D
	if dragon == null:
		push_error("SMOKE_FAIL: Dragon missing")
		ok = false
	else:
		print("SMOKE_OK dragon at ", dragon.global_position)
		if dragon.global_position.z < 15.0:
			push_error("SMOKE_FAIL: dragon not near south entrance z=", dragon.global_position.z)
			ok = false
		else:
			print("SMOKE_OK entrance spawn z=", dragon.global_position.z)

	var gate := main.get_node_or_null("LevelRoot/LevelEasy/Tiles/TileNE/Castle/CastleGate")
	if gate == null:
		push_error("SMOKE_FAIL: CastleGate missing")
		ok = false
	else:
		print("SMOKE_OK gate at ", gate.global_position)
		var csg := main.get_node_or_null("LevelRoot/LevelEasy/Tiles/TileNE/Castle/CSG")
		if csg == null:
			push_error("SMOKE_FAIL: Castle CSG missing")
			ok = false
		else:
			var hole := csg.get_node_or_null("GateHole")
			if hole == null:
				push_error("SMOKE_FAIL: GateHole missing (need single south gate)")
				ok = false
			else:
				print("SMOKE_OK single GateHole present")

	var touch := main.get_node_or_null("TouchControls")
	if touch == null:
		push_error("SMOKE_FAIL: TouchControls missing")
		ok = false
	else:
		var left := touch.get_node_or_null("Root/LeftStick")
		var right := touch.get_node_or_null("Root/RightStick")
		if left == null or right == null:
			push_error("SMOKE_FAIL: LeftStick/RightStick missing under TouchControls")
			ok = false
		else:
			print("SMOKE_OK sticks LeftStick=", left.name, " RightStick=", right.name)
			# focus_mode must be NONE so WASD is never stolen
			if left is Control and (left as Control).focus_mode != Control.FOCUS_NONE:
				push_error("SMOKE_FAIL: LeftStick focus_mode != FOCUS_NONE")
				ok = false
			else:
				print("SMOKE_OK LeftStick focus_mode=NONE")
			if right is Control and (right as Control).focus_mode != Control.FOCUS_NONE:
				push_error("SMOKE_FAIL: RightStick focus_mode != FOCUS_NONE")
				ok = false
			else:
				print("SMOKE_OK RightStick focus_mode=NONE")

	# InputMap actions exist
	for action in ["move_forward", "move_back", "move_left", "move_right"]:
		if not InputMap.has_action(action):
			push_error("SMOKE_FAIL: missing InputMap action ", action)
			ok = false
		else:
			print("SMOKE_OK InputMap ", action)

	# Simulate keyboard: inject action strength via Input.parse / action press
	# Headless: use Input.action_press and run physics frames, assert dragon moved
	if dragon:
		var start: Vector3 = dragon.global_position
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE  # explicitly unlocked
		Input.action_press("move_forward")
		for i in 20:
			await physics_frame
		Input.action_release("move_forward")
		for i in 5:
			await physics_frame
		var delta_move: float = start.distance_to(dragon.global_position)
		print("SMOKE_OK WASD sim move_forward delta=", delta_move, " mouse_mode=", Input.mouse_mode)
		if delta_move < 0.25:
			push_error("SMOKE_FAIL: keyboard move_forward did not move dragon (delta=", delta_move, ")")
			ok = false
		else:
			print("SMOKE_OK WASD without mouse capture drives motion")

	# Topology resolution check
	var data = load("res://scripts/easy_maze_data.gd")
	if data.GRID < 24:
		push_error("SMOKE_FAIL: GRID < 24 (want traced high-res maze)")
		ok = false
	else:
		print("SMOKE_OK GRID=", data.GRID, " CELL=", data.CELL)

	var gm := main.get_tree().get_first_node_in_group("game_manager")
	if gm == null:
		push_error("SMOKE_FAIL: game_manager group empty")
		ok = false

	if gate and dragon and gm and gm.has_method("on_castle_gate_entered"):
		gm.on_castle_gate_entered(dragon)
		await process_frame
		if gm.has_method("is_in_cutscene") and gm.is_in_cutscene():
			print("SMOKE_OK gate trigger → cutscene")
		else:
			push_error("SMOKE_FAIL: gate did not enter cutscene")
			ok = false

	if ok:
		print("SMOKE_DW_PACK2_FIX_OK")
		quit(0)
	else:
		print("SMOKE_DW_PACK2_FIX_FAIL")
		quit(1)
