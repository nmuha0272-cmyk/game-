extends "res://scripts/monsters/monster_visuals.gd"
## Only the part of the monster's visuals that the one who gets hit sees: claw marks and a red flash.
## (The body is moved by enemy_model.gd.)


func _ready() -> void:
	pass


func _process(_delta: float) -> void:
	pass


func play_jump_scare() -> void:
	play_claws()
