extends Area3D

@export var tutorial_text: String = "insert text here"
@export var controller_text: String = "controller"
@export var pause_on_enter := true
@export var one_shot := false

# New: only activate this trigger after this many laps
@export var min_lap_required: int = 0

var popup: Node = null
var activated := false

func _ready():
	popup = get_tree().root.find_child("TutorialPopup", true, false)

func _on_body_entered(body):
	if body.name == "Car" and popup and not activated:
		if Global.lap_count >= min_lap_required:
			if Global.is_controller:
				popup.call("show_message", controller_text, pause_on_enter)
			else:
				popup.call("show_message", tutorial_text, pause_on_enter)
			activated = true
		# Optional: Add feedback if lap requirement not met
		# else:
		#     print("Trigger not ready, lap %d required." % min_lap_required)

func _on_body_exited(body):
	if body.name == "Car" and popup and activated and not pause_on_enter:
		popup.call("hide_message")

	if one_shot and activated:
		queue_free()
