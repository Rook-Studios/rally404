# TutorialSign.gd
extends Node3D

@onready var label3d: Label3D = $Label3D

# Per-lap texts for THIS sign instance
@export var keyboard_texts: Array[String] = [
	"Lap 1 - Keyboard tutorial",
	"Lap 2 - Keyboard tutorial",
	"Lap 3 - Keyboard tutorial",
	"Lap 4 - Keyboard tutorial",
	"Lap 5 - Keyboard tutorial"
]

@export var controller_texts: Array[String] = [
	"Lap 1 - Controller tutorial",
	"Lap 2 - Controller tutorial",
	"Lap 3 - Controller tutorial",
	"Lap 4 - Controller tutorial",
	"Lap 5 - Controller tutorial"
]

var _last_display_lap := -999
var _last_is_controller := false

func _ready() -> void:
	if label3d:
		label3d.visible = true
		label3d.modulate.a = 1.0
	_update_text(true)

func _process(_delta: float) -> void:
	_update_text(false)

func _get_display_lap() -> int:
	# Mirror your UI logic exactly:
	# while race ongoing: show lap_count + 1
	# after finish: show lap_count
	if Global.lap_count < Global.win_con:
		return Global.lap_count + 1
	else:
		return Global.lap_count

func _update_text(force: bool) -> void:
	if not label3d:
		return

	var display_lap := _get_display_lap()
	var is_controller := Global.is_controller

	# Skip work if nothing relevant changed
	if not force and display_lap == _last_display_lap and is_controller == _last_is_controller:
		return
	_last_display_lap = display_lap
	_last_is_controller = is_controller

	# Pick the correct array without ternary
	var texts: Array[String]
	if is_controller:
		texts = controller_texts
	else:
		texts = keyboard_texts

	# Handle empty arrays safely
	if texts.is_empty():
		label3d.text = ""
		return

	# Convert 1-based lap to 0-based index, clamp safely
	var idx := display_lap - 1
	if idx < 0:
		idx = 0
	if idx >= texts.size():
		idx = texts.size() - 1

	label3d.text = texts[idx]
