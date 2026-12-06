extends Node3D
## Visual tile (Blender glTF) + synced logic rotation.
## Spec: maze-logic-visual-split-locked.md — logic and visual stay in lockstep on rotate.

const DATA = preload("res://scripts/easy_maze_data.gd")
const GltfLoader = preload("res://scripts/gltf_loader.gd")
const Logic = preload("res://scripts/maze_logic_data.gd")
const Rotator = preload("res://scripts/maze_matrix_rotator.gd")

@export var tile_key: String = "NW"
@export var statue_color: Color = Color(1.0, 0.85, 0.15)
@export var use_graybox: bool = false
## CW quarter-turns applied to BOTH logic mask and BlenderTile basis
@export var rotation_quarters: int = 0

const FLOOR_SIZE := 10.2

const MESH_PATHS := {
	"NW": "res://assets/maze/Tile_Yellow.gltf",
	"NE": "res://assets/maze/Tile_Red.gltf",
	"SW": "res://assets/maze/Tile_Pink.gltf",
	"SE": "res://assets/maze/Tile_Blue.gltf",
}

var logic_mask: Array = []


func _ready() -> void:
	logic_mask = Logic.get_tile(tile_key)
	_ensure_floor()
	_load_blender_mesh()
	if use_graybox:
		var WallBuilder = load("res://scripts/maze_wall_builder.gd")
		WallBuilder.build(self, tile_key)
	_apply_rotation_sync(rotation_quarters, true)
	_place_statue()
	_place_castle()
	_register_with_game_manager()


func get_logic_mask() -> Array:
	return logic_mask


func rotate_cw_sync() -> void:
	## Same step: logic 90° CW + visual basis 90° CW about tile origin (center).
	_apply_rotation_sync(rotation_quarters + 1, true)
	_register_with_game_manager()


func _apply_rotation_sync(quarters: int, rebuild_collision: bool = false) -> void:
	rotation_quarters = ((quarters % 4) + 4) % 4
	var base: Array = Logic.get_tile(tile_key)
	logic_mask = Rotator.rotate_n_cw(base, rotation_quarters)
	var bt := get_node_or_null("BlenderTile") as Node3D
	if bt != null:
		bt.rotation.y = -float(rotation_quarters) * PI * 0.5  # Godot Y-up; CW in XZ
	if rebuild_collision:
		_rebuild_collision_from_logic()
	print("[TileRuntime] ", tile_key, " sync rot=", rotation_quarters, "°×90")


func _rebuild_collision_from_logic() -> void:
	var old := get_node_or_null("MaskColliders")
	if old:
		old.free()
	var MaskCol = preload("res://scripts/maze_mesh_collision.gd")
	MaskCol.build_from_mask(self, logic_mask)
	# Also try trimesh on visual (may no-op under headless dummy)
	var bt := get_node_or_null("BlenderTile")
	if bt:
		_try_trimesh(bt)


func _try_trimesh(n: Node) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.mesh != null and mi.get_child_count() == 0:
			mi.create_trimesh_collision()
	for c in n.get_children():
		_try_trimesh(c)


func _register_with_game_manager() -> void:
	var gm := get_tree().get_first_node_in_group("game_manager")
	if gm and gm.has_method("set_tile_rotation"):
		gm.set_tile_rotation(tile_key, rotation_quarters)


func _ensure_floor() -> void:
	if has_node("Floor"):
		return
	var floor_body := StaticBody3D.new()
	floor_body.name = "Floor"
	floor_body.position = Vector3(0.0, -0.1, 0.0)
	floor_body.collision_layer = 1
	floor_body.collision_mask = 0
	var mesh_i := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(FLOOR_SIZE, 0.2, FLOOR_SIZE)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.35, 0.42, 0.32)
	mesh_i.mesh = box
	mesh_i.material_override = mat
	floor_body.add_child(mesh_i)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(FLOOR_SIZE, 0.2, FLOOR_SIZE)
	col.shape = shape
	floor_body.add_child(col)
	add_child(floor_body)


func _load_blender_mesh() -> void:
	if has_node("BlenderTile"):
		return
	var path: String = MESH_PATHS.get(tile_key, "")
	var inst: Node3D = GltfLoader.load_scene(path)
	if inst == null:
		push_warning("[TileRuntime] missing glTF for %s" % path)
		return
	inst.name = "BlenderTile"
	add_child(inst)
	var flower := _find_named(inst, "Flower_")
	if flower != null:
		var marker: Marker3D = get_node_or_null("StatueMarker") as Marker3D
		if marker == null:
			marker = Marker3D.new()
			marker.name = "StatueMarker"
			add_child(marker)
		marker.global_position = flower.global_position
		marker.position.y = 0.1
	print("[TileRuntime] ", tile_key, " visual mesh loaded; flower=", flower != null)


func _find_named(n: Node, prefix: String) -> Node3D:
	if n == null:
		return null
	if str(n.name).begins_with(prefix) and n is Node3D:
		return n as Node3D
	for c in n.get_children():
		var f := _find_named(c, prefix)
		if f != null:
			return f
	return null


func _place_statue() -> void:
	var marker: Marker3D = get_node_or_null("StatueMarker") as Marker3D
	if marker == null:
		marker = Marker3D.new()
		marker.name = "StatueMarker"
		add_child(marker)
	if marker.position.length() < 0.05:
		marker.position = DATA.STATUES.get(tile_key, Vector3(0, 0.1, 0))
	# Rotate statue marker with logic quarters about origin
	if rotation_quarters != 0:
		var p: Vector3 = DATA.STATUES.get(tile_key, Vector3(0, 0.1, 0))
		for i in rotation_quarters:
			# CW in XZ: (x,z) → (z, -x)
			p = Vector3(p.z, p.y, -p.x)
		marker.position = p
	if marker.get_child_count() == 0:
		var mesh_i := MeshInstance3D.new()
		mesh_i.name = "StatuePlaceholder"
		mesh_i.position = Vector3(0.0, 0.9, 0.0)
		var cap := CapsuleMesh.new()
		cap.radius = 0.45
		cap.height = 1.8
		var mat := StandardMaterial3D.new()
		mat.albedo_color = statue_color
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		cap.material = mat
		mesh_i.mesh = cap
		marker.add_child(mesh_i)


func _place_castle() -> void:
	if tile_key != "NE":
		return
	var castle: Node3D = get_node_or_null("Castle") as Node3D
	if castle == null:
		return
	var snap := _find_named(get_node_or_null("BlenderTile"), "CastleSnap")
	if snap != null and rotation_quarters == 0:
		castle.global_position = snap.global_position
		castle.position.y = 0.0
	else:
		var p: Vector3 = DATA.CASTLE_CENTER
		for i in rotation_quarters:
			p = Vector3(p.z, p.y, -p.x)
		castle.position = p
