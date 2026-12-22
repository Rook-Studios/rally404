extends Area3D

@export var checkpoint_id: int = 0

func _ready():
	connect("body_entered", Callable(self, "_on_area_entered"))

func _on_area_entered(body):
	if body.is_in_group("player"):
		if checkpoint_id == Global.current_checkpoint_id:
			print("Checkpoint ", checkpoint_id, " reached.")
			Global.last_checkpoint_id = checkpoint_id
			Global.last_checkpoint_transform = global_transform

			Global.current_checkpoint_id += 1

			if Global.current_checkpoint_id >= Global.checkpoint_count:
				Global.current_checkpoint_id = 0
				Global.lap_count += 1
				print("LAP COMPLETE! Lap:", Global.lap_count)
				var ui = get_tree().get_first_node_in_group("ui")
				
				ui.lap_times.append(ui.lap_time)
				ui.reset_lap_timer()
				ui.trigger_lap_blink()
				
				if Global.lap_count == Global.win_con - 1 and Global.last_lap == false:
					mm.trigger_final_lap_fanfare()
				elif Global.lap_count == Global.win_con:
					return
				else:
					mm.play_sfx("checkpoint")
