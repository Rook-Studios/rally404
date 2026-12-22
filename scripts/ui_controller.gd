extends CanvasLayer

@onready var fade_anim: AnimationPlayer = $FadeRect/AnimationPlayer
@onready var laki_anim: AnimationPlayer = $lakitu/AnimationPlayer
@onready var win_anim: AnimationPlayer = $winner_label/AnimationPlayer
@onready var winner_label = $winner_label
@export var car: RigidBody3D
@onready var cb = $countdown_beep
@onready var go = $countdown_beep2
@onready var start = $countdown_start
@onready var lap_label = $lap_label
@onready var lap_label_2 = $lap_label2
@onready var timer_label = $timer_label
@onready var lap_timer_label = $lap_timer_label
@onready var best_lap_label = $best_lap_label
@onready var gold_label = $gold_label
@onready var medal_g: TextureRect = $"medal-g"
@onready var medal_s: TextureRect = $"medal-s"
@onready var medal_b: TextureRect = $"medal-b"
@export var target_gold := 210.0
@onready var silver_label: Label = $silver_label
@export var target_silver := 210.0
@onready var bronze_label: Label = $bronze_label
@export var target_bronze := 210.0
@onready var speedometer = $speedometer
@onready var needle = $speedometer/needle
@onready var boost_rect: TextureRect = $BoostRect
@onready var boost_anim: AnimationPlayer = $BoostRect/AnimationPlayer
@export var max_speed := 180.0  # Match your actual car max
@export var min_angle := -150.0   # Far-left needle angle
@export var max_angle := 150.0    # Far-right needle angle
@export var start_boost_duration := 2
@export var countdown_intro_time_normal := 3.5
@export var countdown_intro_time_restart := 1.0   # or 0.0 to fully skip
@export var countdown_step_time_normal := 1.0
@export var countdown_step_time_restart := 1.0   # keep close to 1.0 so it still reads well
var _start_boost_armed := false
var _start_boost_attempt_used := false
var _start_boost_locked_out := false
var best_lap_time := INF
var show_best_flash := false
var flash_timer := 0.0
var lap_times: Array = []


@onready var wrong_way_label: Label = $wrong_way_label
@onready var wrong_way_anim: AnimationPlayer = $wrong_way_label/AnimationPlayer
@onready var wrong_way_anim_2: AnimationPlayer = $wrong_way_label/AnimationPlayer2
@onready var wrong_way_label_2: Label = $wrong_way_label2
@onready var wrong_way_2_anim: AnimationPlayer = $wrong_way_label2/AnimationPlayer
@onready var wrong_way_2_anim_2: AnimationPlayer = $wrong_way_label2/AnimationPlayer2

@onready var minimap_container: SubViewportContainer = $MinimapContainer
@onready var marker: Sprite3D = $MinimapContainer/MinimapViewport/MinimapTrack/MinimapMarker
@export var minimap_scale := 0.05  # Adjust depending on your minimap-to-world scale
@export var minimap_offset := Vector3.ZERO  # Use this if your minimap origin is off-center

@onready var pause_menu = $PauseMenu
@onready var results = $results


var race_time := 0.0
var lap_time := 0.0
var show_lap_blink := false
var lap_blink_timer := 0.0

var fog_fade_tween: Tween
@onready var fog_overlay = $fog_rect
var fog_target_alpha := 0.0
var fog_current_alpha := 0.0
@export var fog_lerp_speed := 5.0

@onready var fade_rect: ColorRect = $FadeRect


func _ready():
	await get_tree().process_frame
	initialize_ui_positions()
	set_process_mode(Node.PROCESS_MODE_PAUSABLE)
	if not fade_rect.visible:
		#fade_rect.show()
		pass
	
	gold_label.hide()
	silver_label.hide()
	bronze_label.hide()
	
	results.hide_results()
	boost_anim.play("boost")
	boost_rect.hide()
	
	Global.wrong_way_changed.connect(_on_wrong_way_changed)
	wrong_way_anim_2.play("wobble")
	wrong_way_2_anim_2.play("wobble")
	if Global.is_controller:
		wrong_way_label_2.text = "(Press L to reset)"
	else:
		wrong_way_label_2.text = "(Press R to reset)"
	
	await get_tree().create_timer(0.5).timeout
	start_race_countdown()
	

func _on_wrong_way_changed(v: bool) -> void:
	if v == true:
		wrong_way_anim.play("slide")
		wrong_way_2_anim.play("slide")
		wrong_way_label.show()
		wrong_way_label_2.show()
	else:
		wrong_way_anim.play_backwards("slide")
		wrong_way_2_anim.play_backwards("slide")
		#await get_tree().create_timer(1.2)
		#wrong_way_label.hide()
		#wrong_way_label_2.hide()
		


func initialize_ui_positions():
	# LEFT SIDE: start offscreen left
	timer_label.position.x = -timer_label.size.x - 50
	lap_timer_label.position.x = -lap_timer_label.size.x - 50
	speedometer.position.x = -speedometer.size.x - 50
	best_lap_label.position.x = -best_lap_label.size.x - 50
	#gold_label.position.x = -gold_label.size.x - 50
	#silver_label.position.x = -silver_label.size.x - 50
	#bronze_label.position.x = -bronze_label.size.x - 50
	medal_g.position.x = -bronze_label.size.x - 50
	medal_s.position.x = -bronze_label.size.x - 50
	medal_b.position.x = -bronze_label.size.x - 50
	
	results.position.y = results.position.y - 1000
	
	# RIGHT SIDE: start offscreen right
	lap_label_2.position.x = get_viewport().size.x + lap_label.size.x + 700
	lap_label.position.x = get_viewport().size.x + lap_label.size.x + 700
	minimap_container.position.x = get_viewport().size.x + lap_label.size.x + 200



func _physics_process(delta):
	if car and marker:
		var world_pos = car.global_transform.origin
		var minimap_pos = (world_pos - minimap_offset) * minimap_scale
		marker.position = Vector3(minimap_pos.x, marker.position.y, minimap_pos.z)

	# Fog fade logic
	fog_current_alpha = lerp(fog_current_alpha, fog_target_alpha, fog_lerp_speed * delta)
	var color = fog_overlay.modulate
	color.a = fog_current_alpha
	fog_overlay.modulate = color
	fog_overlay.visible = fog_current_alpha > 0.01

	# Timer updates
	if is_instance_valid(car):
		var speed = car.linear_velocity.length()
		var t = clamp(speed / max_speed, 0.0, 1.0)
		var target_angle = lerp(min_angle, max_angle, t)
		needle.rotation_degrees = lerp(needle.rotation_degrees, target_angle, delta * 10.0)

		timer_label.text = "Time: " + format_time(race_time)
		lap_timer_label.text = "Lap: " + format_time(lap_time)
		
		if Global.lap_count < Global.win_con:
			lap_label_2.text = "%d/%d" % [Global.lap_count+1, Global.win_con]
		else:
			lap_label_2.text = "%d/%d" % [Global.lap_count, Global.win_con]
		
		#gold_label.text = format_time(target_gold)
		#silver_label.text = format_time(target_silver)
		#bronze_label.text = format_time(target_bronze)
		
		if car.can_move:
			race_time += delta
			lap_time += delta


		
	if best_lap_time < INF:
		best_lap_label.text = "Best: " + format_time(best_lap_time)
	else:
		best_lap_label.text = "Best: --:--.--"


	if show_best_flash:
		flash_timer -= delta
		if flash_timer > 0:
			# Pulse color effect (e.g. green when beaten)
			var phase = sin(Time.get_ticks_msec() * 0.015)
			best_lap_label.modulate = Color(0.5 + phase * 0.5, 1, 0.5 + phase * 0.5)
		else:
			best_lap_label.modulate = Color.WHITE
			show_best_flash = false

	if show_lap_blink:
		lap_blink_timer -= delta
		if lap_blink_timer > 0:
			var alpha = abs(sin(lap_blink_timer * 20.0))
			lap_label_2.modulate.a = alpha
		else:
			lap_label_2.modulate = Color.WHITE  # Reset modulate fully
			show_lap_blink = false

func trigger_lap_blink():
	show_lap_blink = true
	lap_blink_timer = 1.0  # Total duration of the blink in seconds

	# Lap info
	if Global.lap_count < Global.win_con:
		lap_label_2.text = "%d/%d" % [Global.lap_count+1, Global.win_con]
	else:
		lap_label_2.text = "%d/%d" % [Global.lap_count, Global.win_con]

func format_time(t: float) -> String:
	var minutes = int(t) / 60
	var seconds = int(t) % 60
	var milliseconds = int((t - int(t)) * 100)
	return "%02d:%02d.%02d" % [minutes, seconds, milliseconds]

func reset_lap_timer():
	if lap_time < best_lap_time:
		best_lap_time = lap_time
		# Trigger visual feedback
		show_best_flash = true
		flash_timer = 1.5  # seconds of pulse

	lap_time = 0.0


func show_fog(enable: bool, strength := 0.5):
	fog_target_alpha = clamp(strength, 0.0, 1.0) if enable else 0.0


func apply_minimap_visibility(visible: bool) -> void:
	var minimap_container = $MinimapContainer
	if minimap_container:
		minimap_container.visible = visible

		
func fade_out():
	fade_anim.play_backwards("fade")

func fade_in():
	fade_anim.play("fade")

func play_lakitu():
	laki_anim.play("swipe")

func play_lakitu_back():
	laki_anim.play_backwards("swipe")

func play_win_anim():
	winner_label.show()
	win_anim.play("swipe")
	winner_label.text = "FINISH!"
	winner_label.visible = true
	if race_time <= target_gold:
		winner_label.modulate = Color.GOLDENROD
	elif race_time <= target_silver:
		winner_label.modulate = Color.WEB_GRAY
	elif race_time <= target_bronze:
		winner_label.modulate = Color.SADDLE_BROWN
	await get_tree().create_timer(2.0).timeout
	winner_label.hide()

func start_race_countdown():
	var quick := Global.quick_restart
	Global.quick_restart = false
	
	var intro_time := countdown_intro_time_restart if quick else countdown_intro_time_normal
	var step_time := countdown_step_time_restart if quick else countdown_step_time_normal

	if not quick:
		start.play()

	winner_label.visible = true
	car.can_move = false
	var start_label = car.get_node("Label3D")
	start_label.hide()
	win_anim.play("swipe")

	if not quick:
		winner_label.text = "GET READY..."
		await get_tree().create_timer(intro_time, false).timeout

	# reset start-boost state
	_start_boost_armed = false
	_start_boost_attempt_used = false
	_start_boost_locked_out = false

	var poll_step := 0.02
	var in_two_window := false

	# --- NEW: require a release before any press counts (fixes held button from menus) ---
	var ready_for_press := not Input.is_action_pressed("move_forward")
	var prev_pressed := Input.is_action_pressed("move_forward")

	var countdown_values = ["3", "2", "1"]
	for value in countdown_values:
		cb.pitch_scale = 1.0
		cb.play()
		winner_label.text = value

		# For "3" and "1": watch for early press during their whole display time
		if value != "2":
			in_two_window = false
			var end_time := Time.get_ticks_msec() + int(step_time * 1000.0)

			while Time.get_ticks_msec() < end_time:
				var pressed := Input.is_action_pressed("move_forward")

				# Become eligible once the player releases at least once during countdown
				if not ready_for_press and not pressed:
					ready_for_press = true

				# A "fresh press" is a rising edge after we've seen a release
				var fresh_press := ready_for_press and pressed and not prev_pressed
				prev_pressed = pressed

				# Early press outside the 2-window locks them out
				if (not in_two_window
						and not _start_boost_locked_out
						and not _start_boost_attempt_used
						and fresh_press):
					_start_boost_attempt_used = true
					_start_boost_locked_out = true
					# optional feedback:
					# if mm: mm.play_sfx("cancel")

				await get_tree().create_timer(poll_step, false).timeout
			continue

		# --- "2" window ---
		in_two_window = true
		var end_time_2 := Time.get_ticks_msec() + int(step_time * 1000.0)
		var played_prime_sfx := false

		while Time.get_ticks_msec() < end_time_2:
			var pressed := Input.is_action_pressed("move_forward")

			if not ready_for_press and not pressed:
				ready_for_press = true

			var fresh_press := ready_for_press and pressed and not prev_pressed
			prev_pressed = pressed

			# If they press during the 2 window and not locked out, arm the boost
			if (not _start_boost_attempt_used
					and not _start_boost_locked_out
					and fresh_press):
				_start_boost_attempt_used = true
				_start_boost_armed = true

				if not played_prime_sfx and mm:
					mm.play_sfx("rev")
					played_prime_sfx = true

				if is_instance_valid(car) and car.has_method("show_start_boost_prime_vfx"):
					car.show_start_boost_prime_vfx()

			await get_tree().create_timer(poll_step, false).timeout

		in_two_window = false

	# GO
	winner_label.text = "GO!!!"
	var cam = car.get_node("Camera3D")
	if cam:
		cam.apply_shake(5.0, 5.0)
	go.play()

	if car.sparks_left.visible == true:
		car.sparks_left.hide()
		car.sparks_right.hide()

	if _start_boost_armed and is_instance_valid(car) and car.has_method("activate_drift_boost"):
		car.activate_drift_boost(start_boost_duration)

	car.can_move = true
	slide_ui_panels_in()
	await get_tree().create_timer(1.5, false).timeout
	win_anim.play_backwards("swipe")


func slide_ui_panels_in():
	var tween = create_tween()

	# Common easing config
	var trans_type = Tween.TRANS_ELASTIC
	var ease_type = Tween.EASE_OUT

	# LEFT SIDE elements
	tween.tween_property(timer_label, "position:x", 30.0, 3.0).set_trans(trans_type).set_ease(ease_type)
	tween.parallel().tween_property(lap_timer_label, "position:x", 30.0, 5.0).set_trans(trans_type).set_ease(ease_type)
	tween.parallel().tween_property(speedometer, "position:x", 30.0, 3.0).set_trans(trans_type).set_ease(ease_type)
	tween.parallel().tween_property(best_lap_label, "position:x", 30.0, 4.0).set_trans(trans_type).set_ease(ease_type)
	tween.parallel().tween_property(gold_label, "position:x", 30.0, 5.5).set_trans(trans_type).set_ease(ease_type)
	tween.parallel().tween_property(silver_label, "position:x", 30.0, 5.5).set_trans(trans_type).set_ease(ease_type)
	tween.parallel().tween_property(bronze_label, "position:x", 30.0, 5.5).set_trans(trans_type).set_ease(ease_type)
	tween.parallel().tween_property(medal_g, "position:x", 270.0, 5.5).set_trans(trans_type).set_ease(ease_type)
	tween.parallel().tween_property(medal_s, "position:x", 270.0, 5.5).set_trans(trans_type).set_ease(ease_type)
	tween.parallel().tween_property(medal_b, "position:x", 270.0, 5.5).set_trans(trans_type).set_ease(ease_type)
	
	#tween.parallel().tween_property(results, "position:y", 0.0, 3.5).set_trans(trans_type).set_ease(ease_type)
	
	# RIGHT SIDE element
	var target_x = get_viewport().size.x - lap_label.size.x - 40
	tween.parallel().tween_property(lap_label_2, "position:x", target_x + 20, 5.0).set_trans(trans_type).set_ease(ease_type)
	tween.parallel().tween_property(lap_label, "position:x", target_x - 140.0, 5.5).set_trans(trans_type).set_ease(ease_type)
	tween.parallel().tween_property(minimap_container, "position:x", target_x - 450.0, 5.5).set_trans(trans_type).set_ease(ease_type)

func slide_results():
	var tween = create_tween()

	var trans_type = Tween.TRANS_SINE
	var ease_type = Tween.EASE_OUT
	
	tween.tween_property(results, "position:y", 0.0, 1.5).set_trans(trans_type).set_ease(ease_type)
	
func check_race_result():
	if race_time <= target_bronze:
		play_win_anim()
		await get_tree().create_timer(2.0).timeout
		slide_results()
	else:
		show_failure()
		print("race lost")

func show_failure():
	win_anim.play("swipe")
	winner_label.text = "FINISH!"
	winner_label.modulate = Color.RED
	winner_label.visible = true
	await get_tree().create_timer(2.0).timeout
	slide_results()
