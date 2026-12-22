extends Node3D

@export var threshold: int = 0                 # lap at which it should appear
@export var spawn_delay: float = 0.0           # seconds (0 = instant)
@export var trigger_on_or_after: bool = true   # useful if player loads mid-lap etc.

@onready var col: CollisionShape3D = $mesh/StaticBody3D/CollisionShape3D

var _triggered := false

func _ready() -> void:
	if col:
		col.disabled = true
	hide()

func _physics_process(_delta: float) -> void:
	if _triggered:
		return

	var condition := Global.lap_count >= threshold if trigger_on_or_after else Global.lap_count == threshold
	if condition:
		_triggered = true
		_spawn_after_delay()

func _spawn_after_delay() -> void:
	# Run async without blocking physics
	call_deferred("_spawn_async")

func _spawn_async() -> void:
	if spawn_delay > 0.0:
		await get_tree().create_timer(spawn_delay).timeout
	spawn()

func spawn() -> void:
	if col:
		col.disabled = false
	show()
