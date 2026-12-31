class_name BuildingParts
extends RefCounted
## Metal parts cut from the abandoned building model by tools/building_parts.py (private, see
## .gitignore). part() and mesh() give null when they aren't there, and the paints fall back to ours.

const FOLDER := "res://assets/models/building/"

static var _parts := {}  # name -> its mesh


static func _find(name: String) -> Mesh:
	if _parts.is_empty() and ResourceLoader.exists(FOLDER + "parts.glb"):
		var all := (load(FOLDER + "parts.glb") as PackedScene).instantiate()
		for piece: MeshInstance3D in all.find_children("*", "MeshInstance3D", true, false):
			_parts[str(piece.name)] = piece.mesh
		all.free()
	return _parts.get(name)


## One part, standing at `at` (inside `parent`), facing +Z before the turn.
static func part(parent: Node3D, name: String, at: Vector3, turn := 0.0, size := 1.0) -> MeshInstance3D:
	var shape := _find(name)
	if shape == null:
		return null
	var node := MeshInstance3D.new()
	node.mesh = shape
	node.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(turn)).scaled(Vector3.ONE * size), at)
	parent.add_child(node)
	return node


## A piece of rusty wire fence this big, with its middle at `middle`. `sideways`: for tall ones.
static func mesh(parent: Node3D, middle: Vector3, wide: float, high: float, sideways := false) -> MeshInstance3D:
	var node := part(parent, "Mesh", middle)
	if node == null:
		return null
	var box := node.mesh.get_aabb()
	var turn := Basis(Vector3.BACK, PI / 2.0 if sideways else 0.0)
	var long := high if sideways else wide
	var short := wide if sideways else high
	var size := Basis.from_scale(Vector3(long / box.size.x, short / box.size.y, 1.0))
	node.transform = Transform3D(turn * size, middle) * Transform3D(Basis(), -box.get_center())
	return node


## Rust, wrapped around whatever it's on. `moves`: for things that move, so it doesn't slide over them.
static func rust(tint := Color.WHITE, moves := false) -> StandardMaterial3D:
	var look: StandardMaterial3D
	if ResourceLoader.exists(FOLDER + "rust.jpg"):
		look = StandardMaterial3D.new()
		look.albedo_texture = load(FOLDER + "rust.jpg")
		look.roughness_texture = load(FOLDER + "rust_rough.jpg")
		look.albedo_color = tint
		look.metallic = 0.35
		look.uv1_triplanar = true
		look.uv1_scale = Vector3.ONE * 0.6
	else:
		look = ShapeKit.surface("rusty_metal", 0.6, tint)
	look.uv1_world_triplanar = not moves
	return look
