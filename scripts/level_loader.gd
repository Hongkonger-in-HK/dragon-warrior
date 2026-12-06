extends Node3D
## Easy 2×2 Blender modular maze inside Maze_Frame (locked pack).
## Tile 10×10 m. World X/Z in [-10, 10]. North=-Z, south=+Z.
## Graybox walls optional; Blender mesh is authoritative.

const TILE_SIZE := 10.0
const HALF := TILE_SIZE * 0.5
const WORLD_HALF := 10.0
const WALL_H := 2.5

const TILE_NW := preload("res://scenes/tiles/tile_nw.tscn")
const TILE_NE := preload("res://scenes/tiles/tile_ne.tscn")
const TILE_SW := preload("res://scenes/tiles/tile_sw.tscn")
const TILE_SE := preload("res://scenes/tiles/tile_se.tscn")
const DRAGON := preload("res://scenes/player/dragon.tscn")
const FRAME_PATH := "res://assets/maze/Maze_Frame.gltf"

@onready var tiles_root: Node3D = $Tiles
@onready var entities_root: Node3D = $Entities


func _ready() -> void:
	_build_world_bounds()
	_build_frame()
	_build_grid()
	_spawn_player()
	print("[LevelLoader] Blender Easy 2×2 ready; entrance bottom-center (+Z)")


func _build_frame() -> void:
	if has_node("MazeFrame"):
		return
	var GltfLoader = preload("res://scripts/gltf_loader.gd")
	var inst: Node3D = GltfLoader.load_scene(FRAME_PATH)
	if inst == null:
		push_warning("[LevelLoader] Maze_Frame.gltf missing")
		return
	inst.name = "MazeFrame"
	add_child(inst)
	# visual only; WorldBounds + tile MaskColliders handle collision
	# Entrance Area3D aligned to EntranceGate empty
	var gate_empty := _find_named(inst, "EntranceGate")
	var area := Area3D.new()
	area.name = "EntranceArea"
	area.collision_layer = 0
	area.collision_mask = 2
	area.monitoring = true
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.8, 2.5, 1.6)
	col.shape = shape
	area.add_child(col)
	add_child(area)
	if gate_empty != null:
		area.global_position = gate_empty.global_position
		area.position.y = 1.0
	else:
		area.position = Vector3(0.0, 1.0, WORLD_HALF + 0.4)
	print("[LevelLoader] Frame + EntranceArea at ", area.global_position)


func _add_mesh_collision(n: Node) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.mesh != null:
			mi.create_trimesh_collision()
	for c in n.get_children():
		_add_mesh_collision(c)


func _find_named(n: Node, prefix: String) -> Node3D:
	if str(n.name).begins_with(prefix) and n is Node3D:
		return n as Node3D
	for c in n.get_children():
		var f := _find_named(c, prefix)
		if f != null:
			return f
	return null


func _build_grid() -> void:
	_place(TILE_NW, Vector3(-HALF, 0.0, -HALF), "TileNW")
	_place(TILE_NE, Vector3(HALF, 0.0, -HALF), "TileNE")
	_place(TILE_SW, Vector3(-HALF, 0.0, HALF), "TileSW")
	_place(TILE_SE, Vector3(HALF, 0.0, HALF), "TileSE")


func _place(packed: PackedScene, pos: Vector3, node_name: String) -> void:
	var inst: Node3D = packed.instantiate()
	inst.name = node_name
	tiles_root.add_child(inst)
	inst.global_position = pos


func _spawn_player() -> void:
	var dragon: CharacterBody3D = DRAGON.instantiate()
	dragon.name = "Dragon"
	entities_root.add_child(dragon)
	dragon.global_position = Vector3(0.0, 0.15, WORLD_HALF - 2.5)
	dragon.rotation.y = PI  # face north (-Z)


func _build_world_bounds() -> void:
	var ground := StaticBody3D.new()
	ground.name = "WorldGround"
	ground.collision_layer = 1
	ground.collision_mask = 0
	ground.position = Vector3(0.0, -0.15, 0.4)
	var gmesh := MeshInstance3D.new()
	var gbox := BoxMesh.new()
	gbox.size = Vector3(24.0, 0.2, 26.0)
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.28, 0.34, 0.26)
	gmesh.mesh = gbox
	gmesh.material_override = gmat
	ground.add_child(gmesh)
	var gcol := CollisionShape3D.new()
	var gshape := BoxShape3D.new()
	gshape.size = Vector3(24.0, 0.2, 26.0)
	gcol.shape = gshape
	ground.add_child(gcol)
	add_child(ground)

	var bounds := Node3D.new()
	bounds.name = "WorldBounds"
	add_child(bounds)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.25, 0.4, 0.22, 0.0)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_add_bound_wall(bounds, Vector3(0.0, WALL_H * 0.5, -WORLD_HALF - 1.0), Vector3(24.0, WALL_H, 0.8), mat)
	_add_bound_wall(bounds, Vector3(-WORLD_HALF - 1.0, WALL_H * 0.5, 0.0), Vector3(0.8, WALL_H, 24.0), mat)
	_add_bound_wall(bounds, Vector3(WORLD_HALF + 1.0, WALL_H * 0.5, 0.0), Vector3(0.8, WALL_H, 24.0), mat)
	_add_bound_wall(bounds, Vector3(-6.5, WALL_H * 0.5, WORLD_HALF + 1.0), Vector3(10.0, WALL_H, 0.8), mat)
	_add_bound_wall(bounds, Vector3(6.5, WALL_H * 0.5, WORLD_HALF + 1.0), Vector3(10.0, WALL_H, 0.8), mat)
	_add_bound_wall(bounds, Vector3(0.0, WALL_H * 0.5, WORLD_HALF + 2.4), Vector3(3.5, WALL_H, 0.6), mat)


func _add_bound_wall(parent: Node3D, pos: Vector3, size: Vector3, mat: Material) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	parent.add_child(body)
