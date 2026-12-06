extends SceneTree
## Screenshots for 2D maze v0 → Docs/screenshots/2d_*


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed: PackedScene = load("res://scenes/maze_2d/maze_2d.tscn")
	var scene: Node2D = packed.instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 30:
		await process_frame

	var out_dir := "/workspace/dragon-warrior/Docs/screenshots"
	var cam: Camera2D = scene.get_node("Camera2D")

	# Full map overview
	cam.position_smoothing_enabled = false
	cam.position = Vector2(15 * 32, 15 * 32)
	cam.zoom = Vector2(0.42, 0.42)
	for i in 8:
		await process_frame
	_save(out_dir + "/2d_full.png")
	print("SHOT 2d_full")

	# Spawn / entrance
	cam.position = Vector2(13.5 * 32, 29.5 * 32)
	cam.zoom = Vector2(1.4, 1.4)
	for i in 8:
		await process_frame
	_save(out_dir + "/2d_spawn.png")
	print("SHOT 2d_spawn")

	# Fortress area
	cam.position = Vector2(22.5 * 32, 7.5 * 32)
	cam.zoom = Vector2(1.2, 1.2)
	for i in 8:
		await process_frame
	_save(out_dir + "/2d_fortress.png")
	print("SHOT 2d_fortress")

	# Win
	scene.debug_set_cell(7, 22, true)
	for i in 10:
		await process_frame
	cam.position = scene.get_node("Dragon").position
	cam.zoom = Vector2(1.3, 1.3)
	for i in 8:
		await process_frame
	_save(out_dir + "/2d_win.png")
	print("SHOT 2d_win")
	print("SHOT_2D_DONE")
	quit(0)


func _save(path: String) -> void:
	var img: Image = get_root().get_viewport().get_texture().get_image()
	img.save_png(path)
