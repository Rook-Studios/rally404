# OptionsMenu.gd
extends Control

signal back_pressed

# Sliders
@onready var music_slider: HSlider = $CenterContainer/VBoxContainer/music_box/music_slider
@onready var sfx_slider: HSlider = $CenterContainer/VBoxContainer/sfx_box/sfx_slider
@onready var pixel_slider: HSlider = $CenterContainer/VBoxContainer/pixel_box/pixel_slider
@onready var back_button: Button = $CenterContainer/VBoxContainer/back_button
@onready var minimap_toggle: CheckBox = $CenterContainer/VBoxContainer/HBoxContainer/minimap_toggle
@onready var toggle_arrow: TextureRect = $CenterContainer/VBoxContainer/HBoxContainer/toggle_arrow

@onready var shader_rect := get_tree().root.find_child("ShaderRect", true, false)

var pixel_sizes = [1, 2, 4, 8, 16]

@onready var tooltip_label: Label = $CenterContainer/VBoxContainer/pixel_box/pixel_tooltip

var pixel_tooltips = [
	"Nice and smooth",     # index 0
	"Slightly crispy",     # index 1
	"Medium rare",         # index 2
	"Big and Chunky",      # index 3
	"Overcooked"           # index 4
]

# Path to store settings
var config_path := "user://settings.cfg"

func _ready():
	# Ensure everything runs and accepts input even when paused
	process_mode = Node.PROCESS_MODE_ALWAYS

	# Force input acceptance even when paused
	for node in [music_slider, sfx_slider, pixel_slider, back_button]:
		node.process_mode = Node.PROCESS_MODE_ALWAYS

	back_button.connect("pressed", Callable(self, "_on_back_pressed"))
	minimap_toggle.connect("pressed", Callable(self, "_on_minimap_toggled"))

	pixel_slider.min_value = 0
	pixel_slider.max_value = pixel_sizes.size() - 1
	pixel_slider.step = 1

	load_settings()
	_on_minimap_toggled() # Ensure correct visibility is set even before interaction

	pixel_slider.connect("value_changed", Callable(self, "_on_pixel_slider_changed"))
	music_slider.connect("value_changed", _on_music_slider_changed)
	sfx_slider.connect("value_changed", _on_sfx_slider_changed)

func _physics_process(delta: float) -> void:
	if minimap_toggle.is_hovered() or minimap_toggle.has_focus():
		toggle_arrow.modulate.a = 255
	else:
		toggle_arrow.modulate.a = 0

	if (minimap_toggle.is_hovered() or minimap_toggle.has_focus()) and Input.is_action_just_pressed("ui_accept"):
		mm.play_sfx("confirm")

func _on_music_slider_changed(value: float) -> void:
	# IMPORTANT: mm owns Music bus volume so pause-ducking remains correct.
	mm.set_music_volume_db(value)
	mm.play_sfx("select")
	save_settings()

func _on_sfx_slider_changed(value: float) -> void:
	var index = AudioServer.get_bus_index("SFX")
	AudioServer.set_bus_volume_db(index, value)
	mm.play_sfx("select")
	save_settings()

func _on_pixel_slider_changed(index):
	if shader_rect and shader_rect.material:
		var size = pixel_sizes[index]
		shader_rect.material.set_shader_parameter("pixel_size", size)
		mm.play_sfx("select")

	if tooltip_label:
		tooltip_label.text = pixel_tooltips[index]

	save_settings()

func _unhandled_input(event):
	if not visible:
		return

	# Treat BOTH cancel and pause as "go back to PauseMenu"
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		accept_event()
		_on_back_pressed()

func _on_back_pressed():
	hide()
	emit_signal("back_pressed")
	mm.play_sfx("cancel")

	if get_node_or_null("/root/MainMenu"):
		get_node("/root/MainMenu/Panel/VBoxContainer/ButtonStart").grab_focus()
	elif get_node_or_null("/root/Main/UIController/PauseMenu"):
		get_node("/root/Main/UIController/PauseMenu/Panel/VBoxContainer/ButtonResume").grab_focus()

func _on_minimap_toggled() -> void:
	var ui_controller := get_tree().root.find_child("UIController", true, false)
	if ui_controller and ui_controller.has_method("apply_minimap_visibility"):
		ui_controller.apply_minimap_visibility(minimap_toggle.button_pressed)
	save_settings()

func save_settings():
	var config = ConfigFile.new()
	config.set_value("audio", "music_volume", music_slider.value)
	config.set_value("audio", "sfx_volume", sfx_slider.value)
	config.set_value("video", "pixel_size_index", pixel_slider.value)
	config.set_value("hud", "show_minimap", minimap_toggle.button_pressed)
	config.save(config_path)

func load_settings():
	var config = ConfigFile.new()
	if config.load(config_path) == OK:
		var music_value = config.get_value("audio", "music_volume", -6.0)
		var sfx_value = config.get_value("audio", "sfx_volume", -6.0)

		music_slider.value = music_value
		sfx_slider.value = sfx_value

		# Apply immediately on load
		mm.set_music_volume_db(music_value)
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), sfx_value)

		var index = config.get_value("video", "pixel_size_index", 2)  # Default index = 2
		pixel_slider.value = clamp(index, 0, pixel_sizes.size() - 1)
		_on_pixel_slider_changed(pixel_slider.value)

		var show_minimap = config.get_value("hud", "show_minimap", true)
		minimap_toggle.button_pressed = show_minimap

		var ui_controller := get_tree().root.find_child("UIController", true, false)
	else:
		# Defaults if no config yet
		mm.set_music_volume_db(music_slider.value)
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), sfx_slider.value)
		pixel_slider.value = 2
		_on_pixel_slider_changed(pixel_slider.value)
		minimap_toggle.button_pressed = true
