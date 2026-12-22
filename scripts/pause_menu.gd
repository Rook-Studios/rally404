# PauseMenu.gd
extends Control

signal resume_requested
signal restart_requested
signal options_requested
signal menu_requested

@onready var resume_button: Button = $Panel/VBoxContainer/ButtonResume
@onready var options_menu: Control = $OptionsMenu


@onready var map_rect: TextureRect = $Panel.get_node_or_null("Map")
@onready var level_name_label: Label = $Panel.get_node_or_null("LevelName")

@onready var best_time_label: Label = $Panel.get_node_or_null("TimesBox/BestTime")
@onready var gold_time_label: Label = $Panel.get_node_or_null("TimesBox/GoldTime")
@onready var silver_time_label: Label = $Panel.get_node_or_null("TimesBox/SilverTime")
@onready var bronze_time_label: Label = $Panel.get_node_or_null("TimesBox/BronzeTime")

@onready var medal_b: TextureRect = $Panel.get_node_or_null("MedalContainer/MedalB")
@onready var medal_s: TextureRect = $Panel.get_node_or_null("MedalContainer/MedalS")
@onready var medal_g: TextureRect = $Panel.get_node_or_null("MedalContainer/MedalG")

var _was_open := false

# --- NEW: level context (set this from the level script / UIController) ---
var _level_key: String = ""
var _level_display_name: String = ""
var _map_texture: Texture2D

func _ready() -> void:
	# Make sure this UI keeps processing while the tree is paused
	process_mode = Node.PROCESS_MODE_ALWAYS

	hide()
	options_menu.hide()

	$Panel/VBoxContainer/ButtonResume.pressed.connect(func(): emit_signal("resume_requested"))
	$Panel/VBoxContainer/ButtonRestart.pressed.connect(func(): emit_signal("restart_requested"))
	$Panel/VBoxContainer/ButtonOptions.pressed.connect(func(): emit_signal("options_requested"))
	$Panel/VBoxContainer/ButtonMenu.pressed.connect(func(): emit_signal("menu_requested"))

# Call this once per level after the PauseMenu exists.
func set_level_context(level_key: String, display_name: String = "", map_texture: Texture2D = null) -> void:
	_level_key = level_key
	_level_display_name = display_name
	_map_texture = map_texture

	if is_instance_valid(level_name_label) and _level_display_name != "":
		level_name_label.text = _level_display_name

	if is_instance_valid(map_rect) and _map_texture:
		map_rect.texture = _map_texture

	# Also refresh labels immediately if we already have UIController targets
	_refresh_medal_targets()
	_refresh_best_times()

func open_menu() -> void:
	# Visual/UI only — do NOT set paused here; let the level script control pausing.
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)

	visible = true
	options_menu.hide()
	resume_button.grab_focus()

	# NEW: update info each time pause opens (best times might have changed)
	_refresh_medal_targets()
	_refresh_best_times()

func close_menu() -> void:
	visible = false
	options_menu.hide()

# Call this exactly once when pause is entered
func on_pause_opened() -> void:
	if _was_open:
		return
	_was_open = true
	mm.set_music_paused_sound(true)

# Call this exactly once when pause is exited
func on_pause_closed() -> void:
	if not _was_open:
		return
	_was_open = false
	mm.set_music_paused_sound(false)

func _process(_delta: float) -> void:
	# Hover sounds while paused + navigating
	if get_tree().paused:
		if Input.is_action_just_pressed("ui_up") \
		or Input.is_action_just_pressed("ui_down") \
		or Input.is_action_just_pressed("ui_left") \
		or Input.is_action_just_pressed("ui_right"):
			mm.play_sfx("hover")

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return

	if event.is_action_pressed("pause"):
		accept_event()
		emit_signal("resume_requested")
		return

	if event.is_action_pressed("ui_cancel"):
		accept_event()
		emit_signal("resume_requested")
		return

# -------------------------
# NEW: helpers
# -------------------------

func _refresh_medal_targets() -> void:
	# Targets live on UIController (PauseMenu is a child of it)
	var ui_controller := get_parent()
	if not is_instance_valid(ui_controller):
		return

	# These are exported vars on your UIController script, so just read them.
	if is_instance_valid(gold_time_label):
		gold_time_label.text = "Gold: " + format_time(float(ui_controller.target_gold))
	if is_instance_valid(silver_time_label):
		silver_time_label.text = "Silver: " + format_time(float(ui_controller.target_silver))
	if is_instance_valid(bronze_time_label):
		bronze_time_label.text = "Bronze: " + format_time(float(ui_controller.target_bronze))


func _refresh_best_times() -> void:
	var primary_key := _level_key.strip_edges()
	if primary_key == "":
		primary_key = get_tree().current_scene.name

	var legacy_key := get_tree().current_scene.name

	var config := ConfigFile.new()
	var path := "user://best_times.cfg"
	var err := config.load(path)
	if err != OK:
		_set_best_display("--:--.--", Global.Medal.NONE)
		return

	# Try primary key first, then legacy key if missing.
	var key_to_use := primary_key
	var total_time_val = config.get_value(key_to_use, "total_time", null)
	if total_time_val == null and legacy_key != key_to_use:
		key_to_use = legacy_key
		total_time_val = config.get_value(key_to_use, "total_time", null)

	var total_time := INF
	if total_time_val != null:
		total_time = float(total_time_val)

	var medal := int(config.get_value(key_to_use, "best_medal", Global.Medal.NONE))

	var best_text := "--:--.--"
	if total_time < INF:
		best_text = format_time(total_time)

	_set_best_display(best_text, medal)

func _set_best_display(best_total_text: String, medal_rank: int) -> void:
	if is_instance_valid(best_time_label):
		best_time_label.text = "Best: " + best_total_text

	# Show medals like level select
	if is_instance_valid(medal_b): medal_b.hide()
	if is_instance_valid(medal_s): medal_s.hide()
	if is_instance_valid(medal_g): medal_g.hide()

	if medal_rank >= Global.Medal.BRONZE and is_instance_valid(medal_b):
		medal_b.show()
	if medal_rank >= Global.Medal.SILVER and is_instance_valid(medal_s):
		medal_s.show()
	if medal_rank >= Global.Medal.GOLD and is_instance_valid(medal_g):
		medal_g.show()

func format_time(t: float) -> String:
	if t == INF:
		return "--:--.--"
	var minutes = int(t) / 60
	var seconds = int(t) % 60
	var milliseconds = int((t - int(t)) * 100)
	return "%02d:%02d.%02d" % [minutes, seconds, milliseconds]
