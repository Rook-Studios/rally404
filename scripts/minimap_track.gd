extends Node3D

@onready var tutorial = $tutorial
@onready var forest = $forest
@onready var mountain = $mountain
@onready var carnival = $carnival

func _physics_process(delta):
	if Global.current_level != 1:
		tutorial.hide()
	if Global.current_level != 2:
		forest.hide()
	if Global.current_level != 3:
		mountain.hide()
	if Global.current_level != 4:
		carnival.hide()
