extends SceneTree
## Minimap outer metal frame must be fully on-screen (esp. right) in HUD + expanded.
## Expect SMOKE_DW_MINIMAP_FRAME_RIGHT_OK
## Godot --headless --path /workspace/dragon-warrior -s res://scripts/smoke_2d_minimap_frame_right.gd

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("SMOKE_DW_MINIMAP_FRAME_RIGHT_START")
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

	if not scene.has_method("minimap_frame_fully_on_screen"):
		push_error("SMOKE_FAIL: missing minimap_frame_fully_on_screen")
		_finish(false)
		return

	# --- HUD ---
	if scene.is_minimap_expanded():
		scene.set_minimap_expanded(false)
		for i in 8:
			await process_frame
	ok = _check_mode(scene, "HUD", ok)

	# --- Expanded ---
	scene.set_minimap_expanded(true)
	for i in 8:
		await process_frame
	if not scene.is_minimap_expanded():
		push_error("SMOKE_FAIL: failed to expand")
		ok = false
	ok = _check_mode(scene, "EXPANDED", ok)

	# --- Toggle back ---
	scene.toggle_minimap_mode()
	for i in 8:
		await process_frame
	ok = _check_mode(scene, "HUD_AFTER_TOGGLE", ok)

	# Content still inside hole (regression vs inset pack)
	if scene.has_method("minimap_content_inside_frame_hole"):
		if not scene.minimap_content_inside_frame_hole():
			push_error("SMOKE_FAIL: content not inside frame hole after right-edge fix")
			ok = false
		else:
			print("SMOKE_OK content still inside frame hole")

	_finish(ok)


func _check_mode(scene: Node2D, label: String, ok: bool) -> bool:
	var content: float = scene.minimap_content_side_px()
	var outer: float = scene.minimap_frame_outer_side_px()
	var pad: float = scene.minimap_frame_pad_px()
	var vp: Vector2 = scene.get_viewport().get_visible_rect().size
	print(
		"SMOKE_NOTE %s content=%.2f outer=%.2f pad=%.2f vp=%.0fx%.0f"
		% [label, content, outer, pad, vp.x, vp.y]
	)
	if outer <= content:
		push_error("SMOKE_FAIL: %s outer must exceed content" % label)
		ok = false
	# Outer must fit in viewport with edge margin
	if outer > vp.x + 0.5 or outer > vp.y + 0.5:
		push_error("SMOKE_FAIL: %s outer=%.2f exceeds viewport %.0fx%.0f" % [label, outer, vp.x, vp.y])
		ok = false
	else:
		print("SMOKE_OK %s outer fits viewport" % label)

	if not scene.minimap_frame_fully_on_screen():
		push_error("SMOKE_FAIL: %s frame not fully on screen (right/edges clipped)" % label)
		ok = false
	else:
		print("SMOKE_OK %s frame fully on screen (incl. right)" % label)

	# Explicit right-edge check via offsets / global rect
	var frame: Control = scene.minimap_frame
	if frame:
		var r: Rect2 = frame.get_global_rect()
		if r.size.x > 1.0:
			var right_overflow := (r.position.x + r.size.x) - vp.x
			print("SMOKE_NOTE %s right_overflow=%.2f (want <= 0.5)" % [label, right_overflow])
			if right_overflow > 0.5:
				push_error("SMOKE_FAIL: %s right edge overflows by %.2f" % [label, right_overflow])
				ok = false
			else:
				print("SMOKE_OK %s right edge clear" % label)
		else:
			# Anchor top-right HUD: offset_right + pad math
			if not scene.is_minimap_expanded():
				var right_inset := -frame.offset_right
				print("SMOKE_NOTE %s HUD right_inset=%.2f (want >= 0)" % [label, right_inset])
				if right_inset < -0.5:
					push_error("SMOKE_FAIL: %s HUD frame offset_right past screen (%.2f)" % [label, frame.offset_right])
					ok = false
				else:
					print("SMOKE_OK %s HUD right inset=%.2f" % [label, right_inset])
	return ok


func _finish(ok: bool) -> void:
	if ok:
		print("SMOKE_DW_MINIMAP_FRAME_RIGHT_OK")
	else:
		print("SMOKE_DW_MINIMAP_FRAME_RIGHT_FAIL")
	quit(0 if ok else 1)
