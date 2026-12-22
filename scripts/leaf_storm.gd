extends Area3D

@export var p1: GPUParticles3D
@export var p2: GPUParticles3D
@export_range(0.0, 1.0) var high_emission: float = 1.0
@export_range(0.0, 1.0) var low_emission: float = 0.33
@export var sound: AudioStreamPlayer3D

@export var fog_enabled: bool = true
@export var fog_strength: float = 0.5

func _ready():
	if not p1.emitting:
		p1.emitting = true
		p2.emitting = true
	p1.amount_ratio = low_emission
	p2.amount_ratio = low_emission
	connect("body_entered", _on_body_entered)
	connect("body_exited", _on_body_exited)

func _on_body_entered(body):
	if body.is_in_group("player"):
		print("leaf storm entered")
		sound.play()
		create_tween().tween_property(p1, "amount_ratio", high_emission, 0.5)
		create_tween().tween_property(p2, "amount_ratio", high_emission, 0.5)
		if body.ui and fog_enabled:
			body.ui.show_fog(true, fog_strength)

func _on_body_exited(body):
	if body.is_in_group("player"):
		print("leaf storm exited")
		sound.stop()
		create_tween().tween_property(p1, "amount_ratio", low_emission, 0.5)
		create_tween().tween_property(p2, "amount_ratio", low_emission, 0.5)
		if body.ui and fog_enabled:
			body.ui.show_fog(false)
