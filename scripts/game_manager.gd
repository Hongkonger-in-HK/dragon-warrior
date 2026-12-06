extends Node
## Easy Game Manager — gate cutscene + Phase-1 master 14×14 logic API (Fog-ready).

signal cutscene_started
signal master_grid_rebuilt

const Logic = preload("res://scripts/maze_logic_data.gd")
const Rotator = preload("res://scripts/maze_matrix_rotator.gd")
const Master = preload("res://scripts/maze_master_grid.gd")

@onready var cutscene_camera: Camera3D = $CutsceneCamera
@onready var level_root: Node3D = $LevelRoot

var _in_cutscene: bool = false
## Per-tile CW quarter-turns (0..3)
var tile_rotations: Dictionary = {"NW": 0, "NE": 0, "SW": 0, "SE": 0}
var master_grid: Array = []
var rotated_tiles: Dictionary = {}


func _ready() -> void:
	add_to_group("game_manager")
	rebuild_master_grid()
	print("[GameManager] ready — logic/visual split; master 14×14 Fog API ready")


func rebuild_master_grid() -> void:
	rotated_tiles.clear()
	for key in Logic.all_keys():
		var base: Array = Logic.get_tile(key)
		var turns: int = int(tile_rotations.get(key, 0))
		rotated_tiles[key] = Rotator.rotate_n_cw(base, turns)
	master_grid = Master.stitch(rotated_tiles)
	master_grid_rebuilt.emit()
	print("[GameManager] master 14×14 rebuilt; path_cells=", _count_paths())


func set_tile_rotation(key: String, quarter_turns_cw: int) -> void:
	tile_rotations[key] = ((quarter_turns_cw % 4) + 4) % 4
	rebuild_master_grid()


func rotate_tile_cw(key: String) -> void:
	set_tile_rotation(key, int(tile_rotations.get(key, 0)) + 1)


func is_world_blocked(world_x: float, world_z: float) -> bool:
	## Fog / blocking query. Uses physical edges from strips file.
	var edges := _load_edges()
	var cell: Vector2i = Master.world_to_cell(world_x, world_z, edges)
	return Master.is_blocked(master_grid, cell.x, cell.y)


func get_master_grid() -> Array:
	return master_grid


func _load_edges() -> Array:
	var path := "res://data/maze_physical_strips.json"
	var abs_p := ProjectSettings.globalize_path(path)
	var f := FileAccess.open(abs_p, FileAccess.READ)
	if f == null:
		f = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return [0.0, 0.7, 3.1, 3.8, 6.2, 6.9, 9.3, 10.0]
	var d: Dictionary = JSON.parse_string(f.get_as_text())
	f.close()
	return d.get("edges", [0.0, 0.7, 3.1, 3.8, 6.2, 6.9, 9.3, 10.0])


func _count_paths() -> int:
	var n := 0
	for r in master_grid:
		for c in r:
			if int(c) == 1:
				n += 1
	return n


func on_castle_gate_entered(body: Node3D) -> void:
	if _in_cutscene:
		return
	if not body.is_in_group("player"):
		return
	_in_cutscene = true
	print("[GameManager] castle gate entered by ", body.name, " — cutscene camera")
	if cutscene_camera:
		cutscene_camera.current = true
	cutscene_started.emit()


func is_in_cutscene() -> bool:
	return _in_cutscene
