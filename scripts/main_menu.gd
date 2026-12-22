extends Control

@onready var fade_rect: ColorRect = $FadeRect
@onready var fade_anim: AnimationPlayer = $FadeRect/AnimationPlayer
@onready var panel: Panel = $Panel
@onready var button_start: Button = $Panel/VBoxContainer/ButtonStart
@onready var button_options: Button = $Panel/VBoxContainer/ButtonOptions
@onready var button_quit: Button = $Panel/VBoxContainer/ButtonQuit
@onready var game_logo: TextureRect = $logo
@onready var studio: TextureRect = $studio
@onready var studio_text: Label = $studio_text
@onready var options_menu: Control = $OptionsMenu
@onready var demo_layer: Control = $DemoLayer
@onready var demo: Control = $DemoLayer/demo

@export var demo_time: float = 5.0
@export var level1: PackedScene
@export var audio: PackedScene

var audio_manager: Node = null
var results_music := preload("res://assets/results-tunes.ogg")
var demo_music := preload("res://assets/startup-circuit-tunes.ogg")

var float_timer := 0.0
var base_panel_y := 0.0
var base_logo_y := 0.0

var _transitioning := false
var _in_demo_mode := false


func _ready():
	if audio:
		audio_manager = audio.instantiate()
		add_child(audio_manager)

	mm.set_music(results_music)
	mm.extra_volume = 6
	mm.start_music()

	amm.idle_seconds = demo_time

	options_menu.hide()
	options_menu.back_pressed.connect(_on_options_menu_back)

	demo_layer.visible = false
	demo.exit_requested.connect(_on_demo_exit_requested)

	print("menu loaded")

	fade_rect.visible = true
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_anim.play("fade")

	panel.position.x = get_viewport_rect().size.x + 700
	base_panel_y = panel.position.y

	studio.position.x = -studio.position.x - 200
	studio_text.position.x = -studio_text.position.x - 200

	game_logo.position.x = -game_logo.size.x - 100
	base_logo_y = game_logo.position.y

	slide_in_ui()
	button_start.grab_focus()

	var controller_id: int = -1
	var joypads = Input.get_connected_joypads()

	if joypads.size() > 0:
		controller_id = joypads[0]
		print("Using controller ID:", controller_id, "-", Input.get_joy_name(controller_id))
		Global.is_controller = true
		Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	else:
		Global.is_controller = false
		Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)

	amm.set_suspended(false)


func _process(delta):
	if _transitioning:
		return

	if _in_demo_mode:
		return

	var float_offset = sin(float_timer) * 12.0
	panel.position.y = base_panel_y + float_offset
	game_logo.position.y = base_logo_y + float_offset
	float_timer += delta * 2.0

	if options_menu.visible == false and (
		Input.is_action_just_pressed("ui_up")
		or Input.is_action_just_pressed("ui_down")
		or Input.is_action_just_pressed("ui_left")
		or Input.is_action_just_pressed("ui_right")
	):
		if audio_manager:
			audio_manager.play_sfx("hover")


func slide_in_ui():
	var tween = create_tween()
	var left_target_x = 40

	tween.tween_property(
		studio,
		"position:x",
		left_target_x - 50,
		3.0
	).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

	tween.parallel().tween_property(
		studio_text,
		"position:x",
		left_target_x + 65,
		3.0
	).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

	tween.parallel().tween_property(
		game_logo,
		"position:x",
		left_target_x,
		4.0
	).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

	await get_tree().create_timer(2.0).timeout

	var tween2 = create_tween()
	var target_x_2 = get_viewport_rect().size.x - 700

	tween2.tween_property(
		panel,
		"position:x",
		target_x_2,
		4.0
	).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _on_start_pressed():
	if _transitioning or _in_demo_mode:
		return

	_transitioning = true
	amm.set_suspended(true)

	if audio_manager:
		audio_manager.play_sfx("confirm")

	disable_menu_buttons()

	fade_anim.play_backwards("fade")
	await fade_anim.animation_finished

	await get_tree().create_timer(1.0).timeout

	get_tree().change_scene_to_file("res://scenes/level_select.tscn")


func _on_options_pressed():
	if _transitioning or _in_demo_mode:
		return

	amm.set_suspended(true)

	if audio_manager:
		audio_manager.play_sfx("confirm")

	options_menu.show()
	options_menu.get_node("CenterContainer/VBoxContainer/music_box/music_slider").grab_focus()

	panel.visible = false
	game_logo.visible = false


func _on_quit_pressed():
	if _transitioning or _in_demo_mode:
		return

	_transitioning = true
	amm.set_suspended(true)

	if audio_manager:
		audio_manager.play_sfx("cancel")

	disable_menu_buttons()

	fade_anim.play_backwards("fade")
	await fade_anim.animation_finished

	back_to_launcher()

func back_to_launcher() -> void:
	get_tree().quit()
	
func _on_options_menu_back():
	if _transitioning or _in_demo_mode:
		return

	amm.set_suspended(false)

	if audio_manager:
		audio_manager.play_sfx("cancel")

	options_menu.hide()

	panel.visible = true
	game_logo.visible = true

	button_start.grab_focus()


func disable_menu_buttons():
	for button in get_tree().get_nodes_in_group("main_menu_buttons"):
		button.disabled = true


func enable_menu_buttons():
	for button in get_tree().get_nodes_in_group("main_menu_buttons"):
		button.disabled = false


func enter_demo_mode() -> void:
	if _transitioning or _in_demo_mode:
		return

	_transitioning = true
	_in_demo_mode = true

	disable_menu_buttons()

	# Fade menu out.
	fade_anim.play_backwards("fade")
	await fade_anim.animation_finished

	panel.visible = false
	game_logo.visible = false
	studio.visible = false
	studio_text.visible = false
	options_menu.hide()

	demo_layer.visible = true

	mm.set_music(demo_music)
	mm.extra_volume = 6
	mm.start_music()

	await demo.start_demo()

	# Fade demo in.
	fade_anim.play("fade")
	await fade_anim.animation_finished

	_transitioning = false

	# Wait here until the demo asks to exit.
	await demo.exit_requested

	await _exit_demo_mode()


func _on_demo_exit_requested() -> void:
	# The actual exit is handled by enter_demo_mode() after the signal resumes it.
	pass


func _exit_demo_mode() -> void:
	if _transitioning:
		return

	_transitioning = true

	fade_anim.play_backwards("fade")
	await fade_anim.animation_finished

	demo.stop_demo()
	demo_layer.visible = false

	panel.visible = true
	game_logo.visible = true
	studio.visible = true
	studio_text.visible = true

	mm.set_music(results_music)
	mm.extra_volume = 6
	mm.start_music()

	button_start.grab_focus()
	enable_menu_buttons()

	fade_anim.play("fade")
	await fade_anim.animation_finished

	_in_demo_mode = false
	_transitioning = false
