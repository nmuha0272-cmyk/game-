class_name PineForest
extends Node3D
## The pine trees and wet grass around the station. The level only keeps where every
## tree stands; the trees themselves are made here from one picture of a branch.

const KINDS := 6
const BRANCH := preload("res://assets/textures/gate/pine.png")

## x, z, size, turn for every tree.
@export var places := PackedFloat32Array()
## The same, for trees you can bump into.
@export var solid_places := PackedFloat32Array()
## x, z, size, turn for every tuft of grass.
@export var grass := PackedFloat32Array()


func _ready() -> void:
	var needles := StandardMaterial3D.new()
	needles.albedo_texture = BRANCH
	needles.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	needles.alpha_scissor_threshold = 0.3
	needles.cull_mode = BaseMaterial3D.CULL_DISABLED
	needles.roughness = 0.85
	needles.backlight_enabled = true
	needles.backlight = Color(0.1, 0.14, 0.1)
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.05, 0.04, 0.033)
	bark.roughness = 0.95
	var trees := places.duplicate()
	trees.append_array(solid_places)
	# (Only the trees around the yard and the road throw shadows: the rest is lost in the fog.)
	var near := PackedFloat32Array()
	var far := PackedFloat32Array()
	for i in range(0, trees.size(), 4):
		var close := absf(trees[i]) < 38.0 and trees[i + 1] > -34.0 and trees[i + 1] < 68.0
		(near if close else far).append_array(trees.slice(i, i + 4))
	for kind in KINDS:
		var pine := _pine(kind + 3, needles, bark)
		_plant(pine, near, kind, KINDS, true)
		_plant(pine, far, kind, KINDS, false)
	if not grass.is_empty():
		var tuft := ForestRoad.new()
		_plant(tuft._grass(), grass, 0, 1, false)
		tuft.free()
	var trunk := CylinderShape3D.new()
	trunk.radius = 0.3
	trunk.height = 4.0
	var body := StaticBody3D.new()
	for i in range(0, solid_places.size(), 4):
		var shape := CollisionShape3D.new()
		shape.shape = trunk
		shape.position = Vector3(solid_places[i], 2.0, solid_places[i + 1])
		body.add_child(shape)
	add_child(body)


func _plant(mesh: Mesh, spots: PackedFloat32Array, first: int, step: int, shadows: bool) -> void:
	var here: Array[Transform3D] = []
	for t in range(first, spots.size() / 4, step):
		var turned := Basis(Vector3.UP, spots[t * 4 + 3]).scaled(Vector3.ONE * spots[t * 4 + 2])
		here.append(Transform3D(turned, Vector3(spots[t * 4], -0.05, spots[t * 4 + 1])))
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = here.size()
	for i in here.size():
		many.set_instance_transform(i, here[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	if not shadows:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## A tall pine: rings of drooping branches that get shorter toward the top.
static func _pine(number: int, needles: Material, bark: Material) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	var tall := rng.randf_range(11.0, 18.0)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := int(tall * 2.2)
	for i in rings:
		var k := 0.13 + 0.87 * float(i) / rings
		if k < 0.3 and rng.randf() < 0.45:
			continue  # (the lowest branches are mostly dead and gone)
		var from := Vector3(0, tall * k, 0)
		var long := pow(1.0 - k, 0.8) * tall * 0.24 * rng.randf_range(0.75, 1.15) + 0.45
		for b in 7:
			var a := b * TAU / 7.0 + i * 1.7 + rng.randf() * 0.5
			var out := Vector3(cos(a), 0, sin(a))
			var tip := from + (out + Vector3.UP * lerpf(-0.42, 0.35, k)).normalized() * long + Vector3.DOWN * long * 0.12
			var side := out.cross(Vector3.UP).rotated(out, rng.randf_range(-0.5, 0.5)) * long * 0.27
			var corners := [from - side, from + side, tip + side, tip - side]
			var uvs := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
			for q: int in [0, 1, 2, 0, 2, 3]:
				tool.set_normal((out + Vector3.UP).normalized())
				tool.set_uv(uvs[q])
				tool.add_vertex(corners[q])
	var mesh := tool.commit()
	mesh.surface_set_material(0, needles)
	var stem := CylinderMesh.new()
	stem.bottom_radius = 0.24
	stem.top_radius = 0.03
	stem.height = tall
	stem.radial_segments = 8
	stem.rings = 1
	var wood := SurfaceTool.new()
	wood.append_from(stem, 0, Transform3D(Basis(), Vector3(0, tall * 0.5, 0)))
	wood.commit(mesh)
	mesh.surface_set_material(1, bark)
	return mesh
