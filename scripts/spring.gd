extends Node3D

@onready var area: Area3D = $Area3D
@onready var col = $mesh/StaticBody3D/CollisionShape3D
@export var jump_strength: float = 12.0
@export var add_instead_of_set: bool = false
@export var cooldown: float = 0.15

@export var threshold := 0

var _cooling_down := false
var spawned:= false

func _ready() -> void:
	# Make it robust even if you didn't connect in the editor.
	if not area.body_entered.is_connected(_on_area_body_entered):
		area.body_entered.connect(_on_area_body_entered)

	# Safety: make sure the Area is actually monitoring bodies.
	area.monitoring = true
	area.monitorable = true
	
	if col:
		col.disabled = true
	hide()
	spawned = false

func _on_area_body_entered(body: Node3D) -> void:
	if _cooling_down:
		return
	if not body.is_in_group("player"):
		return

	_cooling_down = true
	_apply_launch(body)

	# Optional: small cooldown to avoid repeated triggers while overlapping
	await get_tree().create_timer(cooldown).timeout
	_cooling_down = false

func _apply_launch(body: Node3D) -> void:
	# Godot uses +Y as "up".
	var up_speed = jump_strength if Global.lap_count >= threshold else 0
	
	if spawned:
		mm.play_sfx("boing")
		
	# 1) CharacterBody3D player (common)
	if body is CharacterBody3D:
		var cb := body as CharacterBody3D
		if add_instead_of_set:
			cb.velocity.y += up_speed
		else:
			cb.velocity.y = max(cb.velocity.y, up_speed) # don't cancel existing upward motion
		return

	# 2) RigidBody3D player (physics object)
	if body is RigidBody3D:
		var rb := body as RigidBody3D
		if add_instead_of_set:
			rb.linear_velocity.y += up_speed
		else:
			rb.linear_velocity.y = max(rb.linear_velocity.y, up_speed)
		return

	# 3) Custom player script with a `velocity` property
	# (works for Node3D/Kinematic-style scripts)
	if "velocity" in body:
		var v: Vector3 = body.get("velocity")
		if add_instead_of_set:
			v.y += up_speed
		else:
			v.y = max(v.y, up_speed)
		body.set("velocity", v)
		return

	# If we got here, we didn't recognize how to launch this body.
	push_warning("Spring hit '%s' but couldn't apply velocity (no supported API)." % body.name)


func _physics_process(delta):
	if Global.lap_count == threshold:
		spawn()

func spawn():
	if col:
		col.disabled = false
	show()
	spawned = true
