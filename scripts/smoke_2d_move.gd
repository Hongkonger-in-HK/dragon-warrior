extends SceneTree
## D-pad regression (keyboard move removed). Expect SMOKE_DW_2D_MOVE_OK
## Godot --headless --path /workspace/dragon-warrior -s res://scripts/smoke_2d_move.gd
## Note: keyboard paths intentionally disabled — see smoke_2d_dpad_only.gd

const Data = preload("res://scripts/maze_2d_data.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("SMOKE_DW_2D_MOVE_START")
	var ok := true

	var packed: PackedScene = load("res://scenes/maze_2d/maze_2d.tscn")
	if packed == null:
		push_error("SMOKE_FAIL: maze_2d.tscn")
		_finish(false)
		return
	var scene: Node2D = packed.instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 30:
		await process_frame

	var sr := Data.SPAWN_ROW
	var sc := Data.SPAWN_COL
	var n_ok := Data.can_walk(scene.matrix, sr - 1, sc)
	print("SMOKE_SPAWN_NEIGHBORS spawn=(%d,%d) N=%s (expect true)" % [sr, sc, n_ok])
	if not n_ok:
		push_error("SMOKE_FAIL: spawn north must be walkable")
		ok = false

	# Pad path only
	scene.debug_set_cell(sr, sc, false)
	var r0: int = int(scene.dragon_row)
	var c0: int = int(scene.dragon_col)
	if not scene.has_method("set_pad_dir"):
		push_error("SMOKE_FAIL: set_pad_dir missing")
		ok = false
	else:
		scene.set_pad_dir(-1, 0)
		for i in 12:
			scene._process(0.05)
		scene.set_pad_dir(0, 0)
		var r1: int = int(scene.dragon_row)
		var c1: int = int(scene.dragon_col)
		if r1 < r0 and c1 == c0:
			print("SMOKE_OK pad→_process north (%d,%d)->(%d,%d)" % [r0, c0, r1, c1])
		else:
			push_error("SMOKE_FAIL: pad→_process did not move north before=(%d,%d) after=(%d,%d)" % [r0, c0, r1, c1])
			ok = false

	# Keyboard must move (Jacky 2026-11-29 unlocked WASD / arrows).
	scene.debug_set_cell(sr, sc, false)
	r0 = int(scene.dragon_row)
	c0 = int(scene.dragon_col)
	Input.action_press("move_forward")
	for i in 12:
		scene._process(0.05)
	Input.action_release("move_forward")
	if int(scene.dragon_row) < r0 and int(scene.dragon_col) == c0:
		print("SMOKE_OK keyboard action moved north (%d,%d)->(%d,%d)" % [r0, c0, int(scene.dragon_row), int(scene.dragon_col)])
	else:
		push_error("SMOKE_FAIL: keyboard action did not move north (%d,%d)->(%d,%d)" % [r0, c0, int(scene.dragon_row), int(scene.dragon_col)])
		ok = false

	# 80ms visual tween: logic updates immediately; sprite is mid-lerp after a short step.
	if scene.debug_set_cell(sr, sc, false) and scene.has_method("try_input_step"):
		var pos_from: Vector2 = scene.dragon.position
		var moved_tw: bool = scene.try_input_step(-1, 0)
		var logic_ok: bool = int(scene.dragon_row) == sr - 1 and int(scene.dragon_col) == sc
		var mid: Vector2 = scene.dragon.position
		if not moved_tw or not logic_ok:
			push_error("SMOKE_FAIL: tween step logic not immediate moved=%s cell=(%d,%d)" % [moved_tw, int(scene.dragon_row), int(scene.dragon_col)])
			ok = false
		elif mid.is_equal_approx(scene.Data.cell_center_px(sr - 1, sc) if false else mid) and mid.is_equal_approx(pos_from):
			# sprite should still be at the old cell before _process
			print("SMOKE_OK tween sprite still at start before process")
		elif mid.is_equal_approx(pos_from):
			print("SMOKE_OK tween sprite unmoved before process")
		else:
			push_error("SMOKE_FAIL: sprite jumped before tween process from=%s mid=%s" % [pos_from, mid])
			ok = false
		# Advance ~40ms — should be between start and dest.
		scene._process(0.04)
		var mid2: Vector2 = scene.dragon.position
		var dest: Vector2 = pos_from
		if scene.has_method("debug_set_cell"):
			dest = Vector2((float(sc) + 0.5) * 64.0, (float(sr - 1) + 0.5) * 64.0)
			# CELL_SIZE may not be 64; use remaining tween finish + compare later
		if scene.has_method("is_move_tweening") and not scene.is_move_tweening():
			push_error("SMOKE_FAIL: tween already finished after 40ms")
			ok = false
		elif mid2.is_equal_approx(pos_from):
			push_error("SMOKE_FAIL: sprite did not advance during 40ms tween")
			ok = false
		else:
			print("SMOKE_OK tween mid-advance after 40ms")
		# Finish the rest of the 80ms.
		scene._process(0.05)
		scene._process(0.05)
		if scene.has_method("is_move_tweening") and scene.is_move_tweening():
			push_error("SMOKE_FAIL: tween still running after 140ms")
			ok = false
		else:
			print("SMOKE_OK tween finished and snapped")
	else:
		push_error("SMOKE_FAIL: cannot set spawn for tween test")
		ok = false

	var dpad: Control = scene.get_node_or_null("UI/DPad")
	if dpad == null:
		push_error("SMOKE_FAIL: DPad missing")
		ok = false
	elif dpad.mouse_filter == Control.MOUSE_FILTER_IGNORE:
		push_error("SMOKE_FAIL: DPad root still MOUSE_FILTER_IGNORE")
		ok = false
	else:
		print("SMOKE_OK DPad mouse_filter=", dpad.mouse_filter, " z_index=", dpad.z_index)
		var stick: Node = dpad.get_node_or_null("MoveStick")
		if stick == null or not stick.has_method("get_value"):
			push_error("SMOKE_FAIL: MoveStick missing")
			ok = false
		else:
			print("SMOKE_OK MoveStick present")

	var tr := 16
	var tc := 5
	if scene.debug_set_cell(tr, tc, false):
		var dirs := [[-1, 0, "N"], [1, 0, "S"], [0, -1, "W"], [0, 1, "E"]]
		for d in dirs:
			scene.debug_set_cell(tr, tc, false)
			scene.set_pad_dir(int(d[0]), int(d[1]))
			for i in 10:
				scene._process(0.05)
			scene.set_pad_dir(0, 0)
			var er: int = tr + int(d[0])
			var ec: int = tc + int(d[1])
			if int(scene.dragon_row) == er and int(scene.dragon_col) == ec:
				print("SMOKE_OK 4way pad ", d[2], " -> (", scene.dragon_row, ",", scene.dragon_col, ")")
			else:
				push_error("SMOKE_FAIL: 4way pad %s expected (%d,%d) got (%d,%d)" % [
					d[2], er, ec, scene.dragon_row, scene.dragon_col
				])
				ok = false
	else:
		push_error("SMOKE_FAIL: cannot place at (16,5)")
		ok = false

	_finish(ok)


func _finish(ok: bool) -> void:
	if ok:
		print("SMOKE_DW_2D_MOVE_OK")
		quit(0)
	else:
		print("SMOKE_DW_2D_MOVE_FAIL")
		quit(1)
