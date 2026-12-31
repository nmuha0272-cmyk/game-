extends StaticBody3D
## The team's car parked outside the gate. When the real car model is there
## (see real_car.gd) it replaces the boxes; opening_dialogue.gd swings the
## TrunkLid node, and the real lid hangs on it.


func _ready() -> void:
	_lights()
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
	real.set_taillights(true)
	if real.lid:
		hinge.global_position = real.lid.global_position
		real.lid.reparent(hinge)


## They left the engine off and the lights on: they shine at the gate, but not as far as the house behind it.
func _lights() -> void:
	for x: float in [-0.66, 0.66]:
		var beam := SpotLight3D.new()
		beam.position = Vector3(x, 0.72, -2.75)
		beam.rotation = Vector3(0.012, -0.03 * x, 0)
		beam.spot_range = 17.0
		beam.spot_angle = 25.0
		beam.spot_attenuation = 0.75
		beam.light_energy = 7.0
		beam.light_color = Color(1.0, 0.90, 0.76)
		beam.light_volumetric_fog_energy = 0.5
		beam.shadow_enabled = x > 0.0
		beam.distance_fade_enabled = true
		beam.distance_fade_begin = 55.0
		add_child(beam)
		var tail := OmniLight3D.new()
		tail.position = Vector3(x, 0.85, 2.95)
		tail.light_color = Color(1.0, 0.06, 0.03)
		tail.light_energy = 0.55
		tail.omni_range = 3.6
		tail.light_volumetric_fog_energy = 1.3
		add_child(tail)
