extends SceneTree
## DM move UI = classic DPad (no virtual joystick). Expect SMOKE_DW_DM_DPAD_MOVE_OK
## Legacy filename kept so existing runners still invoke this script.
func _init():
	call_deferred("_run")
func _run():
	print("SMOKE_DW_DM_DPAD_MOVE_START")
	var ok := true
	var packed: PackedScene = load("res://scenes/deathmatch/deathmatch.tscn")
	if packed == null:
		push_error("SMOKE_FAIL: deathmatch.tscn")
		quit(1); return
	var scene = packed.instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 40:
		await process_frame
	var move_root = scene.get_node_or_null("UI/DPadMove")
	var atk = scene.get_node_or_null("UI/DPadAtk")
	if move_root == null:
		push_error("SMOKE_FAIL: DPadMove missing"); ok = false
	else:
		if move_root.get_node_or_null("MoveStick") != null:
			push_error("SMOKE_FAIL: MoveStick still present"); ok = false
		var pad_n := 0
		for c in move_root.get_children():
			if str(c.name).begins_with("Pad_"):
				pad_n += 1
		if pad_n < 5:
			push_error("SMOKE_FAIL: DPadMove Pad_ count=%d want>=5" % pad_n); ok = false
		else:
			print("SMOKE_OK DM DPadMove pads=", pad_n)
	if atk == null or atk.get_child_count() < 5:
		push_error("SMOKE_FAIL: DPadAtk incomplete"); ok = false
	else:
		print("SMOKE_OK DPadAtk children=", atk.get_child_count())
	var src := FileAccess.get_file_as_string("res://scripts/deathmatch_game.gd")
	if "virtual_joystick" in src or "MoveStick" in src or "_make_move_stick" in src:
		push_error("SMOKE_FAIL: DM still references joystick/MoveStick"); ok = false
	else:
		print("SMOKE_OK DM source has no joystick")
	if 'DPadMove", true)' not in src:
		push_error("SMOKE_FAIL: DPadMove not built via _make_dpad_block(..., true)"); ok = false
	else:
		print("SMOKE_OK DPadMove via _make_dpad_block is_move")
	if move_root != null:
		var up = move_root.get_node_or_null("Pad_up")
		if up != null:
			up.emit_signal("button_down")
			if int(scene._pad_dr) == -1 and int(scene._pad_dc) == 0:
				print("SMOKE_OK DM DPad up→N")
			else:
				push_error("SMOKE_FAIL: DPad up dir %s,%s" % [scene._pad_dr, scene._pad_dc]); ok = false
			up.emit_signal("button_up")
			if int(scene._pad_dr) == 0 and int(scene._pad_dc) == 0:
				print("SMOKE_OK DM DPad release stops")
			else:
				push_error("SMOKE_FAIL: DPad release"); ok = false
		else:
			push_error("SMOKE_FAIL: Pad_up missing"); ok = false
	if ok:
		print("SMOKE_DW_DM_DPAD_MOVE_OK")
		print("SMOKE_DW_DM_VIRTUAL_JOYSTICK_OK")
		quit(0)
	else:
		print("SMOKE_DW_DM_DPAD_MOVE_FAIL")
		quit(1)
