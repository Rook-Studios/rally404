extends Area3D

@export var slowdown_factor: float = 0.2
@export var cooldown_duration: float = 3
@export var is_vertical: bool = false
@export var up_speed: float = 50

@onready var particles: GPUParticles3D = $burst if has_node("burst") else null
@onready var reset_timer: Timer = $cooldown if has_node("cooldown") else null
@onready var sprite: Sprite3D = $sprite_high if has_node("sprite_high") else null
@onready var anim: AnimationPlayer = $sprite_flat/AnimationPlayer if has_node("sprite_flat/AnimationPlayer") else null

var triggered := false

func _ready():
	connect("body_entered", _on_body_entered)
	connect("body_exited", _on_body_exited)

	if reset_timer:
		if not reset_timer.is_connected("timeout", Callable(self, "_on_reset_timeout")):
			reset_timer.connect("timeout", _on_reset_timeout)
		reset_timer.autostart = false
		reset_timer.one_shot = true
		reset_timer.stop()

	if particles:
		particles.emitting = false

	if sprite:
		sprite.visible = true
		
	if anim:
		anim.play("flicker")

func _on_body_entered(body):
	if triggered:
		return

	if not body.is_in_group("player"):
		return

	triggered = true

	# Gameplay effect
	if body.has_method("apply_external_speed_modifier"):
		body.apply_external_speed_modifier(slowdown_factor)

	if slowdown_factor >= 1.0:
		body.boost_sound.play()
		if not body.is_boosting:
			body.activate_drift_boost(+slowdown_factor)
			if body.cam:
				body.cam.current_boost_level = slowdown_factor
		else:
			body.boost_timer += 1.0
	
	if is_vertical and up_speed != 0.0 and body is RigidBody3D:
		var v = body.linear_velocity

		# Add a bit of upward speed. Optionally cancel downward velocity first for nicer feel.
		if v.y < 0.0:
			v.y = 0.0

		v.y += up_speed

		# Optional: cap the upward speed so repeated pads / frame quirks don't launch you
		var max_up := up_speed * 1.5
		v.y = min(v.y, max_up)

		body.linear_velocity = v
		body.sleeping = false

		# Keep your car script's custom 'velocity' var in sync (important for your setup)
		if body.get("velocity") != null:
			var vv: Vector3 = body.get("velocity")
			vv.y = v.y
			body.set("velocity", vv)

	# Visual response
	if particles:
		particles.emitting = true
		particles.lifetime = cooldown_duration + 0.5

	if sprite:
		sprite.visible = false

	if reset_timer:
		reset_timer.start(cooldown_duration)

func _on_body_exited(body):
	if body.is_in_group("player") and body.has_method("apply_external_speed_modifier"):
		body.apply_external_speed_modifier(1.0)

func _on_reset_timeout():
	# Fully reset the obstacle
	if particles:
		particles.emitting = false

	if sprite:
		sprite.visible = true

	triggered = false
