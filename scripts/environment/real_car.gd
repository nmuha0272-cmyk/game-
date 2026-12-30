class_name RealCar
extends Node3D
## The team's car as a real model instead of boxes: the opening drive and the
## one parked outside the gate. Its wheels roll and its trunk opens, when the
## model has nodes called Wheel_... and TrunkLid (tools/convert_car.py makes
## one like that).
##
## The model goes in assets/models/cars/, named car, volvo_s90 or audi_rs_q8.
## Without one, make() gives null and the box car stays.

const FOLDER := "res://assets/models/cars/"
const NAMES := ["car", "volvo_s90", "audi_rs_q8"]
const TYPES := ["glb", "gltf", "fbx", "blend"]

## The steering wheel turns about the line toward the driver, wipers about the glass's own.
const TOWARD_DRIVER := Vector3(0.0, 0.419, -0.908)
const OFF_THE_GLASS := Vector3(0.0, 0.873, 0.487)
const WIPER_SWEEP := 1.65
const MOST_TURN := 0.24
## Paint outside, dark cloth inside (the roof is one thin sheet).
const PAINT := """shader_type spatial;
render_mode cull_disabled;
uniform vec3 colour : source_color;
varying float side;
void vertex() { side = abs(VERTEX.x); }
void fragment() {
	bool paint = FRONT_FACING || side > 0.88;  // (the side mirrors are inside out in the file)
	ALBEDO = paint ? colour : vec3(0.02, 0.019, 0.018);
	METALLIC = paint ? 0.35 : 0.0;
	ROUGHNESS = paint ? 0.24 : 0.95;
	CLEARCOAT = paint ? 0.6 : 0.0;
	CLEARCOAT_ROUGHNESS = 0.05;
}"""
const WET_GLASS := preload("res://assets/shaders/wet_glass.gdshader")

var lid: Node3D
var _steering: Node3D
var _wipers: Array[Node3D] = []
var _glass: ShaderMaterial
var _wheels: Array[Node3D] = []
var _wheel_radius := 0.37
var _tail: Array[StandardMaterial3D] = []


## turn: degrees (180 = the model faces the other way). length: meters.
static func make(turn := 180.0, length := 5.3, offset := Vector3(0, 0, 0.2)) -> RealCar:
	var scene: PackedScene = null
	for car_name: String in NAMES:
		for type: String in TYPES:
			var path := FOLDER + "%s.%s" % [car_name, type]
			if scene == null and ResourceLoader.exists(path):
				scene = load(path) as PackedScene
	if scene == null:
		return null
	var model := scene.instantiate() as Node3D
	if model == null:
		return null
	var car := RealCar.new()
	car.add_child(model)
	car._set_up(model, turn, length, offset)
	return car


func _set_up(model: Node3D, turn: float, length: float, offset: Vector3) -> void:
	# Lay it along the car (its longest side front to back), then turn and size it.
	var box := _size_of(model)
	if box.size.x > box.size.z:
		model.rotation.y = PI / 2.0
	model.rotation.y += deg_to_rad(turn)
	box = _size_of(model)
	model.scale *= length / maxf(box.size.z, 0.001)
	box = _size_of(model)
	model.position += Vector3(-box.get_center().x, -box.position.y, -box.get_center().z) + offset

	lid = model.find_child("TrunkLid", true, false) as Node3D
	if model.find_child("Wiper_A", true, false):
		_line_the_roof(model)
	_steering = model.find_child("SteeringWheel", true, false) as Node3D
	for wiper: String in ["Wiper_A", "Wiper_B"]:
		var node := model.find_child(wiper, true, false) as Node3D
		if node:
			_wipers.append(node)
	for node in model.find_children("Wheel_*", "MeshInstance3D", true, false):
		_true_wheel(node)
		_wheels.append(node)
		_wheel_radius = maxf((node as MeshInstance3D).get_aabb().size.y * 0.5 * model.scale.y, 0.1)
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := (node as MeshInstance3D).mesh
		for i in mesh.get_surface_count():
			var material := mesh.surface_get_material(i) as StandardMaterial3D
			if material and material.resource_name == "car_tail" and not material in _tail:
				_tail.append(material)


## In the car's file the rims sit lower than the middle of the tires, so they would
## wobble around; and the brakes are part of the wheels, so they would spin along. This
## puts the rim in the middle and leaves the brakes standing still (on a copy).
func _true_wheel(wheel: MeshInstance3D) -> void:
	var turning := ArrayMesh.new()
	var still := ArrayMesh.new()
	var off := Vector3.ZERO
	for i in wheel.mesh.get_surface_count():
		if wheel.mesh.surface_get_material(i).resource_name == "car_rim":
			var points: PackedVector3Array = wheel.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
			var box := AABB(points[0], Vector3.ZERO)
			for point in points:
				box = box.expand(point)
			off = box.get_center() * Vector3(0, 1, 1)
	for i in wheel.mesh.get_surface_count():
		var look := wheel.mesh.surface_get_material(i)
		var parts := wheel.mesh.surface_get_arrays(i)
		if look.resource_name in ["car_rim", "car_black"]:
			var points: PackedVector3Array = parts[Mesh.ARRAY_VERTEX]
			for k in points.size():
				points[k] -= off
			parts[Mesh.ARRAY_VERTEX] = points
		var to := still if look.resource_name in ["car_brake", "car_black"] else turning
		to.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts)
		to.surface_set_material(to.get_surface_count() - 1, look)
	wheel.mesh = turning
	if still.get_surface_count() > 0:
		var brakes := MeshInstance3D.new()
		brakes.name = "Brakes" + wheel.name.trim_prefix("Wheel")
		brakes.mesh = still
		brakes.transform = wheel.transform
		wheel.get_parent().add_child(brakes)


func _line_the_roof(model: Node3D) -> void:
	var look: ShaderMaterial = null
	for node: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for i in node.mesh.get_surface_count():
			var old := node.mesh.surface_get_material(i) as StandardMaterial3D
			if old and old.resource_name == "car_paint":
				if look == null:
					look = ShaderMaterial.new()
					look.shader = Shader.new()
					look.shader.code = PAINT
					look.set_shader_parameter("colour", old.albedo_color)
				node.set_surface_override_material(i, look)


## The model drove this many meters: turn the wheels to match.
func roll(meters: float) -> void:
	# (Never too far in one picture: fast wheels seem to stand still or go backwards.)
	var turn := clampf(meters / _wheel_radius, -MOST_TURN, MOST_TURN)
	for wheel in _wheels:
		wheel.rotate_object_local(Vector3.RIGHT, turn)


## Turns the steering wheel (radians, + = left).
func steer(angle: float) -> void:
	if _steering:
		_steering.basis = Basis(TOWARD_DRIVER.normalized(), angle)


## Moves the wipers, and the water they push away. phase just keeps counting up.
func wipe(phase: float, on: bool) -> void:
	var angle := (sin(phase) * 0.5 + 0.5) * WIPER_SWEEP if on else 0.0
	for wiper in _wipers:
		wiper.basis = Basis(OFF_THE_GLASS.normalized(), -angle)
	if _glass:
		_glass.set_shader_parameter("wiper_phase", phase)
		_glass.set_shader_parameter("wiping", on and not _wipers.is_empty())


## Rain on all the windows. driving: the wind pushes the drops up the windshield.
func set_wet(wet: bool, driving := true) -> void:
	if _glass == null:
		if not wet:
			return
		_glass = ShaderMaterial.new()
		_glass.shader = WET_GLASS
		if _wipers.size() == 2:
			var a := _wipers[0].position
			var b := _wipers[1].position
			_glass.set_shader_parameter("pivots", Vector4(a.x, a.y, b.x, b.y))
		for node: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
			for i in node.mesh.get_surface_count():
				var material := node.mesh.surface_get_material(i)
				if material and material.resource_name == "car_glass":
					node.set_surface_override_material(i, _glass)
	_glass.set_shader_parameter("wet", 1.0 if wet else 0.0)
	_glass.set_shader_parameter("speed", 1.0 if driving else 0.0)


func set_taillights(on: bool) -> void:
	for material in _tail:
		material.emission_enabled = on


## The model's size and place in this node's space (works outside the tree).
func _size_of(model: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for part: VisualInstance3D in model.find_children("*", "VisualInstance3D", true, false):
		var place := Transform3D.IDENTITY
		var node: Node = part
		while node != self and node is Node3D:
			place = (node as Node3D).transform * place
			node = node.get_parent()
		var b := place * part.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box
