extends SceneTree
## Minimap always full 30×30; click toggles HUD ↔ near-fullscreen; trees = B only.
## Exterior = Fog black (no ExteriorTrees); minimap frame = ui_minimap_frame.png; unknown = solid black.
## Fog edge pad covers tree overflow; entrance south seal 3 trees unmasked by Fog; expanded click shrinks via MinimapHit.
## Expect SMOKE_DW_2D_MINIMAP_TOGGLE_OK
## Godot --headless --path /workspace/dragon-warrior -s res://scripts/smoke_2d_minimap_toggle.gd

const Data = preload("res://scripts/maze_2d_data.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("SMOKE_DW_2D_MINIMAP_TOGGLE_START")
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

	# --- Zoom ~2.0 ---
	var z: float = scene.get_camera_zoom()
	if z < 1.8 or z > 2.2:
		push_error("SMOKE_FAIL: camera zoom=%s expected ~2.0" % z)
		ok = false
	else:
		print("SMOKE_OK camera.zoom=", z)

	# --- Minimap frame present (ui_minimap_frame.png) ---
	if not scene.has_minimap_frame():
		push_error("SMOKE_FAIL: MinimapFrame missing")
		ok = false
	else:
		print("SMOKE_OK MinimapFrame present")
	if not scene.uses_frame_texture():
		push_error("SMOKE_FAIL: MinimapFrame should be TextureRect + ui_minimap_frame.png")
		ok = false
	else:
		print("SMOKE_OK frame TextureRect + ui_minimap_frame.png")
	var frame_path: String = scene._frame_path_for_mode()
	if "ui_minimap_frame.png" not in frame_path:
		push_error("SMOKE_FAIL: must use ui_minimap_frame.png path=%s" % frame_path)
		ok = false
	else:
		print("SMOKE_OK frame path=", frame_path)
	if "parchment" in frame_path:
		push_error("SMOKE_FAIL: parchment path still formal %s" % frame_path)
		ok = false
	if scene.has_minimap_frame_art():
		print("SMOKE_OK frame PNG present")
	else:
		print("SMOKE_NOTE frame placeholder (PNG missing)")

	# --- Content always 30×30; default = corner HUD (not expanded) ---
	if scene.is_minimap_expanded():
		push_error("SMOKE_FAIL: minimap should default to corner HUD")
		ok = false
	else:
		print("SMOKE_OK default corner HUD")
	if scene.minimap_image_side() != 30:
		push_error("SMOKE_FAIL: content side=%s expected 30" % scene.minimap_image_side())
		ok = false
	else:
		print("SMOKE_OK content always 30×30")

	var hud_side: float = scene.minimap_rect.custom_minimum_size.x
	var vp := scene.get_viewport().get_visible_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		vp = Vector2(1280, 720)
	var short_side := minf(vp.x, vp.y)
	var hud_ratio := hud_side / short_side
	if hud_ratio < 0.25 or hud_ratio > 0.40:
		push_error("SMOKE_FAIL: HUD size ratio=%s expected ~0.28–0.35" % hud_ratio)
		ok = false
	else:
		print("SMOKE_OK HUD size ratio=", hud_ratio)

	# --- Toggle to near-fullscreen (API) ---
	scene.toggle_minimap_mode()
	for i in 3:
		await process_frame
	if not scene.is_minimap_expanded():
		push_error("SMOKE_FAIL: after toggle expected expanded")
		ok = false
	else:
		print("SMOKE_OK toggled to near-fullscreen")
	if scene.minimap_image_side() != 30:
		push_error("SMOKE_FAIL: expanded content side=%s (must stay 30)" % scene.minimap_image_side())
		ok = false
	else:
		print("SMOKE_OK expanded content still 30×30")
	if "ui_minimap_frame.png" not in scene._frame_path_for_mode():
		push_error("SMOKE_FAIL: expanded still frame path=%s" % scene._frame_path_for_mode())
		ok = false
	else:
		print("SMOKE_OK expanded ui_minimap_frame.png")
	## Outer metal frame is near-fullscreen; content sits inset (~frac 0.70 of outer).
	var exp_outer: float = scene.minimap_frame_outer_side_px()
	var exp_outer_ratio := exp_outer / short_side
	if exp_outer_ratio < 0.80 or exp_outer_ratio > 0.98:
		push_error("SMOKE_FAIL: expanded OUTER ratio=%s expected ~0.85–0.95" % exp_outer_ratio)
		ok = false
	else:
		print("SMOKE_OK expanded OUTER size ratio=", exp_outer_ratio)
	var exp_side: float = scene.minimap_rect.custom_minimum_size.x
	var exp_content_ratio := exp_side / short_side
	## Content ≈ outer * 0.703 → ~0.60–0.70 of short_side when outer ~0.90
	if exp_content_ratio < 0.55 or exp_content_ratio > 0.80:
		push_error("SMOKE_FAIL: expanded content ratio=%s expected ~0.60–0.70 (inset in frame)" % exp_content_ratio)
		ok = false
	else:
		print("SMOKE_OK expanded content size ratio=", exp_content_ratio)

	# --- Toggle back to HUD (API) ---
	scene.toggle_minimap_mode()
	for i in 3:
		await process_frame
	if scene.is_minimap_expanded() or scene.minimap_image_side() != 30:
		push_error("SMOKE_FAIL: toggle back HUD failed expanded=%s side=%s" % [
			scene.is_minimap_expanded(), scene.minimap_image_side()
		])
		ok = false
	else:
		print("SMOKE_OK toggled back to corner HUD; content 30×30")

	# --- Click path: HUD → expanded → HUD (must shrink on second click) ---
	if not scene.has_minimap_hit():
		push_error("SMOKE_FAIL: MinimapHit missing")
		ok = false
	else:
		print("SMOKE_OK MinimapHit present")
	scene.simulate_minimap_click()
	for i in 3:
		await process_frame
	if not scene.is_minimap_expanded():
		push_error("SMOKE_FAIL: click should expand")
		ok = false
	else:
		print("SMOKE_OK click → expanded")
	## Wait past debounce (real time — headless frames can be instant).
	await create_timer(0.28).timeout
	scene.simulate_minimap_click()
	for i in 3:
		await process_frame
	if scene.is_minimap_expanded():
		push_error("SMOKE_FAIL: second click must shrink to HUD")
		ok = false
	else:
		print("SMOKE_OK expanded → click → HUD")

	# --- Statues: unwalkable + path visual (not wall color) ---
	for key in Data.LANDMARKS:
		var info: Dictionary = Data.LANDMARKS[key]
		var r: int = int(info["row"])
		var c: int = int(info["col"])
		if Data.can_walk(scene.matrix, r, c):
			push_error("SMOKE_FAIL: statue %s walkable" % key)
			ok = false
		elif scene.cell_visual_is_wall_color(r, c):
			push_error("SMOKE_FAIL: statue %s still wall-colored" % key)
			ok = false
		elif scene.is_tree_cell(r, c):
			push_error("SMOKE_FAIL: statue %s classified as tree" % key)
			ok = false
		else:
			print("SMOKE_OK statue ", key, " blocked + path visual")

	# --- Forest: wall cells are trees; only B ---
	if not scene.uses_tree_b_only():
		push_error("SMOKE_FAIL: tree sprites must be B only")
		ok = false
	else:
		print("SMOKE_OK tree B only")
	var tree_cells := 0
	for r in range(Data.SIZE):
		for c in range(Data.SIZE):
			if scene.is_tree_cell(r, c):
				tree_cells += 1
	var tree_spr: int = scene.count_tree_sprites()
	if tree_cells < 10:
		push_error("SMOKE_FAIL: too few tree cells %d" % tree_cells)
		ok = false
	else:
		print("SMOKE_OK tree_cells=", tree_cells)
	if tree_spr != tree_cells:
		push_error("SMOKE_FAIL: tree sprites %d != tree cells %d" % [tree_spr, tree_cells])
		ok = false
	else:
		print("SMOKE_OK tree sprites match cells=", tree_spr)
	if scene.cell_visual_is_wall_color(0, 0):
		push_error("SMOKE_FAIL: (0,0) still reports wall color fill")
		ok = false
	else:
		print("SMOKE_OK no solid COLOR_WALL floor fill")

	if scene.has_grass_tiles():
		print("SMOKE_OK grass tile PNGs present")
	else:
		print("SMOKE_NOTE grass tiles missing; fallback color path")

	# --- Exterior = Fog black; NO ExteriorTrees ring ---
	if scene.has_exterior_tree_ring():
		push_error("SMOKE_FAIL: ExteriorTrees ring must be abolished")
		ok = false
	else:
		print("SMOKE_OK ExteriorTrees abolished")
	if scene.exterior_ring_cells() != 0:
		push_error("SMOKE_FAIL: exterior ring cells must be 0 got %s" % scene.exterior_ring_cells())
		ok = false
	else:
		print("SMOKE_OK exterior_ring_cells=0")
	if scene.exterior_uses_real_tree_sprites():
		push_error("SMOKE_FAIL: exterior must not use tree sprites")
		ok = false
	else:
		print("SMOKE_OK exterior no tree sprites")
	var ext_n: int = scene.count_exterior_tree_sprites()
	if ext_n != 0:
		push_error("SMOKE_FAIL: exterior sprite count must be 0 got %d" % ext_n)
		ok = false
	else:
		print("SMOKE_OK exterior sprite count=0")
	var clear_c: Color = scene.world_clear_color()
	## Must be Fog-black (near 0,0,0), not gray/green.
	if clear_c.r > 0.05 or clear_c.g > 0.05 or clear_c.b > 0.05:
		push_error("SMOKE_FAIL: world clear not Fog black %s" % clear_c)
		ok = false
	else:
		print("SMOKE_OK world clear Fog black=", clear_c)

	# --- Minimap unknown = solid black; no parchment paper ---
	var unk: Color = scene.minimap_unknown_color()
	if not (unk.a >= 0.95 and unk.r < 0.05 and unk.g < 0.05 and unk.b < 0.05):
		push_error("SMOKE_FAIL: minimap unknown must be opaque black %s" % unk)
		ok = false
	else:
		print("SMOKE_OK minimap unknown solid black=", unk)
	if scene.has_minimap_paper():
		push_error("SMOKE_FAIL: MinimapPaper underlay must be abolished")
		ok = false
	else:
		print("SMOKE_OK MinimapPaper abolished")
	if scene.uses_parchment_paper_texture():
		push_error("SMOKE_FAIL: parchment_paper must not be formal underlay")
		ok = false
	else:
		print("SMOKE_OK no parchment_paper underlay")
	if scene.minimap_unknown_shows_parchment():
		push_error("SMOKE_FAIL: minimap unknown must not show parchment")
		ok = false
	else:
		print("SMOKE_OK minimap unknown → solid black (not parchment)")

	var mm: Control = scene.get_node_or_null("UI/Minimap")
	if mm == null:
		push_error("SMOKE_FAIL: Minimap missing")
		ok = false
	else:
		print("SMOKE_OK Minimap present filter=", mm.mouse_filter)
	var hit: Control = scene.get_node_or_null("UI/MinimapHit")
	if hit == null or hit.mouse_filter != Control.MOUSE_FILTER_STOP:
		push_error("SMOKE_FAIL: MinimapHit not clickable filter=%s" % (hit.mouse_filter if hit else -1))
		ok = false
	else:
		print("SMOKE_OK MinimapHit mouse_filter STOP")

	# --- Fog edge pad covers tree canopy overflow ---
	if not scene.fog_mask_covers_tree_overflow():
		push_error("SMOKE_FAIL: fog edge pad too small pad=%s" % scene.fog_edge_pad_px())
		ok = false
	else:
		print("SMOKE_OK fog edge pad=", scene.fog_edge_pad_px())

	# --- Entrance south seal (3 trees); still no ExteriorTrees ring ---
	if not scene.has_entrance_seal_trees():
		push_error("SMOKE_FAIL: entrance seal trees expected 3 got %s" % scene.count_entrance_seal_trees())
		ok = false
	else:
		print("SMOKE_OK entrance seal trees=", scene.count_entrance_seal_trees())

	# --- EntranceSeal must not be covered by Fog (Jacky: no black seam on south trees) ---
	if not scene.entrance_seal_unmasked_by_fog():
		push_error("SMOKE_FAIL: EntranceSeal still masked by Fog (need root z>=11)")
		ok = false
	else:
		print("SMOKE_OK EntranceSeal unmasked by Fog (above FogSprite)")

	_finish(ok)


func _finish(ok: bool) -> void:
	if ok:
		print("SMOKE_DW_2D_MINIMAP_TOGGLE_OK")
		quit(0)
	else:
		print("SMOKE_DW_2D_MINIMAP_TOGGLE_FAIL")
		quit(1)
