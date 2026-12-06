extends SceneTree
## Dual-stick UI screenshot.


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	var main: Node = packed.instantiate()
	root.add_child(main)
	current_scene = main
	for i in 30:
		await process_frame

	var dragon: Node3D = main.get_node_or_null("LevelRoot/LevelEasy/Entities/Dragon")
	if dragon and dragon.has_node("CameraPivot/SpringArm3D/Camera3D"):
		(dragon.get_node("CameraPivot/SpringArm3D/Camera3D") as Camera3D).current = true

	await process_frame
	await process_frame
	var img: Image = root.get_viewport().get_texture().get_image()
	if img:
		img.save_png(ProjectSettings.globalize_path("res://Docs/screenshots/easy_pack2_sticks_ui.png"))
		print("SHOT_OK sticks_ui")
	quit(0)
