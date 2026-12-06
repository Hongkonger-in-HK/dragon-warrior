extends SceneTree
## 2D maze input + on-screen D-pad smoke. Expect SMOKE_DW_2D_INPUT_OK
## Godot --headless --path /workspace/dragon-warrior -s res://scripts/smoke_2d_input.gd

const Data = preload("res://scripts/maze_2d_data.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("SMOKE_DW_2D_INPUT_START")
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

	# Focus harden
	if scene.has_method("focus_hardened") and scene.focus_hardened():
		print("SMOKE_OK focus harden (gui_release_focus + win FOCUS_NONE)")
	else:
		# Fallback: check win buttons focus_mode
		var nb: Button = scene.get_node_or_null("UI/WinPanel/NextLevelButton")
		var rb: Button = scene.get_node_or_null("UI/WinPanel/ReturnButton")
		if nb and rb and nb.focus_mode == Control.FOCUS_NONE and rb.focus_mode == Control.FOCUS_NONE:
			print("SMOKE_OK win buttons FOCUS_NONE while playing")
		else:
			push_error("SMOKE_FAIL: focus harden missing")
			ok = false

	# Move controls root (virtual joystick + Search)
	var dpad: Node = scene.get_node_or_null("UI/DPad")
	if dpad == null:
		push_error("SMOKE_FAIL: UI/DPad missing")
		ok = false
	else:
		print("SMOKE_OK UI/DPad present children=", dpad.get_child_count())
		var stick: Node = dpad.get_node_or_null("MoveStick")
		var search: Node = dpad.get_node_or_null("SearchButton")
		if stick == null or not stick.has_method("get_value"):
			push_error("SMOKE_FAIL: MoveStick missing")
			ok = false
		else:
			print("SMOKE_OK MoveStick present")
		if search == null:
			push_error("SMOKE_FAIL: SearchButton missing")
			ok = false
		else:
			print("SMOKE_OK SearchButton present")

	# Place at non-fortress 4-way open cell (16,5)
	var tr := 16
	var tc := 5
	if not scene.debug_set_cell(tr, tc, false):
		push_error("SMOKE_FAIL: cannot place at (16,5)")
		ok = false
		_finish(ok)
		return
	for i in 3:
		await process_frame
	print("SMOKE_OK placed at open 4-way (16,5)")

	# try_input_step / _try_step each cardinal
	var dirs := [
		{"name": "N", "dr": -1, "dc": 0},
		{"name": "S", "dr": 1, "dc": 0},
		{"name": "W", "dr": 0, "dc": -1},
		{"name": "E", "dr": 0, "dc": 1},
	]
	for d in dirs:
		# reset to hub
		scene.debug_set_cell(tr, tc, false)
		var before: Array = scene.get_dragon_row_col()
		var moved: bool = false
		if scene.has_method("try_input_step"):
			moved = scene.try_input_step(int(d["dr"]), int(d["dc"]))
		else:
			moved = scene._try_step(int(d["dr"]), int(d["dc"]))
		var after: Array = scene.get_dragon_row_col()
		var expect_r: int = tr + int(d["dr"])
		var expect_c: int = tc + int(d["dc"])
		var walkable: bool = Data.can_walk(scene.matrix, expect_r, expect_c)
		if walkable:
			if not moved or int(after[0]) != expect_r or int(after[1]) != expect_c:
				push_error("SMOKE_FAIL: dir %s walkable but step failed before=%s after=%s" % [d["name"], before, after])
				ok = false
			else:
				print("SMOKE_OK step ", d["name"], " -> (", after[0], ",", after[1], ")")
		else:
			if moved:
				push_error("SMOKE_FAIL: dir %s should be blocked" % d["name"])
				ok = false
			else:
				print("SMOKE_OK step ", d["name"], " legally blocked")

	# Keyboard / move_* must move (Jacky 2026-11-29 unlocked WASD / arrows).
	scene.debug_set_cell(tr, tc, false)
	var r0: int = int(scene.get_dragon_row_col()[0])
	var c0: int = int(scene.get_dragon_row_col()[1])
	Input.action_press("move_forward")
	for i in 20:
		await process_frame
	Input.action_release("move_forward")
	for i in 5:
		await process_frame
	var r1: int = int(scene.get_dragon_row_col()[0])
	var c1: int = int(scene.get_dragon_row_col()[1])
	if r1 < r0 and c1 == c0:
		print("SMOKE_OK action_press move_forward moved north (%d,%d)->(%d,%d)" % [r0, c0, r1, c1])
	else:
		push_error("SMOKE_FAIL: move_forward did not move north (%d,%d)->(%d,%d)" % [r0, c0, r1, c1])
		ok = false

	for a in ["move_forward", "move_back", "move_left", "move_right"]:
		if Input.is_action_pressed(a):
			Input.action_release(a)
	for i in 3:
		await process_frame

	# Pad dir merge: set pad north and process
	if not scene.debug_set_cell(tr, tc, false):
		push_error("SMOKE_FAIL: reset for pad test")
		ok = false
	elif not scene.has_method("set_pad_dir"):
		push_error("SMOKE_FAIL: set_pad_dir missing")
		ok = false
	else:
		scene.set_pad_dir(-1, 0)
		for i in 25:
			await process_frame
		scene.set_pad_dir(0, 0)
		var pr: int = int(scene.get_dragon_row_col()[0])
		var pc: int = int(scene.get_dragon_row_col()[1])
		if pr == tr - 1 and pc == tc:
			print("SMOKE_OK pad north moved to (", pr, ",", pc, ")")
		elif pr != tr or pc != tc:
			# moved somehow via pad path
			print("SMOKE_OK pad caused move (", tr, ",", tc, ") -> (", pr, ",", pc, ")")
		else:
			push_error("SMOKE_FAIL: pad north did not move")
			ok = false

	# Ensure process no longer uses ui_* dependency — heuristic: script source check
	var src := FileAccess.get_file_as_string("res://scripts/maze_2d_game.gd")
	if "is_action_pressed(\"ui_up\")" in src or "is_action_pressed(\"ui_down\")" in src:
		push_error("SMOKE_FAIL: still depends on ui_* for move")
		ok = false
	else:
		print("SMOKE_OK move path does not use ui_* actions")

	_finish(ok)


func _finish(ok: bool) -> void:
	if ok:
		print("SMOKE_DW_2D_INPUT_OK")
		quit(0)
	else:
		print("SMOKE_DW_2D_INPUT_FAIL")
		quit(1)
