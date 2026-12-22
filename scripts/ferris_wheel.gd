extends Node3D

@export var wheel_visual: Node3D              # assign fw_main
@export var seats: Array[Node3D] = []         # assign fw_seats.001 ... fw_seats.006
@export var wheel_speed_rad: float = 0.25

# Axis in *this node's local space*. Commonly RIGHT (X) or FORWARD (Z).
@export var spin_axis_local: Vector3 = Vector3.FORWARD

# Optional: if your wheel center isn't exactly at cc-ferris-wheel's origin,
# add a Marker3D at the wheel center and assign it here.
@export var pivot_node: Node3D

var _angle := 0.0
var _pivot_global: Vector3
var _seat_offsets_global: Array[Vector3] = []
var _seat_upright_bases: Array[Basis] = []

func _ready() -> void:
	_pivot_global = (pivot_node.global_position if pivot_node else global_position)

	_seat_offsets_global.clear()
	_seat_upright_bases.clear()

	for s in seats:
		print(s.name, " offset=", (s.global_position - _pivot_global))
		_seat_offsets_global.append(s.global_position - _pivot_global)
		# Cache each seat's *current* orientation as the "upright" orientation
		_seat_upright_bases.append(s.global_transform.basis)

func _process(delta: float) -> void:
	var step := wheel_speed_rad * delta
	_angle += step

	# 1) Rotate the wheel visual
	wheel_visual.rotate(spin_axis_local, step)

	# 2) Orbit each seat around pivot, but keep its basis fixed (upright)
	var axis_global := (global_transform.basis * spin_axis_local).normalized()
	var q := Quaternion(axis_global, _angle)

	for i in range(seats.size()):
		var s := seats[i]
		var new_offset := q * _seat_offsets_global[i]

		var t := s.global_transform
		t.origin = _pivot_global + new_offset
		t.basis = _seat_upright_bases[i] # keep upright (no rotation)
		s.global_transform = t
