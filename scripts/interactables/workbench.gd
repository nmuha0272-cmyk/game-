class_name Workbench
extends Interactable
## The workbench in every safe room: spend scrap parts to make your things better
## (what you can build: scripts/items/upgrades.gd, the screen: scripts/ui/workbench_menu.gd).
## The middle of the bench is at this node, its back is to -Z, its feet are FLOOR below.
##
## Everything on it is built here from simple shapes. All shapes with the same look become one
## mesh, and the benches share it, so four benches cost next to nothing.

const FLOOR := 0.55
const TOP := 0.80
const WIDE := 1.3
const DEEP := 0.5
const LOOKS := "res://assets/textures/workbench/"

static var _ready_made: Array = []  # [look, mesh], made once

var _tools := {}  # "look kind" -> SurfaceTool, while building
var _looks := {}
var _chance := RandomNumberGenerator.new()
var _lamp: SpotLight3D
var _power := 1.0


func _ready() -> void:
	add_to_group("workbenches")
	if _ready_made.is_empty():
		_chance.seed = 11
		_make_looks()
		_bench()
		_vise(Vector3(-0.47, TOP - FLOOR, 0.10))
		_on_top()
		_under()
		_wall()
		_lamp_arm()
		for key: String in _tools:
			var tool: SurfaceTool = _tools[key]
			tool.generate_tangents()
			_ready_made.append([_looks[key.get_slice(" ", 0)], tool.commit()])
	for made: Array in _ready_made:
		var part := MeshInstance3D.new()
		part.mesh = made[1]
		part.material_override = made[0]
		add_child(part)
	_shine()


func interact(by: Player) -> void:
	if can_interact(by):
		WorkbenchMenu.open_at(self, by)


## Host only: something got built here: hammering, for everyone near.
func server_built() -> void:
	_hammer.rpc()


@rpc("authority", "call_local", "reliable")
func _hammer() -> void:
	var sound := $Sound as AudioStreamPlayer3D
	for i in 4:
		sound.pitch_scale = randf_range(0.8, 1.15)
		sound.play()
		_power = 0.55  # (the lamp shakes with every blow)
		await get_tree().create_timer(0.24).timeout


# ------------------------------------------------------------- the lamp's light

func _shine() -> void:
	_lamp = SpotLight3D.new()
	_lamp.position = Vector3(-0.10, TOP - FLOOR + 0.50, 0.02)
	_lamp.rotation_degrees = Vector3(-84, 0, 0)
	_lamp.light_color = Color(1.0, 0.86, 0.64)
	_lamp.spot_range = 1.9
	_lamp.spot_angle = 58.0
	_lamp.spot_angle_attenuation = 0.8
	_lamp.shadow_enabled = true
	_lamp.shadow_bias = 0.03
	_lamp.distance_fade_enabled = true
	_lamp.distance_fade_begin = 9.0
	_lamp.distance_fade_length = 3.0
	_lamp.distance_fade_shadow = 6.0
	add_child(_lamp)


func _process(delta: float) -> void:
	if randf() < delta * 0.25:
		_power = randf_range(0.5, 0.85)  # the old bulb dips now and then
	_power = move_toward(_power, 1.0, delta * 3.0)
	_lamp.light_energy = 1.5 * _power


# ------------------------------------------------------------- what it's made of

func _make_looks() -> void:
	_looks = {
		"wood": _wood(Color(1, 1, 1)), "dark": _wood(Color(0.52, 0.48, 0.45)), "handle": _plain(Color(0.36, 0.17, 0.075), 0.5),
		"steel": _metal(Color(0.80, 0.80, 0.82), 0.38, 0.75), "iron": _metal(Color(0.34, 0.35, 0.37), 0.55, 0.6),
		"green": _metal(Color(0.19, 0.34, 0.28), 0.5, 0.25), "red": _metal(Color(0.72, 0.13, 0.09), 0.42, 0.25),
		"yellow": _metal(Color(0.86, 0.58, 0.12), 0.5, 0.2), "brass": _metal(Color(1.0, 0.74, 0.34), 0.32, 0.8),
		"black": _plain(Color(0.03, 0.03, 0.033), 0.6), "rag": _plain(Color(0.33, 0.20, 0.15), 0.98), "tin": _metal(Color(0.62, 0.60, 0.55), 0.4, 0.5),
		"board": _picture("board.jpg"), "plan": _picture("plan.jpg"),
	}
	var bulb := _plain(Color(1, 0.9, 0.7), 1.0)
	bulb.emission_enabled = true
	bulb.emission = Color(1.0, 0.82, 0.55)
	bulb.emission_energy_multiplier = 3.0
	_looks.bulb = bulb
	var glass := _plain(Color(0.62, 0.72, 0.68, 0.24), 0.08)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_looks.glass = glass


static func _plain(color: Color, rough: float) -> StandardMaterial3D:
	var look := StandardMaterial3D.new()
	look.albedo_color = color
	look.roughness = rough
	return look


static func _metal(color: Color, rough: float, metallic: float) -> StandardMaterial3D:
	var look := _plain(color, rough)
	look.metallic = metallic
	look.albedo_texture = load(LOOKS + "steel.jpg")
	return look


static func _wood(color: Color) -> StandardMaterial3D:
	var look := _plain(color, 1.0)
	look.albedo_texture = load(LOOKS + "planks.jpg")
	look.normal_enabled = true
	look.normal_texture = load(LOOKS + "planks_normal.jpg")
	look.roughness_texture = load(LOOKS + "planks_rough.jpg")
	return look


static func _picture(file: String) -> StandardMaterial3D:
	var look := _plain(Color.WHITE, 0.9)
	look.albedo_texture = load(LOOKS + file)
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	return look


# ------------------------------------------------------------- the pieces

func _bench() -> void:
	var y := TOP - FLOOR
	for k in 4:  # thick planks, none of them quite the same
		var wide := DEEP / 4.0
		_box(Vector3(WIDE + _chance.randf_range(-0.015, 0.012), 0.05, wide - 0.005),
				Vector3(_chance.randf_range(-0.006, 0.006), y - 0.025 + _chance.randf_range(-0.003, 0.0), (k - 1.5) * wide), "wood", Vector3(0, _chance.randf_range(-0.15, 0.15), 0), 0.005)
		for x: float in [-1.0, 1.0]:
			_bolt(Vector3(x * (WIDE / 2.0 - 0.06), y + 0.001, (k - 1.5) * wide))
	_box(Vector3(WIDE, 0.07, 0.022), Vector3(0, y + 0.035, -DEEP / 2.0 + 0.012), "dark", Vector3.ZERO, 0.004)  # back edge
	_box(Vector3(WIDE - 0.10, 0.11, 0.028), Vector3(0, y - 0.105, DEEP / 2.0 - 0.055), "dark", Vector3.ZERO, 0.004)
	_box(Vector3(WIDE - 0.10, 0.09, 0.028), Vector3(0, y - 0.095, -DEEP / 2.0 + 0.055), "dark")
	# a drawer that doesn't quite shut
	_box(Vector3(0.42, 0.085, 0.16), Vector3(0.18, y - 0.108, DEEP / 2.0 - 0.10), "wood", Vector3(0, 2.0, 0), 0.004)
	_box(Vector3(0.12, 0.012, 0.014), Vector3(0.18, y - 0.102, DEEP / 2.0 + 0.012), "iron", Vector3.ZERO, 0.003)
	for x: float in [-0.055, 0.055]:
		_box(Vector3(0.010, 0.012, 0.03), Vector3(0.18 + x, y - 0.102, DEEP / 2.0 - 0.006), "iron")
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var leg := Vector3(x * (WIDE / 2.0 - 0.07), (y - 0.05 - FLOOR) / 2.0, z * (DEEP / 2.0 - 0.06))
			_box(Vector3(0.08, TOP - 0.05, 0.08), leg, "dark", Vector3.ZERO, 0.006)
			_box(Vector3(0.088, 0.05, 0.088), Vector3(leg.x, -FLOOR + 0.025, leg.z), "iron", Vector3.ZERO, 0.004)
			# a steel corner with two bolts, where you can see it
			if z > 0.0:
				_box(Vector3(0.10, 0.12, 0.006), Vector3(leg.x, y - 0.11, DEEP / 2.0 - 0.016), "iron", Vector3.ZERO, 0.002)
				for b: float in [-0.03, 0.03]:
					_bolt(Vector3(leg.x, y - 0.11 + b, DEEP / 2.0 - 0.012), Vector3(90, 0, 0))
		_box(Vector3(0.05, 0.06, DEEP - 0.14), Vector3(x * (WIDE / 2.0 - 0.07), -FLOOR + 0.17, 0), "dark", Vector3.ZERO, 0.004)
	for k in 3:
		_box(Vector3(WIDE - 0.13, 0.022, 0.115), Vector3(0, -FLOOR + 0.21, (k - 1) * 0.125), "wood", Vector3.ZERO, 0.003)


func _vise(at: Vector3) -> void:
	_box(Vector3(0.15, 0.022, 0.17), at + Vector3(0, 0.011, 0), "green", Vector3.ZERO, 0.004)
	for x: float in [-0.055, 0.055]:
		_bolt(at + Vector3(x, 0.022, -0.06))
	_rod(0.042, 0.03, at + Vector3(0, 0.036, -0.01), "green")
	_box(Vector3(0.075, 0.065, 0.15), at + Vector3(0, 0.082, -0.015), "green", Vector3.ZERO, 0.012)
	_box(Vector3(0.062, 0.018, 0.055), at + Vector3(0, 0.122, -0.065), "steel", Vector3.ZERO, 0.004)  # its little anvil
	_box(Vector3(0.14, 0.060, 0.030), at + Vector3(0, 0.125, 0.02), "green", Vector3.ZERO, 0.008)
	_box(Vector3(0.14, 0.085, 0.030), at + Vector3(0, 0.112, 0.085), "green", Vector3.ZERO, 0.008)
	_box(Vector3(0.132, 0.026, 0.010), at + Vector3(0, 0.146, 0.039), "steel", Vector3.ZERO, 0.002)
	_box(Vector3(0.132, 0.026, 0.010), at + Vector3(0, 0.146, 0.066), "steel", Vector3.ZERO, 0.002)
	_rod(0.013, 0.13, at + Vector3(0, 0.085, 0.13), "steel", Vector3(90, 0, 0))
	_rod(0.020, 0.028, at + Vector3(0, 0.085, 0.195), "steel", Vector3(90, 0, 0))
	_rod(0.0055, 0.19, at + Vector3(0.01, 0.085, 0.197), "steel", Vector3(0, 0, 62))
	for side: float in [-1.0, 1.0]:
		_ball(0.010, at + Vector3(0.01, 0.085, 0.197) + Vector3(-side * 0.084, side * 0.045, 0), "steel")
	# a pipe somebody was cutting, still in it
	_rod(0.013, 0.30, at + Vector3(0.06, 0.145, 0.0525), "iron", Vector3(0, 0, 90))


func _on_top() -> void:
	var y := TOP - FLOOR
	# the plan, held down by a wrench
	_sheet(Vector2(0.30, 0.205), Vector3(-0.10, y + 0.0022, 0.075), "plan", -7.0)
	_wrench(Vector3(-0.21, y + 0.008, 0.06), 0.17, Vector3(90, 0, 24))
	# a flashlight taken apart along it
	_rod(0.019, 0.105, Vector3(0.095, y + 0.020, 0.135), "black", Vector3(0, 12, 90))
	_rod(0.016, 0.058, Vector3(0.185, y + 0.017, 0.155), "brass", Vector3(0, 12, 90))
	_rod(0.016, 0.058, Vector3(0.235, y + 0.017, 0.185), "brass", Vector3(0, 60, 90))
	_ring(0.022, 0.030, Vector3(0.02, y + 0.008, 0.175), "steel")
	_cone(0.030, 0.014, 0.035, Vector3(0.02, y + 0.018, 0.115), "steel")
	# the toolbox, open tray on top
	var box := Vector3(0.455, y, -0.085)
	_box(Vector3(0.31, 0.115, 0.17), box + Vector3(0, 0.058, 0), "red", Vector3.ZERO, 0.006)
	_box(Vector3(0.318, 0.012, 0.178), box + Vector3(0, 0.112, 0), "iron", Vector3.ZERO, 0.003)
	_box(Vector3(0.31, 0.045, 0.006), box + Vector3(0, 0.14, 0.082), "red")
	_box(Vector3(0.31, 0.045, 0.006), box + Vector3(0, 0.14, -0.082), "red")
	for x: float in [-0.152, 0.152]:
		_box(Vector3(0.006, 0.085, 0.17), box + Vector3(x, 0.16, 0), "red")
	_rod(0.011, 0.31, box + Vector3(0, 0.196, 0), "handle", Vector3(0, 0, 90))
	for x: float in [-0.09, 0.09]:
		_box(Vector3(0.028, 0.040, 0.008), box + Vector3(x, 0.10, 0.088), "steel", Vector3.ZERO, 0.002)
	_rod(0.010, 0.19, box + Vector3(-0.02, 0.135, 0.03), "yellow", Vector3(0, 8, 90))
	_rod(0.008, 0.20, box + Vector3(0.02, 0.135, -0.02), "steel", Vector3(0, -6, 90))
	_rod(0.012, 0.13, box + Vector3(-0.05, 0.135, -0.05), "handle", Vector3(0, 3, 90))
	# a jar of screws, an oil can, a tin with brushes
	var jar := Vector3(0.235, y, -0.16)
	_rod(0.034, 0.088, jar + Vector3(0, 0.044, 0), "glass")
	_rod(0.035, 0.016, jar + Vector3(0, 0.094, 0), "tin")
	for k in 26:
		var a := _chance.randf() * TAU
		_rod(0.0026, 0.022, jar + Vector3(cos(a) * 0.021, 0.008 + k * 0.0018, sin(a) * 0.021), "brass" if k % 4 == 0 else "steel", Vector3(_chance.randf() * 180, _chance.randf() * 180, _chance.randf() * 180))
	var can := Vector3(0.115, y, -0.165)
	_cone(0.038, 0.030, 0.055, can + Vector3(0, 0.0275, 0), "green")
	_cone(0.030, 0.008, 0.030, can + Vector3(0, 0.070, 0), "green")
	_cone(0.006, 0.002, 0.12, can + Vector3(0.022, 0.130, 0.008), "brass", Vector3(0, 0, -24))
	var tin := Vector3(-0.245, y, -0.165)
	_rod(0.036, 0.095, tin + Vector3(0, 0.0475, 0), "tin")
	for k in 4:
		var lean := Vector3(_chance.randf_range(-14, 14), 0, _chance.randf_range(-14, 14))
		_rod(0.005, 0.18, tin + Vector3((k % 2) * 0.022 - 0.011, 0.12, (k / 2) * 0.02 - 0.01), "handle" if k % 2 else "yellow", lean)
	# a rag, screws and washers, solder, a file
	for k in 5:
		_box(Vector3(0.11 - k * 0.012, 0.007, 0.085 - k * 0.008), Vector3(0.545 - k * 0.004, y + 0.005 + k * 0.005, 0.135), "rag", Vector3(_chance.randf_range(-5, 5), k * 19.0, _chance.randf_range(-5, 5)), 0.003)
	for k in 9:
		var at := Vector3(_chance.randf_range(0.28, 0.46), y + 0.003, _chance.randf_range(0.06, 0.2))
		if k % 3 == 0:
			_ring(0.005, 0.010, at, "steel")
		else:
			_rod(0.0032, 0.028, at, "steel", Vector3(0, _chance.randf() * 180, 90))
			_rod(0.006, 0.004, at, "brass")
	for k in 4:
		_ring(0.019, 0.025, Vector3(-0.35, y + 0.005 + k * 0.006, -0.17), "steel")
	_box(Vector3(0.17, 0.005, 0.018), Vector3(-0.29, y + 0.004, 0.205), "iron", Vector3(0, -8, 0))
	_rod(0.010, 0.085, Vector3(-0.17, y + 0.011, 0.222), "handle", Vector3(0, -8, 90))


## The shelf under it: what people dragged in here.
func _under() -> void:
	var y := -FLOOR + 0.222
	for k in 2:
		_rod(0.062, 0.135, Vector3(-0.44 + k * 0.145, y + 0.0675, -0.06 + k * 0.05), ["tin", "green"][k])
		_ring(0.054, 0.064, Vector3(-0.44 + k * 0.145, y + 0.135, -0.06 + k * 0.05), "steel")
	# a crate of pipe ends
	var crate := Vector3(0.24, y, 0.0)
	for z: float in [-0.11, 0.11]:
		for k in 2:
			_box(Vector3(0.44, 0.062, 0.014), crate + Vector3(0, 0.036 + k * 0.072, z), "wood", Vector3.ZERO, 0.002)
	for x: float in [-0.215, 0.215]:
		_box(Vector3(0.014, 0.135, 0.21), crate + Vector3(x, 0.068, 0), "wood", Vector3.ZERO, 0.002)
	for k in 11:
		_rod(_chance.randf_range(0.011, 0.021), _chance.randf_range(0.26, 0.38), crate + Vector3(_chance.randf_range(-0.03, 0.03), 0.05 + (k / 4) * 0.035, -0.075 + (k % 4) * 0.05),
				["iron", "steel", "brass"][k % 3], Vector3(0, _chance.randf_range(-7, 7), 90 + _chance.randf_range(-6, 6)))
	for k in 5:
		_ring(0.062, 0.076, Vector3(-0.09, y + 0.009 + k * 0.013, 0.05), "black")  # cable


func _wall() -> void:
	var y := TOP - FLOOR
	var wall := -DEEP / 2.0 - 0.008
	_sheet(Vector2(1.16, 0.60), Vector3(0, y + 0.46, wall + 0.012), "board", 0.0, true)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(0.030, 0.655, 0.026), Vector3(side * 0.59, y + 0.46, wall + 0.008), "dark", Vector3.ZERO, 0.004)
		_box(Vector3(1.20, 0.030, 0.026), Vector3(0, y + 0.46 + side * 0.312, wall + 0.008), "dark", Vector3.ZERO, 0.004)
	var z := wall + 0.026
	# hammers
	_rod(0.013, 0.29, Vector3(-0.50, y + 0.50, z), "handle")
	_box(Vector3(0.105, 0.030, 0.028), Vector3(-0.50, y + 0.645, z), "steel", Vector3.ZERO, 0.006)
	_rod(0.011, 0.24, Vector3(-0.41, y + 0.52, z), "handle")
	_rod(0.019, 0.075, Vector3(-0.41, y + 0.64, z), "iron", Vector3(0, 0, 90))
	for k in 5:  # wrenches, big to small
		_wrench(Vector3(-0.325 + k * 0.055, y + 0.60 + k * 0.011, z), 0.25 - k * 0.032, Vector3.ZERO)
	# a hand saw
	_saw(Vector3(0.245, y + 0.655, z))
	# pliers
	for side: float in [-1.0, 1.0]:
		_box(Vector3(0.012, 0.11, 0.012), Vector3(0.07 + side * 0.014, y + 0.44, z), "red", Vector3(0, 0, side * 9.0), 0.004)
		_box(Vector3(0.013, 0.05, 0.010), Vector3(0.07 + side * 0.006, y + 0.52, z), "steel", Vector3(0, 0, side * 5.0), 0.002)
	_rod(0.012, 0.014, Vector3(0.07, y + 0.495, z + 0.002), "steel", Vector3(90, 0, 0))
	# screwdrivers
	for k in 4:
		var x := 0.145 + k * 0.045
		_rod(0.011, 0.078, Vector3(x, y + 0.52, z), ["red", "yellow", "black", "handle"][k])
		_rod(0.0035, 0.12 - k * 0.014, Vector3(x, y + 0.42 + k * 0.007, z), "steel")
	# a coil of wire, tape, a rope of old keys
	for k in 4:
		_ring(0.045, 0.053, Vector3(0.475, y + 0.47, z - 0.004 + k * 0.007), "brass", Vector3(90, 0, 0))
	_ring(0.022, 0.042, Vector3(0.475, y + 0.335, z + 0.004), "black", Vector3(90, 0, 0))
	for k in 3:
		_box(Vector3(0.010, 0.055, 0.003), Vector3(-0.165 + k * 0.014, y + 0.345, z), "brass", Vector3(0, 0, (k - 1) * 14.0))
	_ring(0.014, 0.018, Vector3(-0.151, y + 0.38, z), "steel", Vector3(90, 0, 0))


## The lamp: a clamp on the back edge, two arms and a shade over the middle of the bench.
func _lamp_arm() -> void:
	var y := TOP - FLOOR
	var foot := Vector3(-0.345, y + 0.05, -0.215)
	var elbow := Vector3(-0.335, y + 0.40, -0.17)
	var head := Vector3(-0.10, y + 0.53, 0.02)
	_box(Vector3(0.05, 0.07, 0.05), foot, "iron", Vector3.ZERO, 0.006)
	_bar(foot, elbow, 0.0075, "iron")
	_bar(elbow, head, 0.0075, "iron")
	_ball(0.017, elbow, "iron")
	_ball(0.015, head, "iron")
	_cone(0.030, 0.019, 0.045, head + Vector3(0, -0.005, 0), "green")
	_cone(0.100, 0.028, 0.075, head + Vector3(0, -0.055, 0), "green", Vector3.ZERO, false)
	_ring(0.097, 0.102, head + Vector3(0, -0.092, 0), "steel")
	_ball(0.026, head + Vector3(0, -0.070, 0), "bulb")


# ------------------------------------------------------------- shapes

# (Blocks are loose triangles and the round things come from meshes: one SurfaceTool can't hold both.)
func _into(look: String, kind: String) -> SurfaceTool:
	var key := look + " " + kind
	if not _tools.has(key):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools[key] = tool
	return _tools[key]


static func _turned(degrees: Vector3) -> Basis:
	return Basis.from_euler(degrees * PI / 180.0)


## A block with its edges taken off. The picture runs along its longest side, and starts
## somewhere else on every block.
func _box(size: Vector3, at: Vector3, look: String, turn := Vector3.ZERO, edge := 0.0015) -> void:
	var tool := _into(look, "block")
	var place := Transform3D(_turned(turn), at)
	var half := size / 2.0
	var shift := Vector2(_chance.randf(), _chance.randf())
	var long := size.max_axis_index()
	var corner := func(side: int, s: float, u: float, v: float) -> Vector3:
		var p := Vector3.ZERO
		p[side] = s * half[side]
		p[(side + 1) % 3] = u * (half[(side + 1) % 3] - edge)
		p[(side + 2) % 3] = v * (half[(side + 2) % 3] - edge)
		return p
	var face := func(points: Array, normal: Vector3) -> void:
		var flat := normal.abs().max_axis_index()
		var a := long if long != flat else (flat + 1) % 3
		var b := 3 - flat - a
		if (points[1] - points[0]).cross(points[2] - points[0]).dot(normal) > 0.0:
			points.reverse()
		for i: int in ([0, 1, 2, 0, 2, 3] if points.size() == 4 else [0, 1, 2]):
			tool.set_normal(place.basis * normal)
			tool.set_uv(Vector2(points[i][a], points[i][b] * 2.0) / 0.62 + shift)
			tool.add_vertex(place * (points[i] as Vector3))
	for side in 3:
		for s: float in [-1.0, 1.0]:
			var out := Vector3.ZERO
			out[side] = s
			face.call([corner.call(side, s, -1, -1), corner.call(side, s, 1, -1), corner.call(side, s, 1, 1), corner.call(side, s, -1, 1)], out)
			# the slanted strip to the next side
			var next := (side + 1) % 3
			for t: float in [-1.0, 1.0]:
				var slant := Vector3.ZERO
				slant[side] = s
				slant[next] = t
				face.call([corner.call(side, s, t, -1), corner.call(side, s, t, 1), corner.call(next, t, 1, s), corner.call(next, t, -1, s)], slant.normalized())
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				face.call([corner.call(0, x, y, z), corner.call(1, y, z, x), corner.call(2, z, x, y)], Vector3(x, y, z).normalized())


func _put(mesh: PrimitiveMesh, at: Vector3, look: String, turn: Basis) -> void:
	_into(look, "round").append_from(mesh, 0, Transform3D(turn, at))


func _rod(radius: float, long: float, at: Vector3, look: String, turn := Vector3.ZERO) -> void:
	_cone(radius, radius, long, at, look, turn)


func _cone(below: float, above: float, long: float, at: Vector3, look: String, turn := Vector3.ZERO, lid := true) -> void:
	var cone := CylinderMesh.new()
	cone.bottom_radius = below
	cone.top_radius = above
	cone.height = long
	cone.radial_segments = 8 if maxf(below, above) < 0.005 else 20
	cone.rings = 1
	cone.cap_bottom = lid
	_put(cone, at, look, _turned(turn))


func _bar(from: Vector3, to: Vector3, radius: float, look: String) -> void:
	var rod := CylinderMesh.new()
	rod.bottom_radius = radius
	rod.top_radius = radius
	rod.height = from.distance_to(to)
	rod.radial_segments = 10
	rod.rings = 1
	_put(rod, (from + to) / 2.0, look, Basis(Quaternion(Vector3.UP, from.direction_to(to))))


func _ball(radius: float, at: Vector3, look: String) -> void:
	var ball := SphereMesh.new()
	ball.radius = radius
	ball.height = radius * 2.0
	ball.radial_segments = 16
	ball.rings = 8
	_put(ball, at, look, Basis.IDENTITY)


func _ring(inner: float, outer: float, at: Vector3, look: String, turn := Vector3.ZERO) -> void:
	var ring := TorusMesh.new()
	ring.inner_radius = inner
	ring.outer_radius = outer
	ring.rings = 20
	ring.ring_segments = 8
	_put(ring, at, look, _turned(turn))


func _bolt(at: Vector3, turn := Vector3.ZERO) -> void:
	var head := CylinderMesh.new()
	head.bottom_radius = 0.010
	head.top_radius = 0.009
	head.height = 0.008
	head.radial_segments = 6
	head.rings = 1
	_put(head, at, "iron", _turned(turn))


func _wrench(at: Vector3, long: float, turn: Vector3) -> void:
	var way := _turned(turn)
	_box(Vector3(long * 0.075, long * 0.8, 0.006), at, "steel", turn, 0.002)
	_ring(long * 0.045, long * 0.095, at + way * Vector3(0, long * 0.46, 0), "steel", (way * _turned(Vector3(90, 0, 0))).get_euler() * 180.0 / PI)
	for side: float in [-1.0, 1.0]:  # the open end
		_box(Vector3(long * 0.06, long * 0.15, 0.007), at + way * Vector3(side * long * 0.065, -long * 0.47, 0), "steel", (way * _turned(Vector3(0, 0, side * 16.0))).get_euler() * 180.0 / PI, 0.002)
	_box(Vector3(long * 0.16, long * 0.07, 0.007), at + way * Vector3(0, -long * 0.40, 0), "steel", turn, 0.002)


## A flat picture: lying down, or against the wall.
func _sheet(size: Vector2, at: Vector3, look: String, yaw: float, upright := false) -> void:
	var sheet := PlaneMesh.new()
	sheet.size = size
	_put(sheet, at, look, _turned(Vector3(90, 0, 0)) if upright else _turned(Vector3(0, yaw, 0)))


func _saw(at: Vector3) -> void:
	var tool := _into("steel", "block")
	var low := PackedVector2Array()
	for k in 31:  # teeth
		low.append(Vector2(-0.19 + k * 0.0115, -0.035 - k * 0.0004 + (0.006 if k % 2 else 0.0)))
	for k in 30:
		var top_a := Vector2(low[k].x, 0.012 + k * 0.0009)
		var top_b := Vector2(low[k + 1].x, 0.012 + (k + 1) * 0.0009)
		for p: Vector2 in [low[k], top_a, top_b, low[k], top_b, low[k + 1]]:
			tool.set_normal(Vector3(0, 0, 1))
			tool.set_uv(p / 0.3)
			tool.add_vertex(at + Vector3(p.x, p.y, 0.002))
	_box(Vector3(0.085, 0.10, 0.020), at + Vector3(0.185, -0.005, 0.002), "handle", Vector3(0, 0, -10), 0.007)
	_box(Vector3(0.030, 0.050, 0.0215), at + Vector3(0.190, -0.005, 0.002), "black", Vector3(0, 0, -10), 0.003)
