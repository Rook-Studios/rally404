extends Node3D

signal request_start_race_countdown

### === NODES === ###
@onready var car: RigidBody3D = $Car
@onready var ui = $UIController
@onready var pause_menu = $UIController/PauseMenu
@onready var options_menu = $UIController/PauseMenu/OptionsMenu
@onready var results = $UIController/results

@onready var fade_anim = $UIController/FadeRect/AnimationPlayer
@onready var shader_rect = $UIController/ShaderRect
@onready var shader_material = shader_rect.material

### === EXPORTS === ###
@export var win_con: int = 2
@export var do_race_countdown: bool = true

@export var initial_hint_text: String = "Welcome to the Rally! this tutorial will help you get your bearings. Once this message is dismissed, press C to start the race, then use the Arrow Keys to drive and steer."
@export var initial_controller_text: String = "Welcome to the Rally! this tutorial will help you get your bearings. Once this message is dismissed, press Triangle/Y to start the race, then use Cross/A to drive and the Left Stick to steer."
# For manually triggered tutorial glitching
@export var phase_glitch_prob := 0.3
@export var phase_glitch_delay := 0.1

@export var phase1: float = 10.0
@export var phase2: float = 20.0
@export var phase3: float = 30.0
@export var phase4: float = 40.0
@export var phase5: float = 50.0
@export var phase6: float = 60.0
@export var phase7: float = 70.0
@export var phase8: float = 80.0
@export var phase9: float = 90.0
@export var phase10: float = 100.0
@export var phase11: float = 110.0
@export var phase12: float = 120.0
@export var phase13: float = 130.0

var current_pixel_index := 2
var pixel_sizes := [1, 2, 4, 8]

var is_win := false
var started := false

var elapsed_time := 0.0
var current_phase := 0

# Assuming you preload your audio assets:
var level_music = preload("res://assets/crimson-tunes.ogg")
var glitch_music = preload("res://assets/crimson-tunes-glitch.ogg")
var results_music := preload("res://assets/results-tunes.ogg")  # Replace with actual path

### === READY === ###
func _ready() -> void:
	# Hook up pause and options menu logic
	pause_menu.resume_requested.connect(_on_pause_resume)
	pause_menu.restart_requested.connect(_on_pause_restart)
	pause_menu.options_requested.connect(_on_pause_options)
	pause_menu.menu_requested.connect(_on_pause_main_menu)
	options_menu.back_pressed.connect(_on_pause_options_back)
	
	process_mode = Node.PROCESS_MODE_ALWAYS
	


	mm.set_music(level_music, glitch_music)
	Global.last_lap = false
	mm.extra_volume = 0
	
	# Reset global state
	Global.lap_count = 0
	Global.last_checkpoint_id = 0
	Global.win_con = win_con
	ui.best_lap_time = INF

	car.can_move = not do_race_countdown
	is_win = false

	# Count total unique checkpoints
	var checkpoints = $Checkpoints.get_children()
	var id_set := {}
	for c in checkpoints:
		id_set[c.checkpoint_id] = true
	Global.checkpoint_count = id_set.size()

	# Hide floating props
	for node in get_tree().get_nodes_in_group("floaty"):
		node.hide()

	# Ensure car lights start off
	var light1 = car.get_node_or_null("SpotLight3D")
	var light2 = car.get_node_or_null("SpotLight3D2")
	if light1: light1.hide()
	if light2: light2.hide()
	
	await get_tree().create_timer(2.0).timeout
	var popup := get_tree().root.find_child("TutorialPopup", true, false)
	if popup:
		if Global.is_controller:
			popup.call("show_message", initial_controller_text, true)
		else:
			popup.call("show_message", initial_hint_text, true)

### === PROCESS === ###
func _process(delta: float) -> void:
	
	if not mm.music_started and car and car.can_move:
		mm.start_music()
		
	if Global.lap_count >= Global.win_con and not is_win:
		is_win = true
		car.winner()
		winning_sound()
		
		
		# Gather lap times from your UIController or tracking system
		# Evaluate medal before passing it in
		var medal = Global.Medal.NONE
		if ui.race_time <= ui.target_bronze:
			medal = Global.Medal.BRONZE
		if ui.race_time <= ui.target_silver:
			medal = Global.Medal.SILVER
		if ui.race_time <= ui.target_gold:
			medal = Global.Medal.GOLD

		results.show_results(ui.lap_times, ui.race_time, medal)

		results.on_restart = func():
			fade_anim.play_backwards("fade")
			await fade_anim.animation_finished
			get_tree().reload_current_scene()

		results.on_select = func():
			fade_anim.play_backwards("fade")
			await fade_anim.animation_finished
			get_tree().change_scene_to_file("res://scenes/level_select.tscn")

		save_best_times()
	
	elapsed_time += delta
	#glitch_chance = randf()

	# Glitch Phases
	match current_phase:
		0:
			if elapsed_time > phase1:
				trigger_glitch_phase(0.1, 0.1, 1)
				current_phase += 1
		1:
			if elapsed_time > phase2:
				trigger_glitch_phase(0.2, 0.1, 2)
				current_phase += 1
		2:
			if elapsed_time > phase3:
				trigger_glitch_phase(0.25, 0.1, 3)
				current_phase += 1
		3:
			if elapsed_time > phase4:
				trigger_glitch_phase(0.33, 0.1, 4)
				current_phase += 1
		4:
			if elapsed_time > phase5:
				trigger_glitch_phase(0.4, 0.1, 5)
				current_phase += 1
		5:
			if elapsed_time > phase6:
				trigger_glitch_phase(0.5, 0.1, 5)
				current_phase += 1
		6:
			if elapsed_time > phase7:
				trigger_glitch_phase(0.66, 0.1, 5)
				current_phase += 1
		7:
			if elapsed_time > phase8:
				trigger_glitch_phase(1.0, 0.1, 5)
				current_phase += 1
		8:
			if elapsed_time > phase9:
				trigger_glitch_phase(1.0, 0.1, 5)
				current_phase += 1
		9:
			if elapsed_time > phase10:
				trigger_glitch_phase(1.0, 0.1, 5)
				current_phase += 1
		10:
			if elapsed_time > phase11:
				trigger_glitch_phase(1.0, 0.1, 5)
				current_phase += 1
		11:
			if elapsed_time > phase12:
				trigger_glitch_phase(1.0, 0.1, 5)
				current_phase += 1
		12:
			if elapsed_time > phase13:
				trigger_glitch_phase(1.0, 0.1, 5)
				current_phase += 1


### === INPUT === ###
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		toggle_pause()

	if event.is_action_pressed("shader_plus"):
		adjust_shader_pixel_size(1)

	if event.is_action_pressed("shader_minus"):
		adjust_shader_pixel_size(-1)

	# You can assign this to a custom action for testing glitches manually
	if event.is_action_pressed("trigger_glitch"):
		trigger_glitch_phase(phase_glitch_prob, phase_glitch_delay, 1)
	
	
	if event.is_action_pressed("dev_toggle"):
		if do_race_countdown and not started and ui and ui.has_method("start_race_countdown"):
			ui.start_race_countdown()
			started = true

### === UTILITY === ###
func toggle_pause():
	get_tree().paused = !get_tree().paused
	pause_menu.visible = get_tree().paused
	
	if get_tree().paused:
		pause_menu.process_mode = Node.PROCESS_MODE_ALWAYS
		pause_menu.open_menu()
		mm.play_sfx("confirm")
		if not Global.is_controller:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	else:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		mm.play_sfx("cancel")


func adjust_shader_pixel_size(step: int):
	current_pixel_index = (current_pixel_index + step) % pixel_sizes.size()
	var size = pixel_sizes[current_pixel_index]
	shader_material.set_shader_parameter("pixel_size", size)
	print("Pixel size set to:", size)

### === PAUSE MENU SIGNALS === ###
func _on_pause_resume():
	toggle_pause()
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)

func _on_pause_restart():
	get_tree().paused = false
	

	Global.lap_count = 0
	Global.last_checkpoint_id = 0
	Global.current_checkpoint_id = 0

	car.is_win = false
	car.can_move = true
	car.acceleration = 0.125
	car.is_drifting = false
	car.is_boosting = false
	car.velocity = Vector3.ZERO
	car.linear_velocity = Vector3.ZERO
	car.angular_velocity = Vector3.ZERO

	ui.winner_label.text = ""
	ui.winner_label.visible = false
	fade_anim.play_backwards("fade")
	await fade_anim.animation_finished
	get_tree().reload_current_scene()

func _on_pause_options():
	options_menu.show()
	options_menu.get_node("CenterContainer/VBoxContainer/music_box/music_slider").grab_focus()
	pause_menu.get_node("Panel").visible = false
	mm.play_sfx("confirm")

func _on_pause_main_menu():
	toggle_pause()
	mm.fade_out_music(1.0)
	fade_anim.play_backwards("fade")
	await fade_anim.animation_finished
	mm.exit_music(results_music)
	get_tree().change_scene_to_file("res://scenes/level_select.tscn")

func _on_pause_options_back():
	options_menu.hide()
	pause_menu.get_node("Panel").visible = true
	pause_menu.get_node("Panel/VBoxContainer/ButtonResume").grab_focus()

### === GLITCH LOGIC === ###
func trigger_random_glitches(probability: float, stagger_delay := 0.15) -> void:
	var glitchables = get_tree().get_nodes_in_group("glitchy")
	glitchables.shuffle()

	for node in glitchables:
		if not node.is_glitched and not node.exception and randf() < probability:
			node.apply_glitch()
			await get_tree().create_timer(stagger_delay).timeout

func trigger_glitch_phase(probability: float, stagger_delay: float, phase_index: int = -1) -> void:
	print("Triggered tutorial glitch phase %d" % phase_index)
	await trigger_random_glitches(probability, stagger_delay)

	var spawners = get_tree().get_nodes_in_group("phase_spawners")
	for s in spawners:
		if s.has_method("attempt_phase_spawn"):
			s.attempt_phase_spawn()



### === SAVE TIMES === ###
func save_best_times():
	var config := ConfigFile.new()
	var path := "user://best_times.cfg"

	if config.load(path) != OK:
		print("Creating new best_times config")

	var level_key = get_tree().current_scene.name

	var new_lap_time = ui.best_lap_time
	var new_total_time = ui.race_time

	# Load previously saved bests, or fallback to INF
	var saved_best_lap = config.get_value(level_key, "best_lap", INF)
	var saved_best_total = config.get_value(level_key, "total_time", INF)

	# Only update if current time is better
	if new_lap_time < saved_best_lap:
		config.set_value(level_key, "best_lap", new_lap_time)
	if new_total_time < saved_best_total:
		config.set_value(level_key, "total_time", new_total_time)

	# Compute current run's medal
	var medal = Global.Medal.NONE
	if ui.race_time <= ui.target_bronze:
		medal = Global.Medal.BRONZE
	if ui.race_time <= ui.target_silver:
		medal = Global.Medal.SILVER
	if ui.race_time <= ui.target_gold:
		medal = Global.Medal.GOLD

	var saved_medal = config.get_value(level_key, "best_medal", Global.Medal.NONE)
	if medal > saved_medal:
		config.set_value(level_key, "best_medal", medal)

	config.save(path)

func winning_sound():
	mm.play_sfx("finish")
	mm.play_results_music(results_music)
	if not Global.is_controller:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
