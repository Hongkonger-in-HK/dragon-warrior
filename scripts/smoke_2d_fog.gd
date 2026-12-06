extends SceneTree
## 2D maze Fog of War + Minimap smoke (Fog8 pack: Chebyshev R=1). Expect SMOKE_DW_2D_FOG_OK
## Godot --headless --path /workspace/dragon-warrior -s res://scripts/smoke_2d_fog.gd

const Data = preload("res://scripts/maze_2d_data.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("SMOKE_DW_2D_FOG_START")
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

	var fog_sprite: Node = scene.get_node_or_null("FogLayer/FogSprite")
	if fog_sprite == null:
		push_error("SMOKE_FAIL: FogLayer/FogSprite missing")
		ok = false
	else:
		print("SMOKE_OK fog mask node FogLayer/FogSprite")

	var minimap: Node = scene.get_node_or_null("UI/Minimap")
	if minimap == null:
		push_error("SMOKE_FAIL: UI/Minimap missing")
		ok = false
	else:
		print("SMOKE_OK minimap node UI/Minimap")

	# Fog radius must be 1
	if int(scene.FOG_RADIUS) != 1:
		push_error("SMOKE_FAIL: FOG_RADIUS=%s expected 1" % scene.FOG_RADIUS)
		ok = false
	else:
		print("SMOKE_OK FOG_RADIUS=1")

	var cell: Array = scene.get_dragon_row_col()
	if int(cell[0]) != Data.SPAWN_ROW or int(cell[1]) != Data.SPAWN_COL:
		push_error("SMOKE_FAIL: not at spawn (%s,%s)" % [cell[0], cell[1]])
		ok = false
	else:
		print("SMOKE_OK spawn (29,13)")

	var sr := Data.SPAWN_ROW
	var sc := Data.SPAWN_COL
	var FOG_VISIBLE := 2
	var FOG_UNKNOWN := 0

	if scene.get_fog_state(sr, sc) != FOG_VISIBLE:
		push_error("SMOKE_FAIL: spawn not visible state=%s" % scene.get_fog_state(sr, sc))
		ok = false
	else:
		print("SMOKE_OK spawn cell visible")

	# All cells within Chebyshev R=1 should be visible; count ≤ 9
	var vis_ok := true
	var vis_count := 0
	for r in range(sr - 1, sr + 2):
		for c in range(sc - 1, sc + 2):
			if not Data.in_bounds(r, c):
				continue
			var dist := maxi(absi(r - sr), absi(c - sc))
			if dist > 1:
				continue
			vis_count += 1
			if scene.get_fog_state(r, c) != FOG_VISIBLE:
				push_error("SMOKE_FAIL: expected visible (%d,%d) got %s" % [r, c, scene.get_fog_state(r, c)])
				vis_ok = false
				ok = false
	if vis_ok:
		print("SMOKE_OK Chebyshev R=1 around spawn all visible count=", vis_count)

	var total_vis: int = scene.count_visible()
	if total_vis > 9:
		push_error("SMOKE_FAIL: visible count %d > 9" % total_vis)
		ok = false
	else:
		print("SMOKE_OK visible_count=", total_vis, " ≤9")

	# Cell at Chebyshev dist 2 must NOT be forced visible by R=2 (may be OOB near edge)
	var far_r := sr - 2
	var far_c := sc
	if Data.in_bounds(far_r, far_c):
		if scene.get_fog_state(far_r, far_c) == FOG_VISIBLE:
			push_error("SMOKE_FAIL: R=2 cell (%d,%d) should not be visible under R=1" % [far_r, far_c])
			ok = false
		else:
			print("SMOKE_OK R=2 cell not visible under R=1 state=", scene.get_fog_state(far_r, far_c))

	if scene.get_fog_state(0, 0) != FOG_UNKNOWN:
		push_error("SMOKE_FAIL: (0,0) should be unknown")
		ok = false
	else:
		print("SMOKE_OK distant (0,0) still unknown")

	var explored_before: int = scene.get_explored_count()
	print("SMOKE_INFO explored_before=", explored_before)

	var stepped := false
	if Data.can_walk(scene.matrix, sr - 1, sc):
		stepped = scene._try_step(-1, 0)
	elif Data.can_walk(scene.matrix, sr, sc + 1):
		stepped = scene._try_step(0, 1)
	elif Data.can_walk(scene.matrix, sr, sc - 1):
		stepped = scene._try_step(0, -1)
	else:
		stepped = scene.debug_set_cell(sr - 1, sc, true)

	for i in 5:
		await process_frame

	if not stepped:
		push_error("SMOKE_FAIL: could not simulate a step")
		ok = false
	else:
		print("SMOKE_OK simulated step to (", scene.dragon_row, ",", scene.dragon_col, ")")

	var explored_after: int = scene.get_explored_count()
	print("SMOKE_INFO explored_after=", explored_after)

	var spawn_state: int = scene.get_fog_state(sr, sc)
	if spawn_state == FOG_UNKNOWN:
		push_error("SMOKE_FAIL: old spawn became unknown")
		ok = false
	else:
		print("SMOKE_OK old spawn remains explored/visible state=", spawn_state)

	if explored_after < explored_before:
		push_error("SMOKE_FAIL: explored shrunk %d → %d" % [explored_before, explored_after])
		ok = false
	elif explored_after > explored_before:
		print("SMOKE_OK explored increased ", explored_before, " → ", explored_after)
	else:
		print("SMOKE_OK explored stable with old cell retained count=", explored_after)

	if scene.get_fog_state(scene.dragon_row, scene.dragon_col) != FOG_VISIBLE:
		push_error("SMOKE_FAIL: new dragon cell not visible")
		ok = false
	else:
		print("SMOKE_OK new dragon cell visible")

	var post_vis: int = scene.count_visible()
	if post_vis > 9:
		push_error("SMOKE_FAIL: after step visible %d > 9" % post_vis)
		ok = false
	else:
		print("SMOKE_OK after step visible_count=", post_vis, " ≤9")

	_finish(ok)


func _finish(ok: bool) -> void:
	if ok:
		print("SMOKE_DW_2D_FOG_OK")
		quit(0)
	else:
		print("SMOKE_DW_2D_FOG_FAIL")
		quit(1)
