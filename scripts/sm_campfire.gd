extends Node3D

@onready var anim = $fire/AnimationPlayer

# Called when the node enters the scene tree for the first time.
func _ready():
	anim.play("flicker")
