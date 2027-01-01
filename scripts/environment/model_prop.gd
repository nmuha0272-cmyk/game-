extends Node3D
## Furniture that uses a downloaded model when it's there. The model may not be
## in the public project (see .gitignore); then the simple shapes below stay.

@export var model := ""
## Degrees to turn the model.
@export var turn := 0.0
## True: without the model there is nothing here at all (no simple shapes, nothing to bump into).
@export var only_model := false


func _ready() -> void:
	if not ResourceLoader.exists(model):
		if only_model:
			queue_free()
		return
	for child in get_children():
		if child is MeshInstance3D:
			child.visible = false
	var real := (load(model) as PackedScene).instantiate() as Node3D
	real.rotation_degrees.y = turn
	add_child(real)
