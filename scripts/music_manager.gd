# mm.gd
extends Node

@onready var music_player := AudioStreamPlayer.new()
@onready var glitch_player := AudioStreamPlayer.new()
@onready var sfx_nodes := $SFX
@export var car: RigidBody3D
@onready var confirm = $SFX/Confirm

var music_stream: AudioStream = null
var glitch_stream: AudioStream = null
var _current_level_key: String = ""
var _current_normal_stream: AudioStream = null
var _current_glitch_stream: AudioStream = null

@export var max_glitch_lap := 5
@export var fade_speed := 2.0
@export var music1_start_volume := -6.0
@export var music1a_start_volume := -30.0

var music_started := false
var use_glitch := false
var blending_enabled := true

@export var extra_volume := 0

var _boost_chain_count := 0
@export var boost_chain_steps := 8
@export var boost_pitch_base := 1.0
@export var boost_pitch_step := 0.06
@export var boost_chain_decay_time := 1.0
@export var boost_chain_min_speed := 100.0
@export var boost_chain_speed_break_delay := 0.25

@export var pause_duck_db := -8.0
@export var pause_fade_time := 0.15
@export var pause_lowpass_enabled := true

var _music_bus := AudioServer.get_bus_index("Music")
var _music_lowpass_fx := -1
var _pause_tween: Tween

var _boost_chain_low_speed_timer := 0.0
var _boost_chain_reset_timer := 0.0

# ---- NEW: single source of truth for music bus volume ----
var music_base_db: float = -6.0   # user setting baseline (dB)
var _music_is_paused: bool = false

# SFX Dictionary
var sfx := {}

func _ready():
	add_child(music_player)
	add_child(glitch_player)

	# IMPORTANT: keep these players running during pause
	music_player.process_mode = Node.PROCESS_MODE_ALWAYS
	glitch_player.process_mode = Node.PROCESS_MODE_ALWAYS

	# Set correct audio buses
	music_player.bus = "Music"
	glitch_player.bus = "Music"

	# Setup SFX dictionary
	sfx = {
		"confirm": sfx_nodes.get_node("Confirm"),
		"cancel": sfx_nodes.get_node("Cancel"),
		"select": sfx_nodes.get_node("Select"),
		"hover": sfx_nodes.get_node("Hover"),
		"countdown": sfx_nodes.get_node("Countdown"),
		"checkpoint": sfx_nodes.get_node("Checkpoint"),
		"final_lap": sfx_nodes.get_node("FinalLap"),
		"finish": sfx_nodes.get_node("Finish"),
		"wind": sfx_nodes.get_node("Wind"),
		"boom": sfx_nodes.get_node("Boom"),
		"boing": sfx_nodes.get_node("Spring"),
		"bird": sfx_nodes.get_node("Bird"),
		"rev": sfx_nodes.get_node("Rev"),
		"thud": sfx_nodes.get_node("Thud")
	}

	# Set correct bus for each SFX player
	for sfx_node in sfx.values():
		if sfx_node:
			sfx_node.bus = "SFX"

	_music_bus = AudioServer.get_bus_index("Music")
	# NEW: initialize baseline from current bus volume (whatever menu/settings loaded)
	music_base_db = AudioServer.get_bus_volume_db(_music_bus)

	# Find the first LowPassFilter on the Music bus (if present)
	_music_lowpass_fx = -1
	for i in range(AudioServer.get_bus_effect_count(_music_bus)):
		if AudioServer.get_bus_effect(_music_bus, i) is AudioEffectLowPassFilter:
			_music_lowpass_fx = i
			break

	# ensure lowpass starts disabled
	if _music_lowpass_fx != -1:
		AudioServer.set_bus_effect_enabled(_music_bus, _music_lowpass_fx, false)

	# Ensure bus volume matches baseline on boot
	_apply_music_bus_volume(true)


# --- Volume control API (Options menu should call this) ----

func set_music_volume_db(db: float) -> void:
	# Single source of truth for user music volume.
	music_base_db = db
	_apply_music_bus_volume(true)


func _apply_music_bus_volume(immediate: bool) -> void:
	var target_db := music_base_db + (pause_duck_db if _music_is_paused else 0.0)

	if immediate:
		AudioServer.set_bus_volume_db(_music_bus, target_db)
		return

	if _pause_tween and _pause_tween.is_valid():
		_pause_tween.kill()

	_pause_tween = create_tween()
	_pause_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_pause_tween.tween_method(
		func(v): AudioServer.set_bus_volume_db(_music_bus, v),
		AudioServer.get_bus_volume_db(_music_bus),
		target_db,
		pause_fade_time
	)


func set_music_paused_sound(is_paused: bool) -> void:
	_music_is_paused = is_paused
	_apply_music_bus_volume(false)

	if pause_lowpass_enabled and _music_lowpass_fx != -1:
		AudioServer.set_bus_effect_enabled(_music_bus, _music_lowpass_fx, is_paused)


# ----------------------------------------------------------

func set_music(normal: AudioStream, glitch: AudioStream = null):
	music_player.stream = normal
	glitch_player.stream = glitch
	use_glitch = glitch != null
	music_started = false


func start_music():
	if not music_player.stream:
		return

	music_player.volume_db = music1_start_volume + extra_volume
	music_player.play()

	if use_glitch and glitch_player.stream:
		glitch_player.volume_db = music1a_start_volume
		glitch_player.play()

	music_started = true


func _process(delta):
	if not music_started or not use_glitch or not blending_enabled:
		return

	var glitch_ratio = clamp(float(Global.lap_count) / max_glitch_lap, 0.0, 1.0)
	var normal_volume = clamp(1.0 - glitch_ratio, 0.001, 1.0)
	var glitch_volume = clamp(glitch_ratio, 0.001, 1.0)

	var target_music1_db = safe_linear_to_db(normal_volume)
	var target_music1a_db = safe_linear_to_db(glitch_volume)

	music_player.volume_db = lerp(music_player.volume_db, target_music1_db, delta * fade_speed)
	glitch_player.volume_db = lerp(glitch_player.volume_db, target_music1a_db, delta * fade_speed)



func play_sfx(name: String):
	if sfx.has(name) and sfx[name]:
		sfx[name].stop()
		sfx[name].play()


func stop_sfx(name: String):
	if sfx.has(name) and sfx[name]:
		sfx[name].stop()


func safe_linear_to_db(value: float) -> float:
	return linear_to_db(clamp(value, 0.001, 1.0))


func fade_out_music(duration := 1.0):
	create_tween().tween_property(music_player, "volume_db", -80.0, duration)
	if use_glitch:
		create_tween().tween_property(glitch_player, "volume_db", -80.0, duration)


func fade_in_music(duration := 1.0, pitch_scale := 1.0, volume_db := -6.0):
	create_tween().tween_property(music_player, "volume_db", volume_db, duration)
	music_player.pitch_scale = pitch_scale
	if use_glitch:
		create_tween().tween_property(glitch_player, "volume_db", music1a_start_volume, duration)
		glitch_player.pitch_scale = pitch_scale


func trigger_final_lap_fanfare():
	Global.last_lap = true
	fade_out_music(2.0)

	await get_tree().create_timer(0.1).timeout
	play_sfx("final_lap")

	await get_tree().create_timer(2.0).timeout
	fade_in_music(0.5, 1.15)


func clear_level_context() -> void:
	_current_level_key = ""
	_current_normal_stream = null
	_current_glitch_stream = null


func play_results_music(results_stream: AudioStream):
	clear_level_context()
	blending_enabled = false
	fade_out_music(0.5)

	await get_tree().create_timer(0.5).timeout

	music_player.stream = results_stream
	music_player.volume_db = music1_start_volume
	music_player.pitch_scale = 1.0
	music_player.play()

	if use_glitch and glitch_player:
		glitch_player.stop()

	await get_tree().create_timer(3.5).timeout
	fade_in_music(0.5, 1.0, 6.0)


func exit_music(results_stream: AudioStream):
	clear_level_context()
	music_player.stream = results_stream
	music_player.pitch_scale = 1.0
	music_player.play()

	if use_glitch and glitch_player:
		glitch_player.stop()

	await get_tree().create_timer(1.0).timeout
	fade_in_music(0.5, 1.0, 5.0)


var _confirm_boost_call_id := 0

func play_boost_sfx(level: int) -> void:
	_confirm_boost_call_id += 1
	var call_id := _confirm_boost_call_id

	var prev_vol = confirm.volume_db
	var prev_pitch = confirm.pitch_scale

	confirm.volume_db = 6.0

	match level:
		1: confirm.pitch_scale = 1.0
		2: confirm.pitch_scale = 1.5
		3: confirm.pitch_scale = 2.0

	play_sfx("confirm")

	await get_tree().create_timer(0.2).timeout

	if call_id == _confirm_boost_call_id:
		confirm.volume_db = prev_vol
		confirm.pitch_scale = prev_pitch



# --- CAR AUDIO ---------------------------------------------

# Accept both AudioStreamPlayer (2D) and AudioStreamPlayer3D (3D)
var car_engine: AudioStreamPlayer3D
var car_drift: AudioStreamPlayer3D
var car_boost: AudioStreamPlayer3D

var _car_last_can_move := true
var _car_last_drifting := false
var _car_last_boosting := false

func register_car_audio(engine: AudioStreamPlayer3D, drift: AudioStreamPlayer3D, boost: AudioStreamPlayer3D) -> void:
	car_engine = engine
	car_drift = drift
	car_boost = boost


func update_car_audio(
	can_move: bool,
	speed_ratio: float,
	engine_min_pitch: float,
	engine_max_pitch: float,
	engine_fade_speed: float,
	is_drifting: bool,
	drift_volume_db: float,
	is_boosting: bool,
	boost_volume_db: float,
	dt: float,
	car_speed: float
) -> void:
	if car_engine == null:
		return

	if not car_engine.playing:
		car_engine.play()

	if not can_move:
		car_engine.volume_db = lerp(car_engine.volume_db, -6.0, engine_fade_speed * dt * 1.5)
	else:
		var idle_volume_db := -1.0
		var full_throttle_volume_db := 0.0
		var target_volume = lerp(idle_volume_db, full_throttle_volume_db, speed_ratio * 333.0)
		car_engine.volume_db = lerp(car_engine.volume_db, target_volume, engine_fade_speed * dt * 1.5)

		var target_pitch = lerp(engine_min_pitch, engine_max_pitch, speed_ratio * 3.0)
		car_engine.pitch_scale = lerp(car_engine.pitch_scale, target_pitch, 5.0 * dt)

	if car_drift != null:
		if is_drifting:
			if not car_drift.playing:
				car_drift.volume_db = drift_volume_db
				car_drift.play()
		else:
			if car_drift.playing:
				car_drift.stop()

	if _boost_chain_count > 0:
		if car_speed < boost_chain_min_speed:
			_boost_chain_low_speed_timer += dt
			if _boost_chain_low_speed_timer >= boost_chain_speed_break_delay:
				_boost_chain_count = 0
				_boost_chain_reset_timer = 0.0
				_boost_chain_low_speed_timer = 0.0
		else:
			_boost_chain_low_speed_timer = 0.0

	if car_boost != null:
		if is_boosting:
			if not car_boost.playing:
				car_boost.volume_db = boost_volume_db
				car_boost.play()
		else:
			if car_boost.playing:
				car_boost.stop()


func retrigger_car_boost_sfx(volume_db: float, chained: bool) -> void:
	if car_boost == null:
		return

	# NEW RULE:
	# - If not chained: start chain at 1
	# - If chained: increment chain
	if chained:
		_boost_chain_count = clamp(_boost_chain_count + 1, 1, boost_chain_steps)
	else:
		_boost_chain_count = 1

	var pitch := boost_pitch_base + float(_boost_chain_count - 1) * boost_pitch_step
	car_boost.pitch_scale = pitch
	car_boost.volume_db = volume_db

	car_boost.stop()
	car_boost.play()

	if _boost_chain_count == boost_chain_steps:
		play_sfx("boom")

func reset_car_boost_chain() -> void:
	_boost_chain_count = 0
	_boost_chain_low_speed_timer = 0.0
	_boost_chain_reset_timer = 0.0


# --- LEVEL MUSIC CONTEXT -----------------------------------

func enter_level(level_key: String, normal: AudioStream, glitch: AudioStream = null) -> void:
	var same_level := (level_key == _current_level_key)
	var same_music := (normal == _current_normal_stream and glitch == _current_glitch_stream)

	if same_level and same_music:
		return

	_current_level_key = level_key
	_current_normal_stream = normal
	_current_glitch_stream = glitch

	music_player.stream = normal
	glitch_player.stream = glitch
	use_glitch = (glitch != null)
	blending_enabled = true

	music_started = false


func start_music_if_needed() -> void:
	if music_started:
		return
	start_music()


func leave_level(level_key: String = "") -> void:
	if level_key != "" and level_key != _current_level_key:
		return

	music_player.stop()
	if glitch_player:
		glitch_player.stop()

	music_started = false
	_current_level_key = ""
	_current_normal_stream = null
	_current_glitch_stream = null
	use_glitch = false
	blending_enabled = true

func reset_music_playback_params() -> void:
	# Reset anything that can “stick” between scene reloads
	music_player.pitch_scale = 1.0
	if glitch_player:
		glitch_player.pitch_scale = 1.0
