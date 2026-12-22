extends Control

@onready var panel: Panel = $Panel
@onready var label: Label = $Label
@onready var button = $Button

@export var t: String = "Dismiss (Enter)"
@export var ct: String = "Dismiss (Cross/A)"

var waiting_for_continue := false
@export var car: RigidBody3D

func _ready():
	hide_message()

func show_message(text: String, pause_game := false) -> void:
	if Global.is_controller:
		button.text = ct
	else:
		button.text = t
	label.text = text
	panel.visible = true
	show()  # Ensure the whole scene is visible
	mm.confirm.pitch_scale = 1.0
	mm.play_sfx("confirm")

	if pause_game:
		get_tree().paused = true
		waiting_for_continue = true
		set_process_unhandled_input(true)
		button.grab_focus()
	else:
		set_process_unhandled_input(false)

func hide_message() -> void:
	panel.visible = false
	hide()
	mm.play_sfx("cancel")
	waiting_for_continue = false
	set_process_unhandled_input(false)
	var start_label = car.get_node("Label3D")
	if car.can_move == false:
		start_label.show()

func _unhandled_input(event: InputEvent) -> void:
	if waiting_for_continue and event.is_action_pressed("ui_accept") or event.is_action_pressed("pause"):
		get_tree().paused = false
		hide_message()


func _on_button_pressed():
	hide_message()
