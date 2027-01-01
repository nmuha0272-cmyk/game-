class_name XrayFilm
extends PuzzleInput
## One of the four X-rays. Take it, and the team has it: it can be hung up on the light box
## (xray_box.gd). It doesn't use up a pocket.

@export var number := 1


func _ready() -> void:
	super()
	var film := MeshInstance3D.new()
	var flat := BoxMesh.new()
	flat.size = Vector3(0.34, 0.006, 0.42)
	film.mesh = flat
	var look := StandardMaterial3D.new()
	look.albedo_color = Color(0.10, 0.13, 0.17)
	look.roughness = 0.12
	film.material_override = look
	add_child(film)
	var picture := MeshInstance3D.new()
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(0.32, 0.40)
	picture.mesh = sheet
	var print_ := StandardMaterial3D.new()
	print_.albedo_texture = load("res://assets/textures/old_hospital/xray_%d.jpg" % number)
	print_.roughness = 0.15
	# (It shines a little, so you can find it with the lights off.)
	print_.emission_enabled = true
	print_.emission_texture = print_.albedo_texture
	print_.emission_energy_multiplier = 0.35
	picture.material_override = print_
	picture.position.y = 0.005
	add_child(picture)


func can_interact(_by: Player) -> bool:
	return enabled and not is_active


func _on_interact(_by: Player) -> void:
	server_set_active(true)
	get_tree().call_group("ward_fight", "film_taken")
	GameState.server_announce("An X-ray. Something in there isn't bone.")


func _on_active_changed(active: bool) -> void:
	visible = not active
	for shape in find_children("*", "CollisionShape3D", false, false):
		(shape as CollisionShape3D).set_deferred("disabled", active)
