class_name ScrapPile
extends PuzzleInput
## Scrap parts on the floor: take them and the team can build something at a workbench
## (workbench.gd). They don't use up a pocket, and once taken they stay taken, also after dying.

@export var amount := 1
## Which bits lie here (every pile looks a little different).
@export var dice := 1


func _ready() -> void:
	super()
	var chance := RandomNumberGenerator.new()
	chance.seed = dice * 7919
	var steel := _metal(Color(0.50, 0.50, 0.52), 0.34)
	var rust := _metal(Color(0.36, 0.19, 0.10), 0.72)
	var brass := _metal(Color(0.66, 0.48, 0.20), 0.3)
	for i in 5 + amount * 3:
		var bit := MeshInstance3D.new()
		match i % 5:
			0:  # a bent plate
				var plate := BoxMesh.new()
				plate.size = Vector3(chance.randf_range(0.10, 0.17), 0.006, chance.randf_range(0.07, 0.12))
				bit.mesh = plate
			1:  # a pipe end
				var pipe := CylinderMesh.new()
				pipe.top_radius = 0.016
				pipe.bottom_radius = 0.016
				pipe.height = chance.randf_range(0.10, 0.2)
				pipe.radial_segments = 12
				bit.mesh = pipe
			2:  # a ring
				var ring := TorusMesh.new()
				ring.inner_radius = 0.018
				ring.outer_radius = 0.034
				ring.rings = 16
				ring.ring_segments = 8
				bit.mesh = ring
			3:  # a gear
				bit.mesh = _gear(chance.randf_range(0.03, 0.05))
			4:  # a bolt
				var bolt := CylinderMesh.new()
				bolt.top_radius = 0.012
				bolt.bottom_radius = 0.007
				bolt.height = 0.06
				bolt.radial_segments = 6
				bit.mesh = bolt
		bit.material_override = [steel, rust, brass][(i + dice) % 3]
		var around := chance.randf() * TAU
		var away := sqrt(chance.randf()) * 0.14
		bit.position = Vector3(cos(around) * away, 0.012 + 0.008 * (i / 2), sin(around) * away)
		var flat := i % 5 in [1, 4]
		bit.rotation = Vector3(PI / 2.0 if flat else chance.randf_range(-0.2, 0.2), chance.randf() * TAU, chance.randf_range(-0.2, 0.2))
		add_child(bit)


static func _metal(color: Color, rough: float) -> StandardMaterial3D:
	var look := StandardMaterial3D.new()
	look.albedo_color = color
	look.metallic = 0.55
	look.roughness = rough
	return look


static func _gear(radius: float) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = 0.012
	disc.radial_segments = 20
	tool.append_from(disc, 0, Transform3D.IDENTITY)
	var tooth := BoxMesh.new()
	tooth.size = Vector3(radius * 0.28, 0.012, radius * 0.3)
	for k in 10:
		var turn := Basis(Vector3.UP, TAU * k / 10.0)
		tool.append_from(tooth, 0, Transform3D(turn, turn * Vector3(0, 0, radius * 1.08)))
	return tool.commit()


func can_interact(_by: Player) -> bool:
	return enabled and not is_active


func _on_interact(by: Player) -> void:
	server_set_active(true)
	GameState.server_add_scrap(amount)
	_rattle.rpc()
	by.inventory.server_tell("Scrap parts  +%d   (%d)" % [amount, GameState.scrap])


@rpc("authority", "call_local", "reliable")
func _rattle() -> void:
	($Sound as AudioStreamPlayer3D).play()


func _on_active_changed(active: bool) -> void:
	visible = not active
	for shape in find_children("*", "CollisionShape3D", false, false):
		(shape as CollisionShape3D).set_deferred("disabled", active)
