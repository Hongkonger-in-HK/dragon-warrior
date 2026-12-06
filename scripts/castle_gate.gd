extends Area3D
## Castle gate trigger on NE tile. body_entered → GameManager cutscene placeholder.

func _ready() -> void:
	monitoring = true
	monitorable = false
	collision_layer = 0
	collision_mask = 2  # player
	body_entered.connect(_on_body_entered)
	print("[CastleGate] monitoring player layer")


func _on_body_entered(body: Node3D) -> void:
	var gm := get_tree().get_first_node_in_group("game_manager")
	if gm and gm.has_method("on_castle_gate_entered"):
		gm.on_castle_gate_entered(body)
	else:
		push_warning("[CastleGate] no game_manager found")
