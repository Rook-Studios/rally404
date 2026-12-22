extends Control


@onready var fade_rect: ColorRect = $FadeRect
@onready var fade_anim: AnimationPlayer = $FadeRect/AnimationPlayer
@export var menu_scene: PackedScene
@export var tex1: Texture
@export var tex2: Texture
@onready var texture_rect: TextureRect = $TextureRect
@onready var anim: AnimationPlayer = $TextureRect/AnimationPlayer

func _ready() -> void:
	texture_rect.texture = tex1
	fade_anim.play("fade_2")
	await get_tree().create_timer(4.0).timeout
	fade_anim.play_backwards("fade")
	await fade_anim.animation_finished
	get_tree().change_scene_to_packed(menu_scene)

func _physics_process(delta: float) -> void:
	if Input.is_action_just_pressed("squawk"):
		if not anim.is_playing():
			anim.play("squawk")
			mm.play_sfx("bird")
