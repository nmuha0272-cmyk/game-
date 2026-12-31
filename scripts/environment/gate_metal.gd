extends Node3D
## The rusty wire and thick frame of the front gate. It's a child of the gate, so it goes up with it.
## When the parts aren't there the gate keeps its plain wire.


func _ready() -> void:
	for half in 2:
		if BuildingParts.mesh(self, Vector3(0, 0.72 + half * 1.25, 0.0), 3.0, 1.25, false, ["B", "C"][half]) == null:
			return
	(get_node("../Mesh") as Node3D).visible = false
	var kit := ShapeKit.new()
	var rust := BuildingParts.rust(Color(0.29, 0.25, 0.235), true)
	for x: float in [-1.5, 1.5]:
		kit.bar(Vector3(x, 0.08, 0), Vector3(x, 2.66, 0), 0.048, rust)
		for y: float in [0.45, 2.2]:  # the hinges
			kit.box(Vector3(x, y, 0), Vector3(0.15, 0.16, 0.13), rust)
	# the bars across are bent in the middle, where somebody drove into them
	for bar: Array in [[0.10, 0.0, 0.05], [1.42, -0.05, 0.13], [2.64, -0.07, 0.03]]:
		var from := Vector3(-1.5, bar[0], 0)
		for i in 8:
			var t := (i + 1) / 8.0
			var dent := pow(sin(t * PI), 2.0)
			var to := Vector3(-1.5 + 3.0 * t, bar[0] + bar[1] * dent, -bar[2] * dent)
			kit.bar(from, to, 0.042, rust)
			from = to
	# the plate along the bottom: one half is bent, the other came off at one end
	kit.box(Vector3(-0.76, 0.30, 0.05), Vector3(1.44, 0.36, 0.012), rust, Vector3(0.05, 0.05, 0))
	kit.box(Vector3(0.76, 0.33, 0.09), Vector3(1.40, 0.34, 0.012), rust, Vector3(-0.16, -0.09, 0.13))
	kit.finish(self)
