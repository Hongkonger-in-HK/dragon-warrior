extends RefCounted
class_name Maze2DTex
## Load PNG without requiring .import (works headless / fresh assets).


static func load_texture(res_path: String) -> Texture2D:
	if ResourceLoader.exists(res_path):
		var t = load(res_path)
		if t is Texture2D:
			return t
	var abs_path := ProjectSettings.globalize_path(res_path)
	if not FileAccess.file_exists(abs_path):
		push_error("Maze2DTex: missing %s" % res_path)
		return null
	var img := Image.new()
	var err := img.load(abs_path)
	if err != OK:
		push_error("Maze2DTex: Image.load failed %s err=%s" % [res_path, err])
		return null
	return ImageTexture.create_from_image(img)


static func file_ok(res_path: String) -> bool:
	if ResourceLoader.exists(res_path):
		return true
	return FileAccess.file_exists(ProjectSettings.globalize_path(res_path))
