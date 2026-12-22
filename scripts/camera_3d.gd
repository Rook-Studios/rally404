extends Camera3D

@export var follow_speed: float = 10.0
@export var rotation_speed: float = 2.0
@export var camera_offset: Vector3 = Vector3(0, 5, -15)
@export var vertical_damping: float = 1.0  # Reduces camera sensitivity to Y movement

# Shake parameters
var shake_amount := 0.0
var shake_timer := 0.0
var shake_decay := 5.0  # Higher = faster fade

# FOV zoom parameters (boost zoom-out)
@export var base_fov: float = 70.0
@export var level_1_fov: float = 80.0
@export var level_2_fov: float = 90.0
@export var level_3_fov: float = 100.0
@export var fov_smooth_speed: float = 5.0
var current_boost_level: int = 0

# NEW: drift zoom (zoom-in pulse)
var drift_zoom_enabled: bool = false
var drift_zoom_fov_offset: float = -2.0  # negative = zoom in (smaller FOV)

# Target & smoothing
var target: Node3D = null
var smoothed_y: float = 0.0

func _ready() -> void:
	target = get_parent()  # Assuming the camera is a child of the car
	smoothed_y = global_transform.origin.y
	fov = base_fov  # Start with base FOV

func _process(delta: float) -> void:
	if not target:
		return

	# Step 1: Calculate desired follow position
	var forward_direction: Vector3 = target.global_transform.basis.x.normalized()
	var target_position: Vector3 = target.global_transform.origin + forward_direction * camera_offset.z

	# Step 2: Smooth vertical motion
	smoothed_y = lerp(smoothed_y, target_position.y + camera_offset.y, vertical_damping)
	var desired_position: Vector3 = Vector3(target_position.x, smoothed_y, target_position.z)

	# Step 3: Apply shake if active
	if shake_timer > 0.0:
		shake_timer -= delta
		shake_amount = lerp(shake_amount, 0.0, shake_decay * delta)
		var random_offset = Vector3(
			randf_range(-1, 1),
			randf_range(-1, 1),
			randf_range(-1, 1)
		) * shake_amount
		desired_position += random_offset
	else:
		shake_amount = 0.0

	# Step 4: Move toward position
	global_transform.origin = global_transform.origin.lerp(desired_position, follow_speed * delta)

	# Step 5: Rotate to face the car
	var look_direction: Vector3 = (target.global_transform.origin - global_transform.origin).normalized()
	global_transform.basis = Basis().looking_at(look_direction, Vector3.UP)

	# Step 6: Adjust offset based on state
	if Input.is_action_pressed("look_back"):
		camera_offset.z = 15
	else:
		camera_offset.z = -15

	if target.global_position.y < target.fall_position + 5:
		camera_offset.y = move_toward(camera_offset.y, 40.0, delta * 60.0)
	else:
		camera_offset.y = move_toward(camera_offset.y, 5.0, delta * 60.0)

	# Step 7: Smooth FOV based on drift/boost priority

	var boost_fov := base_fov
	match current_boost_level:
		1: boost_fov = level_1_fov
		2: boost_fov = level_2_fov
		3: boost_fov = level_3_fov

	var drift_fov := base_fov + drift_zoom_fov_offset  # (offset is negative, so zoom in)

	# DRIFT OVERRIDES BOOST
	var target_fov := drift_fov if drift_zoom_enabled else boost_fov

	fov = lerp(fov, target_fov, fov_smooth_speed * delta)

# External call: boost level update
func set_boost_level(level: int) -> void:
	current_boost_level = clamp(level, 0, 3)

# NEW: External call: drift zoom enable/disable
func set_drift_zoom(enabled: bool) -> void:
	drift_zoom_enabled = enabled

# External call: wall impact or hit shake
func apply_shake(amount: float = 0.4, duration: float = 0.15) -> void:
	shake_amount = amount
	shake_timer = duration
