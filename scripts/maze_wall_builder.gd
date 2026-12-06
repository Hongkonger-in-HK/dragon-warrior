extends RefCounted
## Builds graybox hedge walls for one Easy tile from EasyMazeData.WALLS.

const DATA = preload("res://scripts/easy_maze_data.gd")


static func build(tile_root: Node3D, tile_key: String) -> void:
	var walls: Array = DATA.WALLS.get(tile_key, [])
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.42, 0.55, 0.38)
	var parent := Node3D.new()
	parent.name = "Walls"
	tile_root.add_child(parent)
	var i := 0
	for w in walls:
		var cx: float = float(w["cx"])
		var cz: float = float(w["cz"])
		var sx: float = float(w["sx"])
		var sz: float = float(w["sz"])
		var body := StaticBody3D.new()
		body.name = "Wall_%d" % i
		body.collision_layer = 1
		body.collision_mask = 0
		body.position = Vector3(cx, DATA.WALL_H * 0.5, cz)
		var mesh_i := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(sx, DATA.WALL_H, sz)
		mesh_i.mesh = box
		mesh_i.material_override = mat
		body.add_child(mesh_i)
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(sx, DATA.WALL_H, sz)
		col.shape = shape
		body.add_child(col)
		parent.add_child(body)
		i += 1
	print("[MazeWallBuilder] ", tile_key, " walls=", i)
