extends Node3D

@export var pivot: Node3D                      # Marker3D at carousel center (recommended)
@export var rotating_nodes: Array[Node3D] = [] # pole, arms, seats (NOT base/roof)

@export var speed_rad := 0.6
@export var axis_local := Vector3.UP           # carousel usually spins around Y

var _angle := 0.0
var _pivot_global: Vector3
var _offsets: Array[Vector3] = []
var _bases: Array[Basis] = []

func _ready() -> void:
	_pivot_global = (pivot.global_position if pivot else global_position)

	_offsets.clear()
	_bases.clear()
	for n in rotating_nodes:
		_offsets.append(n
		.global_position - _pivot_global)
		_bases.append(n.global_transform.basis)

func _process(delta: float) -> void:
	_angle += speed_rad * delta

	var axis_global := (global_transform.basis * axis_local).normalized()
	var q := Quaternion(axis_global, _angle)

	for i in range(rotating_nodes.size()):
		var n := rotating_nodes[i]
		var t := n.global_transform
		t.origin = _pivot_global + (q * _offsets[i])
		t.basis = Basis(q) * _bases[i]  # rotate with the carousel
		n.global_transform = t
