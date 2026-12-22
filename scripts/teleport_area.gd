extends Area3D

@export var target: RigidBody3D
@export var target_destination: Vector3

@export var is_booster: bool = false
@export var boost_duration: float = 1.0

# Boost as *world-space velocity add*
@export var horizontal_boost: float = 0.0
@export var vertical_boost: float = 0.0

# If true, horizontal boost uses the area's forward direction (recommended for cannons)
@export var use_area_forward: bool = true

func _on_body_entered(body: Node3D) -> void:
	if body != target:
		return

	# Run one sequence: fade -> teleport -> optional boost
	teleport_and_maybe_boost()

func teleport_and_maybe_boost() -> void:
	# Optional: prevent re-entry spam
	set_deferred("monitoring", false)

	# Fade, wait, teleport
	if target.has_method("fade"):
		target.call("fade")

	await get_tree().create_timer(0.2).timeout

	# Stop existing motion so teleport feels clean (optional, but good for cannons)
	target.linear_velocity = Vector3.ZERO
	target.angular_velocity = Vector3.ZERO

	target.global_position = target_destination

	# Apply boost after teleport
	if is_booster:
		apply_boost()
		mm.play_sfx("boom")
		target.cam.apply_shake(5, 2)

		# If you want the boost to last ~1s, re-apply a little each frame for that duration
		# (this helps if your car script applies heavy friction)
		await sustain_boost_for(boost_duration)

	set_deferred("monitoring", true)

func apply_boost() -> void:
	var add := Vector3.ZERO

	# Horizontal direction
	if horizontal_boost != 0.0:
		var dir: Vector3
		if use_area_forward:
			# Godot convention: -Z is "forward" for Node3D transforms
			dir = -global_transform.basis.z
		else:
			# World XZ forward (customize as needed)
			dir = Vector3.FORWARD

		dir.y = 0.0
		dir = dir.normalized()

		add += dir * horizontal_boost

	# Vertical
	add.y += vertical_boost

	# Add to current velocity (world-space)
	target.linear_velocity += add

func sustain_boost_for(seconds: float) -> void:
	# Re-apply a smaller amount each physics frame for a short time.
	# This makes it feel like a "launch force" rather than one instant shove.
	var t := 0.0
	while t < seconds and is_instance_valid(target):
		await get_tree().physics_frame
		t += get_physics_process_delta_time()

		# Light sustain: keep some of the intended boost direction alive
		# Tune factor down if it feels too strong.
		var sustain_factor := 0.15
		var add := Vector3.ZERO

		if horizontal_boost != 0.0:
			var dir := (-global_transform.basis.z if use_area_forward else Vector3.FORWARD)
			dir.y = 0.0
			dir = dir.normalized()
			add += dir * horizontal_boost * sustain_factor * get_physics_process_delta_time()

		add.y += vertical_boost * sustain_factor * get_physics_process_delta_time()

		target.linear_velocity += add
