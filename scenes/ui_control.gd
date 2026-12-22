extends HSlider
# Attach to VBoxContainer, Panel, any Control you want to scale.

@export var focus_scale: float = 1.06
@export var tween_time: float = 0.08

var _base_scale: Vector2
var _tween: Tween

func _ready() -> void:
	_base_scale = scale
	_update_pivot_to_center()
	resized.connect(_update_pivot_to_center)
	call_deferred("_update_pivot_to_center")

func _update_pivot_to_center() -> void:
	pivot_offset = size * 0.5

func set_highlighted(on: bool) -> void:
	_scale_to(_base_scale * focus_scale if on else _base_scale)

func _scale_to(target: Vector2) -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.set_trans(Tween.TRANS_SINE)
	_tween.set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "scale", target, tween_time)
