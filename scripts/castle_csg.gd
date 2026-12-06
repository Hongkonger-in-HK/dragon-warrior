extends Node3D
## Static CSG castle on NE tile: keep + 4 towers, single south (+Z) gate hole.
## Sized from EasyMazeData.CASTLE_SIZE. Gate Area3D named CastleGate.

const DATA = preload("res://scripts/easy_maze_data.gd")


func _ready() -> void:
	_build_csg()
	_ensure_gate()
	print("[CastleCSG] static castle ready at ", global_position, " size=", DATA.CASTLE_SIZE)


func _build_csg() -> void:
	if has_node("CSG"):
		return
	var combiner := CSGCombiner3D.new()
	combiner.name = "CSG"
	combiner.use_collision = true
	add_child(combiner)

	var sx: float = DATA.CASTLE_SIZE.x
	var sz: float = DATA.CASTLE_SIZE.z
	var keep := CSGBox3D.new()
	keep.name = "Keep"
	keep.size = Vector3(sx, 5.0, sz)
	keep.position = Vector3(0.0, 2.5, 0.0)
	var keep_mat := StandardMaterial3D.new()
	keep_mat.albedo_color = Color(0.55, 0.52, 0.48)
	keep.material = keep_mat
	combiner.add_child(keep)

	var tower_mat := StandardMaterial3D.new()
	tower_mat.albedo_color = Color(0.35, 0.45, 0.7)
	var hx := sx * 0.5 + 0.2
	var hz := sz * 0.5 + 0.2
	var offsets := [
		Vector3(-hx, 3.25, -hz),
		Vector3(hx, 3.25, -hz),
		Vector3(-hx, 3.25, hz),
		Vector3(hx, 3.25, hz),
	]
	for i in offsets.size():
		var tow := CSGCylinder3D.new()
		tow.name = "Tower_%d" % i
		tow.radius = 1.0
		tow.height = 6.5
		tow.sides = 12
		tow.position = offsets[i]
		tow.material = tower_mat
		combiner.add_child(tow)

	# Single south-facing gate hole (subtract along +Z)
	var hole := CSGBox3D.new()
	hole.name = "GateHole"
	hole.operation = CSGShape3D.OPERATION_SUBTRACTION
	hole.size = Vector3(2.8, 3.2, 3.5)
	hole.position = Vector3(0.0, 1.6, sz * 0.5 - 0.2)
	combiner.add_child(hole)


func _ensure_gate() -> void:
	var gate: Area3D = get_node_or_null("CastleGate") as Area3D
	if gate == null:
		gate = Area3D.new()
		gate.name = "CastleGate"
		gate.set_script(load("res://scripts/castle_gate.gd"))
		add_child(gate)
		var col := CollisionShape3D.new()
		col.name = "Collision"
		var shape := BoxShape3D.new()
		shape.size = Vector3(3.2, 2.6, 1.8)
		col.shape = shape
		gate.add_child(col)
	gate.position = DATA.GATE_LOCAL
	gate.collision_layer = 0
	gate.collision_mask = 2
	gate.monitoring = true
	gate.monitorable = false
