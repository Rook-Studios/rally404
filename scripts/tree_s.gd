extends Node3D

@export var glitch_material: Material  # Assign in the inspector
@onready var mesh = $mesh
@onready var collision = $mesh/StaticBody3D/CollisionShape3D
@onready var stars = $stars

var is_glitched := false

@export var exception := false
@export var glitch_after_lap := 2  # The lap number to trigger the glitch (1-based)

@export var linked_spawners: Array[NodePath] = []

func _ready():
	if exception:
		set_process(true)
		
	else:
		set_process(false)

func _process(delta):
	if exception and not is_glitched:
		if Global.lap_count >= glitch_after_lap:
			apply_glitch()

func apply_glitch():
	if is_glitched:
		return
	is_glitched = true
	if mesh:
		mesh.material_override = glitch_material
		collision.disabled = true
	if stars:
		stars.material_override = glitch_material

	# Notify all linked spawners
	for path in linked_spawners:
		var spawner = get_node_or_null(path)
		if spawner and spawner.has_method("ready_for_triggering"):
			spawner.ready_for_triggering()
			
