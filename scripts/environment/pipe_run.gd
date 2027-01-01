extends MeshInstance3D
## A pipe along a wall or ceiling. With the downloaded pipe pack there (it may not be in the
## public project, see .gitignore) the plain tube is replaced by real, rusty pieces: straight
## parts, a valve or a T-piece here and there, bends up into the ceiling and hangers.
## The pieces always come out the same, so every player sees the same pipes.

const PACK := "res://assets/models/pipes/metal_pipes.glb"
## How thick the pack's pipe is, and how long its pieces are (in meters, along Y from 0).
const RADIUS := 0.062
const LENGTHS := {"Pipe_01": 0.2, "Pipe_02": 0.4, "Pipe_03": 0.8, "Pipe_04": 1.6, "Valve": 0.2, "Tri_Pipe": 0.4}
const BEND := 0.2

## 1 = as rusty as in the pack, lower = blacker.
@export var shade := 1.0

static var _pieces := {}
static var _looks := {}

var _places := {}


func _ready() -> void:
	var tube := mesh as CylinderMesh
	if tube == null or DisplayServer.get_name() == "headless" or not ResourceLoader.exists(PACK):
		return
	if _pieces.is_empty():
		var pack := (load(PACK) as PackedScene).instantiate()
		for piece: MeshInstance3D in pack.find_children("*", "MeshInstance3D", true, false):
			_pieces[String(piece.name)] = piece.mesh
		pack.free()
	_lay(tube.height, tube.top_radius / RADIUS)
	_hangers(tube.height, tube.top_radius)
	for piece: String in _places:
		_build(piece)
	mesh = null
	material_override = null


## Places the pieces one after the other, then stretches them a tiny bit so they end exactly right.
func _lay(length: float, size: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(name))
	var up := global_basis.orthonormalized().inverse() * Vector3.UP
	var flat := absf(up.y) < 0.5  # (lies along the ceiling, not standing up)
	var turn := atan2(-up.z, up.x) if flat else rng.randf() * TAU
	var bends := flat and length > 2.5
	var from := -length * 0.5 + (BEND * size if bends else 0.0)
	var room := length - (2.0 * BEND * size if bends else 0.0)
	var row: Array[String] = []
	var used := 0.0
	var since := rng.randi_range(0, 2)
	while used < room - 0.1 * size:
		var left := (room - used) / size
		var piece := "Pipe_04" if left > 1.5 else "Pipe_03" if left > 0.7 else "Pipe_02" if left > 0.35 else "Pipe_01"
		if since >= 3 and left > 1.0:
			piece = "Valve" if rng.randf() < 0.45 else "Tri_Pipe"
			since = 0
		elif piece == "Pipe_04" and rng.randf() < 0.3:
			piece = "Pipe_03"
		since += 1
		row.append(piece)
		used += LENGTHS[piece] * size
	var stretch := room / used
	var y := from
	for piece in row:
		# A T-piece points up into the ceiling, a valve's wheel hangs down where you can reach it.
		var spin := turn if piece == "Tri_Pipe" and flat else turn + PI * 0.5 if piece == "Valve" and flat else rng.randf() * TAU
		_put(piece, Vector3(0, y, 0), Basis(Vector3.UP, spin) * Basis.from_scale(Vector3(size, size * stretch, size)))
		if piece == "Tri_Pipe" and flat:
			_put("Pipe_03", Vector3(0, y + 0.2 * size * stretch, 0) + up * 0.2 * size, _along(up) * Basis.from_scale(Vector3.ONE * size))
		y += LENGTHS[piece] * size * stretch
	if bends:
		for side: float in [1.0, -1.0]:
			var end := Vector3(0, side * (length * 0.5 - BEND * size), 0)
			var way := Basis(Vector3.UP, turn)
			if side < 0.0:
				way = Basis(way * Vector3.RIGHT, PI) * way
			_put("Angle_Pipe", end, way * Basis.from_scale(Vector3.ONE * size))
			_put("Pipe_03", Vector3(0, side * length * 0.5, 0) + up * BEND * size, _along(up) * Basis.from_scale(Vector3.ONE * size))


## Thin rods that hold the pipe up. (They go on into the ceiling, however high it is.)
func _hangers(length: float, radius: float) -> void:
	var up := global_basis.orthonormalized().inverse() * Vector3.UP
	if absf(up.y) > 0.5 or length < 2.5:
		return
	var rod := CylinderMesh.new()
	rod.top_radius = 0.008
	rod.bottom_radius = 0.008
	rod.height = 1.2
	rod.radial_segments = 6
	rod.rings = 0
	_pieces["Rod"] = rod
	var ring := CylinderMesh.new()
	ring.top_radius = 1.0
	ring.bottom_radius = 1.0
	ring.height = 0.035
	ring.radial_segments = 16
	ring.rings = 0
	_pieces["Ring"] = ring
	var count := maxi(int(length / 2.6), 1)
	for i in count:
		var at := Vector3(0, length * ((i + 0.5) / count - 0.5), 0)
		_put("Rod", at + up * 0.6, _along(up))
		_put("Ring", at, Basis.from_scale(Vector3(radius * 1.1, 1.0, radius * 1.1)))


func _along(up: Vector3) -> Basis:
	return Basis(Quaternion(Vector3.UP, up.normalized()))


func _put(piece: String, at: Vector3, way: Basis) -> void:
	if not _places.has(piece):
		_places[piece] = []
	_places[piece].append(Transform3D(way, at))


func _build(piece: String) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = _pieces[piece]
	many.instance_count = _places[piece].size()
	for i in many.instance_count:
		many.set_instance_transform(i, _places[piece][i])
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = many
	shown.material_override = _look(piece in ["Rod", "Ring"])
	shown.cast_shadow = cast_shadow
	add_child(shown)


## The pack's own look, or a blacker one.
func _look(iron: bool) -> Material:
	var key := "iron" if iron else str(shade)
	if not _looks.has(key):
		var look: StandardMaterial3D
		if iron:
			look = StandardMaterial3D.new()
			look.albedo_color = Color(0.10, 0.09, 0.085)
			look.metallic = 0.6
			look.roughness = 0.6
		else:
			look = (_pieces["Pipe_04"] as Mesh).surface_get_material(0).duplicate()
			look.albedo_color = Color(shade, shade, shade)
		_looks[key] = look
	return _looks[key]
