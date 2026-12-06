extends RefCounted
class_name MazeMatrixRotator
## Rotate a 7×7 logic mask 90° clockwise about center (3,3) with no translation offset.

const GRID := 7
const CENTER := 3


static func rotate_90_cw(mask: Array) -> Array:
	## mask[row][col] → new[col][n-1-row]
	var n := mask.size()
	assert(n == GRID)
	var out: Array = []
	for r in range(n):
		var row: Array = []
		row.resize(n)
		out.append(row)
	for r in range(n):
		for c in range(n):
			out[c][n - 1 - r] = int(mask[r][c])
	return out


static func rotate_90_ccw(mask: Array) -> Array:
	var n := mask.size()
	var out: Array = []
	for r in range(n):
		var row: Array = []
		row.resize(n)
		out.append(row)
	for r in range(n):
		for c in range(n):
			out[n - 1 - c][r] = int(mask[r][c])
	return out


static func rotate_n_cw(mask: Array, times: int) -> Array:
	var m := mask
	var t := ((times % 4) + 4) % 4
	for i in t:
		m = rotate_90_cw(m)
	return m


static func cell_after_cw(row: int, col: int, times: int = 1) -> Vector2i:
	## Map a cell under the same CW rotation(s).
	var r := row
	var c := col
	var t := ((times % 4) + 4) % 4
	for i in t:
		var nr := c
		var nc := GRID - 1 - r
		r = nr
		c = nc
	return Vector2i(r, c)
