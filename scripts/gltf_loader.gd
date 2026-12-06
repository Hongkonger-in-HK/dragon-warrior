extends RefCounted
class_name GltfLoader
## Runtime glTF load. Flips Z so Blender +Y (south in builder) maps to Godot +Z.


static func load_scene(path: String) -> Node3D:
	var abs_path := path
	if path.begins_with("res://"):
		abs_path = ProjectSettings.globalize_path(path)
	if not FileAccess.file_exists(abs_path):
		if FileAccess.file_exists(path):
			abs_path = path
		else:
			push_warning("[GltfLoader] missing %s" % path)
			return null
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err: Error = doc.append_from_file(abs_path, state)
	if err != OK:
		push_warning("[GltfLoader] append_from_file err=%s path=%s" % [err, path])
		return null
	var root: Node = doc.generate_scene(state)
	if root == null:
		return null
	var wrap := Node3D.new()
	wrap.name = "GltfWrap"
	# Mirror Z: glTF Y-up export turns Blender +Y into -Z
	wrap.scale = Vector3(1.0, 1.0, -1.0)
	if root is Node3D:
		wrap.add_child(root)
	else:
		wrap.add_child(root)
	return wrap
