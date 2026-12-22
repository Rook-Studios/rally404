extends Area3D

@export var wind_direction := Vector3.LEFT   # Direction of the wind
@export var wind_strength := 300.0           # Force applied per frame
@export var threshold := 2.0                # if you want to make it stronger after a certain lap
@export var affects_only_player := true      # Optional: restrict to player

var active := false
@export var car: RigidBody3D
func _ready():
	connect("body_entered", Callable(self, "_on_body_entered"))
	connect("body_exited", Callable(self, "_on_body_exited"))

func _on_body_entered(body):
	if body.is_in_group("player"):
		active = true
		print("wind entered")
		body.start_wimdy()
		if mm:
			mm.play_sfx("wind")

func _on_body_exited(body):
	if body.is_in_group("player"):
		active = false
		print("wind exited")
		body.stop_wimdy()
		if mm:
			mm.stop_sfx("wind")

func _physics_process(delta):
	if active:
		if Global.lap_count < threshold:
			car.apply_central_force(wind_direction.normalized() * wind_strength)
		else:
			car.apply_central_force(wind_direction.normalized() * wind_strength * .9)
