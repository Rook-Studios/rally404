extends Node3D

@onready var spawner_24: Node3D = $"../../obstacle spawners/spawner24"
@onready var spawner_25: Node3D = $"../../obstacle spawners/spawner25"
@onready var spawner_26: Node3D = $"../../obstacle spawners/spawner26"
@onready var fence_47: Node3D = $"../../fences/fence47"
@onready var fence_55: Node3D = $"../../fences/fence55"
@onready var fence_56: Node3D = $"../../fences/fence56"
@onready var collision: CollisionShape3D = $mesh/StaticBody3D/CollisionShape3D
func _ready() -> void:
	hide()
	collision.disabled = true
	
func _process(delta: float) -> void:
	pass
