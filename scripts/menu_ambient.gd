extends Control
## Lightweight floating golden dust / firefly motes for the Classic RPG menu atmosphere.

const MOTE_COUNT := 28
var _motes: Array = []
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_init_motes()


func _init_motes() -> void:
	_motes.clear()
	for i in range(MOTE_COUNT):
		_motes.append({
			"nx": randf(),
			"ny": randf(),
			"r": randf_range(1.6, 3.6),
			"vx": randf_range(-0.008, 0.012),
			"vy": randf_range(-0.022, -0.007),
			"phase": randf() * TAU,
			"speed": randf_range(1.4, 3.2),
			"warm": randf() > 0.35,
		})


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	for m in _motes:
		m["nx"] = fposmod(float(m["nx"]) + float(m["vx"]) * delta + sin(_t * 0.7 + float(m["phase"])) * 0.004 * delta, 1.0)
		m["ny"] = fposmod(float(m["ny"]) + float(m["vy"]) * delta, 1.0)
	queue_redraw()


func _draw() -> void:
	var sz := size
	if sz.x <= 1.0 or sz.y <= 1.0:
		return
	for m in _motes:
		var pulse := 0.45 + 0.55 * sin(_t * float(m["speed"]) + float(m["phase"]))
		var pos := Vector2(float(m["nx"]) * sz.x, float(m["ny"]) * sz.y)
		var r := float(m["r"])
		var base_col := Color(1.0, 0.90, 0.45) if bool(m["warm"]) else Color(0.65, 1.0, 0.75)
		draw_circle(pos, r * 2.2, Color(base_col.r, base_col.g, base_col.b, 0.14 * pulse))
		draw_circle(pos, r, Color(1.0, 0.98, 0.82, 0.65 * pulse))
