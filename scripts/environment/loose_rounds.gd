extends Node3D
## Bullets or empty casings lying around (tools/make_chapter1.py puts them in the level).
## The models are private files: without them there is nothing here.

@export var model := ""
@export var count := 8
@export var spread := Vector2(0.3, 0.3)
@export var thick := 0.005  ## half of how thick one is: how high it lies


func _ready() -> void:
	if not ResourceLoader.exists(model):
		queue_free()
		return
	var one := (load(model) as PackedScene).instantiate()
	var mesh := (one.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	one.free()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(name))  # (the same for every player)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = count
	for i in count:
		var at := Vector3(rng.randf_range(-spread.x, spread.x), thick, rng.randf_range(-spread.y, spread.y))
		many.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(PI / 2, rng.randf() * TAU, 0)), at))
	var all := MultiMeshInstance3D.new()
	all.multimesh = many
	all.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(all)
