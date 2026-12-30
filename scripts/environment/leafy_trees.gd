class_name LeafyTrees
extends RefCounted
## Tall wet forest trees: bark wrapped around a bent trunk, and a crown made of many
## copies of one leafy branch picture. The pictures aren't in the public project
## (see .gitignore): ready_to_use() says no then, and simple pines are used.

const FOLDER := "res://assets/textures/forest_dl/"


static var _bark: Material
static var _leaves: Material


static func ready_to_use() -> bool:
	if not ResourceLoader.exists(FOLDER + "bark.jpg") or not ResourceLoader.exists(FOLDER + "branch.png"):
		return false
	if _bark == null:
		var bark := StandardMaterial3D.new()
		bark.albedo_texture = load(FOLDER + "bark.jpg")
		bark.albedo_color = Color(0.72, 0.72, 0.75)
		bark.normal_enabled = true
		bark.normal_texture = load(FOLDER + "bark_normal.png")
		bark.normal_scale = 1.4
		bark.roughness = 0.4  # wet
		_bark = bark
		var leaves := ShaderMaterial.new()
		leaves.shader = preload("res://assets/shaders/leaves_wind.gdshader")
		leaves.set_shader_parameter("leaf", load(FOLDER + "branch.png"))
		_leaves = leaves
	return true


static func bark() -> Material:
	ready_to_use()
	return _bark


## wide: big old trees whose branches reach out over the road.
static func trees(kinds: int, wide := false) -> Array[Mesh]:
	var out: Array[Mesh] = []
	var rng := RandomNumberGenerator.new()
	for kind in kinds:
		rng.seed = (1999 if not wide else 7000) + kind
		out.append(_tree(rng, wide))
	return out


## Bushes and saplings: leafy branches growing straight out of the ground.
static func bushes(kinds: int) -> Array[Mesh]:
	var out: Array[Mesh] = []
	var rng := RandomNumberGenerator.new()
	for kind in kinds:
		rng.seed = 300 + kind
		var green := SurfaceTool.new()
		green.begin(Mesh.PRIMITIVE_TRIANGLES)
		for n in 16:
			var way := Vector3.UP * rng.randf_range(0.5, 1.4) + Vector3.RIGHT.rotated(Vector3.UP, n * 2.4)
			_branch(green, rng, Vector3(rng.randf_range(-0.4, 0.4), -0.1, rng.randf_range(-0.4, 0.4)), way, 0.75)
		var mesh := green.commit()
		mesh.surface_set_material(0, _leaves)
		out.append(mesh)
	return out


static func _tree(rng: RandomNumberGenerator, wide: bool) -> Mesh:
	var tall := rng.randf_range(9.0, 14.0)
	var thick := rng.randf_range(0.17, 0.32) * (1.35 if wide else 1.0)
	var bend := Vector3(rng.randf_range(-0.7, 0.7), 0.0, rng.randf_range(-0.7, 0.7))
	var middle := func(k: float) -> Vector3:
		return Vector3(0, tall * k, 0) + bend * (k * k + 0.12 * sin(k * 9.0))
	var wood := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	_limb(wood, middle, thick, thick * 0.25, 9, 10, tall)
	var green := SurfaceTool.new()
	green.begin(Mesh.PRIMITIVE_TRIANGLES)
	var boughs := rng.randi_range(9, 13)
	for b in boughs:
		var k := lerpf(0.28, 0.97, (b + rng.randf()) / boughs)
		var from: Vector3 = middle.call(k)
		var way := Vector3.RIGHT.rotated(Vector3.UP, b * 2.4 + rng.randf()) + Vector3.UP * rng.randf_range(0.15, 0.75)
		var long := rng.randf_range(1.6, 3.2) * (1.15 - 0.6 * k) * (1.7 if wide else 1.0)
		var tip := from + way.normalized() * long
		_limb(wood, func(q: float) -> Vector3: return from.lerp(tip, q) + Vector3.DOWN * 0.25 * q * q,
				thick * 0.3 * (1.2 - k), 0.015, 4, 5, long)
		for n in (13 if wide else 9):
			var at := from.lerp(tip, rng.randf_range(0.35, 1.05)) + Vector3.DOWN * 0.1
			_branch(green, rng, at, way)
	var mesh := wood.commit()
	mesh.surface_set_material(0, _bark)
	green.commit(mesh)
	mesh.surface_set_material(1, _leaves)
	return mesh


## A round limb along `middle` (0 - 1), with the bark repeating every meter or so.
static func _limb(tool: SurfaceTool, middle: Callable, r0: float, r1: float, rings: int, sides: int, long: float) -> void:
	var points: Array[PackedVector3Array] = []
	for i in rings + 1:
		var k := float(i) / rings
		var at: Vector3 = middle.call(k)
		var along: Vector3 = (middle.call(minf(k + 0.05, 1.05)) - middle.call(maxf(k - 0.05, 0.0))).normalized()
		var side := along.cross(Vector3(0.3, 0.1, 1.0)).normalized()
		var r := lerpf(r0, r1, k) * (1.0 + 0.5 * pow(1.0 - k, 14.0))  # wider at the roots
		var ring := PackedVector3Array()
		for s in sides + 1:
			ring.append(at + side.rotated(along, TAU * s / sides) * r)
		points.append(ring)
	var wrap := maxf(1.0, roundf(r0 * TAU / 0.8))
	for i in rings:
		for s in sides:
			var a := Vector2i(i, s)
			for corner: Vector2i in [a, a + Vector2i(1, 0), a + Vector2i(1, 1), a, a + Vector2i(1, 1), a + Vector2i(0, 1)]:
				var p := points[corner.x][corner.y]
				var c: Vector3 = middle.call(float(corner.x) / rings)
				tool.set_normal((p - c).normalized())
				tool.set_tangent(Plane(Vector3.UP.cross(p - c).normalized(), 1.0))
				tool.set_uv(Vector2(wrap * corner.y / sides, long * corner.x / rings / 0.9))
				tool.add_vertex(p)


## One copy of the leafy branch picture, growing outward and drooping a little.
static func _branch(tool: SurfaceTool, rng: RandomNumberGenerator, at: Vector3, way: Vector3, scale := 1.0) -> void:
	var size := rng.randf_range(1.1, 1.9) * scale
	var up := (way + Vector3(rng.randf_range(-0.9, 0.9), rng.randf_range(-0.7, 0.5), rng.randf_range(-0.9, 0.9))).normalized()
	var right := up.cross(Vector3(rng.randf_range(-1, 1), 0.4, rng.randf_range(-1, 1))).normalized() * size * 0.35
	var normal := (at * Vector3(1, 0, 1)).normalized() + Vector3.UP * 0.6
	var corners := [at - right, at + right, at + right + up * size, at - right + up * size]
	var uvs := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
	for i: int in [0, 1, 2, 0, 2, 3]:
		tool.set_normal(normal.normalized())
		tool.set_uv(uvs[i])
		tool.add_vertex(corners[i])
