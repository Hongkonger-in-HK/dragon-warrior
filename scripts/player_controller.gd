extends CharacterBody3D
## Third-person dragon: WASD + mouse OR dual virtual sticks (TouchControls).
## WASD works without mouse capture. Capsule placeholder. Eye height ~1.6 m.

const SPEED := 6.0
const MOUSE_SENS := 0.12
const LOOK_STICK_SENS := 120.0  # deg/sec at full deflection
const PITCH_MIN := -55.0
const PITCH_MAX := 35.0
const EYE_HEIGHT := 1.6

@onready var pivot: Node3D = $CameraPivot
@onready var spring: SpringArm3D = $CameraPivot/SpringArm3D
@onready var camera: Camera3D = $CameraPivot/SpringArm3D/Camera3D
@onready var body_mesh: MeshInstance3D = $BodyMesh

var yaw: float = 180.0  # start facing north
var pitch: float = -12.0
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")


func _ready() -> void:
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1
	floor_max_angle = deg_to_rad(50.0)
	if pivot:
		pivot.position = Vector3(0.0, EYE_HEIGHT, 0.0)
	if spring:
		spring.spring_length = 5.0
		spring.collision_mask = 1
		spring.margin = 0.2
	if camera:
		camera.current = true
		camera.fov = 70.0
	# Visible mouse by default — WASD still moves (no capture required)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	print("[Dragon] ready eye=", EYE_HEIGHT, " WASD-without-capture + dual-stick")


func _unhandled_input(event: InputEvent) -> void:
	# Optional mouse look: click away from sticks to capture; Esc toggles
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not _pointer_over_stick():
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event.is_action_pressed("toggle_mouse_capture") or event.is_action_pressed("ui_cancel"):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var m: InputEventMouseMotion = event
		yaw -= m.relative.x * MOUSE_SENS
		pitch -= m.relative.y * MOUSE_SENS
		pitch = clampf(pitch, PITCH_MIN, PITCH_MAX)


func _pointer_over_stick() -> bool:
	var tc := get_tree().get_first_node_in_group("touch_controls")
	if tc == null:
		return false
	var vp := get_viewport()
	if vp == null:
		return false
	var pos := vp.get_mouse_position()
	var size := vp.get_visible_rect().size
	var left_zone := Rect2(0, size.y * 0.55, size.x * 0.35, size.y * 0.45)
	var right_zone := Rect2(size.x * 0.65, size.y * 0.55, size.x * 0.35, size.y * 0.45)
	return left_zone.has_point(pos) or right_zone.has_point(pos)


func _physics_process(delta: float) -> void:
	var gm := get_tree().get_first_node_in_group("game_manager")
	if gm and gm.has_method("is_in_cutscene") and gm.is_in_cutscene():
		velocity = Vector3.ZERO
		move_and_slide()
		return

	if not is_on_floor():
		velocity.y -= _gravity * delta

	# Right stick look
	var tc := get_tree().get_first_node_in_group("touch_controls")
	if tc and tc.has_method("get_look_vector"):
		var look: Vector2 = tc.get_look_vector()
		if look.length() > 0.01:
			yaw -= look.x * LOOK_STICK_SENS * delta
			pitch -= look.y * LOOK_STICK_SENS * delta
			pitch = clampf(pitch, PITCH_MIN, PITCH_MAX)

	rotation.y = deg_to_rad(yaw)
	if pivot:
		pivot.rotation_degrees.x = pitch

	# Keyboard (works with mouse visible) + left stick move
	var input_dir := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
	)
	if tc and tc.has_method("get_move_vector"):
		var mv: Vector2 = tc.get_move_vector()
		input_dir += Vector2(mv.x, mv.y)
		input_dir = input_dir.limit_length(1.0)

	var basis_y := Basis(Vector3.UP, deg_to_rad(yaw))
	var wish := (basis_y * Vector3(input_dir.x, 0.0, input_dir.y))
	if wish.length() > 0.01:
		wish = wish.normalized()
		velocity.x = wish.x * SPEED
		velocity.z = wish.z * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0.0, SPEED)
		velocity.z = move_toward(velocity.z, 0.0, SPEED)

	move_and_slide()
