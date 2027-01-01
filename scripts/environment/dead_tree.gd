class_name DeadTree
extends Node3D
## A dead tree, made from the tree in the abandoned building model by tools/dead_tree.py
## (private, see .gitignore: without that file there is just no tree here).

const MODEL := "res://assets/models/building/dead_tree.glb"

## How tall it is, in meters.
@export var tall := 6.0
## Can you bump into the trunk?
@export var solid := true

static var _bark: StandardMaterial3D
static var _leaf: StandardMaterial3D


func _ready() -> void:
	if not ResourceLoader.exists(MODEL):
		return
	if _bark == null:
		_bark = (load("res://assets/materials/dark_wood.tres") as StandardMaterial3D).duplicate()
		_bark.albedo_color = Color(0.3, 0.27, 0.25)
		_bark.normal_scale = 1.6
		_bark.uv1_scale = Vector3(2.2, 0.7, 2.2)  # (the grain runs up the trunk)
		_leaf = StandardMaterial3D.new()
		_leaf.albedo_color = Color(0.15, 0.075, 0.03)
		_leaf.roughness = 0.9
		_leaf.cull_mode = BaseMaterial3D.CULL_DISABLED
	var tree := (load(MODEL) as PackedScene).instantiate() as Node3D
	tree.scale = Vector3.ONE * tall
	for part: MeshInstance3D in tree.find_children("*", "MeshInstance3D", true, false):
		var leaves := str(part.name) == "Leaves"
		part.material_override = _leaf if leaves else _bark
		if leaves:
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tree)
	if not solid:
		return
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var trunk := CylinderShape3D.new()
	trunk.radius = 0.04 * tall
	trunk.height = 3.0
	shape.shape = trunk
	shape.position.y = 1.5
	body.add_child(shape)
	add_child(body)
