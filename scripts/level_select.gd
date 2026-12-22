extends Control

#@export var menu: PackedScene
@export var level1: PackedScene
@export var level2: PackedScene
@export var level3: PackedScene
@export var level4: PackedScene
@onready var texture_rect = $TextureRect
@onready var color_rect: = $ColorRect
@onready var fade_rect = $FadeRect
@onready var fade_anim = $FadeRect/AnimationPlayer
@onready var button_container = $Panel/HBoxContainer
@onready var button = $Panel/HBoxContainer/Button
@onready var button_2 = $Panel/HBoxContainer/Button2
@onready var button_3 = $Panel/HBoxContainer/Button3
@onready var button_4 = $Panel/HBoxContainer/Button4
@onready var button_back = $Panel2/ButtonBack
@onready var map = $map
@export var tutorial_map_texture: Texture2D
@export var forest_map_texture: Texture2D
@export var mountain_map_texture: Texture2D
@export var carnival_map_texture: Texture2D
#@onready var preview_container = $PreviewContainer
#@onready var sub_viewport = $PreviewContainer/SubViewport
#@onready var autumn_forest = $PreviewContainer/SubViewport/autumn_forest
#@onready var flyover_viewport: SubViewport = $PreviewContainer/SubViewport

#@export var flyover_tutorial: PackedScene
#@export var flyover_forest: PackedScene

#var current_flyover_instance: Node3D
@onready var info = $VBoxContainer
@onready var info_name = $VBoxContainer/Label
@onready var info_total = $VBoxContainer/Label2
@onready var info_lap = $VBoxContainer/Label3
@onready var medal_container = $VBoxContainer/MedalContainer
@onready var medal_b = $VBoxContainer/MedalContainer/MedalB
@onready var medal_s = $VBoxContainer/MedalContainer/MedalS
@onready var medal_g = $VBoxContainer/MedalContainer/MedalG


var config := ConfigFile.new()
var best_times := {}

var base_map_y := 420.0
var float_timer := 0.0
var entered := false




func _ready():
	config.load("user://best_times.cfg")
	for section in config.get_sections():
		best_times[section] = {
			"best_lap": config.get_value(section, "best_lap", "--:--.--"),
			"total_time": config.get_value(section, "total_time", "--:--.--"),
			"medal": int(config.get_value(section, "best_medal", Global.Medal.NONE))
		}

	initialize_positions()


	amm.idle_seconds = 100.0
	fade_rect.visible = true
	fade_anim.play("RESET")
	fade_anim.play("fade")
	color_rect.modulate = Color.WHITE
	texture_rect.texture = load("res://assets/ui-background.png")

	# Connect working buttons
	button.pressed.connect(on_lvl1_pressed)
	button_2.pressed.connect(on_lvl2_pressed)

	# Group all buttons
	button.add_to_group("buttons")
	button_2.add_to_group("buttons")
	button_3.add_to_group("buttons")
	button_4.add_to_group("buttons")


	button.grab_focus()

	await get_tree().create_timer(1.5).timeout
	slide_in()

func _process(delta):
	
	if entered:
		var float_offset = sin(float_timer) * 12.0
		map.position.y = base_map_y + float_offset
		float_timer += delta * 2
	
	if Input.is_action_just_pressed("ui_up") or Input.is_action_just_pressed("ui_down") or Input.is_action_just_pressed("ui_left") or Input.is_action_just_pressed("ui_right"):
			mm.play_sfx("hover")

	
	
func initialize_positions():
	
	button_container.position.y = button_container.position.y + 250
	map.position.y = map.position.y - 1500
	#preview_container.position.y = preview_container.position.y - 2000
	
	
func slide_in():
	var tween = create_tween()
	var target_y = 90
	var target_y2 = 420
	#var target_y3 = 75
	
	tween.tween_property(button_container, "position:y", target_y, 4.0).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(map, "position:y", target_y2, 3.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	#tween.parallel().tween_property(preview_container, "position:y", target_y3, 3.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(2.0).timeout
	base_map_y = 420
	entered = true
	
func slide_out():
	var tween = create_tween()
	var target_y = 400
	
	tween.tween_property(button_container, "position:y", target_y, 1.0).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_IN_OUT)
	
func on_lvl1_pressed():
	transition()
	mm.play_sfx("confirm")
	await get_tree().create_timer(1.3).timeout
	get_tree().change_scene_to_packed(level1)
	Global.current_level = 1

func on_lvl2_pressed():
	transition()
	mm.play_sfx("confirm")
	await get_tree().create_timer(1.3).timeout
	get_tree().change_scene_to_packed(level2)
	Global.current_level = 2
	
func on_lvl3_pressed():
	transition()
	mm.play_sfx("confirm")
	await get_tree().create_timer(1.3).timeout
	get_tree().change_scene_to_packed(level3)
	Global.current_level = 3

func on_lvl4_pressed():
	transition()
	mm.play_sfx("confirm")
	await get_tree().create_timer(1.3).timeout
	get_tree().change_scene_to_packed(level4)
	Global.current_level = 4

func transition():
	for button in get_tree().get_nodes_in_group("buttons"):
		button.disabled = true
	fade_anim.play_backwards("fade")
	slide_out()
	mm.fade_out_music(1.5)
	
func unlock_level(index: int):
	match index:
		3:
			button_3.disabled = false
		4:
			button_4.disabled = false

func format_time(t: float) -> String:
	var minutes = int(t) / 60
	var seconds = int(t) % 60
	var milliseconds = int((t - int(t)) * 100)
	return "%02d:%02d.%02d" % [minutes, seconds, milliseconds]

func on_lvl1_focused():
	mm.play_sfx("hover")
	map.texture = tutorial_map_texture
	info_name.text = "Startup Circuit      "
	var times = best_times.get("tutorial_track", {})
	info_lap.text = "Best Lap: " + format_time(times.get("best_lap", 0.0))
	info_total.text = "Best Time: " + format_time(times.get("total_time", 0.0))
	var medal = times.get("medal", Global.Medal.NONE)
	display_medals(medal)
	print("Medal for tutorial_track:", medal)  # or autumn_forest

	color_rect.modulate = Color.FOREST_GREEN
	texture_rect.texture = load("res://resources/lvl1screenshot.png")

func on_lvl2_focused():
	mm.play_sfx("hover")
	map.texture = forest_map_texture
	info_name.text = "Bufferwood Hollow"
	var times = best_times.get("autumn_forest", {})
	info_lap.text = "Best Lap: " + format_time(times.get("best_lap", 0.0))
	info_total.text = "Best Time: " + format_time(times.get("total_time", 0.0))
	var medal = times.get("medal", Global.Medal.NONE)
	display_medals(medal)
	print("Medal for autumn-forest:", medal)  # or autumn_forest

	color_rect.modulate = Color.ORANGE_RED
	texture_rect.texture = load("res://resources/lvl2screenshot.png")
	
func on_lvl3_focused():
	mm.play_sfx("hover")
	map.texture = mountain_map_texture
	info_name.text = "Mt. Coldboot       "
	var times = best_times.get("snowy_mountain", {})
	info_lap.text = "Best Lap: " + format_time(times.get("best_lap", 0.0))
	info_total.text = "Best Time: " + format_time(times.get("total_time", 0.0))
	var medal = times.get("medal", Global.Medal.NONE)
	display_medals(medal)
	print("Medal for snow_mountain:", medal)  # or autumn_forest

	color_rect.modulate = Color.LIGHT_BLUE
	texture_rect.texture = load("res://resources/lvl3screenshot.png")

func on_lvl4_focused():
	mm.play_sfx("hover")
	map.texture = carnival_map_texture
	info_name.text = "Cloud Server Carnival"
	var times = best_times.get("cloud_carnival", {})
	info_lap.text = "Best Lap: " + format_time(times.get("best_lap", 0.0))
	info_total.text = "Best Time: " + format_time(times.get("total_time", 0.0))
	var medal = times.get("medal", Global.Medal.NONE)
	display_medals(medal)
	print("Medal for cloud_carnival:", medal)  # or autumn_forest

	color_rect.modulate = Color.CRIMSON
	texture_rect.texture = load("res://resources/lvl4screenshot.png")

#func _load_flyover(scene: PackedScene):
#	if current_flyover_instance:
#		current_flyover_instance.queue_free()
#
#	current_flyover_instance = scene.instantiate()
#	flyover_viewport.add_child(current_flyover_instance)

var results_music := preload("res://assets/results-tunes.ogg")
func on_back_pressed():
	transition()
	mm.play_sfx("cancel")
	await get_tree().create_timer(1.0).timeout
	mm.exit_music(results_music)
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _unhandled_input(event: InputEvent):
	if event.is_action_pressed("reset"):
		reset_best_times()
		
func reset_best_times():
	var path := "user://best_times.cfg"
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
		print("All best times reset.")

	best_times.clear()

	# Update the currently shown info box, if needed
	info_lap.text = "Best Lap: 00:00.00"
	info_total.text = "Best Time: 00:00.00"
	display_medals(Global.Medal.NONE)

func display_medals(medal_rank: int):
	medal_b.hide()
	medal_s.hide()
	medal_g.hide()

	if medal_rank >= Global.Medal.BRONZE:
		medal_b.show()
	if medal_rank >= Global.Medal.SILVER:
		medal_s.show()
	if medal_rank >= Global.Medal.GOLD:
		medal_g.show()
