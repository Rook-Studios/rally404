extends RigidBody3D

### EXPORTS ###
@export var ui: Node
@export var acceleration: float = 0.09
var base_acc: float
@export var max_acceleration_gain: float = 0.03
@export var max_speed: float = 5750.0
@export var max_reverse_speed: float = 1000.0

@export var normal_turn_speed: float = 1.33
@export var drift_turn_speed: float = 2.33
@export var stationary_turn_speed: float = 1.5
@export var wall_spin_damp: float = 0.997
@export var max_yaw_spin: float = 3.0

@export var friction: float = 0.02
@export var brake_strength: float = 0.001
@export var drift_friction: float = 0.01
@export var drift_speed_loss: float = 0.985
@export var hover_height: float = 32.0
@export var hover_force: float = 1800.0
@export var hover_damping: float = 800.0
@export var tilt_stability: float = 5000.0
@export var tilt_damping: float = 50.0

@export var drift_boost_threshold: float = 0.88
@export var drift_boost_force: float = 27500.0
@export var drift_boost_duration: float = 1.5
@export var mini_boost_threshold: float = 1.0
@export var super_boost_threshold: float = 2.5
@export var ultra_boost_threshold: float = 4.5
var start_boost_prime_vfx_time := 0.0
@export var start_boost_prime_vfx_duration := 1.8

@export var mini_boost_duration: float = 1.75
@export var super_boost_duration: float = 2.75
@export var ultra_boost_duration: float = 3.75

@export var engine_min_pitch: float = 0.7
@export var engine_max_pitch: float = 1.5
@export var engine_fade_speed: float = 2.5
@export var drift_volume: float = -0
@export var boost_volume: float = 6.0

@export var fall_position: float = -20.0


### STATE ###
var is_drifting = false
var is_braking = false
var is_grounded = false
var prev_drift_state = false
var is_boosting = false
var boost_timer = 0.0
var drift_timer = 0.0
var global_turn_input = false
var velocity: Vector3 = Vector3.ZERO
var is_win: bool = false
var is_respawning: bool = false
@export var respawn_delay: float = 0.8
var respawn_timer: float = 0.0
var can_move: bool = true
var is_reversing := false
var drift_direction := 0  # -1 = left, 1 = right, 0 = neutral
var drift_boost_level := 0
var drift_boost_charge := 0.0
var start_transform: Transform3D
var _crash_cooldown := 0.0

# Boost zoom tracking (so drift can hand back to boost correctly)
var _current_boost_zoom_level := 0


### NODES ###
@onready var front_ray = $GroundCheckFront
@onready var rear_ray = $GroundCheckRear
@onready var shadow_raycast = $ShadowRaycast
@onready var shadow_sprite = $ShadowSprite
@onready var cam = $Camera3D

@onready var car_sprite = $CarSprite
@onready var car_sprite_2 = $CarSprite2
@onready var anim_r = $Particles/SparksRight/AnimationPlayer
@onready var anim_l = $Particles/SparksLeft/AnimationPlayer
@onready var anim_w = $CarSprite/AnimationPlayer

@onready var engine_sound = $EngineSound
@onready var drift_sound = $DriftSound
@onready var test_sound = $TestSound
@onready var boost_sound = $BoostSound

@onready var smoke_right = $Particles/SmokeRight
@onready var smoke_left = $Particles/SmokeLeft
@onready var sparks_right = $Particles/SparksRight
@onready var sparks_left = $Particles/SparksLeft
@onready var label_3d = $Label3D

@onready var car_area: Area3D = $CarArea
@onready var car_area_col: CollisionShape3D = $CarArea/CarAreaCol

@onready var wind_sprite = $WindSprite
@onready var wimdy_anim = $WindSprite/AnimationPlayer


### READY ###
func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)

	base_acc = acceleration
	start_transform = global_transform
	is_win = false

	if mm:
		mm.register_car_audio(engine_sound, drift_sound, boost_sound)

	engine_sound.volume_db = -6
	engine_sound.play()

	anim_r.play("flicker")
	anim_l.play("flicker")
	front_ray.enabled = true
	rear_ray.enabled = true
	wind_sprite.hide()

	var joypads = Input.get_connected_joypads()
	Global.is_controller = joypads.size() > 0

	if Global.is_controller:
		label_3d.text = "Press Start"
		label_3d.font_size = 96
		label_3d.outline_size = 96

	await get_tree().process_frame
	if ui:
		ui.fade_in()


### INTEGRATE PHYSICS ###
func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	front_ray.collide_with_areas = false
	rear_ray.collide_with_areas = false

	if _crash_cooldown > 0.0:
		_crash_cooldown -= state.get_step()

	if is_respawning:
		respawn_timer -= get_physics_process_delta_time()
		global_transform.origin.y += sin(Engine.get_physics_frames() * 0.25) * 0.1
		if respawn_timer <= 0:
			respawn_at_checkpoint()
			is_respawning = false
		return

	# --- Boost tick ---
	if is_boosting:
		var forward_direction = transform.basis.x
		state.apply_central_impulse(forward_direction * drift_boost_force * state.get_step())
		boost_timer -= get_physics_process_delta_time()

	# --- Boost end ---
	if boost_timer <= 0.0 and is_boosting:
		is_boosting = false
		_current_boost_zoom_level = 0

		if mm:
			mm.reset_car_boost_chain()

		if cam and cam.has_method("set_boost_level"):
			cam.set_boost_level(0)


	handle_input(state)
	apply_friction(state)
	apply_hover_force(state)
	apply_tilt_stability(state)
	update_grounded_status()

	if mm:
		var speed_ratio = clamp(velocity.length() / max_speed, 0.0, 1.0)
		mm.update_car_audio(
			can_move,
			speed_ratio,
			engine_min_pitch,
			engine_max_pitch,
			engine_fade_speed,
			is_drifting,
			drift_volume,
			is_boosting,
			boost_volume,
			get_physics_process_delta_time(),
			velocity.length()
		)

	update_shadow_position()
	update_visual_feedback(state)

	var ang_vel := state.get_angular_velocity()
	ang_vel.y *= wall_spin_damp
	ang_vel.y = clamp(ang_vel.y, -max_yaw_spin, max_yaw_spin)
	ang_vel.x = clamp(ang_vel.x, -2, 2)
	ang_vel.z = clamp(ang_vel.z, -2, 2)
	state.set_angular_velocity(ang_vel)

	var basis := global_transform.basis
	var flat_forward = basis.x
	flat_forward.y = 0
	flat_forward = flat_forward.normalized()

	var flat_right = flat_forward.cross(Vector3.UP).normalized()
	var flat_up = flat_right.cross(flat_forward).normalized()

	basis.x = flat_forward
	basis.y = flat_up
	basis.z = flat_right
	global_transform.basis = basis


### INPUT ###
func handle_input(state: PhysicsDirectBodyState3D) -> void:
	var input_direction := 0.0
	var turn_input := 0.0
	var forward_direction = transform.basis.x
	var forward_speed := state.get_linear_velocity().dot(forward_direction)
	label_3d.text = "%0.0f" % forward_speed

	if not can_move:
		return

	if global_transform.origin.y < fall_position or Input.is_action_just_pressed("respawn"):
		trigger_respawn()
		test_sound.play()
		return

	if Input.is_action_pressed("move_forward"):
		input_direction += 1.0
	elif Input.is_action_pressed("move_backward"):
		input_direction -= 1.0
		is_reversing = true

	var current_velocity = state.get_linear_velocity()
	var forward_velocity = current_velocity.dot(forward_direction)

	if input_direction == 0:
		is_reversing = false
		var decel = forward_direction * forward_velocity * 0.999
		if abs(forward_velocity) < 200.0:
			decel *= 0.995
		state.set_linear_velocity(Vector3(decel.x, current_velocity.y, decel.z))
		anim_w.stop()
		acceleration = lerp(acceleration, base_acc, 5.0 * get_physics_process_delta_time())

	if input_direction > 0 and not is_drifting and not is_reversing:
		acceleration = clamp(
			acceleration + 0.005 * get_physics_process_delta_time(),
			base_acc,
			base_acc + max_acceleration_gain
		)
	else:
		acceleration = lerp(acceleration, base_acc, 5.0 * get_physics_process_delta_time())

	if input_direction != 0:
		var target_speed = (max_speed * external_speed_multiplier) if input_direction > 0 else -(max_reverse_speed * external_speed_multiplier)
		var target_velocity = forward_direction * target_speed

		var velocity = current_velocity.lerp(target_velocity, acceleration * state.get_step())

		if not is_boosting:
			var current_speed = velocity.dot(forward_direction)
			if abs(current_speed) > abs(target_speed):
				current_speed = sign(current_speed) * abs(target_speed)
				velocity = forward_direction * current_speed
				velocity.y = current_velocity.y

		velocity.y = current_velocity.y
		state.set_linear_velocity(velocity)
		self.velocity = velocity

	if can_move and velocity.length() >= 20:
		anim_w.play("drive")

	var turning_left = Input.is_action_pressed("turn_left")
	var turning_right = Input.is_action_pressed("turn_right")
	turn_input = int(turning_left) - int(turning_right)
	global_turn_input = turn_input != 0

	# Drift logic
	var was_drifting = is_drifting
	var drift_input = Input.is_action_pressed("drift")
	var valid_drift_input = drift_input and forward_velocity > 0.0

	if is_drifting or not is_grounded:
		if not valid_drift_input:
			is_drifting = false
			drift_direction = 0
	else:
		if valid_drift_input and global_turn_input and is_grounded:
			is_drifting = true
			drift_direction = sign(turn_input)
			drift_timer = 0.0

	# --- Drift zoom: drift always forces drift zoom on, off when drift ends ---
	if is_drifting and not was_drifting:
		if cam and cam.has_method("set_drift_zoom"):
			cam.set_drift_zoom(true)

	if (not is_drifting) and was_drifting:
		if cam and cam.has_method("set_drift_zoom"):
			cam.set_drift_zoom(false)


	if is_drifting:
		var same_direction = sign(turn_input) == drift_direction
		var charge_rate := 2.0 if same_direction else 0.8
		drift_boost_charge += get_physics_process_delta_time() * charge_rate

		var prev_level := drift_boost_level
		if drift_boost_charge >= ultra_boost_threshold:
			drift_boost_level = 3
		elif drift_boost_charge >= super_boost_threshold:
			drift_boost_level = 2
		elif drift_boost_charge >= mini_boost_threshold:
			drift_boost_level = 1
		else:
			drift_boost_level = 0

		if mm and drift_boost_level > prev_level:
			mm.play_boost_sfx(drift_boost_level)

	if not is_drifting and was_drifting:
		match drift_boost_level:
			1:
				activate_drift_boost(mini_boost_duration)
				_current_boost_zoom_level = 1
				if cam and cam.has_method("set_boost_level"):
					cam.set_boost_level(1)
			2:
				activate_drift_boost(super_boost_duration)
				_current_boost_zoom_level = 2
				if cam and cam.has_method("set_boost_level"):
					cam.set_boost_level(2)
			3:
				activate_drift_boost(ultra_boost_duration)
				_current_boost_zoom_level = 3
				if cam and cam.has_method("set_boost_level"):
					cam.set_boost_level(3)
			_:
				_current_boost_zoom_level = 0
				if cam and cam.has_method("set_boost_level"):
					cam.set_boost_level(0)

		drift_boost_level = 0
		drift_boost_charge = 0.0

	is_braking = Input.is_action_pressed("move_backward") and not is_drifting

	var turn_speed = normal_turn_speed
	if abs(forward_velocity) < 60.0 or input_direction == 0:
		turn_speed = stationary_turn_speed

	if is_drifting:
		var same_direction = sign(turn_input) == drift_direction
		turn_speed = drift_turn_speed if same_direction else drift_turn_speed * .25
		drift_friction = 0.015 if same_direction else 0.004
		turn_input = drift_direction

	if forward_velocity < 0 and input_direction < 0:
		turn_input = -turn_input

	if turn_input != 0:
		state.apply_torque_impulse(Vector3.UP * turn_input * turn_speed)


### BOOST ###
func activate_drift_boost(duration: float) -> void:
	var chained = is_boosting

	if not is_boosting:
		is_boosting = true
		boost_timer = duration
	else:
		boost_timer = max(boost_timer, 0.0) + duration * 0.5

	if mm:
		mm.retrigger_car_boost_sfx(boost_volume, chained)


func show_start_boost_prime_vfx(duration: float = -1.0) -> void:
	start_boost_prime_vfx_time = (start_boost_prime_vfx_duration if duration < 0.0 else duration)


### PHYSICS HELPERS ###
func apply_friction(state: PhysicsDirectBodyState3D):
	var forward = transform.basis.x
	var forward_vel = forward * velocity.dot(forward)
	var lateral_vel = velocity - forward_vel
	var friction_val = brake_strength if is_braking else drift_friction if is_drifting else friction
	forward_vel *= (1.0 - friction_val)
	lateral_vel *= (1.0 - friction_val)
	velocity = forward_vel + lateral_vel
	if is_drifting:
		velocity *= drift_speed_loss
	velocity.y = lerp(velocity.y, state.get_linear_velocity().y, 0.8)
	state.set_linear_velocity(velocity)

	var wall_ray_origin = global_transform.origin + Vector3.UP * 1.0
	var wall_ray_end = wall_ray_origin + forward * 10.0

	var space_state = get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.new()
	query.from = wall_ray_origin
	query.to = wall_ray_end
	query.collide_with_areas = false
	query.collide_with_bodies = true

	var result = space_state.intersect_ray(query)
	if result and result.normal.dot(Vector3.UP) < 0.5 and Input.is_action_pressed("move_forward") and velocity.length() >= 10:
		velocity *= 0.8


func apply_hover_force(state: PhysicsDirectBodyState3D):
	front_ray.force_raycast_update()
	rear_ray.force_raycast_update()
	var front_force = calculate_hover_force(front_ray, state)
	var rear_force = calculate_hover_force(rear_ray, state)
	if front_ray.is_colliding() or rear_ray.is_colliding():
		state.apply_central_force(Vector3.UP * (front_force + rear_force) * 0.66)
		is_grounded = true
	else:
		is_grounded = false


func calculate_hover_force(ray: RayCast3D, state: PhysicsDirectBodyState3D) -> float:
	if ray.is_colliding():
		var collision_point = ray.get_collision_point()
		var collision_normal = ray.get_collision_normal()

		var steepness = collision_normal.dot(Vector3.UP)
		if steepness < 0.3:
			return 0.0

		var hover_error = hover_height - (global_transform.origin.y - collision_point.y)
		return hover_error * hover_force - state.get_linear_velocity().y * hover_damping
	return 0.0


func apply_tilt_stability(state: PhysicsDirectBodyState3D):
	if not is_grounded:
		return
	var forward = transform.basis.x
	var right = transform.basis.z
	var tilt_x = snapped(forward.y * tilt_stability - state.get_angular_velocity().x * tilt_damping, 0.001)
	var tilt_z = snapped(right.y * tilt_stability - state.get_angular_velocity().z * tilt_damping, 0.001)
	state.apply_torque(Vector3(tilt_x, 0, tilt_z))


var grounded_timer: float = 0.0
var grounded_cooldown: float = 0.33

func update_grounded_status():
	front_ray.force_raycast_update()
	rear_ray.force_raycast_update()

	if front_ray.is_colliding() or rear_ray.is_colliding():
		grounded_timer = grounded_cooldown
	else:
		grounded_timer = max(grounded_timer - get_physics_process_delta_time(), 0)

	is_grounded = grounded_timer > 0


func update_shadow_position():
	if shadow_raycast.is_colliding():
		var collision_point = shadow_raycast.get_collision_point()
		var collision_normal = shadow_raycast.get_collision_normal()

		var original_scale = shadow_sprite.scale
		var offset_right = global_transform.basis.x.normalized() * 0.1

		var transform = shadow_sprite.global_transform
		transform.origin = collision_point + collision_normal * 0.1 + offset_right

		var z = collision_normal.normalized()
		var x = Vector3.RIGHT
		var y = z.cross(x).normalized()
		x = y.cross(z).normalized()

		transform.basis = Basis(x, y, z)
		shadow_sprite.global_transform = transform
		shadow_sprite.scale = original_scale


### VISUAL FEEDBACK ###
func update_visual_feedback(state: PhysicsDirectBodyState3D):
	if start_boost_prime_vfx_time > 0.0:
		start_boost_prime_vfx_time -= get_physics_process_delta_time()
		sparks_left.pixel_size = 0.007
		sparks_right.pixel_size = 0.007

	var base_color := Color.DIM_GRAY
	var target_alpha := 1.0
	var prime_active := start_boost_prime_vfx_time > 0.0

	if global_position.y < fall_position + 5:
		var depth: float = clamp((20.0 - global_position.y) / 10.0, 0.0, 1.0)
		target_alpha = 1.0 - depth
		shadow_sprite.hide()
	else:
		shadow_sprite.show()

	if (is_drifting or prime_active) and global_position.y >= fall_position:
		if prime_active:
			base_color = Color.ORANGE
		else:
			match drift_boost_level:
				1: base_color = Color.CYAN
				2: base_color = Color.ORANGE
				3: base_color = Color.MAGENTA

	var target_modulate := base_color
	target_modulate.a = target_alpha

	var blend_speed := 20.0 * get_physics_process_delta_time()
	sparks_left.modulate = sparks_left.modulate.lerp(target_modulate, blend_speed)
	sparks_right.modulate = sparks_right.modulate.lerp(target_modulate, blend_speed)

	smoke_left.emitting = is_boosting
	smoke_right.emitting = is_boosting
	ui.boost_rect.visible = is_boosting

	sparks_left.visible = is_drifting or prime_active
	sparks_right.visible = is_drifting or prime_active

	if drift_boost_level >= 1 or prime_active:
		sparks_left.pixel_size = 0.007
		sparks_right.pixel_size = 0.007
	else:
		sparks_left.pixel_size = 0.005
		sparks_right.pixel_size = 0.005


### RESPAWN / WIN ###
func trigger_respawn():
	Global.reset_wrong_way_for_respawn()
	if not is_respawning:
		is_respawning = true
		can_move = false
		respawn_timer = respawn_delay
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO

		if ui:
			ui.fade_out()


func respawn_at_checkpoint():
	var target_transform: Transform3D
	if Global.last_checkpoint_transform != Transform3D.IDENTITY:
		target_transform = Global.last_checkpoint_transform
	else:
		target_transform = start_transform

	can_move = false
	is_boosting = false
	is_drifting = false
	_current_boost_zoom_level = 0
	boost_timer = 0.0
	drift_timer = 0.0
	drift_direction = 0

	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	velocity = Vector3.ZERO
	set_axis_velocity(Vector3.ZERO)

	target_transform.basis = Basis(Vector3.UP, deg_to_rad(90)) * target_transform.basis
	target_transform.origin.y += 10.0
	global_transform = target_transform

	if cam and cam.has_method("set_drift_zoom"):
		cam.set_drift_zoom(false)
	if cam and cam.has_method("set_boost_level"):
		cam.set_boost_level(0)
	if mm:
		mm.reset_car_boost_chain()

	if ui:
		ui.fade_in()
		ui.play_lakitu_back()

	await get_tree().create_timer(1.0).timeout
	can_move = true


func winner():
	if not is_win:
		if ui:
			ui.check_race_result()
		is_win = true
	can_move = false


### EXTERNAL SPEED MOD ###
var external_speed_multiplier: float = 1.0
func apply_external_speed_modifier(factor: float):
	external_speed_multiplier = factor


### WIND ###
func start_wimdy():
	wimdy_anim.play("blow")
	wind_sprite.show()

func stop_wimdy():
	wimdy_anim.stop()
	wind_sprite.hide()


# --- Fade helpers (unchanged) ---
var _fade_tween: Tween
var _is_fading := false

func _get_fade_nodes() -> Array[CanvasItem]:
	var nodes: Array[CanvasItem] = []
	if is_instance_valid(car_sprite):
		nodes.append(car_sprite)
	if is_instance_valid(car_sprite_2):
		nodes.append(car_sprite_2)
	return nodes

func _set_fade_alpha(a: float) -> void:
	for n in _get_fade_nodes():
		var c := n.modulate
		c.a = a
		n.modulate = c

func fade(out_time: float = 0.08, hold_time: float = 0.12, in_time: float = 0.08) -> void:
	if is_instance_valid(_fade_tween):
		_fade_tween.kill()

	_is_fading = true
	var nodes := _get_fade_nodes()
	if nodes.is_empty():
		return

	_fade_tween = create_tween()
	_fade_tween.set_trans(Tween.TRANS_SINE)
	_fade_tween.set_ease(Tween.EASE_IN_OUT)

	for n in nodes:
		_fade_tween.parallel().tween_property(n, "modulate:a", 0.0, out_time)

	_fade_tween.tween_interval(hold_time)

	for n in nodes:
		_fade_tween.parallel().tween_property(n, "modulate:a", 1.0, in_time)

	_fade_tween.finished.connect(func():
		_is_fading = false
	)


func _on_car_area_body_entered(body: Node3D) -> void:
	if velocity.length() < 30.0:
		return

	if _crash_cooldown > 0.0:
		return
	_crash_cooldown = 0.1

	if not (body is StaticBody3D):
		return

	if mm:
		mm.play_sfx("thud")

	if cam:
		if cam.has_method("cam_shake"):
			if is_boosting:
				cam.cam_shake(8.0, 0.5)
			else:
				cam.cam_shake(5.0, 0.33)
		elif cam.has_method("apply_shake"):
			if is_boosting:
				cam.apply_shake(8.0, 0.5)
			else:
				cam.apply_shake(5.0, 0.33)

	# cancel boost if we were boosting
	if is_boosting:
		is_boosting = false
		boost_timer = 0.0
		_current_boost_zoom_level = 0

		if cam and cam.has_method("set_drift_zoom"):
			cam.set_drift_zoom(false)
		if cam and cam.has_method("set_boost_level"):
			cam.set_boost_level(0)
		if mm:
			mm.reset_car_boost_chain()

	# speed punishment
	var v := linear_velocity
	v.x *= 0.3
	v.z *= 0.3
	linear_velocity = v

	velocity.x *= 0.3
	velocity.z *= 0.3
