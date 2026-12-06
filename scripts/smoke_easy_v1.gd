extends SceneTree
## Headless smoke: load main, wait a few frames, verify tiles + dragon + gate.
## Run: Godot --headless --path /workspace/dragon-warrior -s res://scripts/smoke_easy_v1.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("SMOKE_DW_EASY_V1_START")
	var packed: PackedScene = load("res://scenes/main.tscn")
	if packed == null:
		push_error("SMOKE_FAIL: main.tscn failed to load")
		quit(1)
		return
	var main: Node = packed.instantiate()
	root.add_child(main)
	current_scene = main
	for i in 12:
		await process_frame

	var ok := true
	var tiles := [
		"LevelRoot/LevelEasy/Tiles/TileNW",
		"LevelRoot/LevelEasy/Tiles/TileNE",
		"LevelRoot/LevelEasy/Tiles/TileSW",
		"LevelRoot/LevelEasy/Tiles/TileSE",
	]
	for p in tiles:
		var n := main.get_node_or_null(p)
		if n == null:
			push_error("SMOKE_FAIL: missing ", p)
			ok = false
		else:
			var marker := n.get_node_or_null("StatueMarker")
			if marker == null:
				push_error("SMOKE_FAIL: no StatueMarker on ", p)
				ok = false
			else:
				print("SMOKE_OK tile ", p, " marker=", marker.global_position)

	var dragon := main.get_node_or_null("LevelRoot/LevelEasy/Entities/Dragon")
	if dragon == null:
		push_error("SMOKE_FAIL: Dragon missing")
		ok = false
	else:
		print("SMOKE_OK dragon at ", dragon.global_position)
		if not dragon.is_in_group("player"):
			push_error("SMOKE_FAIL: Dragon not in player group")
			ok = false

	var gate := main.get_node_or_null("LevelRoot/LevelEasy/Tiles/TileNE/Castle/CastleGate")
	if gate == null:
		push_error("SMOKE_FAIL: CastleGate missing")
		ok = false
	else:
		print("SMOKE_OK gate at ", gate.global_position)

	var gm := main.get_tree().get_first_node_in_group("game_manager")
	if gm == null:
		push_error("SMOKE_FAIL: game_manager group empty")
		ok = false
	else:
		print("SMOKE_OK game_manager=", gm.name)

	if ok:
		print("SMOKE_DW_EASY_V1_OK")
		quit(0)
	else:
		print("SMOKE_DW_EASY_V1_FAIL")
		quit(1)
