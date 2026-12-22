extends RigidBody3D

@export var life_span := 6.0  # Time before snowball despawns automatically
@onready var burst = $burst

func _ready():
	await get_tree().create_timer(life_span).timeout
	burst.emitting = false
	queue_free()

func _on_area_3d_body_entered(body):
	if body.has_method("trigger_respawn"):
		body.trigger_respawn()
		burst.emitting = true
		mm.play_sfx("cancel")
		queue_free()
	elif body.is_in_group("kill_snowball"):
		queue_free()
