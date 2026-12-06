extends RefCounted
class_name MazeMasterGrid
## Stitch four rotated 7×7 logic tiles into master 14×14.
## API ready for Fog of War / path blocking (no Fog UI this pack).

const TILE := 7
const MASTER := 14

## Layout offsets (row, col) into master:
const LAYOUT := {
	"NW": Vector2i(0, 0),
	"NE": Vector2i(0, 7),
	"SW": Vector2i(7, 0),
	"SE": Vector2i(7, 7),
}


static func stitch(rotated_tiles: Dictionary) -> Array:
	## rotated_tiles: { "NW": 7×7, ... } already rotated as needed.
	var master: Array = []
	for r in range(MASTER):
		var row: Array = []
		row.resize(MASTER)
		for c in range(MASTER):
			row[c] = 0
		master.append(row)
	for key in LAYOUT.keys():
		if not rotated_tiles.has(key):
			continue
		var off: Vector2i = LAYOUT[key]
		var tile: Array = rotated_tiles[key]
		for r in range(TILE):
			for c in range(TILE):
				master[off.x + r][off.y + c] = int(tile[r][c])
	return master


static func is_blocked(master: Array, row: int, col: int) -> bool:
	if row < 0 or col < 0 or row >= MASTER or col >= MASTER:
		return true
	return int(master[row][col]) == 0


static func is_path(master: Array, row: int, col: int) -> bool:
	return not is_blocked(master, row, col)


static func world_to_cell(world_x: float, world_z: float, edges: Array) -> Vector2i:
	## Map world XZ (origin at maze center, tile local ±5) into master cell.
	## world in [-10,10]; master cell via physical edges on each half.
	var lx := world_x + 10.0  # 0..20 across full board
	var lz := world_z + 10.0
	var col := _axis_to_index(lx, edges)
	var row := _axis_to_index(lz, edges)
	return Vector2i(clampi(row, 0, MASTER - 1), clampi(col, 0, MASTER - 1))


static func _axis_to_index(pos_0_to_20: float, edges: Array) -> int:
	## edges are 0..10 per tile; two tiles along axis.
	var local := pos_0_to_20
	var tile_off := 0
	if local >= 10.0:
		local -= 10.0
		tile_off = 7
	var idx := 6
	for i in range(7):
		if local < float(edges[i + 1]) - 1e-6:
			idx = i
			break
	return tile_off + idx
