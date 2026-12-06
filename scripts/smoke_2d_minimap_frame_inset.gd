extends SceneTree
## Minimap metal frame inset: full 30×30 (incl. row 0) visible inside hollow in HUD + expanded.
## Expect SMOKE_DW_MINIMAP_FRAME_INSET_OK
## Godot --headless --path /workspace/dragon-warrior -s res://scripts/smoke_2d_minimap_frame_inset.gd

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("SMOKE_DW_MINIMAP_FRAME_INSET_START")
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

	if not scene.has_method("minimap_content_inside_frame_hole"):
		push_error("SMOKE_FAIL: missing minimap_content_inside_frame_hole helper")
		_finish(false)
		return

	# --- Measured art constants ---
	var frac: float = scene.minimap_frame_content_frac()
	# 360/512 = 0.703125 (hole 368 − 2×4 safe)
	if frac < 0.68 or frac > 0.73:
		push_error("SMOKE_FAIL: content_frac=%s expected ~0.703" % frac)
		ok = false
	else:
		print("SMOKE_OK content_frac=", frac)

	# --- HUD mode: content inside hole; pad clears top metal ---
	if scene.is_minimap_expanded():
		scene.set_minimap_expanded(false)
		for i in 8:
			await process_frame
	ok = _check_mode(scene, "HUD", ok)

	# --- Expanded near-fullscreen ---
	scene.set_minimap_expanded(true)
	for i in 8:
		await process_frame
	if not scene.is_minimap_expanded():
		push_error("SMOKE_FAIL: failed to expand minimap")
		ok = false
	ok = _check_mode(scene, "EXPANDED", ok)

	# --- Content image still 30×30 both modes ---
	if scene.minimap_image_side() != 30:
		push_error("SMOKE_FAIL: content side=%s expected 30" % scene.minimap_image_side())
		ok = false
	else:
		print("SMOKE_OK content image 30×30")

	# Back to HUD and re-check (toggle path)
	scene.toggle_minimap_mode()
	for i in 8:
		await process_frame
	ok = _check_mode(scene, "HUD_AFTER_TOGGLE", ok)

	_finish(ok)


func _check_mode(scene: Node2D, label: String, ok: bool) -> bool:
	var content: float = scene.minimap_content_side_px()
	var outer: float = scene.minimap_frame_outer_side_px()
	var pad: float = scene.minimap_frame_pad_px()
	print("SMOKE_NOTE %s content=%.2f outer=%.2f pad=%.2f" % [label, content, outer, pad])
	if content <= 0.0 or outer <= content:
		push_error("SMOKE_FAIL: %s outer must exceed content (c=%.2f o=%.2f)" % [label, content, outer])
		ok = false
	# Pad must be > old 0.12*side (which clipped row 0); expect ~0.211*side
	var min_pad := content * 0.18
	if pad + 0.01 < min_pad:
		push_error("SMOKE_FAIL: %s pad=%.2f too thin (need >= %.2f to clear top row)" % [label, pad, min_pad])
		ok = false
	else:
		print("SMOKE_OK %s pad=%.2f clears metal (min %.2f)" % [label, pad, min_pad])
	if not scene.minimap_content_inside_frame_hole():
		push_error("SMOKE_FAIL: %s content not inside frame hole (row 0 would be clipped)" % label)
		ok = false
	else:
		print("SMOKE_OK %s content inside frame hole (30×30 incl. row 0)" % label)
	# Top-edge clearance: pad >= hole_inset_px + safe_band
	var hole_inset_px := outer * (72.0 / 512.0)
	var safe_band := outer * (4.0 / 512.0)
	var top_clear := pad - hole_inset_px
	if top_clear + 0.01 < safe_band:
		push_error(
			"SMOKE_FAIL: %s top clearance=%.2f < safe=%.2f (metal covers row 0)"
			% [label, top_clear, safe_band]
		)
		ok = false
	else:
		print("SMOKE_OK %s top clearance=%.2f (safe=%.2f)" % [label, top_clear, safe_band])
	return ok


func _finish(ok: bool) -> void:
	if ok:
		print("SMOKE_DW_MINIMAP_FRAME_INSET_OK")
	else:
		print("SMOKE_DW_MINIMAP_FRAME_INSET_FAIL")
	quit(0 if ok else 1)
