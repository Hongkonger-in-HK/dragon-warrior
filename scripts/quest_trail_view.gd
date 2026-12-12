extends Control
## Kingdom Quest Trail canvas: draws the winding glowing golden path, radiant selection aura,
## and animates the bobbing Hero Sword crest above the selected stage node.

const HERO_MARKER_TEX := "res://assets/2d/quest_hero_marker.png"

var _norm_points: Array[Vector2] = []
var _cleared_flags: Array[bool] = []
var _selected_idx: int = 0
var _time: float = 0.0
var _hero_marker: TextureRect = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero_marker = TextureRect.new()
	_hero_marker.name = "HeroMarker"
	_hero_marker.texture = Maze2DTex.load_texture(HERO_MARKER_TEX)
	_hero_marker.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero_marker.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_hero_marker.custom_minimum_size = Vector2(46, 46)
	_hero_marker.size = Vector2(46, 46)
	_hero_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero_marker.z_index = 20
	add_child(_hero_marker)


func set_trail_state(norm_points: Array[Vector2], selected_idx: int, cleared_flags: Array[bool]) -> void:
	_norm_points = norm_points
	_selected_idx = selected_idx
	_cleared_flags = cleared_flags
	_update_hero_marker_pos()
	queue_redraw()


func get_node_center(idx: int) -> Vector2:
	if idx < 0 or idx >= _norm_points.size():
		return size * 0.5
	var np: Vector2 = _norm_points[idx]
	return Vector2(np.x * size.x, np.y * size.y)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	_update_hero_marker_pos()
	queue_redraw()


func _update_hero_marker_pos() -> void:
	if _hero_marker == null:
		return
	if _selected_idx < 0 or _selected_idx >= _norm_points.size():
		_hero_marker.visible = false
		return
	_hero_marker.visible = true
	var center: Vector2 = get_node_center(_selected_idx)
	var bob: float = sin(_time * 3.2) * 4.0
	_hero_marker.position = Vector2(center.x - 23.0, center.y - 84.0 + bob)


func _catmull_rom(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float) -> Vector2:
	var t2: float = t * t
	var t3: float = t2 * t
	return 0.5 * (
		(2.0 * p1)
		+ (-p0 + p2) * t
		+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
		+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
	)


func _draw() -> void:
	var n: int = _norm_points.size()
	if n < 2 or size.x < 10.0 or size.y < 10.0:
		return
	var pts: Array[Vector2] = []
	for i in range(n):
		pts.append(get_node_center(i))

	## Build smooth Catmull-Rom curve across the 10 Kingdom Quest nodes
	var curve := PackedVector2Array()
	var segs: int = 16
	for i in range(n - 1):
		var p0: Vector2 = pts[maxi(0, i - 1)]
		var p1: Vector2 = pts[i]
		var p2: Vector2 = pts[i + 1]
		var p3: Vector2 = pts[mini(n - 1, i + 2)]
		for s in range(segs):
			var t: float = float(s) / float(segs)
			curve.append(_catmull_rom(p0, p1, p2, p3, t))
	curve.append(pts[n - 1])

	## Layered glowing golden path (soft drop shadow -> outer halo -> warm gold -> ivory core)
	var shadow_pts := PackedVector2Array()
	for p in curve:
		shadow_pts.append(p + Vector2(0.0, 3.0))
	draw_polyline(shadow_pts, Color(0.10, 0.08, 0.04, 0.42), 14.0, true)
	draw_polyline(curve, Color(1.0, 0.86, 0.36, 0.24), 18.0, true)
	draw_polyline(curve, Color(0.95, 0.78, 0.30, 0.72), 9.5, true)
	draw_polyline(curve, Color(1.0, 0.96, 0.80, 0.96), 4.2, true)

	## Highlight cleared trail segments with extra radiant warm gold
	for i in range(n - 1):
		var c_here: bool = (i < _cleared_flags.size() and _cleared_flags[i])
		if not c_here:
			continue
		var sub := PackedVector2Array()
		var p0: Vector2 = pts[maxi(0, i - 1)]
		var p1: Vector2 = pts[i]
		var p2: Vector2 = pts[i + 1]
		var p3: Vector2 = pts[mini(n - 1, i + 2)]
		for s in range(segs + 1):
			var t: float = float(s) / float(segs)
			sub.append(_catmull_rom(p0, p1, p2, p3, t))
		draw_polyline(sub, Color(1.0, 0.92, 0.42, 0.45), 14.0, true)

	## Soft pulsing radiant halo behind the currently selected medallion
	if _selected_idx >= 0 and _selected_idx < pts.size():
		var sc: Vector2 = pts[_selected_idx]
		var pulse: float = 0.5 + 0.5 * sin(_time * 3.4)
		draw_circle(sc, 56.0 + pulse * 8.0, Color(1.0, 0.88, 0.38, 0.14 + pulse * 0.08))
		draw_circle(sc, 44.0 + pulse * 4.0, Color(1.0, 0.93, 0.52, 0.24 + pulse * 0.10))
		draw_circle(sc, 34.0, Color(1.0, 0.97, 0.78, 0.30))
