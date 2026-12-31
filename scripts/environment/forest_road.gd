class_name ForestRoad
extends Node3D
## An old road through a thick pine forest that never ends. It bends slowly to the left, so
## you never see far: the pieces lie on one huge circle that turns past the car, and go back
## to the front of the line. Giant pines stand right beside it, a wall of smaller ones behind
## them, and the forest floor and its grass are growing back over the edges of the road.

const PIECE := 20.0
const PIECES := 11
const BEHIND := 70.0  # how far behind the car a piece goes before it moves to the front
const MIDDLE := 0.9   # the middle of the road
const HALF := 3.75    # half as wide as the road
const BEND := 125.0   # how big the circle is (meters from its middle to the road)
const CREEP := [2.0, 1.2]  # how far the forest reaches onto the road: left, right

var _pieces: Array[Node3D] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 22
	position.x = MIDDLE - BEND  # (the middle of the circle)
	var bark := LeafyTrees.bark()
	var needles := _needles()
	var giants: Array[Mesh] = []
	var pines: Array[Mesh] = []
	for kind in 3:
		giants.append(_pine(kind + 40, needles, bark, true))
	for kind in 5:
		pines.append(_pine(kind + 60, needles, bark, false))
	var bushes := LeafyTrees.bushes(3)
	var grass := _grass(26, 1.0)
	var low := _grass(18, 0.42)
	var road := _look("forest_road", 0.0, true)
	var floor_look := _look("forest_floor", 0.75, false)
	floor_look.albedo_color = Color(0.34, 0.40, 0.28)
	floor_look.roughness = 0.9
	floor_look.metallic_specular = 0.15
	for i in PIECES:
		var piece := Node3D.new()
		piece.rotation.y = (i * PIECE - BEHIND) / BEND
		add_child(piece)
		_pieces.append(piece)
		_ground(piece, road, floor_look)
		_scatter(piece, giants, 3, 5.3, 8.5, 0.85, 1.25, true)
		_scatter(piece, pines, 15, 8.8, 14.0, 0.7, 1.15, true)
		_scatter(piece, pines, 20, 13.0, 34.0, 0.9, 1.4, false)
		_scatter(piece, bushes, 2, 6.0, 10.0, 0.35, 0.6, false)
		_scatter(piece, [grass] as Array[Mesh], 150, 4.1, 7.5, 0.4, 1.0, false)
		_scatter(piece, [grass] as Array[Mesh], 60, 7.5, 14.0, 0.8, 1.4, false)
		_scatter(piece, [low] as Array[Mesh], 330, HALF + 1.0, 0.0, 0.5, 1.2, false)


func move(meters: float) -> void:
	for piece in _pieces:
		piece.rotation.y -= meters / BEND
		if piece.rotation.y < -BEHIND / BEND:
			piece.rotation.y += PIECE * PIECES / BEND


## Where something beside a straight road (x to the side, z along it) belongs on this one.
static func on_road(at: Vector3) -> Transform3D:
	var bent := _bend(at)
	return Transform3D(Basis(Vector3.UP, -at.z / BEND), bent + Vector3(MIDDLE - BEND, 0, 0))


static func _bend(at: Vector3) -> Vector3:
	var turn := -at.z / BEND
	var far := BEND + at.x - MIDDLE
	return Vector3(far * cos(turn), at.y, -far * sin(turn))


func _look(picture: String, rough: float, has_rough: bool) -> StandardMaterial3D:
	var look := StandardMaterial3D.new()
	look.albedo_texture = load("res://assets/textures/%s.png" % picture)
	look.normal_enabled = true
	look.normal_texture = load("res://assets/textures/%s_normal.png" % picture)
	look.roughness = rough
	if has_rough:
		look.roughness = 1.0
		look.roughness_texture = load("res://assets/textures/%s_rough.png" % picture)
	look.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return look


## The road and the bumpy ground beside it. The ground is the same height at both ends
## of a piece, so they fit together.
func _ground(piece: Node3D, road: Material, floor_look: Material) -> void:
	piece.add_child(_ribbon(-HALF, HALF, 0.0, Vector2(2.0, 5.0), road))
	for side in 2:
		var look := ShaderMaterial.new()
		look.shader = preload("res://assets/shaders/road_edge.gdshader")
		look.set_shader_parameter("dirt", floor_look.albedo_texture)
		look.set_shader_parameter("dirt_n", floor_look.normal_texture)
		look.set_shader_parameter("noise", preload("res://assets/textures/grime_noise.png"))
		look.set_shader_parameter("side", 0.23 + side * 0.41)
		var way := -1.0 if side == 0 else 1.0
		piece.add_child(_ribbon(way * (HALF + 0.05), way * (HALF - CREEP[side]), 0.012, Vector2(1.0, 1.0), look))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var across := [0.0, 0.5, 1.2, 2.5, 5.0, 9.0, 16.0, 26.0, 42.0]
	for side: float in [-1.0, 1.0]:
		for a in across.size() - 1:
			for b in 10:
				var corners: Array[Vector3] = []
				for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					var x: float = across[a + c.x]
					var z := -PIECE * (b + c.y) / 10.0
					corners.append(Vector3(MIDDLE + side * (HALF + x), _height(x, z, side), z))
				var order := [0, 1, 2, 0, 2, 3] if side < 0.0 else [0, 2, 1, 0, 3, 2]
				for i: int in order:
					tool.set_uv(Vector2(corners[i].x, corners[i].z) / 2.5)
					tool.add_vertex(_bend(corners[i]))
	tool.generate_normals()
	tool.generate_tangents()
	var ground := MeshInstance3D.new()
	ground.mesh = tool.commit()
	ground.material_override = floor_look
	piece.add_child(ground)


## A strip along the road, from `a` to `b` meters beside its middle.
func _ribbon(a: float, b: float, high: float, times: Vector2, look: Material) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 10:
		var order := [Vector2(0, k), Vector2(1, k), Vector2(1, k + 1), Vector2(0, k), Vector2(1, k + 1), Vector2(0, k + 1)]
		if a > b:
			order.reverse()
		for c: Vector2 in order:
			var flat := Vector3(MIDDLE + lerpf(a, b, c.x), high, -PIECE * c.y / 10.0)
			tool.set_normal(Vector3.UP)
			tool.set_uv(Vector2(c.x, c.y / 10.0) * times)
			tool.set_uv2(Vector2(flat.x, flat.z) / 2.5)
			tool.add_vertex(_bend(flat))
	tool.generate_tangents()
	var strip := MeshInstance3D.new()
	strip.mesh = tool.commit()
	strip.material_override = look
	return strip


func _height(out: float, z: float, side: float) -> float:
	var t := z / PIECE * TAU
	var ditch := -0.22 * exp(-pow((out - 1.2) / 0.8, 2.0))
	return ditch + smoothstep(1.5, 26.0, out) * 1.5 + minf(out, 4.0) * 0.05 * (sin(t * 2.0 + side) + sin(t * 3.0 + out)) - 0.012


## Puts copies of these down on both sides, between `from` and `to` meters from the middle.
## With `to` at 0 they creep onto the road instead, fewer the further they get.
func _scatter(piece: Node3D, meshes: Array[Mesh], each_side: int, from: float, to: float, small: float, big: float, shadows: bool) -> void:
	var places: Array = []
	for m in meshes:
		places.append([])
	for side: float in [-1.0, 1.0]:
		for i in each_side:
			var out := lerpf(from, to, _rng.randf())
			if to == 0.0:
				out = from - pow(_rng.randf(), 1.7) * (0.9 + float(CREEP[0 if side < 0.0 else 1]))
			var z := -PIECE * (i + _rng.randf()) / each_side
			var turned := Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.RIGHT, _rng.randf_range(-0.05, 0.05))
			var at := Vector3(MIDDLE + side * out, (_height(out - HALF, z, side) - 0.05) if out > HALF else 0.0, z)
			places[_rng.randi() % meshes.size()].append(Transform3D(turned.scaled(Vector3.ONE * _rng.randf_range(small, big)), _bend(at)))
	for m in meshes.size():
		if places[m].is_empty():
			continue
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = meshes[m]
		many.instance_count = places[m].size()
		for i in places[m].size():
			many.set_instance_transform(i, places[m][i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.extra_cull_margin = 2.0
		if not shadows:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.add_child(node)


## A tuft of long wet grass, bent over by the rain.
func _grass(blades := 26, high := 1.0) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in blades:
		var root := Vector3(_rng.randfn(0.0, 0.14), 0.0, _rng.randfn(0.0, 0.14))
		var way := Vector3.RIGHT.rotated(Vector3.UP, _rng.randf() * TAU)
		var tall := _rng.randf_range(0.25, 0.6) * high
		var wide := way.cross(Vector3.UP) * 0.009
		var middle := root + Vector3.UP * tall * 0.6 + way * tall * 0.15
		var tip := root + Vector3.UP * tall * 0.85 + way * tall * 0.55
		for corner: Vector3 in [root - wide, root + wide, middle + wide, root - wide, middle + wide, middle - wide, middle - wide, middle + wide, tip]:
			tool.set_normal((Vector3.UP + way * 0.4).normalized())
			tool.add_vertex(corner)
	var mesh := tool.commit()
	var look := StandardMaterial3D.new()
	look.metallic_specular = 0.2
	look.albedo_color = Color(0.06, 0.095, 0.035)
	look.roughness = 0.5
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, look)
	return mesh


func _needles() -> Material:
	var needles := StandardMaterial3D.new()
	needles.albedo_texture = preload("res://assets/textures/gate/pine.png")
	needles.albedo_color = Color(0.85, 0.92, 0.85)
	needles.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	needles.alpha_scissor_threshold = 0.3
	needles.cull_mode = BaseMaterial3D.CULL_DISABLED
	needles.roughness = 0.6
	needles.backlight_enabled = true
	needles.backlight = Color(0.10, 0.14, 0.10)
	return needles


## A pine for this forest. A giant is a thick old trunk with its roots showing and no
## branches lower than you can reach; the others are thick with branches down to the ground.
func _pine(number: int, needles: Material, bark: Material, giant: bool) -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	var tall := rng.randf_range(24.0, 30.0) if giant else rng.randf_range(11.0, 19.0)
	var thick := rng.randf_range(0.34, 0.50) if giant else rng.randf_range(0.14, 0.24)
	var lean := Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.5, 0.5))
	var middle := func(k: float) -> Vector3: return Vector3(0, tall * k - 0.1, 0) + lean * k * k
	var wood := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	if giant:
		LeafyTrees._limb(wood, middle, thick, 0.05, 28, 12, tall)
		for i in 5:  # roots
			var way := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 5.0 + rng.randf() * 0.7)
			LeafyTrees._limb(wood, func(k: float) -> Vector3: return way * (thick * 0.7 + k * thick * 1.9) + Vector3.UP * (0.62 * pow(maxf(0.0, 1.0 - k), 2.2) - 0.1), thick * 0.42, 0.05, 5, 7, 1.0)
	else:
		LeafyTrees._limb(wood, middle, thick, 0.03, 7, 7, tall)
	var green := SurfaceTool.new()
	green.begin(Mesh.PRIMITIVE_TRIANGLES)
	var first := 0.27 if giant else 0.05
	var rings := int(tall * (1.7 if giant else 2.5))
	for i in rings:
		var k := first + (1.0 - first) * float(i) / rings
		var from: Vector3 = middle.call(k)
		var long := pow(1.0 - k, 0.75) * tall * (0.17 if giant else 0.21) * rng.randf_range(0.7, 1.2) + 0.5
		for b in 7:
			if rng.randf() < (0.12 if k > 0.3 else 0.3):
				continue
			var out := Vector3.RIGHT.rotated(Vector3.UP, b * TAU / 7.0 + i * 1.7 + rng.randf() * 0.6)
			var reach := long * rng.randf_range(0.75, 1.15)
			var tip := from + (out + Vector3.UP * lerpf(-0.5, 0.35, k)).normalized() * reach + Vector3.DOWN * reach * 0.14
			var side := out.cross(Vector3.UP).rotated(out, rng.randf_range(-0.7, 0.7)) * reach * 0.33
			var corners := [from - side, from + side, tip + side, tip - side]
			var uvs := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
			for q: int in [0, 1, 2, 0, 2, 3]:
				green.set_normal((out + Vector3.UP * 0.8).normalized())
				green.set_uv(uvs[q])
				green.add_vertex(corners[q])
	var mesh := wood.commit()
	mesh.surface_set_material(0, bark)
	green.commit(mesh)
	mesh.surface_set_material(1, needles)
	return mesh
