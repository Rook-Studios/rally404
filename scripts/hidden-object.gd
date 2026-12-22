extends Node3D

@onready var collision: CollisionShape3D = $mesh/StaticBody3D/CollisionShape3D
@export var spawn_criteria := 1

func _ready() -> void:
	hide()
	collision.disabled = true
	

func _process(delta: float) -> void:
	if Global.lap_count >= (spawn_criteria -1):
		show()
		collision.disabled = false
