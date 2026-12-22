extends Area3D


func _on_body_entered(body):
	if body.is_in_group("player"):
		body.trigger_respawn()
		mm.play_sfx("cancel")
