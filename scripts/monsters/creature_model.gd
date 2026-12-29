extends Node3D
## Just the look of Chapter 1's monster, standing still (the face at the
## window): the Creep, or the old Long Man if the Creep's files aren't here.

const OLD_MODEL := preload("res://assets/models/characters/long_man.glb")


func _ready() -> void:
	if CreepRig.is_available():
		add_child(CreepRig.new())
	else:
		var old := OLD_MODEL.instantiate() as Node3D
		old.scale = Vector3.ONE * 2.8
		old.position.y = -0.25
		add_child(old)
