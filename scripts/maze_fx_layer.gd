extends Node2D
## World-space visual polish layer for Maze Mode:
## - Breadcrumb trail dots on visited tiles (z=1)
## - Pulsing golden / emerald aura rings on discovered statues (z=4)
## - Soft radial lantern glow around the dragon softening fog edges (z=6)
## - Dragon shadow + step dust puffs (z=9)
## - Expanding golden sonar reveal waves when awakening a statue (z=12)
## - Biome-themed drifting fireflies / mist / embers (z=13)

var _time: float = 0.0
var _biome_id: int = 0  ## 0 = Sunlit Meadows, 1 = Misty Riverlands, 2 = Castle Highlands
var _dragon_pos: Vector2 = Vector2.ZERO
var _dragon_bob: float = 0.0
var _visited_points: Array[Vector2] = []
var _statues: Array = []  ## Array of Dict{pos: Vector2, visible: bool, searched: bool, near: bool}
var _puffs: Array = []  ## Array of Dict{pos: Vector2, vel: Vector2, life: float, max_life: float, size: float, col: Color}
var _waves: Array = []  ## Array of Dict{pos: Vector2, life: float, max_life: float, max_r: float}
var _motes: Array = []  ## Ambient world-space fireflies/mist/embers around camera

var _under_layer: Node2D = null
var _aura_layer: Node2D = null
var _lantern_layer: Node2D = null
var _shadow_layer: Node2D = null
var _over_layer: Node2D = null


func _ready() -> void:
	name = "MazeFxLayer"
	_under_layer = _make_drawer("BreadcrumbsDraw", 1, _draw_breadcrumbs)
	_aura_layer = _make_drawer("StatueAuraDraw", 4, _draw_statue_auras)
	_lantern_layer = _make_drawer("LanternGlowDraw", 6, _draw_lantern_glow)
	_shadow_layer = _make_drawer("DragonShadowDustDraw", 9, _draw_shadow_and_puffs)
	_over_layer = _make_drawer("SonarMotesDraw", 13, _draw_waves_and_motes)
	_seed_motes()


func _make_drawer(n: String, z: int, cb: Callable) -> Node2D:
	var d := _FxDrawer.new()
	d.name = n
	d.z_as_relative = false
	d.z_index = z
	d.draw_cb = cb
	add_child(d)
	return d


func set_biome(biome_id: int) -> void:
	_biome_id = clampi(biome_id, 0, 2)
	_seed_motes()
	_queue_all()


func set_dragon_state(pos: Vector2, bob_y: float) -> void:
	_dragon_pos = pos
	_dragon_bob = bob_y


func set_visited_points(pts: Array[Vector2]) -> void:
	_visited_points = pts
	if _under_layer:
		_under_layer.queue_redraw()


func set_statues(items: Array) -> void:
	_statues = items
	if _aura_layer:
		_aura_layer.queue_redraw()


func spawn_step_puff(pos: Vector2, move_dir: Vector2) -> void:
	var base_col: Color = Color(0.92, 0.96, 0.68, 0.65)
	if _biome_id == 1:
		base_col = Color(0.84, 0.90, 0.88, 0.58)
	elif _biome_id == 2:
		base_col = Color(0.98, 0.78, 0.42, 0.60)
	for i in range(4):
		var spread := Vector2(randf_range(-16.0, 16.0), randf_range(-16.0, 16.0))
		var vel: Vector2 = -move_dir * randf_range(12.0, 26.0) + spread
		_puffs.append({
			"pos": pos + Vector2(randf_range(-4.0, 4.0), randf_range(2.0, 8.0)),
			"vel": vel,
			"life": 0.0,
			"max_life": randf_range(0.24, 0.42),
			"size": randf_range(2.2, 4.0),
			"col": base_col,
		})


func spawn_statue_wave(pos: Vector2, max_radius: float = 225.0) -> void:
	_waves.append({
		"pos": pos,
		"life": 0.0,
		"max_life": 0.92,
		"max_r": max_radius,
	})
	for i in range(14):
		var ang: float = (TAU * float(i)) / 14.0 + randf_range(-0.15, 0.15)
		var spd: float = randf_range(34.0, 74.0)
		_puffs.append({
			"pos": pos,
			"vel": Vector2(cos(ang), sin(ang)) * spd,
			"life": 0.0,
			"max_life": randf_range(0.45, 0.75),
			"size": randf_range(2.5, 4.5),
			"col": Color(1.0, 0.90, 0.36, 0.92),
		})


func _seed_motes() -> void:
	_motes.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7711 + _biome_id * 313
	for i in range(28):
		_motes.append({
			"ox": rng.randf_range(-260.0, 260.0),
			"oy": rng.randf_range(-170.0, 170.0),
			"vx": rng.randf_range(-9.0, 9.0),
			"vy": rng.randf_range(-12.0, -3.5) if _biome_id != 1 else rng.randf_range(-4.0, 4.0),
			"r": rng.randf_range(1.4, 3.2) if _biome_id != 1 else rng.randf_range(4.0, 10.0),
			"phase": rng.randf_range(0.0, TAU),
			"spd": rng.randf_range(1.6, 3.4),
		})


func _process(delta: float) -> void:
	_time += delta
	## Advance step dust & celebration sparks
	var alive_puffs: Array = []
	for p in _puffs:
		var life: float = float(p["life"]) + delta
		if life < float(p["max_life"]):
			p["life"] = life
			var vel: Vector2 = p["vel"]
			p["pos"] = (p["pos"] as Vector2) + vel * delta
			p["vel"] = vel * maxf(0.0, 1.0 - delta * 4.5)
			alive_puffs.append(p)
	_puffs = alive_puffs

	## Advance statue reveal sonar waves
	var alive_waves: Array = []
	for w in _waves:
		var life: float = float(w["life"]) + delta
		if life < float(w["max_life"]):
			w["life"] = life
			alive_waves.append(w)
	_waves = alive_waves

	## Drift ambient motes smoothly around the dragon's viewport neighborhood
	for m in _motes:
		var ox: float = float(m["ox"]) + float(m["vx"]) * delta
		var oy: float = float(m["oy"]) + float(m["vy"]) * delta
		if ox < -270.0:
			ox += 540.0
		elif ox > 270.0:
			ox -= 540.0
		if oy < -180.0:
			oy += 360.0
		elif oy > 180.0:
			oy -= 360.0
		m["ox"] = ox
		m["oy"] = oy

	_queue_all()


func _queue_all() -> void:
	if _aura_layer:
		_aura_layer.queue_redraw()
	if _lantern_layer:
		_lantern_layer.queue_redraw()
	if _shadow_layer:
		_shadow_layer.queue_redraw()
	if _over_layer:
		_over_layer.queue_redraw()


func _draw_breadcrumbs(c: CanvasItem) -> void:
	var dot_col: Color = Color(1.0, 0.94, 0.62, 0.30)
	var ring_col: Color = Color(0.20, 0.38, 0.14, 0.22)
	if _biome_id == 1:
		dot_col = Color(0.88, 0.95, 0.98, 0.28)
		ring_col = Color(0.16, 0.24, 0.26, 0.24)
	elif _biome_id == 2:
		dot_col = Color(1.0, 0.82, 0.42, 0.34)
		ring_col = Color(0.10, 0.14, 0.28, 0.28)
	for pt in _visited_points:
		c.draw_circle(pt, 4.2, ring_col)
		c.draw_circle(pt, 2.3, dot_col)


func _draw_statue_auras(c: CanvasItem) -> void:
	var pulse: float = 0.5 + 0.5 * sin(_time * 4.0)
	for st in _statues:
		if not bool(st["visible"]):
			continue
		var pos: Vector2 = st["pos"]
		var searched: bool = bool(st["searched"])
		var near: bool = bool(st["near"])
		if searched:
			## Calm blessed emerald-gold ring for already-awakened statues
			c.draw_circle(pos, 14.5 + pulse * 1.5, Color(0.30, 0.92, 0.65, 0.16))
			c.draw_arc(pos, 15.0, 0.0, TAU, 24, Color(0.45, 0.96, 0.74, 0.55), 1.6, true)
		else:
			## Inviting golden pulsing ring for unsearched statues (brighter when standing beside it!)
			var r_base: float = 16.0 if near else 14.0
			var alpha_boost: float = 0.24 if near else 0.12
			c.draw_circle(pos, r_base + pulse * 4.0, Color(1.0, 0.86, 0.28, alpha_boost + pulse * 0.12))
			c.draw_arc(pos, r_base + pulse * 3.0, 0.0, TAU, 28, Color(1.0, 0.92, 0.44, 0.65 + pulse * 0.30), 2.2 if near else 1.6, true)
			## Orbiting sparkle flecks
			for k in range(3):
				var ang: float = _time * 2.2 + float(k) * (TAU / 3.0)
				var sp: Vector2 = pos + Vector2(cos(ang), sin(ang)) * (r_base + 1.5)
				c.draw_circle(sp, 1.8, Color(1.0, 0.97, 0.76, 0.85))


func _draw_lantern_glow(c: CanvasItem) -> void:
	## Soft warm lantern halo centered on the dragon (stronger in dusk/twilight biomes)
	var pulse: float = 0.5 + 0.5 * sin(_time * 2.8)
	var glow_col: Color = Color(1.0, 0.93, 0.62, 0.065)
	if _biome_id == 1:
		glow_col = Color(1.0, 0.86, 0.54, 0.095)
	elif _biome_id == 2:
		glow_col = Color(1.0, 0.78, 0.36, 0.135)
	c.draw_circle(_dragon_pos, 56.0 + pulse * 3.0, Color(glow_col.r, glow_col.g, glow_col.b, glow_col.a * 0.45))
	c.draw_circle(_dragon_pos, 38.0 + pulse * 2.0, Color(glow_col.r, glow_col.g, glow_col.b, glow_col.a * 0.75))
	c.draw_circle(_dragon_pos, 22.0, glow_col)


func _draw_shadow_and_puffs(c: CanvasItem) -> void:
	## Soft grounded shadow under dragon (scales inversely with bob height)
	var sc: float = clampf(1.0 - maxf(0.0, -_dragon_bob) * 0.06, 0.78, 1.05)
	var sh_pos: Vector2 = _dragon_pos + Vector2(0.0, 10.5)
	c.draw_set_transform(sh_pos, 0.0, Vector2(1.0 * sc, 0.48 * sc))
	c.draw_circle(Vector2.ZERO, 10.5, Color(0.02, 0.06, 0.03, 0.36))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	## Step dust puffs & statue sparks
	for p in _puffs:
		var u: float = float(p["life"]) / maxf(0.01, float(p["max_life"]))
		var col: Color = p["col"]
		var sz: float = float(p["size"]) * (1.0 - u * 0.55)
		c.draw_circle(p["pos"], maxf(0.5, sz), Color(col.r, col.g, col.b, col.a * (1.0 - u)))


func _draw_waves_and_motes(c: CanvasItem) -> void:
	## Expanding golden reveal sonar waves
	for w in _waves:
		var u: float = float(w["life"]) / maxf(0.01, float(w["max_life"]))
		var ease_u: float = 1.0 - pow(1.0 - u, 2.4)
		var r: float = lerpf(10.0, float(w["max_r"]), ease_u)
		var a: float = (1.0 - u)
		var pos: Vector2 = w["pos"]
		c.draw_arc(pos, r, 0.0, TAU, 48, Color(1.0, 0.90, 0.40, a * 0.82), 4.0 * a + 1.2, true)
		c.draw_arc(pos, r * 0.82, 0.0, TAU, 40, Color(1.0, 0.97, 0.74, a * 0.45), 2.0 * a + 0.6, true)

	## Biome-themed ambient motes around the dragon
	for m in _motes:
		var p: Vector2 = _dragon_pos + Vector2(float(m["ox"]), float(m["oy"]))
		var tw: float = 0.45 + 0.55 * sin(_time * float(m["spd"]) + float(m["phase"]))
		var r: float = float(m["r"])
		if _biome_id == 0:
			## Warm sunlit golden fireflies
			c.draw_circle(p, r * 2.0, Color(1.0, 0.92, 0.45, 0.14 * tw))
			c.draw_circle(p, r, Color(1.0, 0.96, 0.72, 0.52 * tw))
		elif _biome_id == 1:
			## Soft drifting silver-teal river mist wisps
			c.draw_circle(p, r * 1.4, Color(0.80, 0.92, 0.95, 0.08 * tw))
			c.draw_circle(p, r * 0.6, Color(0.92, 0.97, 1.0, 0.14 * tw))
		else:
			## Twilight castle embers & starlight motes
			c.draw_circle(p, r * 2.1, Color(1.0, 0.62, 0.22, 0.16 * tw))
			c.draw_circle(p, r, Color(1.0, 0.86, 0.48, 0.62 * tw))


class _FxDrawer extends Node2D:
	var draw_cb: Callable = Callable()

	func _draw() -> void:
		if draw_cb.is_valid():
			draw_cb.call(self)
