extends BaseButton
# Works for Button, TextureButton, etc.

@export var focus_scale: float = 1.2
@export var tween_time: float = 0.08

# Outline tuning
@export var outline_width: int = 12
@export var outline_color: Color = Color(0, 0, 0, 0.9) # white-ish
@export var outline_padding: int = 3          # how far outside the button

var _base_scale: Vector2
var _tween: Tween
var _outline: Panel

func _ready() -> void:
	_base_scale = scale

	_update_pivot_to_center()
	resized.connect(_update_pivot_to_center)
	call_deferred("_update_pivot_to_center")

	_setup_outline()

	mouse_entered.connect(_apply_focus_on)
	mouse_exited.connect(_apply_focus_off)
	focus_entered.connect(_apply_focus_on)
	focus_exited.connect(_apply_focus_off)

func _update_pivot_to_center() -> void:
	pivot_offset = size * 0.5
	_update_outline_rect()

func _setup_outline() -> void:
	_outline = Panel.new()
	_outline.name = "_FocusOutline"
	_outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_outline.visible = false

	# Put it behind the button content but inside the button node.
	# If your theme draws the button background on the button itself, this still works as an outer border.
	add_child(_outline)
	move_child(_outline, 0)

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0) # transparent fill
	sb.border_width_left = outline_width
	sb.border_width_top = outline_width
	sb.border_width_right = outline_width
	sb.border_width_bottom = outline_width
	sb.border_color = outline_color
	sb.corner_radius_top_left = 8
	sb.corner_radius_top_right = 8
	sb.corner_radius_bottom_left = 8
	sb.corner_radius_bottom_right = 8

	_outline.add_theme_stylebox_override("panel", sb)
	_update_outline_rect()

func _update_outline_rect() -> void:
	if not is_instance_valid(_outline):
		return
	# Slightly larger than the button, centered
	_outline.position = Vector2(-outline_padding, -outline_padding)
	_outline.size = size + Vector2(outline_padding, outline_padding) * 2

func _apply_focus_on() -> void:
	_show_outline(true)
	_scale_to(_base_scale * focus_scale)

func _apply_focus_off() -> void:
	_show_outline(false)
	_scale_to(_base_scale)

func _show_outline(v: bool) -> void:
	if is_instance_valid(_outline):
		_outline.visible = v

func _scale_to(target: Vector2) -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.set_trans(Tween.TRANS_SINE)
	_tween.set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "scale", target, tween_time)
