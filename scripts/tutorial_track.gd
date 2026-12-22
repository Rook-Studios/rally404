extends Node3D

### === NODES === ###
@onready var car: RigidBody3D = $Car

@onready var ui_controller = $UIController
@onready var pause_menu = $UIController/PauseMenu
@onready var results = $UIController/results
@onready var options_menu = $UIController/PauseMenu/OptionsMenu

@onready var winner_label = $UIController/winner_label
@onready var fade_anim = $UIController/FadeRect/AnimationPlayer
@onready var shader_rect = $UIController/ShaderRect
@onready var shader_material = shader_rect.material


### === EXPORTS === ###
@export var level_number: int = 1
@export var level_id: String = ""  # e.g. "startup_circuit". If empty, falls back to scene_file_path.

@export var win_con: int = 2
@export var ui: Node
@export var do_race_countdown: bool = true

@export var level_display_name: String = ""
@export var level_map_texture: Texture2D


### === STATE === ###
var is_win := false
var started := false

var current_pixel_index := 2
var pixel_sizes := [1, 2, 4, 8]

# Music assets
var level_music = preload("res://assets/startup-circuit-tunes.ogg")
var glitch_music = preload("res://assets/startup-circuit-tunes.ogg")
var results_music := preload("res://assets/results-tunes.ogg")


### === INTERNAL HELPERS === ###
func _get_level_key() -> String:
	# Prefer explicit level_id for stability across renames/moves.
	# Fall back to scene path if not set.
	if level_id.strip_edges() != "":
		return level_id.strip_edges()
	return get_tree().current_scene.scene_file_path


### === READY === ###
func _ready() -> void:
	# Pause menu signals
	pause_menu.resume_requested.connect(_on_pause_resume)
	pause_menu.restart_requested.connect(_on_pause_restart)
	pause_menu.options_requested.connect(_on_pause_options)
	pause_menu.menu_requested.connect(_on_pause_main_menu)
	options_menu.back_pressed.connect(_on_pause_options_back)

	Global.current_level = level_number

	mm.extra_volume = 6
	mm.set_music_paused_sound(false)
	mm.reset_music_playback_params()

	# Level-scoped music
	var key := _get_level_key()
	mm.enter_level(key, level_music, glitch_music)

	# Init global race state
	Global.lap_count = 0
	Global.last_checkpoint_id = 0
	Global.last_lap = false
	Global.win_con = win_con
	ui_controller.best_lap_time = INF
	
	# Configure pause menu context (best-time key + map + name)
	if pause_menu and pause_menu.has_method("set_level_context"):
		pause_menu.set_level_context(_get_level_key(), level_display_name, level_map_texture)

	is_win = false
	started = false
	car.can_move = not do_race_countdown

	# Checkpoint count
	var checkpoints = $Checkpoints.get_children()
	var id_set := {}
	for c in checkpoints:
		id_set[c.checkpoint_id] = true
	Global.checkpoint_count = id_set.size()

	# Car lights off (if present)
	var light1 = car.get_node("SpotLight3D")
	var light2 = car.get_node("SpotLight3D2")
	if light1:
		light1.hide()
		light2.hide()


### === PROCESS === ###
func _process(_delta: float) -> void:
	if car and car.can_move:
		mm.start_music_if_needed()

	if Global.lap_count >= Global.win_con and not is_win:
		is_win = true
		car.winner()
		winning_sound()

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


### === INPUT === ###
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		toggle_pause()

	# Dev: manually start countdown if needed
	if event.is_action_pressed("dev_toggle"):
		if do_race_countdown and not started and ui and ui.has_method("start_race_countdown"):
			ui.start_race_countdown()
			started = true

	# Dev: shader pixel debug controls
	if event.is_action_pressed("shader_plus"):
		adjust_shader_pixel_size(1)
	if event.is_action_pressed("shader_minus"):
		adjust_shader_pixel_size(-1)


### === UTILITY === ###
func toggle_pause():
	if car.can_move or get_tree().paused:
		get_tree().paused = !get_tree().paused
		pause_menu.visible = get_tree().paused

		# tell audio manager to apply/remove pause sound
		if get_tree().paused:
			pause_menu.on_pause_opened()
		else:
			pause_menu.on_pause_closed()

	if get_tree().paused:
		pause_menu.process_mode = Node.PROCESS_MODE_ALWAYS
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		pause_menu.open_menu()
		mm.play_sfx("confirm")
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
	Global.quick_restart = true
	car.velocity = Vector3.ZERO
	car.linear_velocity = Vector3.ZERO
	car.angular_velocity = Vector3.ZERO

	mm.set_music_paused_sound(false)
	mm.reset_music_playback_params()

	winner_label.text = ""
	winner_label.visible = false

	fade_anim.play_backwards("fade")
	await fade_anim.animation_finished
	get_tree().reload_current_scene()

func _on_pause_options():
	var button = pause_menu.get_node("Panel/VBoxContainer/ButtonOptions")
	if button:
		options_menu.show()
		options_menu.get_node("CenterContainer/VBoxContainer/music_box/music_slider").grab_focus()
		pause_menu.get_node("Panel").visible = false
		mm.play_sfx("confirm")

func _on_pause_main_menu():
	toggle_pause()

	# End level-scoped music cleanly
	mm.leave_level(_get_level_key())

	fade_anim.play_backwards("fade")
	await fade_anim.animation_finished

	# Menu/results sting (optional)
	mm.exit_music(results_music)
	get_tree().change_scene_to_file("res://scenes/level_select.tscn")

func _on_pause_options_back():
	options_menu.hide()
	pause_menu.get_node("Panel").visible = true
	pause_menu.get_node("Panel/VBoxContainer/ButtonResume").grab_focus()


### === SAVE BEST TIMES === ###
func save_best_times():
	var config := ConfigFile.new()
	var path := "user://best_times.cfg"

	if config.load(path) != OK:
		print("Creating new best_times config")

	var primary_key := _get_level_key()                 # level_id (preferred) or fallback
	var legacy_key := get_tree().current_scene.name     # what your old level-select likely reads

	# Save to both if they differ
	var keys: Array[String] = [primary_key]
	if legacy_key != primary_key:
		keys.append(legacy_key)

	var new_lap_time = ui.best_lap_time
	var new_total_time = ui.race_time

	# Compute current run's medal
	var medal = Global.Medal.NONE
	if ui.race_time <= ui.target_bronze:
		medal = Global.Medal.BRONZE
	if ui.race_time <= ui.target_silver:
		medal = Global.Medal.SILVER
	if ui.race_time <= ui.target_gold:
		medal = Global.Medal.GOLD

	for key in keys:
		var saved_best_lap = config.get_value(key, "best_lap", INF)
		var saved_best_total = config.get_value(key, "total_time", INF)

		if new_lap_time < saved_best_lap:
			config.set_value(key, "best_lap", new_lap_time)
		if new_total_time < saved_best_total:
			config.set_value(key, "total_time", new_total_time)

		var saved_medal = config.get_value(key, "best_medal", Global.Medal.NONE)
		if medal > saved_medal:
			config.set_value(key, "best_medal", medal)

	config.save(path)

func winning_sound():
	mm.play_sfx("finish")
	mm.play_results_music(results_music)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
