extends SceneTree
## Fortress entrance orientation smoke. Expect SMOKE_DW_FORTRESS_ORIENT_OK
## Godot --headless --path /workspace/dragon-warrior -s res://scripts/smoke_2d_fortress_orient.gd
## Hard: L1/L32→S, L33→E, L34→W, L35→E.
## Easy: L2→W, L3→S, L4→E, L5→N.
## Display 6–10: L6→S, L7→N, L8→N, L9→S, L10→W.
## Display 11–15: L11→N, L12→S, L13→N, L14→S, L15→W.
## Display 16–20: L16→S, L17→E, L18→E, L19→N, L20→N.
## Display 21–30: L21→S, L22→E, L23→W, L24→W, L25→S, L26→E, L27→S, L28→W, L29→W, L30→S.

const Data = preload("res://scripts/maze_2d_data.gd")
const Tex = preload("res://scripts/maze_2d_tex.gd")


func _init() -> void:
	call_deferred("_run")


func _check_level(id: int, want_dir: String, label: String) -> bool:
	Data.select_level(id)
	var ok := true
	if Data.FORTRESS_ENTRANCE != want_dir:
		push_error("SMOKE_FAIL: %s entrance want %s got %s" % [label, want_dir, Data.FORTRESS_ENTRANCE])
		ok = false
	else:
		print("SMOKE_OK %s entrance=%s display=%d" % [label, want_dir, Data.display_level_number(id)])
	var path: String = Data.fortress_sprite_path()
	var want_path: String
	match want_dir:
		"E":
			want_path = Data.FORTRESS_SPRITE_E
		"W":
			want_path = Data.FORTRESS_SPRITE_W
		"N":
			want_path = Data.FORTRESS_SPRITE_N
		_:
			want_path = Data.FORTRESS_SPRITE_S
	if path != want_path and not (want_dir == "S" and (path == Data.FORTRESS_SPRITE_S or path == Data.FORTRESS_SPRITE)):
		push_error("SMOKE_FAIL: %s path want %s got %s" % [label, want_path, path])
		ok = false
	elif not Tex.file_ok(path):
		push_error("SMOKE_FAIL: %s fortress missing %s" % [label, path])
		ok = false
	else:
		print("SMOKE_OK %s→%s path=%s" % [label, want_dir, path])
	var resolved: String = Data.fortress_sprite_path_resolved()
	if Tex.file_ok(want_path):
		if resolved != want_path and not (want_dir == "S" and (resolved == Data.FORTRESS_SPRITE_S or resolved == Data.FORTRESS_SPRITE)):
			push_error("SMOKE_FAIL: %s art exists but resolved=%s" % [label, resolved])
			ok = false
		else:
			print("SMOKE_OK %s loaded %s art" % [label, want_dir])
	return ok


func _run() -> void:
	print("SMOKE_DW_FORTRESS_ORIENT_START")
	var ok := true

	# Hard / legacy display 1,32–35
	ok = _check_level(1, "S", "L1") and ok
	ok = _check_level(2, "S", "L32(id2)") and ok
	ok = _check_level(3, "E", "L33(id3)") and ok
	ok = _check_level(4, "W", "L34(id4)") and ok
	ok = _check_level(5, "E", "L35(id5)") and ok

	# Easy display 2–5 (internal 6–9)
	ok = _check_level(6, "W", "EasyL2(id6)") and ok
	ok = _check_level(7, "S", "EasyL3(id7)") and ok
	ok = _check_level(8, "E", "EasyL4(id8)") and ok
	ok = _check_level(9, "N", "EasyL5(id9)") and ok

	# Display 6–10 (internal 10–14)
	ok = _check_level(10, "S", "L6(id10)") and ok
	ok = _check_level(11, "N", "L7(id11)") and ok
	ok = _check_level(12, "N", "L8(id12)") and ok
	ok = _check_level(13, "S", "L9(id13)") and ok
	ok = _check_level(14, "W", "L10(id14)") and ok

	# Display 11–15 (internal 15–19)
	ok = _check_level(15, "N", "L11(id15)") and ok
	ok = _check_level(16, "S", "L12(id16)") and ok
	ok = _check_level(17, "N", "L13(id17)") and ok
	ok = _check_level(18, "S", "L14(id18)") and ok
	ok = _check_level(19, "W", "L15(id19)") and ok

	# Display 16–20 (internal 20–24)
	ok = _check_level(20, "S", "L16(id20)") and ok
	ok = _check_level(21, "E", "L17(id21)") and ok
	ok = _check_level(22, "E", "L18(id22)") and ok
	ok = _check_level(23, "N", "L19(id23)") and ok
	ok = _check_level(24, "N", "L20(id24)") and ok

	# Display 21–30 (internal 25–34)
	ok = _check_level(25, "S", "L21(id25)") and ok
	ok = _check_level(26, "E", "L22(id26)") and ok
	ok = _check_level(27, "W", "L23(id27)") and ok
	ok = _check_level(28, "W", "L24(id28)") and ok
	ok = _check_level(29, "S", "L25(id29)") and ok
	ok = _check_level(30, "E", "L26(id30)") and ok
	ok = _check_level(31, "S", "L27(id31)") and ok
	ok = _check_level(32, "W", "L28(id32)") and ok
	ok = _check_level(33, "W", "L29(id33)") and ok
	ok = _check_level(34, "S", "L30(id34)") and ok

	# Display map
	var want_disp := {1: 1, 6: 2, 7: 3, 8: 4, 9: 5, 10: 6, 11: 7, 12: 8, 13: 9, 14: 10, 15: 11, 16: 12, 17: 13, 18: 14, 19: 15, 20: 16, 21: 17, 22: 18, 23: 19, 24: 20, 25: 21, 26: 22, 27: 23, 28: 24, 29: 25, 30: 26, 31: 27, 32: 28, 33: 29, 34: 30, 2: 32, 3: 33, 4: 34, 5: 35}
	for id in want_disp:
		if Data.display_level_number(int(id)) != int(want_disp[id]):
			push_error("SMOKE_FAIL: display id %d want %d got %d" % [id, want_disp[id], Data.display_level_number(int(id))])
			ok = false
	print("SMOKE_OK display map 1-30/32-35")

	# Place one easy level scene (north gate) to confirm texture
	Data.select_level(9)
	var packed: PackedScene = load("res://scenes/maze_2d/maze_2d.tscn")
	if packed == null:
		push_error("SMOKE_FAIL: maze_2d.tscn")
		_finish(false)
		return
	var scene: Node2D = packed.instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 20:
		await process_frame

	if scene.fortress_sprite == null or scene.fortress_sprite.texture == null:
		push_error("SMOKE_FAIL: fortress texture null after place")
		ok = false
	else:
		print("SMOKE_OK fortress texture placed (EasyL5 N)")

	Data.select_level(1)
	_finish(ok)


func _finish(ok: bool) -> void:
	if ok:
		print("SMOKE_DW_FORTRESS_ORIENT_OK")
		quit(0)
	else:
		print("SMOKE_DW_FORTRESS_ORIENT_FAIL")
		quit(1)
