class_name OldCar
extends StaticBody3D
## A long old sedan somebody left by the station's road years ago. One tail light still
## tries to come on. Built here from simple shapes (front at -Z).

const BODY: Array[Vector2] = [Vector2(-2.62, 0.42), Vector2(-2.66, 0.72), Vector2(-2.55, 0.9), Vector2(-1.05, 0.99),
		Vector2(0.95, 1.0), Vector2(2.45, 0.93), Vector2(2.62, 0.8), Vector2(2.58, 0.42)]
const CABIN: Array[Vector2] = [Vector2(-1.05, 0.98), Vector2(-0.38, 1.42), Vector2(0.98, 1.42), Vector2(1.75, 0.98)]

var _dying: StandardMaterial3D
var _glow := OmniLight3D.new()


func _ready() -> void:
	var paint := ComputerRoom._surface("rusty_metal", 0.7, Color(0.32, 0.36, 0.34))
	paint.roughness = 0.6
	var chrome := ComputerRoom._paint(Color(0.32, 0.3, 0.28), 0.45, 0.9)
	var glass := ComputerRoom._paint(Color(0.02, 0.024, 0.026), 0.25, 0.3)
	var rubber := ComputerRoom._paint(Color(0.02, 0.02, 0.02), 0.95)
	var lens := ComputerRoom._paint(Color(0.12, 0.01, 0.01), 0.3)
	_dying = ComputerRoom._paint(Color(0.3, 0.02, 0.01), 0.3)
	_dying.emission_enabled = true
	_dying.emission = Color(1, 0.05, 0.02)
	_side_shape(BODY, paint)
	_side_shape(CABIN, glass)
	_box(Vector3(0, 1.44, 0.3), Vector3(1.34, 0.05, 1.42), paint)
	for x: float in [-0.7, 0.7]:
		_box(Vector3(x, 1.2, 1.36), Vector3(0.05, 0.62, 0.09), paint, Vector3(-1.05, 0, 0))
		_box(Vector3(x * 1.04, 1.2, -0.7), Vector3(0.05, 0.62, 0.06), paint, Vector3(0.98, 0, 0))
		_box(Vector3(x * 1.04, 1.2, 0.3), Vector3(0.05, 0.46, 0.06), paint)
	for z: float in [-2.72, 2.68]:
		_box(Vector3(0, 0.55, z), Vector3(1.88, 0.13, 0.1), chrome)
	for side: float in [-1.0, 1.0]:
		for z: float in [-1.65, 1.55]:
			_tube(Vector3(side * 0.79, 0.31, z), 0.33, 0.22, rubber, Vector3(0, 0, PI / 2))
			_tube(Vector3(side * 0.91, 0.31, z), 0.19, 0.02, chrome, Vector3(0, 0, PI / 2))
		for q in 2:
			_tube(Vector3(side * (0.56 + 0.17 * q), 0.76, 2.615), 0.068, 0.03, _dying if side > 0.0 and q == 0 else lens, Vector3(PI / 2, 0, 0))
		_tube(Vector3(side * 0.62, 0.72, -2.64), 0.1, 0.04, chrome, Vector3(PI / 2, 0, 0))
	_glow.position = Vector3(0.56, 0.78, 2.85)
	_glow.light_color = Color(1, 0.06, 0.03)
	_glow.omni_range = 3.0
	add_child(_glow)
	var shape := CollisionShape3D.new()
	var block := BoxShape3D.new()
	block.size = Vector3(1.9, 1.45, 5.3)
	shape.shape = block
	shape.position.y = 0.73
	add_child(shape)


func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var on := 1.0 if sin(t * 0.9) > 0.55 and sin(t * 23.0) + sin(t * 37.0) > -0.4 else 0.0
	_dying.emission_energy_multiplier = on * 2.2
	_glow.light_energy = on * 0.5


func _show(mesh: Mesh, at: Vector3, look: Material, turn := Vector3.ZERO) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = look
	node.position = at
	node.rotation = turn
	add_child(node)


func _box(at: Vector3, size: Vector3, look: Material, turn := Vector3.ZERO) -> void:
	var shape := BoxMesh.new()
	shape.size = size
	_show(shape, at, look, turn)


func _tube(at: Vector3, radius: float, long: float, look: Material, turn: Vector3) -> void:
	var shape := CylinderMesh.new()
	shape.top_radius = radius
	shape.bottom_radius = radius
	shape.height = long
	shape.radial_segments = 20
	shape.rings = 1
	_show(shape, at, look, turn)


## The car's outline from the side (z, height), pulled across its width.
func _side_shape(outline: Array[Vector2], look: Material) -> void:
	var left: Array[Vector3] = []
	var right: Array[Vector3] = []
	for p in outline:
		var half := 0.93 - (0.07 if p.y < 0.5 or p.y > 0.97 else 0.0)
		if outline == CABIN:
			half = lerpf(0.8, 0.66, clampf((p.y - 0.98) / 0.44, 0.0, 1.0))
		left.append(Vector3(-half, p.y, p.x))
		right.append(Vector3(half, p.y, p.x))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := outline.size()
	for i in count:
		var j := (i + 1) % count
		for v: Vector3 in [left[i], left[j], right[j], left[i], right[j], right[i]]:
			tool.add_vertex(v)
	for i in range(1, count - 1):
		for v: Vector3 in [left[0], left[i + 1], left[i], right[0], right[i], right[i + 1]]:
			tool.add_vertex(v)
	tool.generate_normals()
	var both := look.duplicate() as StandardMaterial3D
	both.cull_mode = BaseMaterial3D.CULL_DISABLED
	_show(tool.commit(), Vector3.ZERO, both)
