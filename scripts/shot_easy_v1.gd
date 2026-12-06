extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	print("SHOT_EASY_V1_START")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	for i in 30:
		await process_frame
		RenderingServer.force_draw()
	# Orbit-ish: use cutscene cam briefly for overview, then back — or just screenshot player view
	# Raise player camera pitch for a readable overview
	var dragon: Node3D = main.get_node_or_null("LevelRoot/LevelEasy/Entities/Dragon")
	if dragon:
		dragon.set("yaw", 200.0)
		dragon.set("pitch", -25.0)
		dragon.global_position = Vector3(0, 0, 16)
	for i in 10:
		await process_frame
		RenderingServer.force_draw()
	var out_dir := ProjectSettings.globalize_path("res://Docs/screenshots")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var img: Image = root.get_viewport().get_texture().get_image()
	var path := out_dir.path_join("easy_v1_skeleton.png")
	var err := img.save_png(path)
	print("SHOT_EASY_V1_SAVE err=", err, " path=", path, " size=", img.get_width(), "x", img.get_height())
	print("SHOT_EASY_V1_DONE")
	quit(0 if err == OK else 1)
