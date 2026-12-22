extends Control

@onready var lap_labels := [
	$Panel/VBoxContainer/lap1,
	$Panel/VBoxContainer/lap2,
	$Panel/VBoxContainer/lap3,
	$Panel/VBoxContainer/lap4,
	$Panel/VBoxContainer/lap5  # Optional, depending on your win condition
]
@onready var total_label := $Panel/VBoxContainer/total
@onready var button_restart := $Panel/HBoxContainer/ButtonRestart
@onready var button_select := $Panel/HBoxContainer/ButtonMenu
@onready var medal_b = $Panel/VBoxContainer2/MedalB
@onready var medal_s = $Panel/VBoxContainer2/MedalS
@onready var medal_g = $Panel/VBoxContainer2/MedalG

var on_restart : Callable = func(): pass
var on_select : Callable = func(): pass

var best_lap_index := -1  # Track which lap is the best
var flash_timer := 0.0


func _ready():
	button_restart.pressed.connect(_on_restart_pressed)
	button_select.pressed.connect(_on_select_pressed)
	#visible = false
	medal_g.hide()
	medal_s.hide()
	medal_b.hide()

	
func _process(delta):
	if best_lap_index >= 0 and best_lap_index < lap_labels.size():
		var label = lap_labels[best_lap_index]
		var phase = sin(Time.get_ticks_msec() * 0.01)
		label.modulate = Color(0.5 + phase * 0.5, 1, 0.5 + phase * 0.5)
	
	if button_restart.has_focus() or button_restart.is_hovered() or button_select.has_focus() or button_select.is_hovered():
		if Input.is_action_just_pressed("ui_left") or Input.is_action_just_pressed("ui_right"):
			mm.play_sfx("hover")

func show_results(lap_times: Array, total_time: float, medal: int):
	var best_time := INF
	best_lap_index = -1
	
	for i in range(lap_labels.size()):
		if i < lap_times.size():
			var time = lap_times[i]
			lap_labels[i].text = "Lap %d: %s" % [i + 1, format_time(time)]

			if time < best_time:
				best_time = time
				best_lap_index = i
		else:
			lap_labels[i].visible = false
	
	total_label.text = "Total Time: " + format_time(total_time)
	show()

	button_select.grab_focus()

	# Show medals earned
	match medal:
		Global.Medal.GOLD:
			medal_g.show()
			medal_s.show()
			medal_b.show()
		Global.Medal.SILVER:
			medal_s.show()
			medal_b.show()
		Global.Medal.BRONZE:
			medal_b.show()



func hide_results():
	best_lap_index = -1
	hide()

func format_time(t: float) -> String:
	var minutes = int(t) / 60
	var seconds = int(t) % 60
	var milliseconds = int((t - int(t)) * 100)
	return "%02d:%02d.%02d" % [minutes, seconds, milliseconds]

func _on_restart_pressed():
	if on_restart: on_restart.call()
	mm.play_sfx("confirm")

func _on_select_pressed():
	if on_select: on_select.call()
	mm.play_sfx("confirm")
