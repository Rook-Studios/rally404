extends Node

const DEMO_SCENE_PATH := "res://scenes/demo_scene.tscn"

var _requested := false
var _failed := false
var _demo_scene: PackedScene = null


func start_preload() -> void:
	if _requested or _failed or _demo_scene != null:
		return

	_requested = true

	var err := ResourceLoader.load_threaded_request(DEMO_SCENE_PATH)

	if err != OK:
		_failed = true
		push_error("Failed to request demo scene preload: %s" % error_string(err))


func is_ready() -> bool:
	if _demo_scene != null:
		return true

	if _failed:
		return false

	if not _requested:
		return false

	var status := ResourceLoader.load_threaded_get_status(DEMO_SCENE_PATH)

	match status:
		ResourceLoader.THREAD_LOAD_LOADED:
			_demo_scene = ResourceLoader.load_threaded_get(DEMO_SCENE_PATH)
			return true

		ResourceLoader.THREAD_LOAD_FAILED:
			_failed = true
			push_error("Demo scene failed to load.")
			return false

		ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_failed = true
			push_error("Demo scene preload request is invalid.")
			return false

	return false


func has_failed() -> bool:
	return _failed


func get_demo_scene() -> PackedScene:
	if _demo_scene != null:
		return _demo_scene

	if is_ready():
		return _demo_scene

	return null


func reset() -> void:
	_requested = false
	_failed = false
	_demo_scene = null
