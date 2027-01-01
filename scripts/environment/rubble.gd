extends Node3D
## Bits of broken concrete, paint flakes and dust that gathered along the walls. Only for looks:
## nothing to bump into, and it always falls the same way, so every player sees the same floor.

## One room after the other: x1, x2, z1, z2.
@export var rooms := PackedFloat32Array()
@export var floor_y := -9.0
## Bits per meter of wall.
@export var amount := 9.0

const SHAPES := 4


func _ready() -> void:
	if DisplayServer.get_name() == "headless" or Settings.graphics == 0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 1105
	var bits: Array[Mesh] = []
	for i in SHAPES:
		bits.append(_bit(rng))
	var stone := StandardMaterial3D.new()
	stone.albedo_texture = preload("res://assets/textures/concrete_wall_albedo.jpg")
	stone.albedo_color = Color(0.62, 0.60, 0.55)
	stone.normal_enabled = true
	stone.normal_texture = preload("res://assets/textures/concrete_wall_normal.jpg")
	stone.uv1_triplanar = true
	stone.uv1_scale = Vector3.ONE * 2.0
	stone.roughness = 0.95
	stone.vertex_color_use_as_albedo = true
	for r in range(0, rooms.size() - 3, 4):
		_fill(Rect2(rooms[r], rooms[r + 2], rooms[r + 1] - rooms[r], rooms[r + 3] - rooms[r + 2]), bits, stone, rng)


func _fill(room: Rect2, bits: Array[Mesh], stone: Material, rng: RandomNumberGenerator) -> void:
	var around := 2.0 * (room.size.x + room.size.y)
	var many: Array[MultiMesh] = []
	var each := int(around * amount / SHAPES)
	for i in SHAPES:
		var pile := MultiMesh.new()
		pile.transform_format = MultiMesh.TRANSFORM_3D
		pile.use_colors = true
		pile.mesh = bits[i]
		pile.instance_count = each
		many.append(pile)
	# They lie in heaps, not evenly: pick a heap, then a place in it.
	var heaps := PackedFloat32Array()
	for i in maxi(int(around / 1.7), 3):
		heaps.append(rng.randf() * around)
	for i in each * SHAPES:
		var along := fposmod(heaps[rng.randi() % heaps.size()] + rng.randfn(0.0, 0.45), around)
		var out := absf(rng.randfn(0.0, 0.17)) + 0.02
		var big := 0.012 + 0.05 * pow(rng.randf(), 4.0)
		var at := _on_wall(room, along, out)
		var spin := Basis.from_euler(Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, rng.randf_range(-0.4, 0.4)))
		var pile := many[i % SHAPES]
		pile.set_instance_transform(i / SHAPES, Transform3D(spin * Basis.from_scale(Vector3(big, big * rng.randf_range(0.35, 0.8), big)),
				Vector3(at.x, floor_y + big * 0.2, at.y) - global_position))
		# Mostly gray concrete, some flakes of the cream and green paint.
		var kind := rng.randf()
		var tone := Color(0.9, 0.84, 0.68) if kind < 0.16 else Color(0.42, 0.52, 0.45) if kind < 0.26 else Color(0.7, 0.68, 0.64)
		pile.set_instance_color(i / SHAPES, tone * rng.randf_range(0.45, 1.0))
	for pile in many:
		var shown := MultiMeshInstance3D.new()
		shown.multimesh = pile
		shown.material_override = stone
		shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shown.visibility_range_end = 26.0 + maxf(room.size.x, room.size.y) * 0.5
		add_child(shown)


## The place `along` meters round the room's walls, `out` meters away from the wall.
func _on_wall(room: Rect2, along: float, out: float) -> Vector2:
	if along < room.size.x:
		return room.position + Vector2(along, out)
	along -= room.size.x
	if along < room.size.y:
		return Vector2(room.end.x - out, room.position.y + along)
	along -= room.size.y
	if along < room.size.x:
		return Vector2(room.position.x + along, room.end.y - out)
	return Vector2(room.position.x + out, room.position.y + along - room.size.x)


## A rough, sharp-edged lump: a low ball with its points pushed in and out.
func _bit(rng: RandomNumberGenerator) -> ArrayMesh:
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 6
	ball.rings = 2
	var arrays := ball.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var moved := {}
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for i: int in arrays[Mesh.ARRAY_INDEX]:
		var key := points[i].snappedf(0.01)
		if not moved.has(key):
			moved[key] = points[i] * rng.randf_range(0.6, 1.25)
		tool.add_vertex(moved[key])
	tool.generate_normals()
	return tool.commit()
