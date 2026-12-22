extends Node3D

@export var snowball_scene: PackedScene
@export var spawn_interval := 4.0               # Seconds between spawns
@export var activate_after_lap := 1                # Minimum lap number to activate

var timer := 0.0

func _process(delta):

	if Global.lap_count < activate_after_lap:
		return

	timer -= delta
	if timer <= 0:
		spawn_snowball()
		timer = spawn_interval

func spawn_snowball():
	if not snowball_scene:
		return

	var snowball = snowball_scene.instantiate()
	get_parent().add_child(snowball)
	snowball.global_transform.origin = global_transform.origin
