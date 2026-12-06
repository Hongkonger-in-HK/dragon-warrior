extends RefCounted
## Collision from LOGICAL 7×7 mask + PHYSICAL strip edges (layers stay separate).
## Spec: maze-logic-visual-split-locked.md

const PHYSICAL_PATH := "res://data/maze_physical_strips.json"
const FALLBACK_MASKS := "res://data/blender_maze_masks.json"


static func build_for_tile(tile_root: Node3D, tile_key: String) -> void:
	var Logic = load("res://scripts/maze_logic_data.gd")
	var mask: Array = Logic.get_tile(tile_key)
	build_from_mask(tile_root, mask)


static func build_from_mask(tile_root: Node3D, mask: Array) -> void:
	if tile_root.has_node("MaskColliders"):
		return
	var phys := _load_physical()
	var grid: int = mask.size()
	var wall_h: float = float(phys.get("wall_h", 2.5))
	var half: float = float(phys.get("tile_m", 10.0)) * 0.5
	var edges_src: Array = phys.get("edges", [0.0, 0.7, 3.1, 3.8, 6.2, 6.9, 9.3, 10.0])
	var e: Array = []
	for v in edges_src:
		e.append(float(v) - half)
	var parent := Node3D.new()
	parent.name = "MaskColliders"
	tile_root.add_child(parent)
	var i := 0
	for r in range(grid):
		var c := 0
		while c < grid:
			if int(mask[r][c]) != 0:
				c += 1
				continue
			var c1 := c
			while c1 < grid and int(mask[r][c1]) == 0:
				c1 += 1
			var x0: float = float(e[c])
			var x1: float = float(e[c1])
			var z0: float = float(e[r])
			var z1: float = float(e[r + 1])
			var body := StaticBody3D.new()
			body.name = "MC_%d" % i
			body.collision_layer = 1
			body.collision_mask = 0
			body.position = Vector3((x0 + x1) * 0.5, wall_h * 0.5, (z0 + z1) * 0.5)
			var col := CollisionShape3D.new()
			var shape := BoxShape3D.new()
			shape.size = Vector3(max(0.12, x1 - x0), wall_h, max(0.12, z1 - z0))
			col.shape = shape
			body.add_child(col)
			parent.add_child(body)
			i += 1
			c = c1
	print("[MaskCollision] logic→phys boxes=", i)


static func _load_physical() -> Dictionary:
	var abs_p := ProjectSettings.globalize_path(PHYSICAL_PATH)
	var f := FileAccess.open(abs_p, FileAccess.READ)
	if f == null:
		f = FileAccess.open(PHYSICAL_PATH, FileAccess.READ)
	if f == null:
		# fallback combined file
		f = FileAccess.open(ProjectSettings.globalize_path(FALLBACK_MASKS), FileAccess.READ)
	if f == null:
		return {"wall_h": 2.5, "tile_m": 10.0, "edges": [0.0, 0.7, 3.1, 3.8, 6.2, 6.9, 9.3, 10.0]}
	var d: Dictionary = JSON.parse_string(f.get_as_text())
	f.close()
	if not d.has("tile_m") and d.has("tile"):
		d["tile_m"] = d["tile"]
	return d
