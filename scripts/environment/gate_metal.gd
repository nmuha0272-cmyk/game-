extends Node3D
## The rusty wire and thick frame of the front gate. It's a child of the gate, so it goes up with it.
## When the parts aren't there the gate keeps its plain wire.


func _ready() -> void:
	for half in 2:
		if BuildingParts.mesh(self, Vector3(0, 0.72 + half * 1.25, 0.0), 3.0, 1.25) == null:
			return
	(get_node("../Mesh") as Node3D).visible = false
	var kit := ShapeKit.new()
	var rust := BuildingParts.rust(Color(0.42, 0.39, 0.38), true)
	for x: float in [-1.5, 1.5]:
		kit.bar(Vector3(x, 0.08, 0), Vector3(x, 2.66, 0), 0.048, rust)
		for y: float in [0.45, 2.2]:  # the hinges
			kit.box(Vector3(x, y, 0), Vector3(0.15, 0.16, 0.13), rust)
	for y: float in [0.10, 1.42, 2.64]:
		kit.bar(Vector3(-1.5, y, 0), Vector3(1.5, y, 0), 0.042, rust)
	# a plate along the bottom, bent where somebody drove into it
	kit.box(Vector3(-0.76, 0.30, 0.05), Vector3(1.44, 0.36, 0.012), rust, Vector3(0.05, 0.05, 0))
	kit.box(Vector3(0.74, 0.29, 0.06), Vector3(1.44, 0.36, 0.012), rust, Vector3(-0.10, -0.06, 0.03))
	kit.finish(self)
