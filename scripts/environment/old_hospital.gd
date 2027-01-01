class_name OldHospital
extends Node3D
## The old hospital past Ward Zero: admissions, a hall with four patient rooms, and the surgery
## wing (X-ray room, operating theatre, laundry, chapel, baths). tools/make_chapter1.py carves the
## rooms and puts in everything you use; this adds what you see. The node stands on the floor at
## the level's own x and z, so every place in here is just a place in the level.
##
## The people who stand and watch: they're gone when you come close. Every computer does that by
## itself; it's only for looks.

const WINDOW := preload("res://assets/textures/old_hospital/window.jpg")
const GRIME := preload("res://assets/textures/grime_noise.png")
const BREATH := preload("res://assets/audio/monster_breath.wav")
## model, place, turn, size of what you bump into (zero: walk over it)
const THINGS: Array = [
	# admissions
	["Chair_Stacking_Grey_Steel", Vector3(80.0, 0, -51.0), 90.0, Vector3(0.45, 0.8, 0.5)], ["Chair_Stacking_Grey_Steel", Vector3(80.0, 0, -51.7), 84.0, Vector3(0.45, 0.8, 0.5)],
	["Chair_Stacking_Grey_Steel", Vector3(80.0, 0, -52.4), 97.0, Vector3(0.45, 0.8, 0.5)], ["Chair_Stacking_Grey_Steel_Toppled", Vector3(81.2, 0, -53.4), 40.0, Vector3.ZERO],
	["Wheelchair_Steel_Navy_Sling_Broken", Vector3(81.3, 0, -49.2), 35.0, Vector3(0.6, 0.8, 0.8)], ["Papers_Scattered_Floor", Vector3(86.3, 0.014, -52.5), 20.0, Vector3.ZERO],
	["Papers_Scattered_Floor", Vector3(89.6, 0.014, -52.0), 130.0, Vector3.ZERO], ["Patient_Chart_Clipboard", Vector3(87.9, 1.07, -52.2), 80.0, Vector3.ZERO],
	["Paper_Document_Curled_B", Vector3(87.9, 1.07, -53.4), 15.0, Vector3.ZERO], ["Box_Medical_Supply_Stack_Open", Vector3(90.4, 0, -55.9), 180.0, Vector3(0.5, 0.6, 0.5)],
	["Weeds_Clump_Pavement_Crack_A", Vector3(79.8, 0, -56.3), 0.0, Vector3.ZERO], ["Placard_No_Entry", Vector3(83.0, 1.6, -48.06), 180.0, Vector3.ZERO],
	# the patient hall
	["Cart_Linen_Hamper", Vector3(84.45, 0, -45.6), 10.0, Vector3(0.45, 0.8, 0.45)], ["Trolley_Stretcher_Toppled", Vector3(84.8, 0, -40.4), 4.0, Vector3(0.9, 0.7, 2.0)],
	["Bin_Pedal_Clinical", Vector3(86.7, 0, -40.6), -90.0, Vector3(0.4, 0.7, 0.4)], ["Cart_Medication_Locking_Blue_Pried", Vector3(86.5, 0, -33.6), -90.0, Vector3(0.75, 1.0, 0.55)],
	["Papers_Scattered_Floor", Vector3(85.5, 0.014, -42.5), 70.0, Vector3.ZERO], ["Papers_Scattered_Floor", Vector3(85.2, 0.014, -28.0), 210.0, Vector3.ZERO],
	["Bag_Waste_Yellow_Tied", Vector3(84.5, 0, -25.2), 30.0, Vector3.ZERO], ["Bag_Waste_Yellow_Tied", Vector3(84.6, 0, -24.6), 160.0, Vector3.ZERO],
	["Chair_Stacking_Grey_Steel_Toppled", Vector3(86.3, 0, -23.4), 100.0, Vector3.ZERO], ["Weeds_Clump_Pavement_Crack_A", Vector3(86.8, 0, -47.3), 40.0, Vector3.ZERO],
	# the four rooms
	["Locker_Bedside_Ward", Vector3(93.0, 0, -45.4), -90.0, Vector3(0.45, 0.8, 0.45)], ["Chair_Stacking_Grey_Steel", Vector3(91.3, 0, -42.1), 160.0, Vector3(0.45, 0.8, 0.5)],
	["Locker_Bedside_Ward", Vector3(93.0, 0, -35.3), -90.0, Vector3(0.45, 0.8, 0.45)], ["Trolley_Instrument_Stainless_Empty", Vector3(90.9, 0, -38.9), 10.0, Vector3(0.75, 0.9, 0.45)],
	["Pillow_Ticking_Stained", Vector3(89.5, 0.014, -36.0), 40.0, Vector3.ZERO], ["Locker_Bedside_Ward", Vector3(78.0, 0, -34.3), 90.0, Vector3(0.45, 0.8, 0.45)],
	["Papers_Scattered_Floor", Vector3(80.9, 0.014, -33.4), 0.0, Vector3.ZERO], ["Patient_Chart_Clipboard", Vector3(91.8, 0.014, -29.0), 200.0, Vector3.ZERO],
	["Pillow_Ticking_Stained", Vector3(92.4, 0.014, -30.3), 100.0, Vector3.ZERO],
	# the surgery hall
	["Chair_Stacking_Grey_Steel", Vector3(88.9, 0, -18.55), 5.0, Vector3(0.45, 0.8, 0.5)], ["Trolley_Instrument_Stainless_Empty", Vector3(74.4, 0, -16.5), 90.0, Vector3(0.45, 0.9, 0.75)],
	["Papers_Scattered_Floor", Vector3(76.5, 0.014, -17.3), 60.0, Vector3.ZERO], ["Papers_Scattered_Floor", Vector3(62.0, 0.014, -17.8), 190.0, Vector3.ZERO],
	["Cart_Linen_Hamper", Vector3(57.2, 0, -16.5), 20.0, Vector3(0.45, 0.8, 0.45)], ["Box_Medical_Supply_Tipped_Spilled", Vector3(53.2, 0, -21.5), 70.0, Vector3.ZERO],
	["Bag_Waste_Yellow_Tied", Vector3(51.7, 0, -26.0), 0.0, Vector3.ZERO], ["Chair_Stacking_Grey_Steel_Toppled", Vector3(53.3, 0, -29.5), 20.0, Vector3.ZERO],
	["Weeds_Clump_Pavement_Crack_A", Vector3(51.5, 0, -31.0), 60.0, Vector3.ZERO],
	# X-ray, theatre, laundry
	["Cabinet_Instrument_Stainless_1m2_Looted", Vector3(79.85, 0, -11.0), 90.0, Vector3(0.5, 1.9, 1.2)], ["Papers_Scattered_Floor", Vector3(82.4, 0.014, -9.6), 250.0, Vector3.ZERO],
	["Cabinet_Instrument_Stainless_1m2_Looted", Vector3(66.35, 0, -11.6), 90.0, Vector3(0.5, 1.9, 1.2)], ["Trolley_Instrument_Stainless_Empty", Vector3(72.9, 0, -9.4), 70.0, Vector3(0.45, 0.9, 0.75)],
	["Trolley_Instrument_Stainless_Empty", Vector3(69.2, 0, -11.3), -60.0, Vector3(0.45, 0.9, 0.75)], ["Bin_Pedal_Clinical", Vector3(75.9, 0, -14.4), 200.0, Vector3(0.4, 0.7, 0.4)],
	["Cart_Linen_Hamper", Vector3(55.2, 0, -14.4), 30.0, Vector3(0.45, 0.8, 0.45)], ["Cart_Linen_Hamper", Vector3(63.4, 0, -7.6), 70.0, Vector3(0.45, 0.8, 0.45)],
	# chapel and baths
	["Papers_Scattered_Floor", Vector3(68.6, 0.014, -23.6), 10.0, Vector3.ZERO], ["Chair_Stacking_Grey_Steel_Toppled", Vector3(80.9, 0, -20.9), 70.0, Vector3.ZERO],
	["Cart_Linen_Hamper", Vector3(75.95, 0, -20.6), 0.0, Vector3(0.45, 0.8, 0.45)]]
const STAINS: Array = [["mold_b", Vector3(79.5, 2.0, -54.6), Vector3.RIGHT, Vector2(2.2, 2.0)], ["leak_b", Vector3(91.0, 2.0, -50.0), Vector3.LEFT, Vector2(1.9, 1.9)],
	["leak_a", Vector3(84.0, 2.0, -43.0), Vector3.RIGHT, Vector2(1.9, 1.9)], ["mold_a", Vector3(87.0, 1.7, -34.4), Vector3.LEFT, Vector2(1.7, 1.7)], ["mold_b", Vector3(84.0, 1.9, -26.5), Vector3.RIGHT, Vector2(2.0, 2.0)],
	["leak_b", Vector3(93.4, 1.9, -42.6), Vector3.LEFT, Vector2(1.9, 1.9)], ["mold_a", Vector3(90.5, 1.8, -34.5), Vector3.FORWARD, Vector2(1.9, 1.9)], ["leak_a", Vector3(80.0, 1.9, -35.0), Vector3.BACK, Vector2(1.8, 1.8)],
	["mold_b", Vector3(82.0, 1.9, -19.0), Vector3.BACK, Vector2(1.9, 1.9)], ["leak_b", Vector3(77.5, 1.9, -16.0), Vector3.FORWARD, Vector2(1.9, 1.9)], ["leak_a", Vector3(62.5, 1.9, -19.0), Vector3.BACK, Vector2(1.9, 1.9)],
	["mold_a", Vector3(51.2, 1.7, -24.0), Vector3.RIGHT, Vector2(1.9, 1.9)], ["mold_b", Vector3(75.5, 1.8, -25.0), Vector3.RIGHT, Vector2(2.2, 2.0)], ["leak_b", Vector3(66.0, 2.2, -8.0), Vector3.RIGHT, Vector2(1.9, 1.9)]]
## The people who watch: place, turn, gone when you are this close.
const WATCHERS: Array = [[Vector3(60.9, 0, -8.25), 170.0, 3.4], [Vector3(77.5, 1.95, -11.6), -90.0, 5.2], [Vector3(77.7, 1.95, -10.2), -84.0, 5.2], [Vector3(77.5, 1.95, -8.7), -97.0, 5.2]]

var _kit := ShapeKit.new()
var _rng := RandomNumberGenerator.new()
var _watchers: Array = []  # [node, how close, already gone]

var _steel := ShapeKit.paint(Color(0.40, 0.42, 0.41), 0.35, 0.8)
var _rust := ShapeKit.surface("rusty_metal", 1.3, Color(0.60, 0.47, 0.38))
var _wood := ShapeKit.surface("wood", 1.0, Color(0.34, 0.26, 0.20))
var _tile := ShapeKit.surface("plaster", 0.9, Color(0.46, 0.45, 0.40))
var _black := ShapeKit.paint(Color(0.012, 0.012, 0.014), 0.7)
var _void := ShapeKit.paint(Color(0.0, 0.0, 0.0), 1.0)
var _leather := ShapeKit.paint(Color(0.10, 0.045, 0.03), 0.5)
var _enamel := ShapeKit.paint(Color(0.50, 0.49, 0.43), 0.25)
var _blood := ShapeKit.paint(Color(0.085, 0.004, 0.003), 0.25)
var _water := ShapeKit.paint(Color(0.035, 0.012, 0.01), 0.03)
var _wax := ShapeKit.paint(Color(0.70, 0.62, 0.45), 0.7)
var _flame := ShapeKit.paint(Color(1.0, 0.62, 0.2), 1.0, 0.0, 6.0)
var _glass := ShapeKit.paint(Color(0.35, 0.45, 0.45, 0.16), 0.05)
var _cloth := ShaderMaterial.new()


func _ready() -> void:
	_rng.seed = 1961
	_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_cloth.shader = load("res://assets/shaders/hanging_sheet.gdshader")
	_cloth.set_shader_parameter("grime", GRIME)
	_admissions()
	_hall()
	_rooms()
	_theatre()
	_laundry()
	_chapel()
	_baths()
	_kit.here = Transform3D.IDENTITY
	_kit.finish(self)
	for thing: Array in THINGS:
		if HospitalPack.prop(self, thing[0], thing[1], thing[2]) and thing[3] != Vector3.ZERO:
			_kit.at(thing[1].x, thing[1].y, thing[1].z, thing[2])
			_kit.solid(self, Vector3(0, thing[3].y / 2.0, 0), thing[3])
	for s: Array in STAINS:
		HospitalPack.stain(self, s[0], s[1], s[2], s[3])
	for w: Array in WATCHERS:
		_watcher(w[0], w[1], w[2])
	for part in find_children("*", "MeshInstance3D", false, false):
		(part as MeshInstance3D).visibility_range_end = 70.0


func _sign(words: String, at: Vector3, turn: float, size := 0.0036, color := Color(0.62, 0.58, 0.46)) -> void:
	var label := Label3D.new()
	label.text = words
	label.font_size = 72
	label.pixel_size = size
	label.modulate = color
	label.outline_size = 0
	label.shaded = true
	label.position = at
	label.rotation_degrees.y = turn
	add_child(label)


## A wooden frame around a doorway: its middle, how wide, and which way you walk through.
func _frame(at: Vector3, wide: float, along_x: bool) -> void:
	_kit.at(at.x, 0, at.z, 90.0 if along_x else 0.0)
	for side: float in [-1.0, 1.0]:
		_kit.box(Vector3(side * (wide / 2.0 - 0.02), 1.15, 0), Vector3(0.10, 2.3, 0.12), _wood)
	_kit.box(Vector3(0, 2.33, 0), Vector3(wide + 0.1, 0.12, 0.12), _wood)


func _admissions() -> void:
	_kit.here = Transform3D.IDENTITY
	# the counter's top, and a little brass bell on it
	_kit.box(Vector3(87.9, 1.05, -52.5), Vector3(0.72, 0.05, 4.1), _tile)
	_kit.ball(Vector3(87.85, 1.09, -51.2), 0.06, ShapeKit.paint(Color(0.55, 0.42, 0.16), 0.3, 0.9), Vector3(1, 0.7, 1))
	_sign("ADMISSIONS", Vector3(87.52, 0.72, -52.5), -90.0, 0.0042)
	_sign("QUIET\nPLEASE", Vector3(85.5, 2.66, -48.06), 180.0, 0.0030)
	# the wall clock stopped at ten past three
	_kit.at(79.54, 2.1, -50.2, 90.0)
	_kit.tube(Vector3.ZERO, 0.24, 0.06, _wood, Vector3(PI / 2, 0, 0), -1.0, 24)
	_kit.tube(Vector3(0, 0, 0.035), 0.205, 0.01, _enamel, Vector3(PI / 2, 0, 0), -1.0, 24)
	_kit.bar(Vector3(0, 0, 0.045), Vector3(0.11, 0.01, 0.045), 0.008, _black, 5)
	_kit.bar(Vector3(0, 0, 0.045), Vector3(0.09, 0.14, 0.045), 0.006, _black, 5)


func _hall() -> void:
	# handrails, broken where the doors are
	_kit.here = Transform3D.IDENTITY
	for r: Array in [[84.07, -47.8, -33.4], [84.07, -31.6, -20.2], [86.93, -47.8, -44.9], [86.93, -43.1, -37.9], [86.93, -36.1, -30.4], [86.93, -28.6, -20.2]]:
		_kit.box(Vector3(r[0], 0.92, (r[1] + r[2]) / 2.0), Vector3(0.045, 0.11, r[2] - r[1]), _wood)
	# a number over every door
	for d: Array in [[87.0, -44.0, -90.0, "1"], [87.0, -37.0, -90.0, "2"], [84.0, -32.5, 90.0, "3"], [87.0, -29.5, -90.0, "4"]]:
		_frame(Vector3(d[0], 0, d[1]), 1.4, true)
		_sign(d[3], Vector3(d[0] + (0.08 if d[2] > 0.0 else -0.08), 2.56, d[1]), d[2], 0.0044, Color(0.75, 0.69, 0.5))
	_sign("SURGERY", Vector3(85.5, 2.66, -20.06), 180.0, 0.0044, Color(0.62, 0.12, 0.08))
	# frames and signs along the surgery hall
	for d: Array in [[83.8, -16.0, 1.6, "X-RAY", true], [71.0, -16.0, 2.0, "OPERATING THEATRE", true], [58.8, -16.0, 1.6, "LAUNDRY", true], [68.5, -19.0, 2.0, "CHAPEL", false], [78.8, -19.0, 1.6, "BATHS", false]]:
		_frame(Vector3(d[0], 0, d[1]), d[2], false)
		_sign(d[3], Vector3(d[0], 2.52, d[1] + (-0.08 if d[4] else 0.08)), 180.0 if d[4] else 0.0, 0.0026)


## One of the sculpted furniture pieces, anywhere, any way up.
func _piece(shape: String, place: Transform3D, look: Material) -> void:
	var node := MeshInstance3D.new()
	node.mesh = load("res://assets/models/set/%s.obj" % shape)
	node.material_override = look
	node.transform = place
	add_child(node)


func _curtain(from: Vector3, to: Vector3, drop: float, folds: float) -> void:
	_kit.here = Transform3D.IDENTITY
	_kit.bar(from, to, 0.012, _steel)
	var long := from.distance_to(to)
	var side := (to - from).normalized().cross(Vector3.UP)
	_kit.sheet(func(u: float, v: float) -> Vector3:
		return from.lerp(to, u) + Vector3.DOWN * (v * drop + 0.02) + side * sin(u * long * folds) * 0.06 * (0.5 + 0.5 * v), int(long * 14.0), 10, _cloth)


func _rooms() -> void:
	# half-drawn curtains between the door and the bed
	_curtain(Vector3(90.2, 2.35, -46.4), Vector3(90.2, 2.35, -44.5), 2.0, 16.0)
	_curtain(Vector3(90.4, 2.35, -36.4), Vector3(90.4, 2.35, -34.6), 2.0, 16.0)
	_curtain(Vector3(80.6, 2.35, -32.2), Vector3(80.6, 2.35, -30.1), 2.0, 16.0)
	# room 2: the straps were not enough
	for z: float in [-37.45, -36.95, -36.5]:
		_kit.at(92.2 + (z + 37.0) * 0.9, 0, -37.0, 90.0)
		for s: float in [-0.49, 0.49]:
			_kit.box(Vector3(s, 0.30, 0), Vector3(0.012, 0.5, 0.08), _leather, Vector3(0, 0, s * 0.3))
	# room 3: somebody counted the nights on the wall, up to the ceiling
	_kit.here = Transform3D.IDENTITY
	for row in 9:
		var x := 78.1
		while x < 83.0:
			for i in 5:
				var y := 0.75 + row * 0.2 + _rng.randf_range(-0.015, 0.015)
				if i < 4:
					_kit.box(Vector3(x + i * 0.035, y, -30.008), Vector3(0.006, 0.13, 0.004), _void, Vector3(0, 0, _rng.randf_range(-0.12, 0.12)))
				else:
					_kit.box(Vector3(x + 0.055, y, -30.008), Vector3(0.19, 0.007, 0.004), _void, Vector3(0, 0, 0.5))
			x += 0.27 + _rng.randf() * 0.06
	# room 4: the bed is on the ceiling
	var iron := load("res://assets/materials/rusty_metal.tres") as Material
	var place := Transform3D(Basis(Vector3.UP, -PI / 2.0) * Basis(Vector3.BACK, PI), Vector3(91.9, 2.62, -29.5))
	_piece("bed_frame", place, iron)
	var tick := ShapeKit.surface("plaster", 2.0, Color(0.44, 0.40, 0.30))
	_piece("mattress", place, tick)
	for x: float in [91.3, 91.9, 92.5]:  # straps hang down from it
		for z: float in [-29.95, -29.05]:
			_kit.box(Vector3(x, 1.95 - _rng.randf() * 0.15, z), Vector3(0.07, 0.75, 0.012), _leather, Vector3(0, _rng.randf_range(-0.5, 0.5), _rng.randf_range(-0.06, 0.06)))
	# and the marks of its feet are still on the floor
	for x: float in [91.0, 92.8]:
		for z: float in [-29.9, -29.1]:
			_kit.tube(Vector3(x, 0.016, z), 0.05, 0.004, _void)


func _theatre() -> void:
	# the table: a steel column, a split leather top, straps
	_kit.at(71.0, 0, -9.9, 0.0)
	_kit.tube(Vector3(0, 0.05, 0), 0.34, 0.1, _steel, Vector3.ZERO, 0.28, 20)
	_kit.tube(Vector3(0, 0.45, 0), 0.10, 0.75, _steel)
	_kit.box(Vector3(0, 0.84, 0), Vector3(0.62, 0.05, 2.0), _steel)
	_kit.box(Vector3(0, 0.90, 0.22), Vector3(0.58, 0.08, 1.5), _leather)
	_kit.box(Vector3(0, 0.95, -0.78), Vector3(0.46, 0.09, 0.38), _leather, Vector3(0.25, 0, 0))
	for z: float in [-0.35, 0.15, 0.72]:
		_kit.box(Vector3(0, 0.946, z), Vector3(0.62, 0.012, 0.07), _rust)
		for s: float in [-0.32, 0.32]:
			_kit.box(Vector3(s, 0.68, z), Vector3(0.012, 0.52, 0.07), _rust, Vector3(0, 0, s * 0.35))
	_kit.ball(Vector3(0.04, 0.945, 0.1), 0.24, _blood, Vector3(1.0, 0.03, 1.7))
	_kit.tube(Vector3(0.1, 0.006, 0.4), 0.55, 0.004, _blood, Vector3.ZERO, -1.0, 20)
	# the drain in the floor
	_kit.ring(Vector3(0.9, 0.012, 1.1), 0.09, 0.13, _steel)
	_kit.tube(Vector3(0.9, 0.012, 1.1), 0.09, 0.006, _void)
	# the big round lamp: eight bulbs, three of them alive
	_kit.at(71.0, 2.35, -9.9, 0.0)
	_kit.bar(Vector3(0, 0.25, 0), Vector3(0, 1.62, 0), 0.03, _steel)
	_kit.tube(Vector3(0, 0.12, 0), 0.62, 0.22, _enamel, Vector3(0.22, 0, 0.1), 0.34, 28)
	_kit.ring(Vector3(0, 0.0, 0), 0.56, 0.64, _steel, Vector3(0.22, 0, 0.1))
	var alive := ShapeKit.paint(Color(1.0, 0.93, 0.78), 1.0, 0.0, 5.0)
	for i in 8:
		var a := i * TAU / 8.0
		var spot := Basis.from_euler(Vector3(0.22, 0, 0.1)) * Vector3(cos(a) * 0.4, -0.01, sin(a) * 0.4)
		_kit.ball(spot, 0.085, alive if i in [1, 4, 6] else _black, Vector3(1, 0.5, 1))
	# the window where doctors used to watch
	_kit.here = Transform3D.IDENTITY
	_kit.box(Vector3(76.47, 2.9, -10.0), Vector3(0.02, 1.5, 5.6), _glass)
	for z: float in [-12.85, -11.0, -9.0, -7.15]:
		_kit.box(Vector3(76.47, 2.9, z), Vector3(0.10, 1.64, 0.09), _rust)
	for y: float in [2.12, 3.68]:
		_kit.box(Vector3(76.47, y, -10.0), Vector3(0.10, 0.09, 5.8), _rust)
	_sign("GOD FORGIVE US, WE MADE HIM TALLER", Vector3(68.9, 1.9, -5.04), 180.0, 0.0030, Color(0.40, 0.06, 0.04))


func _laundry() -> void:
	# lines full of sheets: you can't see who stands behind them
	_kit.here = Transform3D.IDENTITY
	for row in 4:
		var z := -12.6 + row * 1.75
		_kit.bar(Vector3(54.5, 2.2, z), Vector3(64.0, 2.2, z), 0.009, _black, 5)
		var x := 54.8 + _rng.randf() * 0.5
		while x < 62.4:
			var wide := _rng.randf_range(1.2, 1.7)
			var drop := _rng.randf_range(1.65, 1.95)
			var ripple := _rng.randf() * 6.0
			if x + wide > 63.8:
				break
			var start := x
			if _rng.randf() > 0.12:
				_kit.sheet(func(u: float, v: float) -> Vector3:
					return Vector3(start + u * wide, 2.2 - v * drop, z + sin(u * 9.0 + ripple) * 0.04 * v), 14, 10, _cloth)
			x += wide + _rng.randf_range(0.10, 0.5)
	# four old washing drums
	for i in 4:
		_kit.at(55.7 + i * 1.5, 0.95, -4.0, 180.0)
		_kit.tube(Vector3.ZERO, 0.62, 0.8, _rust, Vector3(PI / 2, 0, 0), -1.0, 26)
		_kit.ring(Vector3(0, 0, 0.41), 0.34, 0.46, _steel, Vector3(PI / 2, 0, 0))
		_kit.tube(Vector3(0, 0, 0.405), 0.35, 0.01, _void, Vector3(PI / 2, 0, 0), -1.0, 24)
		_kit.box(Vector3(0, -0.72, 0), Vector3(1.1, 0.45, 0.7), _rust)
		_kit.tube(Vector3(0.3, 0.9, -0.1), 0.05, 1.0, _steel)
	_kit.at(58.7, 0.95, -4.0, 180.0)
	_kit.ball(Vector3(0.05, -0.18, 0.44), 0.16, _blood, Vector3(1.2, 0.9, 0.4))
	# folded sheets on the table
	_kit.here = Transform3D.IDENTITY
	for i in 7:
		_kit.box(Vector3(62.25, 0.925 + i * 0.035, -5.8), Vector3(0.55, 0.03, 0.42), _tile, Vector3(0, _rng.randf_range(-0.06, 0.06), 0))


func _chapel() -> void:
	_kit.here = Transform3D.IDENTITY
	for row in 4:
		for side in 2:
			if row == 1 and side == 1:
				continue  # (that one was broken up)
			var x := 65.9 if side == 0 else 71.1
			var z := -22.4 - row * 1.5
			_kit.box(Vector3(x, 0.45, z), Vector3(2.8, 0.06, 0.42), _wood)
			_kit.box(Vector3(x, 0.72, z + 0.22), Vector3(2.8, 0.55, 0.045), _wood, Vector3(0.12, 0, 0))
			for e: float in [-1.4, 1.4]:
				_kit.box(Vector3(x + e, 0.48, z + 0.05), Vector3(0.06, 0.96, 0.52), _wood)
	for i in 6:
		_kit.box(Vector3(70.4 + i * 0.28, 0.05 + _rng.randf() * 0.1, -23.9 + _rng.randf_range(-0.3, 0.3)), Vector3(0.9, 0.05, 0.14), _wood, Vector3(0, _rng.randf() * 3.0, _rng.randf_range(-0.2, 0.2)))
	# the altar cloth and the candles
	_kit.box(Vector3(68.5, 0.965, -29.55), Vector3(2.5, 0.02, 0.8), _leather)
	for i in 11:
		var at := Vector3(67.0 + i * 0.3 + _rng.randf_range(-0.07, 0.07), 0.0, -28.75 + _rng.randf_range(-0.14, 0.14))
		var tall := _rng.randf_range(0.08, 0.28)
		_kit.tube(at + Vector3.UP * tall / 2.0, 0.032, tall, _wax, Vector3.ZERO, 0.028, 10)
		if i % 2 == 0:
			_kit.ball(at + Vector3.UP * (tall + 0.03), 0.014, _flame, Vector3(0.8, 2.0, 0.8))
	# the window: there is only rock behind it, but it shines
	var look := StandardMaterial3D.new()
	look.albedo_texture = WINDOW
	look.emission_enabled = true
	look.emission_texture = WINDOW
	look.albedo_color = Color(0.5, 0.45, 0.42)
	look.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	look.emission = Color(0.8, 0.62, 0.55)
	look.emission_energy_multiplier = 0.55
	look.roughness = 0.2
	var pane := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.5, 2.6)
	pane.mesh = quad
	pane.material_override = look
	pane.position = Vector3(68.5, 2.45, -30.95)
	add_child(pane)
	for x: float in [67.7, 69.3]:
		_kit.box(Vector3(x, 2.45, -30.95), Vector3(0.12, 2.8, 0.14), _wood)
	for y: float in [1.1, 3.8]:
		_kit.box(Vector3(68.5, y, -30.95), Vector3(1.75, 0.12, 0.14), _wood)
	_sign("HE DOES NOT KNEEL", Vector3(63.54, 1.7, -25.5), 90.0, 0.0036, Color(0.36, 0.05, 0.04))


func _baths() -> void:
	_kit.here = Transform3D.IDENTITY
	for t: Array in [[76.45, -26.6], [76.45, -23.6], [81.55, -26.6], [81.55, -23.6]]:
		_kit.box(Vector3(t[0], 0.50, t[1]), Vector3(1.5, 0.02, 0.66), _water)
		for z: float in [-0.39, 0.39]:
			_kit.bar(Vector3(t[0] - 0.8, 0.62, t[1] + z), Vector3(t[0] + 0.8, 0.62, t[1] + z), 0.05, _enamel)
			_kit.box(Vector3(t[0], 0.32, t[1] + z), Vector3(1.6, 0.6, 0.06), _enamel)
		for x: float in [-0.8, 0.8]:
			_kit.bar(Vector3(t[0] + x, 0.62, t[1] - 0.39), Vector3(t[0] + x, 0.62, t[1] + 0.39), 0.05, _enamel)
			_kit.box(Vector3(t[0] + x, 0.32, t[1]), Vector3(0.06, 0.6, 0.78), _enamel)
		var wall := 75.5 if t[0] < 79.0 else 82.5
		_kit.bar(Vector3(wall, 0.95, t[1]), Vector3(wall + (0.3 if wall < 79.0 else -0.3), 0.90, t[1]), 0.02, _steel)
	_curtain(Vector3(77.5, 2.3, -27.4), Vector3(77.5, 2.3, -25.7), 2.0, 15.0)
	_curtain(Vector3(80.5, 2.3, -24.4), Vector3(80.5, 2.3, -22.9), 2.0, 15.0)
	# somebody never got out: four fingers over the edge
	_kit.here = Transform3D.IDENTITY
	var skin := ShapeKit.paint(Color(0.34, 0.33, 0.29), 0.5)
	for i in 4:
		_kit.bar(Vector3(80.95 + i * 0.045, 0.69, -26.28), Vector3(80.95 + i * 0.045, 0.52 - (i % 2) * 0.03, -26.145), 0.013, skin, 6)


## Somebody tall, standing very still.
func _watcher(at: Vector3, turn: float, close: float) -> void:
	var body := Node3D.new()
	body.position = at
	body.rotation_degrees.y = turn
	add_child(body)
	var kit := ShapeKit.new()
	kit.ball(Vector3(0, 1.86, 0), 0.115, _black, Vector3(0.85, 1.25, 0.95))
	kit.tube(Vector3(0, 1.66, 0), 0.05, 0.2, _black)
	kit.tube(Vector3(0, 1.28, 0), 0.13, 0.66, _black, Vector3.ZERO, 0.19)
	for s: float in [-1.0, 1.0]:
		kit.ball(Vector3(s * 0.19, 1.55, 0), 0.075, _black)
		kit.bar(Vector3(s * 0.22, 1.54, 0), Vector3(s * 0.27, 1.05, 0.02), 0.04, _black)
		kit.bar(Vector3(s * 0.27, 1.05, 0.02), Vector3(s * 0.25, 0.45, 0.05), 0.032, _black)
		kit.bar(Vector3(s * 0.09, 0.98, 0), Vector3(s * 0.11, 0.02, 0), 0.065, _black)
	kit.finish(body)
	_watchers.append([body, close])


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var eye := camera.global_position
	if eye.z < -58.0 or eye.y > -3.0 or eye.x < 50.0:
		return
	for w: Array in _watchers:
		var body: Node3D = w[0]
		if body.visible and eye.distance_to(body.global_position + Vector3.UP * 1.5) < w[1]:
			body.hide()
			var sound := AudioStreamPlayer3D.new()
			sound.stream = BREATH
			sound.unit_size = 4.0
			sound.volume_db = -4.0
			add_child(sound)
			sound.global_position = eye + camera.global_basis.z * 1.5  # (behind you)
			sound.play()
			sound.finished.connect(sound.queue_free)
