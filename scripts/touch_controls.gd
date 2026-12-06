extends CanvasLayer
## Dual virtual sticks. Always visible (semi-transparent) so desktop + touch both work.
## LeftStick → move; RightStick → look. Smoke looks for these node names.

@onready var left_stick: Control = $Root/LeftStick
@onready var right_stick: Control = $Root/RightStick

var move_vector: Vector2 = Vector2.ZERO
var look_vector: Vector2 = Vector2.ZERO


func _ready() -> void:
	layer = 20
	add_to_group("touch_controls")
	if left_stick and left_stick.has_signal("stick_changed"):
		left_stick.stick_changed.connect(_on_left)
	if right_stick and right_stick.has_signal("stick_changed"):
		right_stick.stick_changed.connect(_on_right)
	print("[TouchControls] dual sticks ready (always-on for desktop+touch)")


func _on_left(v: Vector2) -> void:
	move_vector = v


func _on_right(v: Vector2) -> void:
	look_vector = v


func get_move_vector() -> Vector2:
	return move_vector


func get_look_vector() -> Vector2:
	return look_vector
