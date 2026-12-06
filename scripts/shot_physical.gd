extends SceneTree
## Physical rebuild screenshots: topdown 3D, entrance, gate.


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	var main: Node = packed.instantiate()
	root.add_child(main)
	current_scene = main
	for i in 40:
		await process_frame
	var touch := main.get_node_or_null("TouchControls")
	if touch:
		touch.visible = false

	var cam := Camera3D.new()
	cam.name = "TopoCam"
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 44.0
	cam.position = Vector3(0.0, 50.0, 0.0)
	cam.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	cam.current = true
	main.add_child(cam)
	await process_frame
	await process_frame
	var img: Image = root.get_viewport().get_texture().get_image()
	if img:
		img.save_png(ProjectSettings.globalize_path("res://Docs/screenshots/easy_physical_topdown_3d.png"))
		print("SHOT_OK topdown_3d")

	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.fov = 60.0
	cam.position = Vector3(0.0, 8.0, 28.0)
	cam.look_at(Vector3(0.0, 1.0, 16.0), Vector3.UP)
	await process_frame
	await process_frame
	img = root.get_viewport().get_texture().get_image()
	if img:
		img.save_png(ProjectSettings.globalize_path("res://Docs/screenshots/easy_physical_entrance.png"))
		print("SHOT_OK entrance")

	# Castle gate view from south of NE
	var castle: Node3D = main.get_node_or_null("LevelRoot/LevelEasy/Tiles/TileNE/Castle") as Node3D
	if castle:
		var gp := castle.global_position
		cam.position = Vector3(gp.x, 6.0, gp.z + 12.0)
		cam.look_at(gp + Vector3(0, 2, 0), Vector3.UP)
		await process_frame
		await process_frame
		img = root.get_viewport().get_texture().get_image()
		if img:
			img.save_png(ProjectSettings.globalize_path("res://Docs/screenshots/easy_physical_gate.png"))
			print("SHOT_OK gate")

	# Frame / outer bounds from SW corner high angle
	cam.position = Vector3(-22.0, 18.0, 22.0)
	cam.look_at(Vector3(0, 0, 0), Vector3.UP)
	await process_frame
	await process_frame
	img = root.get_viewport().get_texture().get_image()
	if img:
		img.save_png(ProjectSettings.globalize_path("res://Docs/screenshots/easy_physical_frame_bounds.png"))
		print("SHOT_OK frame_bounds")

	quit(0)
