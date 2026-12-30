class_name HospitalPack
extends RefCounted
## The old hospital pack's pictures and models (private, see .gitignore), for any room.
## Everything here gives null when the pack isn't there, so callers keep our own version.

const PICTURES := "res://assets/textures/hospital_dl/"
const MODELS := "res://assets/models/hospital/"
const GRIME := preload("res://assets/textures/grime_noise.png")

static var _glass: StandardMaterial3D
static var _looks := {}  # model -> its paint, shared by every copy


static func look(shader: String, pictures: Dictionary) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = load("res://assets/shaders/%s.gdshader" % shader)
	for slot: String in pictures:
		var path := PICTURES + str(pictures[slot]) + ".jpg"
		if not ResourceLoader.exists(path):
			return null
		paint.set_shader_parameter(slot, load(path))
	return paint


## The peeling cream and green walls. `floor_y`: how high the floor is in the level.
static func walls(floor_y: float, split := 1.0) -> ShaderMaterial:
	var paints := {}
	for paint: String in ["cream_a", "cream_b", "cream_c", "cream_d", "cream_c_n", "cream_d_n", "green_a", "green_b", "green_c", "green_b_n", "green_c_n"]:
		paints[paint] = paint
	var wall := look("hospital_wall", paints)
	if wall:
		wall.set_shader_parameter("grime", GRIME)
		wall.set_shader_parameter("floor_y", floor_y)
		wall.set_shader_parameter("split_height", split)
	return wall


static func floor_look() -> ShaderMaterial:
	var floor_ := look("hospital_floor", {"worn": "floor_a", "worn_n": "floor_a_n", "worn_orm": "floor_a_orm", "stained": "floor_b", "stained_n": "floor_b_n", "broken": "floor_c", "broken_n": "floor_c_n", "broken_orm": "floor_c_orm"})
	if floor_:
		floor_.set_shader_parameter("grime", GRIME)
	return floor_


## Dresses a material that many walls share, so all of them change at once.
static func dress(shared: ShaderMaterial, fresh: ShaderMaterial) -> void:
	shared.shader = fresh.shader
	for value: Dictionary in fresh.shader.get_shader_uniform_list():
		var given: Variant = fresh.get_shader_parameter(value.name)
		if given != null:
			shared.set_shader_parameter(value.name, given)


## One of the models, standing at `at` (inside `parent`), facing +Z before the turn.
static func prop(parent: Node3D, model: String, at: Vector3, turn: float, tint := Color(0.72, 0.70, 0.64)) -> Node3D:
	var path := MODELS + model
	if not ResourceLoader.exists(path + ".glb") or not ResourceLoader.exists(path + "_base.jpg"):
		return null
	var node := (load(path + ".glb") as PackedScene).instantiate() as Node3D
	node.position = at
	node.rotation_degrees.y = turn
	parent.add_child(node)
	if not _looks.has(model):
		var paint := StandardMaterial3D.new()
		paint.albedo_texture = load(path + "_base.jpg")
		paint.albedo_color = tint
		paint.roughness = 0.75
		if ResourceLoader.exists(path + "_orm.jpg"):
			var orm := load(path + "_orm.jpg") as Texture2D
			paint.roughness = 1.0
			paint.roughness_texture = orm
			paint.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
			paint.metallic = 1.0
			paint.metallic_texture = orm
			paint.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
		_looks[model] = paint
	if _glass == null:
		_glass = ShapeKit.paint(Color(0.45, 0.55, 0.50, 0.22), 0.06)
		_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for part: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		part.visibility_range_end = 40.0
		for i in part.mesh.get_surface_count():
			part.set_surface_override_material(i, _looks[model] if i == 0 else _glass)
	return node


## A stain on a wall: `toward` points into the room.
static func stain(parent: Node3D, picture: String, at: Vector3, toward: Vector3, size: Vector2) -> void:
	var path := PICTURES + picture + ".webp"
	if not ResourceLoader.exists(path):
		return
	var decal := Decal.new()
	decal.texture_albedo = load(path)
	decal.size = Vector3(size.x, 0.3, size.y)
	decal.transform = Transform3D(Basis(Vector3.UP.cross(toward), toward, Vector3.DOWN), at)
	decal.modulate = Color(0.55, 0.52, 0.46)
	decal.distance_fade_enabled = true
	decal.distance_fade_begin = 14.0
	decal.distance_fade_length = 6.0
	parent.add_child(decal)
