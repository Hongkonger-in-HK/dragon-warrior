extends SceneTree
## Fog8 Search: statues unwalkable; face statue + Search → brick explored.
## Expect SMOKE_DW_2D_SEARCH_OK
## Godot --headless --path /workspace/dragon-warrior -s res://scripts/smoke_2d_search.gd

const Data = preload("res://scripts/maze_2d_data.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("SMOKE_DW_2D_SEARCH_START")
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

	# --- Statues are walls ---
	for key in Data.LANDMARKS:
		var info: Dictionary = Data.LANDMARKS[key]
		var r: int = int(info["row"])
		var c: int = int(info["col"])
		if Data.can_walk(scene.matrix, r, c):
			push_error("SMOKE_FAIL: statue %s (%d,%d) still walkable" % [key, r, c])
			ok = false
		else:
			print("SMOKE_OK statue blocked ", key, " (", r, ",", c, ")")

	# Fortress still walkable
	if not Data.can_walk(scene.matrix, Data.FORTRESS_ROW0, Data.FORTRESS_COL0):
		push_error("SMOKE_FAIL: fortress cell not walkable")
		ok = false
	else:
		print("SMOKE_OK fortress still walkable")

	# Search button present
	if not scene.has_search_button():
		push_error("SMOKE_FAIL: SearchButton missing on DPad")
		ok = false
	else:
		print("SMOKE_OK SearchButton present")

	# Default facing north
	if int(scene.facing_dr) != -1 or int(scene.facing_dc) != 0:
		push_error("SMOKE_FAIL: default facing not north got (%s,%s)" % [scene.facing_dr, scene.facing_dc])
		ok = false
	else:
		print("SMOKE_OK default facing north")

	# Place dragon one cell south of elf (13,13) → cell (14,13), face north, Search
	var elf_r: int = int(Data.LANDMARKS["elf"]["row"])
	var elf_c: int = int(Data.LANDMARKS["elf"]["col"])
	var stand_r := elf_r + 1
	var stand_c := elf_c
	if not scene.debug_set_cell(stand_r, stand_c, true):
		push_error("SMOKE_FAIL: cannot place south of elf")
		ok = false
	else:
		print("SMOKE_OK placed at (", stand_r, ",", stand_c, ")")

	scene.debug_set_facing(-1, 0)
	var FOG_UNKNOWN := 0
	var brick: Dictionary = Data.STATUE_BRICKS["elf"]
	# Pick a far corner of NW brick that should still be unknown (not in R=1 of stand)
	var probe_r: int = int(brick["r0"])
	var probe_c: int = int(brick["c0"])
	# Ensure probe not in current R=1 disk
	if maxi(absi(probe_r - stand_r), absi(probe_c - stand_c)) <= 1:
		probe_r = int(brick["r0"])
		probe_c = int(brick["c1"])
	var before_state: int = scene.get_fog_state(probe_r, probe_c)
	print("SMOKE_INFO probe (", probe_r, ",", probe_c, ") before=", before_state)

	var hit: String = scene.try_search()
	for i in 5:
		await process_frame
	if hit != "elf":
		push_error("SMOKE_FAIL: try_search expected elf got '%s'" % hit)
		ok = false
	else:
		print("SMOKE_OK Search hit elf")

	# Entire elf brick at least explored (not UNKNOWN)
	var brick_ok := true
	var revealed := 0
	for r in range(int(brick["r0"]), int(brick["r1"]) + 1):
		for c in range(int(brick["c0"]), int(brick["c1"]) + 1):
			if scene.get_fog_state(r, c) == FOG_UNKNOWN:
				push_error("SMOKE_FAIL: elf brick cell (%d,%d) still unknown" % [r, c])
				brick_ok = false
				ok = false
			else:
				revealed += 1
	if brick_ok:
		print("SMOKE_OK elf NW brick explored cells=", revealed)

	# Miss: face empty, Search returns ""
	scene.debug_set_facing(1, 0)  # south into empty/path
	var miss: String = scene.try_search()
	if miss != "":
		push_error("SMOKE_FAIL: Search miss should return empty got '%s'" % miss)
		ok = false
	else:
		print("SMOKE_OK Search miss returns empty")

	# Facing updates on successful move
	scene.debug_set_cell(Data.SPAWN_ROW, Data.SPAWN_COL, true)
	scene.debug_set_facing(-1, 0)
	if Data.can_walk(scene.matrix, Data.SPAWN_ROW - 1, Data.SPAWN_COL):
		scene._try_step(-1, 0)
		if int(scene.facing_dr) != -1 or int(scene.facing_dc) != 0:
			push_error("SMOKE_FAIL: facing not updated after north step")
			ok = false
		else:
			print("SMOKE_OK facing tracks successful move")
	else:
		print("SMOKE_NOTE spawn north blocked; skip facing move check")

	# UI English sample
	var hint: Label = scene.get_node_or_null("UI/HintLabel")
	if hint == null or "Search" not in hint.text or "fortress" not in hint.text:
		push_error("SMOKE_FAIL: hint text=%s" % (hint.text if hint else "null"))
		ok = false
	else:
		print("SMOKE_OK hint English=", hint.text)

	# Win label text constant
	if str(scene.WIN_TEXT) != "You Win":
		push_error("SMOKE_FAIL: WIN_TEXT=%s" % scene.WIN_TEXT)
		ok = false
	else:
		print("SMOKE_OK WIN_TEXT=You Win")

	_finish(ok)


func _finish(ok: bool) -> void:
	if ok:
		print("SMOKE_DW_2D_SEARCH_OK")
		quit(0)
	else:
		print("SMOKE_DW_2D_SEARCH_FAIL")
		quit(1)
