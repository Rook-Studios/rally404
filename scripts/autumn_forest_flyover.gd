extends Node3D

@onready var anim: AnimationPlayer = $level/AnimationPlayer
@onready var world: AnimationPlayer = $level/WorldEnvironment/AnimationPlayer
@onready var sun: AnimationPlayer = $level/DirectionalLight3D/AnimationPlayer

var elapsed_time:= 0.0
var current_phase:= 0
@export var phase1: float = 2.0
@export var phase2: float = 5.0
@export var phase3: float = 7.0
@export var phase4: float = 9.0
@export var phase5: float = 12.0
@export var phase6: float = 15.0
@export var phase7: float = 17.0
@export var phase8: float = 18.0
@export var phase9: float = 20.0
@export var phase10: float = 22.0

func _ready() -> void:
	sun.play("RESET")
	world.play("RESET")
	anim.play("RESET")
	await get_tree().create_timer(1.0).timeout
	anim_loop()

func _physics_process(delta: float) -> void:
	anim.play("spin")
	

	
	elapsed_time += delta
	#glitch_chance = randf()

	# Glitch Phases
	match current_phase:
		0:
			if elapsed_time > phase1:
				trigger_glitch_phase(0.1, 0.1, 1)
				current_phase += 1
		1:
			if elapsed_time > phase2:
				trigger_glitch_phase(0.2, 0.1, 2)
				current_phase += 1
		2:
			if elapsed_time > phase3:
				trigger_glitch_phase(0.25, 0.1, 3)
				current_phase += 1
		3:
			if elapsed_time > phase4:
				trigger_glitch_phase(0.33, 0.1, 4)
				current_phase += 1
		4:
			if elapsed_time > phase5:
				trigger_glitch_phase(0.4, 0.1, 5)
				current_phase += 1
		5:
			if elapsed_time > phase6:
				trigger_glitch_phase(0.55, 0.1, 6)
				current_phase += 1
		6:
			if elapsed_time > phase7:
				trigger_glitch_phase(0.66, 0.1, 8)
				current_phase += 1
		7:
			if elapsed_time > phase8:
				trigger_glitch_phase(0.7, 0.1, 8)
				current_phase += 1
		8:
			if elapsed_time > phase9:
				trigger_glitch_phase(0.85, 0.1, 9)
				current_phase += 1
		9:
			if elapsed_time > phase10:
				trigger_glitch_phase(1.0, 0.1, 10)
				current_phase += 1

func trigger_glitch_phase(probability: float, stagger_delay: float, phase_index: int = -1) -> void:
	print("Glitch Phase %d started" % phase_index)

	# 1. Apply random glitches
	trigger_random_glitches(probability, stagger_delay)

	# 2. Let spawners that are "armed" evaluate their spawn chance
	var all_spawners = get_tree().get_nodes_in_group("phase_spawners")
	for s in all_spawners:
		if s.has_method("attempt_phase_spawn"):
			s.attempt_phase_spawn()

func trigger_random_glitches(probability: float, stagger_delay := 0.15) -> void:
	var glitchables = get_tree().get_nodes_in_group("glitchy")
	glitchables.shuffle()


func anim_loop():
	# Forward transitions
	world.play("evening")
	sun.play("evening")
	await world.animation_finished

	world.play("night")
	sun.play("night")
	await world.animation_finished

	# Backward transitions (start from full state)
	world.seek(world.current_animation_length, true)
	sun.seek(sun.current_animation_length, true)

	world.play_backwards("night")
	sun.play_backwards("night")
	await world.animation_finished

	world.seek(world.current_animation_length, true)
	sun.seek(sun.current_animation_length, true)

	world.play_backwards("evening")
	sun.play_backwards("evening")
	await world.animation_finished

	await get_tree().create_timer(1.0).timeout
	anim_loop()
