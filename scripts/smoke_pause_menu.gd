extends SceneTree
## Shared pause + Maze keyboard / 80ms tween smoke.
## Expect SMOKE_DW_PAUSE_OK
## Godot --headless --path /workspace/dragon-warrior -s res://scripts/smoke_pause_menu.gd

const Data = preload("res://scripts/maze_2d_data.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("SMOKE_DW_PAUSE_START")
	var ok := true
	ok = _test_maze_pause_and_tween() and ok
	ok = await _test_scene_pause("res://scenes/deathmatch/deathmatch.tscn", "Deathmatch") and ok
	ok = await _test_scene_pause("res://scenes/doom/doom_trial.tscn", "Doom") and ok
	# Leave tree unpaused so the runner can quit cleanly.
	if paused:
		paused = false
	_finish(ok)


func _test_maze_pause_and_tween() -> bool:
	var ok := true
	var packed: PackedScene = load("res://scenes/maze_2d/maze_2d.tscn")
	if packed == null:
		push_error("SMOKE_FAIL: maze_2d.tscn")
		return false
	var scene: Node2D = packed.instantiate()
	root.add_child(scene)
	current_scene = scene
	# Drive a few frames via direct _process (avoid relying on idle while later paused).
	for i in 8:
		if scene.has_method("_process"):
			scene._process(0.05)

	var pm: Node = _pause_of(scene)
	if pm == null:
		push_error("SMOKE_FAIL: Maze PauseLayer missing")
		ok = false
	else:
		ok = _check_pause_buttons(pm, "Maze") and ok
		pm.open_pause()
		if not paused:
			push_error("SMOKE_FAIL: Maze open_pause did not pause tree")
			ok = false
		else:
			print("SMOKE_OK Maze tree paused")
		# Play should not step while paused even if _process is called.
		var sr := Data.SPAWN_ROW
		var sc := Data.SPAWN_COL
		scene.debug_set_cell(sr, sc, false)
		scene.set_pad_dir(-1, 0)
		for i in 10:
			scene._process(0.05)
		scene.set_pad_dir(0, 0)
		if int(scene.dragon_row) != sr or int(scene.dragon_col) != sc:
			push_error("SMOKE_FAIL: Maze moved while paused (%d,%d)" % [int(scene.dragon_row), int(scene.dragon_col)])
			ok = false
		else:
			print("SMOKE_OK Maze no move while paused")
		if pm.has_method("is_help_open"):
			pm._show_help()
			if not bool(pm.is_help_open()):
				push_error("SMOKE_FAIL: Maze Controls Help did not open")
				ok = false
			else:
				print("SMOKE_OK Maze Controls Help")
			pm._hide_help()
		var resume_btn: Button = pm.get_node_or_null("PausePanel/Buttons/ResumeButton")
		if resume_btn:
			resume_btn.pressed.emit()
		else:
			pm.close_pause(true)
		if paused:
			push_error("SMOKE_FAIL: Maze Resume left tree paused")
			ok = false
		else:
			print("SMOKE_OK Maze Resume unpaused")

	# 80ms tween + keyboard already covered in smoke_2d_move; do a short confirm here.
	if scene.has_method("try_input_step"):
		scene.debug_set_cell(Data.SPAWN_ROW, Data.SPAWN_COL, false)
		var from: Vector2 = scene.dragon.position
		var moved: bool = scene.try_input_step(-1, 0)
		if not moved or int(scene.dragon_row) != Data.SPAWN_ROW - 1:
			push_error("SMOKE_FAIL: Maze logic cell not immediate after step")
			ok = false
		elif not scene.dragon.position.is_equal_approx(from):
			push_error("SMOKE_FAIL: Maze sprite snapped before tween")
			ok = false
		else:
			scene._process(0.04)
			if scene.has_method("is_move_tweening") and not scene.is_move_tweening():
				push_error("SMOKE_FAIL: Maze tween ended too soon")
				ok = false
			scene._process(0.05)
			scene._process(0.05)
			if scene.has_method("is_move_tweening") and scene.is_move_tweening():
				push_error("SMOKE_FAIL: Maze tween still running")
				ok = false
			else:
				print("SMOKE_OK Maze 80ms visual tween")

	scene.queue_free()
	if paused:
		paused = false
	return ok


func _test_scene_pause(path: String, tag: String) -> bool:
	var packed: PackedScene = load(path)
	if packed == null:
		push_error("SMOKE_FAIL: %s missing %s" % [tag, path])
		return false
	var scene: Node = packed.instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 20:
		await process_frame
	var ok := true
	var pm: Node = _pause_of(scene)
	if pm == null:
		push_error("SMOKE_FAIL: %s PauseLayer missing" % tag)
		ok = false
	else:
		ok = _check_pause_buttons(pm, tag) and ok
		pm.open_pause()
		if not paused:
			push_error("SMOKE_FAIL: %s open_pause did not pause tree" % tag)
			ok = false
		else:
			print("SMOKE_OK %s tree paused" % tag)
		if tag == "Doom":
			if not bool(pm.capture_mouse_on_resume):
				push_error("SMOKE_FAIL: Doom capture_mouse_on_resume not set")
				ok = false
			elif DisplayServer.get_name() == "headless":
				print("SMOKE_OK Doom capture_mouse_on_resume (headless cannot toggle mouse_mode)")
			elif Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
				push_error("SMOKE_FAIL: Doom pause did not release mouse")
				ok = false
			else:
				print("SMOKE_OK Doom pause released mouse")
		pm.close_pause(true)
		if paused:
			push_error("SMOKE_FAIL: %s Resume left tree paused" % tag)
			ok = false
		else:
			print("SMOKE_OK %s Resume unpaused" % tag)
		if tag == "Doom" and DisplayServer.get_name() != "headless":
			if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
				push_error("SMOKE_FAIL: Doom Resume did not recapture mouse")
				ok = false
			else:
				print("SMOKE_OK Doom Resume recaptured mouse")
	if paused:
		paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	scene.queue_free()
	for i in 4:
		await process_frame
	return ok


func _pause_of(scene: Node) -> Node:
	if scene.has_method("get_pause_menu"):
		var pm: Node = scene.get_pause_menu()
		if pm:
			return pm
	return scene.get_node_or_null("PauseLayer")


func _check_pause_buttons(pm: Node, tag: String) -> bool:
	var ok := true
	if pm.get_node_or_null("PauseButton") == null:
		push_error("SMOKE_FAIL: %s PauseButton missing" % tag)
		ok = false
	for n in ["ResumeButton", "RestartButton", "HelpButton", "MenuButton"]:
		var path := "PausePanel/Buttons/%s" % n
		if pm.get_node_or_null(path) == null:
			push_error("SMOKE_FAIL: %s missing %s" % [tag, path])
			ok = false
	if ok:
		print("SMOKE_OK %s pause buttons present" % tag)
	return ok


func _finish(ok: bool) -> void:
	if paused:
		paused = false
	if ok:
		print("SMOKE_DW_PAUSE_OK")
		quit(0)
	else:
		print("SMOKE_DW_PAUSE_FAIL")
		quit(1)
