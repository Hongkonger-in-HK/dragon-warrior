extends SceneTree
## Top-down / gate / frame screenshots for Blender pack.


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	var main: Node = packed.instantiate()
	root.add_child(main)
	current_scene = main
	for i in 50:
		await process_frame

	var cam := Camera3D.new()
	cam.name = "ShotCam"
	main.add_child(cam)
	cam.current = true
	# Top-down assemble
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 28.0
	cam.global_position = Vector3(0, 40, 0)
	cam.rotation_degrees = Vector3(-90, 0, 0)
	await process_frame
	await process_frame
	get_root().get_viewport().get_texture().get_image().save_png("res://Docs/screenshots/blender_assemble_top.png".replace("res://", "/workspace/dragon-warrior/"))
	# Actually use absolute via ProjectSettings
	var img = get_root().get_viewport().get_texture().get_image()
	img.save_png("/workspace/dragon-warrior/Docs/screenshots/blender_assemble_top.png")
	print("SHOT assemble_top")

	# Gate view
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.fov = 70
	cam.global_position = Vector3(6.5, 3.5, 4.0)
	cam.look_at(Vector3(7.0, 1.5, -6.0))
	for i in 5:
		await process_frame
	get_root().get_viewport().get_texture().get_image().save_png("/workspace/dragon-warrior/Docs/screenshots/blender_gate.png")
	print("SHOT gate")

	# Frame / entrance
	cam.global_position = Vector3(0, 4, 14)
	cam.look_at(Vector3(0, 1, 10))
	for i in 5:
		await process_frame
	get_root().get_viewport().get_texture().get_image().save_png("/workspace/dragon-warrior/Docs/screenshots/blender_frame_gate.png")
	print("SHOT frame_gate")

	# Single tile focus SW
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 14.0
	cam.global_position = Vector3(-5, 30, 5)
	cam.rotation_degrees = Vector3(-90, 0, 0)
	for i in 5:
		await process_frame
	get_root().get_viewport().get_texture().get_image().save_png("/workspace/dragon-warrior/Docs/screenshots/blender_tile_SW_ingame.png")
	print("SHOT tile_SW")
	print("SHOT_BLENDER_DONE")
	quit(0)
