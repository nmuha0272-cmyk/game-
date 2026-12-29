class_name ForestRoad
extends Node3D
## A road through a thick forest that never ends: 20 meter pieces that slide past the car
## and go back to the front of the line. Big trees reach over the road, hundreds more stand
## behind them, with bushes, wet grass and fallen leaves in between.

const PIECE := 20.0
const PIECES := 11
const BEHIND := 70.0  # how far behind the car a piece goes before it moves to the front
const MIDDLE := 0.9   # the middle of the road
const HALF := 3.75    # half as wide as the road

var _pieces: Array[Node3D] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 22
	var old := LeafyTrees.trees(2, true)
	var tall := LeafyTrees.trees(5)
	var bushes := LeafyTrees.bushes(3)
	var grass := _grass()
	var road := _look("forest_road", 0.0, true)
	var floor_look := _look("forest_floor", 0.5, false)
	for i in PIECES:
		var piece := Node3D.new()
		piece.position.z = BEHIND - i * PIECE
		add_child(piece)
		_pieces.append(piece)
		_ground(piece, road, floor_look)
		_scatter(piece, old, 4, 5.6, 7.0, 0.95, 1.25, true)
		_scatter(piece, tall, 17, 6.6, 14.0, 0.8, 1.25, true)
		_scatter(piece, tall, 26, 14.0, 36.0, 0.9, 1.5, false)
		_scatter(piece, bushes, 13, 5.0, 8.0, 0.55, 1.0, false)
		_scatter(piece, bushes, 22, 8.0, 22.0, 0.8, 1.6, false)
		_scatter(piece, [grass] as Array[Mesh], 90, 4.1, 6.5, 0.6, 1.2, false)
		_scatter(piece, [grass] as Array[Mesh], 70, 6.5, 14.0, 0.8, 1.5, false)


func move(meters: float) -> void:
	for piece in _pieces:
		piece.position.z += meters
		if piece.position.z > BEHIND:
			piece.position.z -= PIECE * PIECES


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
	var strip := MeshInstance3D.new()
	var flat := PlaneMesh.new()
	flat.size = Vector2(HALF * 2.0, PIECE)
	strip.mesh = flat
	strip.position = Vector3(MIDDLE, 0.0, -PIECE * 0.5)
	var tiled := road.duplicate() as StandardMaterial3D
	tiled.uv1_scale = Vector3(2.0, PIECE / 3.75, 1.0)
	strip.material_override = tiled
	piece.add_child(strip)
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
					tool.add_vertex(corners[i])
	tool.generate_normals()
	tool.generate_tangents()
	var ground := MeshInstance3D.new()
	ground.mesh = tool.commit()
	ground.material_override = floor_look
	piece.add_child(ground)


func _height(out: float, z: float, side: float) -> float:
	var t := z / PIECE * TAU
	var ditch := -0.22 * exp(-pow((out - 1.2) / 0.8, 2.0))
	return ditch + smoothstep(1.5, 26.0, out) * 1.5 + minf(out, 4.0) * 0.05 * (sin(t * 2.0 + side) + sin(t * 3.0 + out)) - 0.012


## Puts copies of these down on both sides, between `from` and `to` meters from the middle.
func _scatter(piece: Node3D, meshes: Array[Mesh], each_side: int, from: float, to: float, small: float, big: float, shadows: bool) -> void:
	var places: Array = []
	for m in meshes:
		places.append([])
	for side: float in [-1.0, 1.0]:
		for i in each_side:
			var out := lerpf(from, to, _rng.randf())
			var z := -PIECE * (i + _rng.randf()) / each_side
			var turned := Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.RIGHT, _rng.randf_range(-0.05, 0.05))
			var at := Vector3(MIDDLE + side * out, _height(out - HALF, z, side) - 0.05, z)
			places[_rng.randi() % meshes.size()].append(Transform3D(turned.scaled(Vector3.ONE * _rng.randf_range(small, big)), at))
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
func _grass() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 26:
		var root := Vector3(_rng.randfn(0.0, 0.14), 0.0, _rng.randfn(0.0, 0.14))
		var way := Vector3.RIGHT.rotated(Vector3.UP, _rng.randf() * TAU)
		var tall := _rng.randf_range(0.25, 0.6)
		var wide := way.cross(Vector3.UP) * 0.009
		var middle := root + Vector3.UP * tall * 0.6 + way * tall * 0.15
		var tip := root + Vector3.UP * tall * 0.85 + way * tall * 0.55
		for corner: Vector3 in [root - wide, root + wide, middle + wide, root - wide, middle + wide, middle - wide, middle - wide, middle + wide, tip]:
			tool.set_normal((Vector3.UP + way * 0.4).normalized())
			tool.add_vertex(corner)
	var mesh := tool.commit()
	var look := StandardMaterial3D.new()
	look.albedo_color = Color(0.13, 0.15, 0.06)
	look.roughness = 0.3
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, look)
	return mesh
