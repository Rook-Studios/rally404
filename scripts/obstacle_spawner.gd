extends Node3D

@export var scene_to_spawn: PackedScene
@export var delay: float = 0.0
@export var override_rotation := Vector3.ZERO
@export var override_scale := Vector3.ONE
@export var use_transform_override := false
@export var always_active: bool = false  # For non-reactive spawners

@export var max_phases_before_forced_spawn: int = 2
@export var spawn_probability: float = 0.5  # Chance to spawn after activation
@export var force_spawn_after_lap := -1  # Set to a lap number to override phase logic (-1 = disabled)

var has_spawned: bool = false
var ready_to_spawn: bool = false
var phase_wait_counter: int = 0

func _ready():
	if always_active:
		ready_to_spawn = true
	add_to_group("phase_spawners")

func trigger_spawn():
	if has_spawned or scene_to_spawn == null:
		return
	has_spawned = true
	await get_tree().create_timer(delay).timeout

	var instance = scene_to_spawn.instantiate()
	get_parent().add_child(instance)

	var transform = global_transform

	if use_transform_override:
		var basis = Basis.from_euler(override_rotation * deg_to_rad(1.0))
		basis = basis.scaled(override_scale)
		transform.basis = basis

	instance.global_transform = transform

func ready_for_triggering():
	ready_to_spawn = true
	phase_wait_counter = 0

func attempt_phase_spawn():
	if has_spawned or not ready_to_spawn:
		return

	# Lapped-based override (if enabled)
	if force_spawn_after_lap >= 0 and Global.lap_count == force_spawn_after_lap:
		trigger_spawn()
		return

	# Standard glitch phase logic
	phase_wait_counter += 1
	if randf() < spawn_probability:
		trigger_spawn()
	elif phase_wait_counter >= max_phases_before_forced_spawn:
		trigger_spawn()
