extends Control
## On-screen virtual joystick. Outputs Vector2 in [-1,1]. Left or right stick.
## focus_mode=FOCUS_NONE so sticks never steal keyboard focus from WASD.

signal stick_changed(value: Vector2)

@export var stick_radius: float = 64.0
@export var knob_radius: float = 28.0
@export var deadzone: float = 0.12

var _touch_index: int = -1
var _value: Vector2 = Vector2.ZERO
var _center: Vector2 = Vector2.ZERO
var _base: Panel
var _knob: Panel


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_visuals()
	resized.connect(_on_resized)
	call_deferred("_on_resized")


func _build_visuals() -> void:
	_base = Panel.new()
	_base.name = "Base"
	_base.focus_mode = Control.FOCUS_NONE
	_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var base_sb := StyleBoxFlat.new()
	base_sb.bg_color = Color(0.1, 0.1, 0.12, 0.35)
	base_sb.set_corner_radius_all(64)
	base_sb.border_color = Color(1, 1, 1, 0.25)
	base_sb.set_border_width_all(2)
	_base.add_theme_stylebox_override("panel", base_sb)
	add_child(_base)

	_knob = Panel.new()
	_knob.name = "Knob"
	_knob.focus_mode = Control.FOCUS_NONE
	_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var knob_sb := StyleBoxFlat.new()
	knob_sb.bg_color = Color(0.85, 0.9, 1.0, 0.55)
	knob_sb.set_corner_radius_all(32)
	_knob.add_theme_stylebox_override("panel", knob_sb)
	add_child(_knob)


func _on_resized() -> void:
	_center = size * 0.5
	var d := stick_radius * 2.0
	_base.position = _center - Vector2(stick_radius, stick_radius)
	_base.size = Vector2(d, d)
	_knob.size = Vector2(knob_radius * 2.0, knob_radius * 2.0)
	_reset_knob()


func get_value() -> Vector2:
	return _value


func _gui_input(event: InputEvent) -> void:
	# Only consume pointer events — never keyboard (WASD must pass through).
	if event is InputEventKey:
		return
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed and _touch_index < 0:
			_touch_index = st.index
			_update_from_pos(st.position)
			accept_event()
		elif (not st.pressed) and st.index == _touch_index:
			_touch_index = -1
			_set_value(Vector2.ZERO)
			accept_event()
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == _touch_index:
			_update_from_pos(sd.position)
			accept_event()
	# Mouse fallback for desktop testing of sticks
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed and _touch_index < 0:
				_touch_index = 0
				_update_from_pos(mb.position)
				accept_event()
			elif (not mb.pressed) and _touch_index == 0:
				_touch_index = -1
				_set_value(Vector2.ZERO)
				accept_event()
	elif event is InputEventMouseMotion and _touch_index == 0:
		var mm := event as InputEventMouseMotion
		_update_from_pos(mm.position)
		accept_event()


func _update_from_pos(local_pos: Vector2) -> void:
	var delta := local_pos - _center
	if delta.length() > stick_radius:
		delta = delta.normalized() * stick_radius
	_knob.position = _center + delta - Vector2(knob_radius, knob_radius)
	var v := delta / stick_radius
	if v.length() < deadzone:
		v = Vector2.ZERO
	_set_value(v)


func _set_value(v: Vector2) -> void:
	if v != _value:
		_value = v
		stick_changed.emit(_value)
	if _value == Vector2.ZERO:
		_reset_knob()


func _reset_knob() -> void:
	if _knob:
		_knob.position = _center - Vector2(knob_radius, knob_radius)
