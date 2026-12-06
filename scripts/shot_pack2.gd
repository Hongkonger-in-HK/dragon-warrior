extends SceneTree
## Top-down + entrance screenshots for pack 2 FIX docs.


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	var main: Node = packed.instantiate()
	root.add_child(main)
	current_scene = main
	for i in 35:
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
		img.save_png(ProjectSettings.globalize_path("res://Docs/screenshots/easy_pack2_topdown_3d.png"))
		print("SHOT_OK topdown_3d")
	else:
		print("SHOT_FAIL topdown")

	# Entrance / south boundary view
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.fov = 60.0
	cam.size = 1.0
	cam.position = Vector3(0.0, 8.0, 28.0)
	cam.look_at(Vector3(0.0, 1.0, 16.0), Vector3.UP)
	await process_frame
	await process_frame
	img = root.get_viewport().get_texture().get_image()
	if img:
		img.save_png(ProjectSettings.globalize_path("res://Docs/screenshots/easy_pack2_fix_entrance.png"))
		print("SHOT_OK entrance")

	quit(0)
