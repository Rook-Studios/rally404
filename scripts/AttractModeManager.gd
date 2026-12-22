extends Node

@export var idle_seconds: float = 5.0

@export var allowed_idle_scene_paths: Array[String] = [
	"res://scenes/main_menu.tscn",
	"res://scenes/level_select.tscn",
]

var suspended: bool = false

var _last_activity_ms: int = 0
var _entering_demo := false
var _last_scene_path: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(true)
	set_process_input(true)
	_mark_activity()


func _process(_delta: float) -> void:
	if suspended:
		return

	if _entering_demo:
		return

	var current_scene := get_tree().current_scene

	if not is_instance_valid(current_scene):
		return

	var scene_path := current_scene.scene_file_path

	if scene_path != _last_scene_path:
		_last_scene_path = scene_path
		_mark_activity()

	if scene_path not in allowed_idle_scene_paths:
		return

	if not current_scene.has_method("enter_demo_mode"):
		return

	var elapsed := (Time.get_ticks_msec() - _last_activity_ms) / 1000.0

	if elapsed >= idle_seconds:
		_enter_demo(current_scene)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		return

	if _is_activity_event(event):
		_mark_activity()


func _is_activity_event(event: InputEvent) -> bool:
	if event is InputEventKey and event.pressed:
		return true

	if event is InputEventMouseButton and event.pressed:
		return true

	if event is InputEventJoypadButton and event.pressed:
		return true

	if event is InputEventJoypadMotion:
		return abs(event.axis_value) > 0.3

	return false


func _mark_activity() -> void:
	_last_activity_ms = Time.get_ticks_msec()


func _enter_demo(current_scene: Node) -> void:
	if _entering_demo:
		return

	_entering_demo = true
	suspended = true

	await current_scene.enter_demo_mode()

	_entering_demo = false
	suspended = false
	_mark_activity()


func set_suspended(v: bool) -> void:
	suspended = v

	if not suspended:
		_mark_activity()
