class_name WardZero
extends Node3D
## Ward Zero: the secret hospital wing behind the lab. A long hallway, the nurses' station
## and a room with six beds, all built here from simple shapes. This node sits on the floor
## where the hallway starts; the hallway goes to -Z (26 m), the ward is on its +X side.
##
## The wheelchair: it waits at the far end. Once you've been in the ward it stands outside
## the door, looking in, and on your way out it's behind you. It only ever moves when you
## aren't looking. Every computer does this by itself; it's only for looks.

const WALL := 1.4
const HIGH := 3.05
const WARD := Rect2(1.85, -26.0, 6.35, 8.0)  # x, z, wide, deep
const LINO := preload("res://assets/materials/lino_floor.tres")
const BUZZ := preload("res://assets/audio/fluorescent_buzz.wav")
const SQUEAK := preload("res://assets/audio/wheel_squeak.wav")
const BEEP := preload("res://assets/audio/heart_beep.wav")
## Where the wheelchair stands: [place, turn].
const STOPS: Array = [[Vector3(-0.55, 0, -24.6), 12.0], [Vector3(0.55, 0, -20.05), 90.0], [Vector3(0.25, 0, -13.2), 2.0]]

var _kit := ShapeKit.new()
var _rng := RandomNumberGenerator.new()
var _chair := Node3D.new()
var _stop := 0
var _ward_time := 0.0
var _clock := 0.0
var _lamps: Array = []  # [light, glowing material, strength, kind]
var _exit: StandardMaterial3D
var _exit_light: OmniLight3D
var _squeak := AudioStreamPlayer3D.new()
var _beep := AudioStreamPlayer3D.new()
var _beep_wait := 1.0
var _dot: MeshInstance3D

var _steel := ShapeKit.paint(Color(0.36, 0.37, 0.36), 0.38, 0.8)
var _rust := ShapeKit.surface("rusty_metal", 1.3, Color(0.60, 0.47, 0.38))
var _door := ShapeKit.surface("rusty_metal", 0.7, Color(0.30, 0.34, 0.30), 0.8)
var _black := ShapeKit.paint(Color(0.018, 0.018, 0.02), 0.6)
var _void := ShapeKit.paint(Color(0.004, 0.004, 0.005), 1.0)
var _cloth := ShapeKit.surface("plaster", 1.6, Color(0.44, 0.43, 0.36))
var _curtain := ShapeKit.surface("plaster", 1.1, Color(0.27, 0.35, 0.30))
var _leather := ShapeKit.paint(Color(0.10, 0.045, 0.03), 0.5)
var _tile := ShapeKit.surface("plaster", 0.9, Color(0.40, 0.39, 0.33))
var _wood := ShapeKit.surface("wood", 1.0, Color(0.42, 0.33, 0.26))
var _paper := ShapeKit.paint(Color(0.50, 0.46, 0.36), 0.95)
var _blood := ShapeKit.paint(Color(0.085, 0.004, 0.003), 0.34)
var _glass := ShapeKit.paint(Color(0.45, 0.55, 0.50, 0.22), 0.06)


func _ready() -> void:
	_rng.seed = 700
	_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for thin: StandardMaterial3D in [_glass, _cloth, _curtain]:
		thin.cull_mode = BaseMaterial3D.CULL_DISABLED
	_walls()
	_floors()
	_hall()
	_nurses()
	_ward()
	_soda_machine()
	_kit.finish(self)
	for node in get_children():
		if node is MeshInstance3D:
			(node as MeshInstance3D).visibility_range_end = 46.0
	_wheelchair()
	_ending()
	_squeak.stream = SQUEAK
	_squeak.unit_size = 5.0
	_chair.add_child(_squeak)
	_beep.stream = BEEP
	_beep.unit_size = 3.0
	_beep.max_distance = 16.0
	_beep.volume_db = -6.0
	_beep.position = Vector3(7.4, 1.25, -23.9)
	add_child(_beep)


## The hospital pack's pictures (private, see .gitignore); null when they aren't there.
func _pack_look(shader: String, pictures: Dictionary) -> ShaderMaterial:
	var look := ShaderMaterial.new()
	look.shader = load("res://assets/shaders/%s.gdshader" % shader)
	for slot: String in pictures:
		var path := "res://assets/textures/hospital_dl/%s.jpg" % pictures[slot]
		if not ResourceLoader.exists(path):
			return null
		look.set_shader_parameter(slot, load(path))
	return look


## One of the pack's models (private too; only the old-looking ones, no modern machines), standing at `at`, facing +Z before the turn.
## Gives null when it isn't there, so the caller can build our own instead.
func _prop(model: String, at: Vector3, turn: float, block := Vector3.ZERO) -> Node3D:
	var path := "res://assets/models/hospital/%s" % model
	if not ResourceLoader.exists(path + ".glb") or not ResourceLoader.exists(path + "_base.jpg"):
		return null
	var node := (load(path + ".glb") as PackedScene).instantiate() as Node3D
	node.position = at
	node.rotation_degrees.y = turn
	add_child(node)
	var look := StandardMaterial3D.new()
	look.albedo_texture = load(path + "_base.jpg")
	look.albedo_color = Color(0.72, 0.70, 0.64)  # (it has been down here for sixty years)
	look.roughness = 0.75
	if ResourceLoader.exists(path + "_orm.jpg"):
		var orm := load(path + "_orm.jpg") as Texture2D
		look.roughness = 1.0
		look.roughness_texture = orm
		look.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		look.metallic = 1.0
		look.metallic_texture = orm
		look.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	for part: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		part.visibility_range_end = 46.0
		for i in part.mesh.get_surface_count():
			part.set_surface_override_material(i, look if i == 0 else _glass)
	if block != Vector3.ZERO:
		_kit.at(at.x, at.y, at.z, turn)
		_kit.solid(self, Vector3(0, block.y / 2.0, 0), block)
	return node


## A stain from the pack on a wall: `toward` points into the room.
func _stain(picture: String, at: Vector3, toward: Vector3, size: Vector2) -> void:
	var path := "res://assets/textures/hospital_dl/%s.webp" % picture
	if not ResourceLoader.exists(path):
		return
	var decal := Decal.new()
	decal.texture_albedo = load(path)
	decal.size = Vector3(size.x, 0.3, size.y)
	var side := Vector3.UP.cross(toward)
	decal.transform = Transform3D(Basis(side, toward, Vector3.DOWN), at)
	decal.modulate = Color(0.55, 0.52, 0.46)
	decal.distance_fade_enabled = true
	decal.distance_fade_begin = 16.0
	decal.distance_fade_length = 6.0
	add_child(decal)


func _walls() -> void:
	var paints := {}
	for paint: String in ["cream_a", "cream_b", "cream_c", "cream_d", "cream_c_n", "cream_d_n", "green_a", "green_b", "green_c", "green_b_n", "green_c_n"]:
		paints[paint] = paint
	var pack := _pack_look("hospital_wall", paints)
	if pack == null:
		return
	pack.set_shader_parameter("grime", preload("res://assets/textures/grime_noise.png"))
	pack.set_shader_parameter("floor_y", global_position.y)
	# every wall in here shares this one material, so dressing it dresses them all
	var wall := load("res://assets/materials/ward_wall.tres") as ShaderMaterial
	wall.shader = pack.shader
	for value: Dictionary in pack.shader.get_shader_uniform_list():
		var given: Variant = pack.get_shader_parameter(value.name)
		if given != null:
			wall.set_shader_parameter(value.name, given)
	_door.albedo_texture = load("res://assets/textures/hospital_dl/frame_paint.jpg")
	_door.albedo_color = Color(0.40, 0.47, 0.40)
	for s: Array in [
			["mold_b", Vector3(-WALL, 2.1, -8.6), Vector3.RIGHT, Vector2(1.8, 1.8)], ["leak_b", Vector3(-WALL, 1.95, -13.3), Vector3.RIGHT, Vector2(1.9, 1.9)],
			["leak_a", Vector3(WALL, 1.95, -12.6), Vector3.LEFT, Vector2(1.8, 1.8)], ["mold_a", Vector3(WALL, 1.5, -17.6), Vector3.LEFT, Vector2(1.7, 1.7)],
			["mold_b", Vector3(-WALL, 2.0, -18.8), Vector3.RIGHT, Vector2(2.0, 2.0)], ["leak_b", Vector3(WALL, 1.95, -22.6), Vector3.LEFT, Vector2(1.9, 1.9)],
			["mold_a", Vector3(-WALL, 0.9, -4.4), Vector3.RIGHT, Vector2(1.5, 1.5)], ["mold_b", Vector3(WARD.end.x, 2.0, -22.3), Vector3.LEFT, Vector2(2.4, 2.0)]]:
		_stain(s[0], s[1], s[2], s[3])


func _floors() -> void:
	var floor_look: Material = _pack_look("hospital_floor", {"worn": "floor_a", "worn_n": "floor_a_n", "worn_orm": "floor_a_orm", "stained": "floor_b", "stained_n": "floor_b_n", "broken": "floor_c", "broken_n": "floor_c_n", "broken_orm": "floor_c_orm"})
	if floor_look:
		(floor_look as ShaderMaterial).set_shader_parameter("grime", preload("res://assets/textures/grime_noise.png"))
	else:
		floor_look = LINO
	for area: Array in [[0.0, -13.0, 2.8, 26.0], [2.7, -6.4, 2.7, 4.0], [5.03, -22.0, 6.35, 8.0], [1.6, -20.0, 0.62, 1.6], [-2.45, -2.0, 2.1, 2.0]]:
		var lino := MeshInstance3D.new()
		var flat := PlaneMesh.new()
		flat.size = Vector2(area[2], area[3])
		lino.mesh = flat
		lino.material_override = floor_look
		lino.position = Vector3(area[0], 0.012, area[1])
		add_child(lino)
	# A hanging ceiling: tiles in a thin metal grid. Some have come down.
	for area: Array in [[-WALL, WALL, -26.0, 0.0, 4, 37], [WARD.position.x, WARD.end.x, -26.0, -18.0, 9, 11]]:
		var wide: float = (area[1] - area[0]) / area[4]
		var deep: float = (area[3] - area[2]) / area[5]
		var above: Material = _pack_look("hospital_ceiling", {"tiles": "ceiling", "tiles_n": "ceiling_n"})
		if above:
			var from := global_position + Vector3(area[0], 0, area[2])
			(above as ShaderMaterial).set_shader_parameter("corner", Vector2(from.x, from.z))
			(above as ShaderMaterial).set_shader_parameter("tile", Vector2(wide, deep))
		else:
			above = _tile
		for i: int in area[4]:
			for j: int in area[5]:
				var at := Vector3(area[0] + (i + 0.5) * wide, 2.86, area[2] + (j + 0.5) * deep)
				var luck := _rng.randf()
				if luck < 0.10:
					continue
				var tilt := Vector3.ZERO
				if luck < 0.15:
					tilt = Vector3(_rng.randf_range(0.2, 0.5), 0, _rng.randf_range(-0.2, 0.2))
					at.y -= 0.12
				_kit.box(at, Vector3(wide - 0.02, 0.015, deep - 0.02), above, tilt)
				if luck > 0.965:  # one that fell
					_kit.box(Vector3(at.x, 0.03, at.z), Vector3(wide * 0.8, 0.02, deep * 0.7), above, Vector3(0.05, luck * 60.0, 0.04))
		for i: int in area[4] + 1:
			_kit.box(Vector3(area[0] + i * wide, 2.845, (area[2] + area[3]) / 2.0), Vector3(0.025, 0.012, area[3] - area[2]), _steel)
		for j: int in area[5] + 1:
			_kit.box(Vector3((area[0] + area[1]) / 2.0, 2.845, area[2] + j * deep), Vector3(area[1] - area[0], 0.012, 0.025), _steel)


func _hall() -> void:
	# doors that don't open: [side, how far, the number on it, light behind the window]
	for d: Array in [[-1, -6.2, "01", 0], [-1, -10.6, "02", 0], [1, -14.9, "03", 0], [-1, -15.8, "04", 1], [-1, -21.4, "05", 0]]:
		_room_door(d[0], d[1], d[2], d[3])
	# a wooden handrail along both walls, where there are no doors
	for r: Array in [[-1, -3.2, -5.5], [-1, -6.9, -9.9], [-1, -11.3, -15.1], [-1, -16.5, -20.7], [-1, -22.1, -25.8], [1, -0.2, -4.3], [1, -12.0, -14.2], [1, -15.6, -19.0], [1, -21.0, -25.8]]:
		var x: float = r[0] * (WALL - 0.07)
		_kit.here = Transform3D.IDENTITY
		_kit.box(Vector3(x, 0.92, (r[1] + r[2]) / 2.0), Vector3(0.045, 0.11, absf(r[2] - r[1])), _wood)
		var z: float = r[1] - 0.15
		while z > r[2]:
			_kit.box(Vector3(x + r[0] * 0.04, 0.9, z), Vector3(0.05, 0.05, 0.04), _rust)
			z -= 1.1
	# lamps in the ceiling: [how far, 0 dead / 1 flickers / 2 nearly dead]
	for l: Array in [[-2.2, 1], [-6.4, 0], [-10.8, 2], [-15.4, 1], [-18.4, 2], [-22.2, 0]]:
		_lamp(Vector3(0, 2.80, l[0]), l[1], false)
	_gurney(-0.95, -12.7, 4.0, true)
	if not _prop("Trolley_Stretcher_Toppled", Vector3(0.84, 0, -23.3), 172.0, Vector3(0.9, 0.7, 2.0)):
		_gurney(0.92, -23.4, -7.0, false)
	_kit.here = Transform3D.IDENTITY
	for z: float in [-2.75, -3.35]:
		_prop("Chair_Stacking_Grey_Steel", Vector3(1.04, 0, z), -90.0 + z * 3.0, Vector3(0.45, 0.8, 0.5))
	_prop("Chair_Stacking_Grey_Steel_Toppled", Vector3(0.72, 0, -4.35), 35.0)
	_prop("Box_Medical_Supply_Stack_Open", Vector3(-1.05, 0, -4.4), 80.0, Vector3(0.5, 0.6, 0.5))
	_prop("Cart_Medication_Locking_Blue_Pried", Vector3(-1.0, 0, -8.3), 84.0, Vector3(0.75, 1.0, 0.55))
	_prop("Bag_Waste_Yellow_Tied", Vector3(-1.08, 0, -14.35), 40.0)
	_prop("Bag_Waste_Yellow_Tied", Vector3(-0.85, 0, -14.85), 200.0)
	_prop("Cart_Linen_Hamper", Vector3(1.08, 0, -13.2), 20.0, Vector3(0.45, 0.8, 0.45))
	_prop("Bin_Pedal_Clinical", Vector3(-1.15, 0, -17.1), 90.0, Vector3(0.4, 0.7, 0.4))
	_prop("Placard_Clean_Your_Hands", Vector3(-WALL, 1.62, -7.5), 90.0)
	_prop("Placard_No_Entry", Vector3(WALL, 1.6, -18.75), -90.0)
	for p: Array in [["Papers_Scattered_Floor", 0.3, -3.6, 20.0], ["Papers_Scattered_Floor", -0.35, -9.5, 140.0], ["Papers_Scattered_Floor", -0.2, -21.6, 260.0],
			["Paper_Document_Curled_A", 0.1, -6.9, 50.0], ["Paper_Document_Curled_B", 0.45, -12.0, 170.0], ["Paper_Document_Curled_C", -0.7, -18.2, -30.0], ["Patient_Chart_Clipboard", 0.25, -5.2, 65.0],
			["Weeds_Clump_Pavement_Crack_A", 1.28, -8.95, 0.0], ["Weeds_Clump_Pavement_Crack_A", -1.28, -12.0, 80.0], ["Weeds_Clump_Pavement_Crack_A", -1.25, -25.4, 200.0]]:
		_prop(p[0], Vector3(p[1], 0.014, p[2]), p[3])
	_kit.here = Transform3D.IDENTITY
	# wires hanging out of the holes
	for w: Array in [[0.4, -7.4, 1.1], [-0.6, -17.6, 0.8], [0.9, -21.8, 1.3], [-0.2, -9.0, 0.6]]:
		for i in 3:
			var last := Vector3(w[0] + i * 0.04, HIGH, w[1])
			for q in range(1, 9):
				var k := q / 8.0
				var next := Vector3(w[0] + i * 0.04 + sin(k * 3.0 + i) * 0.12, HIGH - k * w[2] * (1.0 - i * 0.18), w[1] + cos(k * 2.0 + i * 2.0) * 0.1)
				_kit.bar(last, next, 0.007, _black, 5)
				last = next
	# papers and grit on the floor
	for i in 34:
		var spot := Vector3(_rng.randf_range(-1.25, 1.25), 0.026, _rng.randf_range(-25.5, -0.5))
		if i % 3 == 0:
			_kit.box(spot, Vector3(0.21, 0.002, 0.29), _paper, Vector3(0, _rng.randf() * TAU, 0))
		else:
			_kit.ball(spot, _rng.randf_range(0.01, 0.035), _tile, Vector3(1.4, 0.6, 1.0))
	# somebody was dragged down the hall and into the ward
	for smear: Array in [[Vector3(0.15, 0.022, -14.6), Vector2(1.1, 10.6), 0.0, 0.22, 0.0], [Vector3(1.55, 0.024, -19.95), Vector2(0.9, 3.2), PI / 2, 0.06, 0.37]]:
		var blood := MeshInstance3D.new()
		var flat := PlaneMesh.new()
		flat.size = smear[1]
		blood.mesh = flat
		var look := ShaderMaterial.new()
		look.shader = preload("res://assets/shaders/blood_drag.gdshader")
		look.set_shader_parameter("grime", preload("res://assets/textures/grime_noise.png"))
		look.set_shader_parameter("size", smear[1])
		look.set_shader_parameter("wander", smear[3])
		look.set_shader_parameter("shift", smear[4])
		blood.material_override = look
		blood.position = smear[0]
		blood.rotation.y = smear[2]
		add_child(blood)


func _room_door(side: int, z: float, number: String, lit: int) -> void:
	_kit.at(side * WALL, 0, z, -90.0 * side)
	var pane := ShapeKit.paint(Color(0.55, 0.03, 0.02), 0.3, 0.0, 1.1) if lit else _void
	if _prop("Door_Leaf_Hospital_Vision_0m92_S", _kit.here * Vector3(-0.457, 0, 0.09), -90.0 * side):
		_kit.box(Vector3(0, 1.17, 0.0), Vector3(1.12, 2.36, 0.10), _rust)
		_kit.box(Vector3(0.003, 1.575, 0.054), Vector3(0.21, 0.78, 0.008), pane)
	else:
		_own_door(pane)
	_kit.box(Vector3(0, 0.75, 0.135), Vector3(1.16, 0.06, 0.03), _steel)  # barred from outside
	_kit.solid(self, Vector3(0, 1.1, 0.0), Vector3(1.16, 2.2, 0.16))
	_text(number, _kit.here * Transform3D(Basis(), Vector3(-0.30, 1.75, 0.093)), 0.0022, 64, Color(0.09, 0.08, 0.07))
	if lit:
		var glow := OmniLight3D.new()
		glow.light_color = Color(1.0, 0.08, 0.04)
		glow.light_energy = 0.55
		glow.omni_range = 2.4
		glow.position = _kit.here * Vector3(0, 1.62, 0.4)
		add_child(glow)


func _own_door(pane: Material) -> void:
	_kit.box(Vector3(0, 1.08, 0.0), Vector3(1.16, 2.24, 0.10), _rust)
	_kit.box(Vector3(0, 1.05, 0.045), Vector3(0.98, 2.10, 0.05), _door)
	_kit.box(Vector3(0, 0.22, 0.073), Vector3(0.88, 0.32, 0.008), _steel)  # kick plate
	_kit.box(Vector3(0, 1.62, 0.066), Vector3(0.36, 0.46, 0.018), _rust)
	_kit.box(Vector3(0, 1.62, 0.071), Vector3(0.28, 0.38, 0.018), pane)
	for i in 5:
		_kit.bar(Vector3(-0.14 + i * 0.07, 1.43, 0.083), Vector3(-0.14 + i * 0.07, 1.81, 0.083), 0.004, _steel, 5)
	_kit.box(Vector3(0.38, 1.0, 0.075), Vector3(0.07, 0.20, 0.012), _steel)
	_kit.bar(Vector3(0.38, 1.04, 0.08), Vector3(0.38, 1.04, 0.13), 0.011, _steel)
	_kit.bar(Vector3(0.38, 1.04, 0.13), Vector3(0.25, 1.04, 0.13), 0.011, _steel)


func _text(words: String, place: Transform3D, size: float, big: int, color: Color) -> void:
	var sign_ := Label3D.new()
	sign_.text = words
	sign_.pixel_size = size
	sign_.font_size = big
	sign_.modulate = color
	sign_.outline_size = 0
	sign_.shaded = true
	sign_.double_sided = false
	sign_.transform = place
	sign_.visibility_range_end = 25.0
	add_child(sign_)


func _lamp(at: Vector3, kind: int, hanging: bool) -> void:
	_kit.here = Transform3D(Basis.from_euler(Vector3(0.32 if hanging else 0.0, 0, 0.1 if hanging else 0.0)), at - Vector3(0, 0.28 if hanging else 0.0, 0))
	var tube := ShapeKit.paint(Color(0.62, 0.66, 0.60), 0.3)
	var panel := _prop("Light_Troffer_2x4_" + ("Flicker" if kind > 0 else "Diffuser_Open" if at.z > -10.0 else "Dead"), at + Vector3(0, 0.01, 0), 90.0)
	if panel:
		tube = (panel.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).get_surface_override_material(0)
		if kind > 0:
			tube.emission_enabled = true
			tube.emission_texture = load("res://assets/models/hospital/Light_Troffer_2x4_Flicker_glow.jpg")
	else:
		_kit.box(Vector3.ZERO, Vector3(0.34, 0.06, 1.25), _steel)
		if kind > 0:
			tube = ShapeKit.paint(Color(0.80, 0.95, 0.84), 0.3, 0.0, 2.2)
		for x: float in [-0.08, 0.08]:
			_kit.tube(Vector3(x, -0.045, 0), 0.016, 1.15, tube, Vector3(PI / 2, 0, 0))
	if kind == 0:
		return
	var light := OmniLight3D.new()
	light.light_color = Color(0.76, 0.93, 0.80)
	light.omni_range = 7.0
	light.shadow_enabled = kind == 1
	light.position = at - Vector3(0, 0.25, 0)
	light.distance_fade_enabled = true
	light.distance_fade_begin = 24.0
	add_child(light)
	var buzz := AudioStreamPlayer3D.new()
	buzz.stream = BUZZ
	buzz.volume_db = -20.0
	buzz.max_distance = 9.0
	buzz.position = light.position
	add_child(buzz)
	buzz.finished.connect(buzz.play)
	buzz.play()
	_lamps.append([light, tube, (0.75 if at.x > 2.0 else 1.15) if kind == 1 else 0.8, kind])


## A bed on wheels. With `used`, somebody lies under the sheet.
func _gurney(x: float, z: float, turn: float, used: bool) -> void:
	_kit.at(x, 0, z, turn)
	_kit.box(Vector3(0, 0.74, 0), Vector3(0.62, 0.09, 1.9), _leather)
	_kit.box(Vector3(0, 0.67, 0), Vector3(0.66, 0.04, 1.96), _steel)
	for sx: float in [-0.29, 0.29]:
		for sz: float in [-0.78, 0.78]:
			_kit.bar(Vector3(sx, 0.67, sz), Vector3(sx, 0.12, sz * 0.9), 0.014, _steel)
			_kit.tube(Vector3(sx, 0.065, sz * 0.9), 0.062, 0.03, _black, Vector3(0, 0, PI / 2))
		_kit.bar(Vector3(sx, 0.3, -0.72), Vector3(sx, 0.3, 0.72), 0.011, _steel)
		_kit.bar(Vector3(sx * 1.15, 0.95, -0.55), Vector3(sx * 1.15, 0.95, 0.55), 0.011, _steel)
		for sz: float in [-0.55, 0.0, 0.55]:
			_kit.bar(Vector3(sx * 1.15, 0.95, sz), Vector3(sx * 1.1, 0.69, sz), 0.008, _steel)
	for sz: float in [-0.35, 0.4]:  # straps hanging down
		_kit.box(Vector3(0.34, 0.55, sz), Vector3(0.006, 0.36, 0.05), _leather, Vector3(0, 0, 0.1))
	if used:
		_kit.sheet(func(u: float, v: float) -> Vector3:
			var along := (v - 0.5) * 1.95
			var out := (u - 0.5) * 1.15
			var body := 0.17 * exp(-pow(out / 0.17, 2.0)) * (0.75 + 0.25 * cos(along * 5.0)) * smoothstep(0.98, 0.80, absf(along))
			body += 0.10 * exp(-(pow(along + 0.78, 2.0) + out * out) / 0.014)  # head
			body += 0.09 * exp(-(pow(along - 0.86, 2.0) + pow(absf(out) - 0.08, 2.0)) / 0.006)  # feet
			var drop := maxf(0.0, absf(out) - 0.32)
			return Vector3(clampf(out, -0.335, 0.335) + signf(out) * drop * 0.12 + 0.012 * sin(along * 17.0) * minf(1.0, drop * 9.0), 0.80 + body - drop * 1.35, along), 44, 60, _cloth)
		for b: Array in [[0.02, -0.16, 0.13], [-0.07, 0.02, 0.10], [0.09, 0.05, 0.08], [0.0, -0.78, 0.05]]:
			_kit.ball(Vector3(b[0], 0.945 if b[1] > -0.7 else 1.02, b[1]), b[2], _blood, Vector3(0.75, 0.16, 1.2))
		_kit.bar(Vector3(-0.33, 0.78, -0.12), Vector3(-0.40, 0.50, -0.08), 0.030, _cloth)  # a hand slipped out
		_kit.ball(Vector3(-0.405, 0.46, -0.08), 0.042, ShapeKit.paint(Color(0.30, 0.29, 0.26), 0.6), Vector3(0.6, 1.3, 1.0))
		for f in 4:
			_kit.bar(Vector3(-0.405, 0.43, -0.105 + f * 0.018), Vector3(-0.41, 0.355, -0.108 + f * 0.02), 0.0075, ShapeKit.paint(Color(0.30, 0.29, 0.26), 0.6), 5)
	else:
		for b: Array in [[0.05, 0.2, 0.16], [-0.1, -0.1, 0.10], [0.1, 0.45, 0.09]]:
			_kit.ball(Vector3(b[0], 0.785, b[1]), b[2], _blood, Vector3(1.0, 0.05, 1.3))
	_kit.solid(self, Vector3(0, 0.5, 0), Vector3(0.7, 1.0, 1.98))


func _nurses() -> void:
	# The counter, open at the near end. A broken window above it.
	_kit.here = Transform3D.IDENTITY
	_kit.box(Vector3(1.62, 0.52, -6.95), Vector3(0.42, 1.04, 2.9), _wood)
	_kit.box(Vector3(1.60, 1.06, -6.95), Vector3(0.56, 0.05, 2.96), _tile)
	_kit.solid(self, Vector3(1.62, 0.55, -6.95), Vector3(0.52, 1.1, 2.95))
	_kit.box(Vector3(1.55, 2.62, -6.4), Vector3(0.10, 0.36, 4.0), _rust)
	for z: float in [-5.5, -6.95, -8.36]:
		_kit.box(Vector3(1.55, 1.76, z), Vector3(0.06, 1.38, 0.06), _rust)
	for s: Array in [[-5.52, 1.10, 0.5, 0.34], [-6.9, 2.40, -0.6, -0.5], [-6.99, 1.10, -0.7, 0.62], [-8.33, 2.42, 0.62, -0.7]]:
		_kit.sheet(func(u: float, v: float) -> Vector3: return Vector3(1.55, s[1] + s[3] * v * (1.0 - 0.6 * u), s[0] - absf(s[2]) * u * (1.0 if s[2] > 0.0 or s[0] < -7.5 else -1.0) * (1.0 if s[0] > -8.0 else -1.0)), 1, 1, _glass)
	# a desk lamp, a phone off the hook, a typewriter-sized pile of charts
	_kit.at(1.62, 1.085, -7.7, 90)
	_kit.box(Vector3(0, 0.05, 0), Vector3(0.22, 0.09, 0.2), _black)
	_kit.ring(Vector3(0, 0.10, 0.03), 0.03, 0.055, _steel)
	_kit.bar(Vector3(-0.24, 0.03, 0.12), Vector3(-0.42, 0.03, 0.2), 0.018, _black)
	for i in 9:
		_kit.box(Vector3(0.85 + _rng.randf_range(-0.02, 0.02), 0.012 + i * 0.022, 0), Vector3(0.24, 0.018, 0.31), _paper if i % 3 else _curtain, Vector3(0, _rng.randf_range(-0.25, 0.25), 0))
	# shelves of patient files on the back wall
	_kit.at(3.82, 0, -6.9, -90)
	_kit.box(Vector3(0, 1.0, -0.12), Vector3(2.4, 2.0, 0.02), _rust)
	for y: float in [0.08, 0.55, 1.02, 1.49, 1.96]:
		_kit.box(Vector3(0, y, 0), Vector3(2.4, 0.03, 0.28), _rust)
		var x := -1.12
		while y < 1.9 and x < 1.1:
			var thick := _rng.randf_range(0.02, 0.06)
			if _rng.randf() > 0.16:
				_kit.box(Vector3(x + thick / 2.0, y + 0.17, 0.02), Vector3(thick * 0.92, 0.30, 0.22), [_paper, _wood, _curtain, _leather][_rng.randi() % 4], Vector3(0, 0, _rng.randf_range(-0.08, 0.08)))
			else:
				x += 0.12
			x += thick + 0.004
	_kit.solid(self, Vector3(0, 1.0, 0), Vector3(2.4, 2.0, 0.32))
	# the notice board
	var board := MeshInstance3D.new()
	var flat := QuadMesh.new()
	flat.size = Vector2(1.6, 1.0)
	board.mesh = flat
	var look := StandardMaterial3D.new()
	look.albedo_texture = load("res://assets/textures/ward/board.jpg")
	look.roughness = 0.95
	board.material_override = look
	board.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(2.8, 1.55, -4.44))
	add_child(board)
	_kit.here = Transform3D.IDENTITY
	_kit.box(Vector3(2.8, 1.55, -4.42), Vector3(1.7, 1.1, 0.03), _wood)
	_prop("Patient_Chart_Clipboard", Vector3(1.62, 1.09, -6.3), 72.0)
	_prop("Paper_Document_Curled_B", Vector3(1.58, 1.09, -5.85), 110.0)
	_prop("Papers_Scattered_Floor", Vector3(2.6, 0.014, -7.6), 60.0)
	_prop("Box_Medical_Supply_Tipped_Spilled", Vector3(3.1, 0, -5.4), -50.0)
	_fallen_chair()
	_text("NURSES", Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(1.49, 2.62, -6.4)), 0.003, 72, Color(0.62, 0.58, 0.46))


func _fallen_chair() -> void:
	_kit.here = Transform3D(Basis.from_euler(Vector3(PI / 2.0, 0.6, 0)), Vector3(2.75, 0.24, -6.6))
	_kit.box(Vector3(0, 0.45, 0), Vector3(0.42, 0.04, 0.42), _leather)
	_kit.box(Vector3(0, 0.78, -0.2), Vector3(0.42, 0.34, 0.03), _leather)
	for sx: float in [-0.19, 0.19]:
		for sz: float in [-0.19, 0.19]:
			_kit.bar(Vector3(sx, 0, sz), Vector3(sx, 0.62 if sz < 0.0 else 0.45, sz), 0.012, _steel)


func _ward() -> void:
	# doorway trim
	_kit.here = Transform3D.IDENTITY
	for z: float in [-19.16, -20.84]:
		_kit.box(Vector3(1.38, 1.17, z), Vector3(0.10, 2.36, 0.12), _rust)
	_kit.box(Vector3(1.38, 2.36, -20.0), Vector3(0.10, 0.12, 1.8), _rust)
	_text("WARD ZERO", Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(1.36, 2.62, -20.0)), 0.0034, 80, Color(0.55, 0.10, 0.07))
	# six beds: three along each side wall
	for i in 6:
		var x := 3.5 + (i % 3) * 1.85
		var near := i < 3
		_bed(x, -18.9 if near else -25.1, 180.0 if near else 0.0, i)
	_lamp(Vector3(5.0, 2.80, -22.0), 1, false)
	_prop("Cabinet_Instrument_Stainless_1m2_Looted", Vector3(WARD.position.x + 0.03, 0, -22.9), 90.0, Vector3(1.2, 1.9, 0.5))
	_prop("Bag_Waste_Yellow_Tied", Vector3(2.3, 0, -25.4), 100.0)
	_prop("Trolley_Instrument_Stainless_Empty", Vector3(6.28, 0, -20.35), 80.0, Vector3(0.75, 0.9, 0.45))
	_prop("Wheelchair_Steel_Navy_Sling_Broken", Vector3(3.2, 0, -22.7), 130.0, Vector3(0.6, 0.8, 0.8))
	_prop("Wheel_Wheelchair_Detached", Vector3(3.9, 0.014, -21.9), 0.0)
	_prop("Pillow_Ticking_Stained", Vector3(4.6, 0.012, -23.2), 40.0)
	_prop("Papers_Scattered_Floor", Vector3(5.2, 0.014, -22.6), 200.0)
	_prop("Patient_Chart_Clipboard", Vector3(6.3, 0.014, -22.3), 30.0)
	# the big bed at the end: number 7, bent open from inside
	_kit.at(7.55, 0, -22.0, -90)
	_kit.box(Vector3(0, 0.50, 0), Vector3(1.5, 0.12, 1.1), _leather)
	_kit.solid(self, Vector3(0, 0.45, 0), Vector3(1.6, 0.9, 1.2))
	for sx: float in [-0.78, 0.78]:
		var last := Vector3(sx, 0.0, 0.52)
		for q in range(1, 10):
			var k := q / 9.0
			var next := Vector3(sx + signf(sx) * 0.28 * sin(k * PI) , 0.25 + 1.0 * sin(k * PI * 0.9), 0.52 - k * 1.05)
			_kit.bar(last, next, 0.022, _rust)
			last = next
	for sx: float in [-0.5, -0.1, 0.35]:  # torn straps
		_kit.box(Vector3(sx, 0.40, 0.58), Vector3(0.11, 0.42, 0.012), _leather, Vector3(0.15, 0, 0.12))
		_kit.box(Vector3(sx, 0.57, 0.2), Vector3(0.11, 0.012, 0.42), _leather, Vector3(0, 0.2, 0))
	_kit.ball(Vector3(0, 0.56, 0.05), 0.40, _blood, Vector3(1.3, 0.03, 0.9))
	# claw marks in the wall above it, right up to the ceiling
	for i in 5:
		var last := Vector3(-0.55 + i * 0.17, 2.75, -0.63)
		for q in range(1, 9):
			var k := q / 8.0
			var next := Vector3(-0.55 + i * 0.17 + 0.42 * k + 0.02 * sin(k * 13.0 + i), 2.75 - 1.35 * k * (1.0 - 0.07 * absf(i - 2.0)), -0.63)
			_kit.bar(last, next, 0.016 * (1.15 - k), _void, 5)
			last = next
	_text("7", _kit.here * Transform3D(Basis(), Vector3(-0.98, 1.6, -0.635)), 0.006, 120, Color(0.42, 0.07, 0.05))
	# the heart monitor next to it still works
	_kit.at(7.55, 0, -23.75, -90)
	_kit.box(Vector3(0, 0.5, 0), Vector3(0.5, 1.0, 0.4), _rust)
	_kit.box(Vector3(0, 1.2, 0), Vector3(0.46, 0.38, 0.36), _curtain)
	_kit.box(Vector3(-0.04, 1.22, 0.183), Vector3(0.30, 0.24, 0.006), _void)
	_kit.box(Vector3(-0.04, 1.22, 0.187), Vector3(0.28, 0.004, 0.002), ShapeKit.paint(Color(0.1, 0.9, 0.3), 0.4, 0.0, 1.6))
	for y: float in [1.1, 1.2, 1.3]:
		_kit.tube(Vector3(0.17, y, 0.19), 0.017, 0.02, _black, Vector3(PI / 2, 0, 0))
	_kit.solid(self, Vector3(0, 0.7, 0), Vector3(0.5, 1.4, 0.4))
	_dot = MeshInstance3D.new()
	var spot := BoxMesh.new()
	spot.size = Vector3(0.010, 0.10, 0.003)
	_dot.mesh = spot
	_dot.material_override = ShapeKit.paint(Color(0.3, 1.0, 0.45), 0.4, 0.0, 4.0)
	_dot.transform = _kit.here * Transform3D(Basis(), Vector3(-0.04, 1.22, 0.189))
	add_child(_dot)
	var green := OmniLight3D.new()
	green.light_color = Color(0.25, 1.0, 0.45)
	green.light_energy = 0.4
	green.omni_range = 2.6
	green.position = _kit.here * Vector3(0, 1.25, 0.5)
	add_child(green)


func _bed(x: float, z: float, turn: float, which: int) -> void:
	_kit.at(x, 0, z, turn)
	for s: float in [-0.72, 0.98]:  # head end and foot end
		var tall := 1.05 if s < 0.0 else 0.80
		for sx: float in [-0.42, 0.42]:
			_kit.bar(Vector3(sx, 0, s), Vector3(sx, tall, s), 0.018, _rust)
		_kit.bar(Vector3(-0.42, tall, s), Vector3(0.42, tall, s), 0.018, _rust)
		for i in 5:
			_kit.bar(Vector3(-0.28 + i * 0.14, 0.42, s), Vector3(-0.28 + i * 0.14, tall, s), 0.007, _rust, 5)
	_kit.box(Vector3(0, 0.40, 0.13), Vector3(0.86, 0.05, 1.72), _rust)
	_kit.box(Vector3(0, 0.49, 0.13), Vector3(0.80, 0.13, 1.66), _cloth)
	if not _prop("Pillow_Ticking_Stained", _kit.here * Vector3(0.02, 0.552, -0.48), turn + which * 7.0 - 12.0):
		_kit.ball(Vector3(0, 0.60, -0.50), 0.22, _cloth, Vector3(1.3, 0.28, 0.72))
	if which % 3 != 2:
		_prop("Locker_Bedside_Ward", _kit.here * Vector3(-0.70, 0, -0.58), turn)
	if which in [1, 3]:
		_kit.ball(Vector3(0.05, 0.555, 0.15), 0.25, _blood, Vector3(1.0, 0.03, 1.6))
	if which in [0, 4]:
		_kit.sheet(func(u: float, v: float) -> Vector3:
			var out := (u - 0.5) * 1.2
			var drop := maxf(0.0, absf(out) - 0.41)
			return Vector3(clampf(out, -0.42, 0.42), 0.575 + 0.02 * sin(v * 16.0 + u * 5.0) - drop * 1.4, 0.1 + v * 0.85), 22, 18, _curtain)
	_kit.solid(self, Vector3(0, 0.5, 0.13), Vector3(0.9, 1.0, 1.8))
	# a curtain on a rail between this bed and the next
	if which % 3 != 2:
		_kit.bar(Vector3(0.92, 2.2, -0.75), Vector3(0.92, 2.2, 1.25), 0.013, _steel)
		for e: float in [-0.75, 1.25]:
			_kit.bar(Vector3(0.92, 2.2, e), Vector3(0.92, 2.86, e), 0.01, _steel)
		var wide: float = [1.0, 1.7, 0, 1.75, 0.8][which]
		_kit.sheet(func(u: float, v: float) -> Vector3:
			var wave := sin(u * 44.0) * 0.045 + sin(u * 19.0 + which) * 0.03
			return Vector3(0.92 + wave * (0.5 + 0.6 * v), 2.18 - v * 1.72, -0.7 + u * wide), 60, 8, _curtain)
	else:
		# a drip stand
		_kit.tube(Vector3(-0.62, 0.95, -0.4), 0.011, 1.85, _steel)
		_kit.bar(Vector3(-0.75, 1.86, -0.4), Vector3(-0.49, 1.86, -0.4), 0.008, _steel)
		_kit.box(Vector3(-0.73, 1.68, -0.4), Vector3(0.10, 0.2, 0.035), _glass)
		_kit.box(Vector3(-0.73, 1.63, -0.4), Vector3(0.09, 0.09, 0.028), _blood)
		_kit.bar(Vector3(-0.73, 1.58, -0.4), Vector3(-0.35, 0.62, -0.2), 0.004, _glass, 5)
		_kit.tube(Vector3(-0.62, 0.03, -0.4), 0.2, 0.03, _steel)


func _soda_machine() -> void:
	_kit.at(1.0, 0, -10.6, -90)
	_kit.box(Vector3(0, 0.95, 0), Vector3(0.96, 1.9, 0.72), _black)
	_kit.box(Vector3(0, 1.93, 0), Vector3(1.0, 0.06, 0.76), _rust)
	var front := MeshInstance3D.new()
	var flat := QuadMesh.new()
	flat.size = Vector2(0.92, 1.84)
	front.mesh = flat
	var look := StandardMaterial3D.new()
	look.albedo_texture = load("res://assets/textures/ward/vending.jpg")
	look.emission_enabled = true
	look.emission_texture = load("res://assets/textures/ward/vending_glow.jpg")
	look.roughness = 0.35
	front.material_override = look
	front.transform = _kit.here * Transform3D(Basis(), Vector3(0, 0.95, 0.365))
	add_child(front)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.72, 0.36)
	light.omni_range = 3.4
	light.position = _kit.here * Vector3(-0.1, 1.3, 0.8)
	add_child(light)
	_lamps.append([light, look, 0.8, 3])


func _ending() -> void:
	# The way out, chained shut.
	var kit := ShapeKit.new()
	for s: float in [-0.5, 0.5]:
		kit.box(Vector3(s, 1.08, -25.95), Vector3(0.97, 2.14, 0.07), _door)
		kit.box(Vector3(s, 1.55, -25.91), Vector3(0.42, 0.52, 0.02), _void)
		kit.bar(Vector3(s * 0.35, 0.98, -25.85), Vector3(s * 1.7, 0.98, -25.85), 0.020, _steel)
		for i in 8:
			kit.bar(Vector3(s - 0.21 + i * 0.06, 1.29, -25.895), Vector3(s - 0.21 + i * 0.06, 1.81, -25.895), 0.003, _steel, 4)
	kit.box(Vector3(0, 2.21, -25.95), Vector3(2.12, 0.10, 0.12), _rust)
	for s: float in [-1.03, 1.03]:
		kit.box(Vector3(s, 1.1, -25.95), Vector3(0.10, 2.2, 0.12), _rust)
	for row in 3:
		for i in 15:
			var k := i / 14.0
			var spot := Vector3(lerpf(-0.42, 0.42, k), 1.02 + (row - 1) * 0.09 * (k - 0.5) * 2.0 - 0.10 * sin(k * PI) * (row + 0.4) * 0.6, -25.80)
			kit.ring(spot, 0.014, 0.025, _steel, Vector3(PI / 2 if i % 2 else 0.0, 0, PI / 2))
	kit.box(Vector3(0.02, 0.83, -25.78), Vector3(0.09, 0.11, 0.035), _rust)
	kit.solid(self, Vector3(0, 1.1, -25.95), Vector3(2.2, 2.2, 0.16))
	kit.box(Vector3(0, 2.52, -25.90), Vector3(0.62, 0.26, 0.08), _black)
	kit.finish(self)
	_exit = ShapeKit.paint(Color(0.75, 0.03, 0.02), 0.4, 0.0, 1.4)
	var pane := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.56, 0.20, 0.01)
	pane.mesh = box
	pane.material_override = _exit
	pane.position = Vector3(0, 2.52, -25.857)
	add_child(pane)
	var words := Label3D.new()
	words.text = "EXIT"
	words.font_size = 90
	words.pixel_size = 0.0021
	words.outline_size = 0
	words.modulate = Color(0.95, 0.88, 0.75)
	words.position = Vector3(0, 2.52, -25.848)
	add_child(words)
	_exit_light = OmniLight3D.new()
	_exit_light.light_color = Color(1.0, 0.07, 0.04)
	_exit_light.omni_range = 6.5
	_exit_light.position = Vector3(0, 2.35, -25.4)
	add_child(_exit_light)


func _wheelchair() -> void:
	var kit := ShapeKit.new()
	var worn := ShapeKit.surface("plaster", 2.2, Color(0.16, 0.10, 0.075), 0.9)
	worn.metallic_specular = 0.08
	worn.uv1_world_triplanar = false
	kit.box(Vector3(0, 0.5, 0), Vector3(0.44, 0.03, 0.42), worn)
	kit.box(Vector3(0, 0.80, -0.22), Vector3(0.44, 0.46, 0.03), worn, Vector3(-0.1, 0, 0))
	# old blood, soaked in: on the seat and down the back
	for stain: Array in [[Vector3(0.02, 0.517, 0.0), Vector2(0.40, 0.40), Vector3.ZERO, 0.31], [Vector3(-0.02, 0.76, -0.198), Vector2(0.40, 0.38), Vector3(PI / 2 - 0.1, 0, 0), 0.72]]:
		var spot := MeshInstance3D.new()
		var flat := PlaneMesh.new()
		flat.size = stain[1]
		spot.mesh = flat
		var look := ShaderMaterial.new()
		look.shader = preload("res://assets/shaders/blood_pool.gdshader")
		look.set_shader_parameter("grime", preload("res://assets/textures/grime_noise.png"))
		look.set_shader_parameter("size", 1.6)
		look.set_shader_parameter("shift", stain[3])
		look.set_shader_parameter("dry", 0.45)
		spot.material_override = look
		spot.position = stain[0]
		spot.rotation = stain[2]
		_chair.add_child(spot)
	for s: float in [-0.27, 0.27]:
		kit.ring(Vector3(s, 0.31, -0.08), 0.285, 0.31, _black, Vector3(0, 0, PI / 2))
		kit.ring(Vector3(s * 1.13, 0.31, -0.08), 0.25, 0.262, _steel, Vector3(0, 0, PI / 2))
		for i in 8:
			var a := i * PI / 8
			kit.bar(Vector3(s, 0.31 + sin(a) * 0.29, -0.08 + cos(a) * 0.29), Vector3(s, 0.31 - sin(a) * 0.29, -0.08 - cos(a) * 0.29), 0.003, _steel, 4)
		kit.tube(Vector3(s * 0.85, 0.09, 0.32), 0.09, 0.025, _black, Vector3(0, 0, PI / 2))
		kit.bar(Vector3(s * 0.85, 0.16, 0.3), Vector3(s * 0.85, 0.7, 0.2), 0.012, _steel)
		kit.bar(Vector3(s * 0.85, 0.7, 0.22), Vector3(s * 0.85, 0.7, -0.24), 0.018, _black)
		kit.bar(Vector3(s * 0.85, 0.2, -0.22), Vector3(s * 0.85, 1.05, -0.27), 0.012, _steel)
		kit.bar(Vector3(s * 0.85, 1.05, -0.27), Vector3(s * 0.85, 1.05, -0.38), 0.016, _black)
		kit.box(Vector3(s * 0.45, 0.13, 0.44), Vector3(0.16, 0.015, 0.14), _steel)
		kit.box(Vector3(s * 0.86, 0.72, 0.05), Vector3(0.05, 0.03, 0.06), _leather)  # wrist straps
	kit.finish(_chair)
	add_child(_chair)
	_put_chair(0)


func _put_chair(stop: int) -> void:
	_stop = stop
	_chair.position = STOPS[stop][0]
	_chair.rotation_degrees.y = STOPS[stop][1]


## Can the person at this computer see this spot (or could, if they had light)?
func _watched(spot: Vector3) -> bool:
	var camera := get_viewport().get_camera_3d()
	return camera != null and camera.is_position_in_frustum(to_global(spot + Vector3(0, 0.6, 0)))


func _process(delta: float) -> void:
	_clock += delta
	var t := _clock
	for i in _lamps.size():
		var lamp: Array = _lamps[i]
		var wave := sin(t * 2.1 + i * 5.0) + sin(t * 23.0 + i * 3.0) * 0.6 + sin(t * 61.0) * 0.3
		var on := 1.0
		match lamp[3] as int:
			1: on = 1.0 if wave > -1.05 else 0.15
			2: on = 0.95 if wave > 0.6 else 0.22
			3: on = 1.0 if wave > -1.2 else 0.3
		(lamp[0] as OmniLight3D).light_energy = lamp[2] * on
		(lamp[1] as StandardMaterial3D).emission_energy_multiplier = (0.9 if lamp[3] == 3 else 2.2) * on
	var alive := 1.0 if sin(t * 1.7) + sin(t * 31.0) * 0.4 > -0.9 else 0.1
	_exit_light.light_energy = 1.1 * alive
	_exit.emission_energy_multiplier = 1.4 * alive
	_heart(delta)
	_creep_closer(delta)


## Bed 7's monitor has been flat for years. Once the chair has moved, it isn't.
func _heart(delta: float) -> void:
	_beep_wait -= delta
	if _stop == 0:
		_dot.scale.y = 0.05
		return
	_dot.scale.y = maxf(0.05, 1.0 - (1.0 - clampf(_beep_wait, 0.0, 1.0)) * 0.0 - (0.0 if _beep_wait > 0.85 else 0.95))
	if _beep_wait <= 0.0:
		_beep.play()
		_beep_wait = 1.0


func _creep_closer(delta: float) -> void:
	if _stop == 2:
		return
	var me: Player = null
	for player: Player in get_tree().get_nodes_in_group("players"):
		if player.is_multiplayer_authority():
			me = player
	if me == null:
		return
	var at := to_local(me.global_position)
	if absf(at.y) > 3.0:
		return
	var next := -1
	if _stop == 0:
		if at.x > 3.2 and WARD.has_point(Vector2(at.x, at.z)):
			_ward_time += delta
		if _ward_time > 4.0:
			next = 1
	elif absf(at.x) < WALL and at.z > -8.2 and at.z < -1.0:
		next = 2
	if next > 0 and not _watched(_chair.position) and not _watched(STOPS[next][0]):
		_put_chair(next)
		_squeak.play()
