extends Control

signal exit_requested

@onready var video: VideoStreamPlayer = $Video
@onready var texture_rect: TextureRect = $TextureRect

@export var video_paths: PackedStringArray = [
	"res://videos/demo.ogv"
]

@export var start_index: int = 0
@export var video_buffering_msec: int = 3000

var _streams: Array[VideoStreamTheora] = []
var _idx := 0
var _active := false
var _can_exit := false


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	video.autoplay = false
	video.buffering_msec = video_buffering_msec

	_build_streams()

	if _streams.is_empty():
		push_warning("Demo overlay has no valid .ogv files.")
		return

	_idx = clamp(start_index, 0, _streams.size() - 1)

	# Assign the first stream early while still on the menu.
	# This avoids creating the VideoStreamTheora at the moment attract mode starts.
	video.stream = _streams[_idx]


func _build_streams() -> void:
	_streams.clear()

	for path in video_paths:
		if path == "":
			continue

		if not FileAccess.file_exists(path):
			push_warning("Demo video file does not exist: %s" % path)
			continue

		var stream := VideoStreamTheora.new()
		stream.file = path
		_streams.append(stream)


func start_demo() -> void:
	if _streams.is_empty():
		push_warning("Cannot start demo. No valid video streams.")
		return

	_active = true
	_can_exit = false
	visible = true

	_idx = clamp(start_index, 0, _streams.size() - 1)

	video.stop()
	video.stream = _streams[_idx]

	# Let visibility/layout settle before starting the video.
	await get_tree().process_frame

	video.play()

	# Prevent the same input that triggered attract mode from instantly exiting.
	await get_tree().create_timer(0.35).timeout
	_can_exit = true


func stop_demo() -> void:
	_active = false
	_can_exit = false

	video.stop()

	# Keep the first stream assigned so it remains ready for the next attract-mode entry.
	if not _streams.is_empty():
		video.stream = _streams[clamp(start_index, 0, _streams.size() - 1)]

	visible = false


func _on_Video_finished() -> void:
	if not _active:
		return

	if _streams.is_empty():
		return

	_idx = (_idx + 1) % _streams.size()

	video.stop()
	video.stream = _streams[_idx]
	video.play()


func _unhandled_input(event: InputEvent) -> void:
	if not _active:
		return

	if not _can_exit:
		return

	if event is InputEventMouseMotion:
		return

	var is_activity = (
		(event is InputEventKey and event.pressed)
		or (event is InputEventMouseButton and event.pressed)
		or (event is InputEventJoypadButton and event.pressed)
		or (event is InputEventJoypadMotion and abs(event.axis_value) > 0.3)
	)

	if not is_activity:
		return

	_can_exit = false
	exit_requested.emit()
