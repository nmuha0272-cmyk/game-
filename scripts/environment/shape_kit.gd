class_name ShapeKit
extends RefCounted
## Builds things out of simple shapes and keeps everything with the same material in one
## mesh, so a room full of clutter is only a few things to draw. Add shapes, then finish().

var here := Transform3D.IDENTITY  ## where the next shapes go
var _tools := {}


static func paint(color: Color, rough := 0.8, metal := 0.0, glow := 0.0) -> StandardMaterial3D:
	var look := StandardMaterial3D.new()
	look.albedo_color = color
	look.roughness = rough
	look.metallic = metal
	if glow > 0.0:
		look.emission_enabled = true
		look.emission = color
		look.emission_energy_multiplier = glow
	return look


## A picture from assets/textures (name_albedo/_normal/_rough), wrapped around the shape.
static func surface(picture: String, size: float, tint := Color.WHITE, rough := 1.0) -> StandardMaterial3D:
	var look := StandardMaterial3D.new()
	look.albedo_texture = load("res://assets/textures/%s_albedo.jpg" % picture)
	look.normal_enabled = true
	look.normal_texture = load("res://assets/textures/%s_normal.jpg" % picture)
	look.roughness_texture = load("res://assets/textures/%s_rough.jpg" % picture)
	look.roughness = rough
	look.uv1_triplanar = true
	look.uv1_world_triplanar = true
	look.uv1_scale = Vector3.ONE * size
	look.albedo_color = tint
	return look


func at(x: float, y: float, z: float, turn := 0.0) -> ShapeKit:
	here = Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), Vector3(x, y, z))
	return self


func add(shape: Mesh, place: Transform3D, look: Material) -> void:
	if not _tools.has(look):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools[look] = tool
	(_tools[look] as SurfaceTool).append_from(shape, 0, here * place)


func box(pos: Vector3, size: Vector3, look: Material, turn := Vector3.ZERO) -> void:
	var shape := BoxMesh.new()
	shape.size = size
	add(shape, Transform3D(Basis.from_euler(turn), pos), look)


func tube(pos: Vector3, radius: float, long: float, look: Material, turn := Vector3.ZERO, top := -1.0, sides := 14) -> void:
	var shape := CylinderMesh.new()
	shape.bottom_radius = radius
	shape.top_radius = radius if top < 0.0 else top
	shape.height = long
	shape.radial_segments = sides
	shape.rings = 1
	add(shape, Transform3D(Basis.from_euler(turn), pos), look)


## A round bar from one point to another.
func bar(a: Vector3, b: Vector3, radius: float, look: Material, sides := 8) -> void:
	var way := (b - a).normalized()
	var turn := Basis(Quaternion(Vector3.UP, way)) if way.dot(Vector3.UP) > -0.999 else Basis(Vector3.RIGHT, PI)
	var shape := CylinderMesh.new()
	shape.bottom_radius = radius
	shape.top_radius = radius
	shape.height = a.distance_to(b)
	shape.radial_segments = sides
	shape.rings = 1
	add(shape, Transform3D(turn, (a + b) * 0.5), look)


func ball(pos: Vector3, radius: float, look: Material, squash := Vector3.ONE) -> void:
	var shape := SphereMesh.new()
	shape.radius = radius
	shape.height = radius * 2.0
	shape.radial_segments = 18
	shape.rings = 9
	# (squashed here, not by the placing, so the light falls on it the right way)
	var parts := shape.get_mesh_arrays()
	var points: PackedVector3Array = parts[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = parts[Mesh.ARRAY_NORMAL]
	for i in points.size():
		points[i] *= squash
		normals[i] = (normals[i] / squash).normalized()
	parts[Mesh.ARRAY_VERTEX] = points
	parts[Mesh.ARRAY_NORMAL] = normals
	var shaped := ArrayMesh.new()
	shaped.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts)
	add(shaped, Transform3D(Basis(), pos), look)


func ring(pos: Vector3, inner: float, outer: float, look: Material, turn := Vector3.ZERO) -> void:
	var shape := TorusMesh.new()
	shape.inner_radius = inner
	shape.outer_radius = outer
	shape.rings = 24
	shape.ring_segments = 6
	add(shape, Transform3D(Basis.from_euler(turn), pos), look)


## Cloth or paper: height.call(u, v) gives each point of a sheet (u, v from 0 to 1).
func sheet(point: Callable, across: int, down: int, look: Material) -> void:
	# (its own mesh first: loose triangles get lost between shapes that have an index)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in across:
		for j in down:
			for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0), Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)]:
				var u := float(i + c.x) / across
				var v := float(j + c.y) / down
				var p: Vector3 = point.call(u, v)
				var du: Vector3 = (point.call(u + 0.01, v) as Vector3) - p
				var dv: Vector3 = (point.call(u, v + 0.01) as Vector3) - p
				tool.set_normal(du.cross(dv).normalized())
				tool.set_uv(Vector2(u, v))
				tool.add_vertex(p)
	tool.index()
	add(tool.commit(), Transform3D.IDENTITY, look)


## Something you bump into.
func solid(parent: Node3D, pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var block := BoxShape3D.new()
	block.size = size
	shape.shape = block
	body.transform = here * Transform3D(Basis(), pos)
	body.add_child(shape)
	parent.add_child(body)


## Puts everything into the level.
func finish(parent: Node3D) -> void:
	for look: Material in _tools:
		var node := MeshInstance3D.new()
		node.mesh = (_tools[look] as SurfaceTool).commit()
		node.material_override = look
		parent.add_child(node)
	_tools.clear()
