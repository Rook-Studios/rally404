extends Area3D

@export var minor_id: int = 0
@export var min_speed_to_judge: float = 50.0
@export var wrap_reset_min_last_id: int = 4  # with IDs 0..6, 4 is fine; for 0..35 use ~33/34

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
	if not body.is_in_group("player"):
		return

	if body is RigidBody3D and (body as RigidBody3D).linear_velocity.length() < min_speed_to_judge:
		return
	
	# If we just respawned/teleported, take the first minor we touch as baseline.
	if Global.minor_baseline_pending:
		Global.minor_baseline_pending = false
		Global.last_minor_id = minor_id
		Global.set_wrong_way_reason(&"minor", false)
		return

	var prev := Global.last_minor_id

	# First ever hit: baseline
	if prev == -1:
		Global.last_minor_id = minor_id
		Global.set_wrong_way_reason(&"minor", false)
		return

	# --- Special case: entering 0 ---
	if minor_id == 0:
		# forward wrap (end -> 0) clears, backward into 0 shows wrong way
		if prev >= wrap_reset_min_last_id:
			Global.set_wrong_way_reason(&"minor", false)
		else:
			Global.set_wrong_way_reason(&"minor", true)

		Global.last_minor_id = 0
		return

	# --- NEW: Special case for going from 0 to a high ID (wrong-way over the line) ---
	if prev == 0 and minor_id >= wrap_reset_min_last_id:
		Global.set_wrong_way_reason(&"minor", true)
		Global.last_minor_id = minor_id
		return

	# --- Normal rule for everything else ---
	if minor_id < prev:
		Global.set_wrong_way_reason(&"minor", true)
	else:
		# your tweak: same/higher clears
		Global.set_wrong_way_reason(&"minor", false)

	Global.last_minor_id = minor_id
