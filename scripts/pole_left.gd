extends Node3D

@onready var spawner_1: Node3D = $"../obstacle spawners/spawner1"
@onready var collision: CollisionShape3D = $mesh/StaticBody3D/CollisionShape3D

func _ready() -> void:
	hide()
	collision.disabled = true
	

func _process(delta: float) -> void:
	if spawner_1.has_spawned:
		show()
		collision.disabled = false
