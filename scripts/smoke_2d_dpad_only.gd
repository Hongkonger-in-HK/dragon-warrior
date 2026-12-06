extends SceneTree
## Virtual joystick kept; WASD / arrows also move (Jacky 2026-11-29 unlocked keyboard).
## Expect SMOKE_DW_2D_DPAD_ONLY_OK (legacy token; move UI = MoveStick)
## Godot --headless --path /workspace/dragon-warrior -s res://scripts/smoke_2d_dpad_only.gd

const Data = preload("res://scripts/maze_2d_data.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("SMOKE_DW_2D_DPAD_ONLY_START")
	var ok := true

	var src := FileAccess.get_file_as_string("res://scripts/maze_2d_game.gd")
	for needle in [
		"is_action_pressed(\"move_forward\")",
		"is_action_pressed(\"move_back\")",
		"is_action_pressed(\"move_left\")",
		"is_action_pressed(\"move_right\")",
	]:
		if needle not in src:
			push_error("SMOKE_FAIL: maze_2d_game.gd missing keyboard path: %s" % needle)
			ok = false
	if "is_action_pressed(\"move_forward\")" in src:
		print("SMOKE_OK source has WASD / move_* keyboard paths")
	if "MoveStick" not in src or "virtual_joystick" not in src:
		push_error("SMOKE_FAIL: maze_2d_game.gd missing virtual joystick wiring")
		ok = false
	else:
		print("SMOKE_OK source wires MoveStick / virtual_joystick")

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
	if not Data.can_walk(scene.matrix, sr - 1, sc):
		push_error("SMOKE_FAIL: spawn north must be walkable")
		ok = false

	var hint: Label = scene.get_node_or_null("UI/HintLabel")
	if hint == null:
		push_error("SMOKE_FAIL: HintLabel missing")
		ok = false
	elif "WASD" not in hint.text:
		push_error("SMOKE_FAIL: hint should mention WASD: %s" % hint.text)
		ok = false
	else:
		print("SMOKE_OK hint=", hint.text)

	scene.debug_set_cell(sr, sc, false)
	var r0: int = int(scene.dragon_row)
	var c0: int = int(scene.dragon_col)

	if scene.has_method("_input"):
		var ev := InputEventKey.new()
		ev.keycode = KEY_W
		ev.physical_keycode = KEY_W
		ev.pressed = true
		ev.echo = false
		scene._input(ev)
		for i in 8:
			scene._process(0.05)
		ev.pressed = false
		scene._input(ev)
		print("SMOKE_NOTE: _input still exists (should be unused for move)")
	else:
		print("SMOKE_OK no _input method on maze scene")

	Input.action_press("move_forward")
	for i in 12:
		scene._process(0.05)
	Input.action_release("move_forward")
	Input.action_press("ui_up")
	for i in 8:
		scene._process(0.05)
	Input.action_release("ui_up")

	var r_kb: int = int(scene.dragon_row)
	var c_kb: int = int(scene.dragon_col)
	if r_kb < r0 and c_kb == c0:
		print("SMOKE_OK keyboard/action moved north (%d,%d)->(%d,%d)" % [r0, c0, r_kb, c_kb])
	else:
		push_error("SMOKE_FAIL: move_forward did not move north (%d,%d)->(%d,%d)" % [r0, c0, r_kb, c_kb])
		ok = false

	if scene.has_method("set_key_dir"):
		push_error("SMOKE_FAIL: set_key_dir still present")
		ok = false
	else:
		print("SMOKE_OK set_key_dir removed")

	scene.debug_set_cell(sr, sc, false)
	r0 = int(scene.dragon_row)
	c0 = int(scene.dragon_col)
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
			push_error("SMOKE_FAIL: pad→_process no north move before=(%d,%d) after=(%d,%d)" % [r0, c0, r1, c1])
			ok = false

	var dpad: Control = scene.get_node_or_null("UI/DPad")
	if dpad == null:
		push_error("SMOKE_FAIL: DPad root missing")
		ok = false
	else:
		var stick: Node = dpad.get_node_or_null("MoveStick")
		var search: Node = dpad.get_node_or_null("SearchButton")
		if stick == null or not stick.has_method("get_value"):
			push_error("SMOKE_FAIL: MoveStick missing under UI/DPad")
			ok = false
		else:
			print("SMOKE_OK MoveStick present")
		if search == null:
			push_error("SMOKE_FAIL: SearchButton missing")
			ok = false
		else:
			print("SMOKE_OK SearchButton present")
		# No arrow Pad_* TextureButtons for move
		for c in dpad.get_children():
			if str(c.name).begins_with("Pad_"):
				push_error("SMOKE_FAIL: legacy Pad_* button still under DPad: %s" % c.name)
				ok = false
	if scene.has_method("has_move_stick") and not scene.has_move_stick():
		push_error("SMOKE_FAIL: has_move_stick false")
		ok = false
	elif scene.has_method("has_move_stick"):
		print("SMOKE_OK has_move_stick")
	if not scene.dpad_has_no_text_labels():
		push_error("SMOKE_FAIL: move UI still has U/D/L/R/Search text labels")
		ok = false
	else:
		print("SMOKE_OK no U/D/L/R/Search text")

	# Stick quantize → set_pad via API already covered; also simulate stick_changed if present
	if scene.has_method("_on_move_stick_changed"):
		scene.debug_set_cell(sr, sc, false)
		r0 = int(scene.dragon_row)
		c0 = int(scene.dragon_col)
		scene._on_move_stick_changed(Vector2(0, -1))
		for i in 12:
			scene._process(0.05)
		scene._on_move_stick_changed(Vector2.ZERO)
		var r2: int = int(scene.dragon_row)
		var c2: int = int(scene.dragon_col)
		if r2 < r0 and c2 == c0:
			print("SMOKE_OK stick_changed north (%d,%d)->(%d,%d)" % [r0, c0, r2, c2])
		else:
			push_error("SMOKE_FAIL: stick_changed no north before=(%d,%d) after=(%d,%d)" % [r0, c0, r2, c2])
			ok = false
		# Diagonal should snap to dominant axis (here horizontal)
		scene.debug_set_cell(sr, sc, false)
		scene._on_move_stick_changed(Vector2(0.9, 0.2))
		for i in 12:
			scene._process(0.05)
		scene._on_move_stick_changed(Vector2.ZERO)
		if int(scene.dragon_col) > sc and int(scene.dragon_row) == sr:
			print("SMOKE_OK stick diagonal snaps to E")
		else:
			# east may be wall from spawn — just verify quantize helpers
			var q: Vector2i = scene._quantize_stick(Vector2(0.9, 0.2))
			if q.x == 1 and q.y == 0:
				print("SMOKE_OK quantize diagonal→E even if step blocked")
			else:
				push_error("SMOKE_FAIL: quantize diagonal got %s" % q)
				ok = false

	_finish(ok)


func _finish(ok: bool) -> void:
	if ok:
		print("SMOKE_DW_2D_DPAD_ONLY_OK")
		quit(0)
	else:
		print("SMOKE_DW_2D_DPAD_ONLY_FAIL")
		quit(1)
