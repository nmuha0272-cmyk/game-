extends StaticBody3D
## The team's car parked outside the gate. When the real car model is there
## (see real_car.gd) it replaces the boxes; opening_dialogue.gd swings the
## TrunkLid node, and the real lid hangs on it.


func _ready() -> void:
	var real := RealCar.make()
	if real == null:
		return
	for child in get_children():
		if child is MeshInstance3D and not child.name.begins_with("TrunkPistol"):
			child.visible = false
	var hinge := $TrunkLid as Node3D
	for box in hinge.get_children():
		(box as Node3D).visible = false
	add_child(real)
	if real.lid:
		hinge.global_position = real.lid.global_position
		real.lid.reparent(hinge)
