extends Area3D

func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		Global.set_wrong_way_reason(&"oob", true)

func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group("player"):
		Global.set_wrong_way_reason(&"oob", false)
