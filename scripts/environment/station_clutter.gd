extends Node3D
## Sixty years of stuff in the weather station: skirting boards, pipes, a notice board, a
## stretcher in the hall, things on the desks, a kitchen, the director's rug and globe, and
## the infirmary's curtains and trolleys. Only for looks; the big things are solid.
## (Kept clear of every door, keypad, note and item in tools/make_chapter1.py.)

var _kit := ShapeKit.new()
var _rng := RandomNumberGenerator.new()

var _wood := ShapeKit.surface("wood", 1.1, Color(0.42, 0.30, 0.20))
var _dark_wood := ShapeKit.surface("wood", 1.1, Color(0.17, 0.11, 0.075))
var _steel := ShapeKit.paint(Color(0.42, 0.44, 0.44), 0.34, 0.85)
var _rust := ShapeKit.surface("rusty_metal", 1.0, Color(0.62, 0.55, 0.5))
var _green := ShapeKit.surface("rusty_metal", 1.2, Color(0.30, 0.42, 0.36), 0.8)
var _black := ShapeKit.paint(Color(0.025, 0.025, 0.027), 0.5)
var _cream := ShapeKit.surface("plaster", 1.6, Color(0.46, 0.43, 0.34), 0.7)
var _white := ShapeKit.surface("plaster", 1.6, Color(0.55, 0.55, 0.50), 0.55)
var _red := ShapeKit.paint(Color(0.32, 0.035, 0.025), 0.42)
var _cork := ShapeKit.paint(Color(0.24, 0.155, 0.085), 1.0)
var _paper := ShapeKit.paint(Color(0.52, 0.48, 0.38), 0.95)
var _paper_old := ShapeKit.paint(Color(0.40, 0.33, 0.21), 0.95)
var _card := ShapeKit.paint(Color(0.27, 0.19, 0.11), 1.0)
var _brass := ShapeKit.paint(Color(0.42, 0.30, 0.12), 0.38, 0.9)
var _leather := ShapeKit.paint(Color(0.13, 0.05, 0.03), 0.48)
var _glass := ShapeKit.paint(Color(0.55, 0.7, 0.66, 0.28), 0.06)
var _sea := ShapeKit.paint(Color(0.10, 0.19, 0.22), 0.5)
var _cloth := ShapeKit.paint(Color(0.40, 0.45, 0.38), 1.0)
var _coat := ShapeKit.paint(Color(0.12, 0.115, 0.09), 1.0)
var _rug := ShapeKit.paint(Color(0.17, 0.035, 0.03), 1.0)
var _rug_edge := ShapeKit.paint(Color(0.28, 0.19, 0.08), 1.0)
var _concrete := ShapeKit.surface("concrete_wall", 0.8, Color(0.5, 0.49, 0.46))


func _ready() -> void:
	_rng.seed = 1962
	_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for soft: StandardMaterial3D in [_cloth, _coat, _paper, _paper_old]:
		soft.cull_mode = BaseMaterial3D.CULL_DISABLED
	_trim()
	_hall()
	_office()
	_kitchen()
	_director()
	_infirmary()
	_fallen_roof()
	_kit.finish(self)
	for node in get_children():  # not worth drawing from the road, or from downstairs
		if node is GeometryInstance3D:
			(node as GeometryInstance3D).visibility_range_end = 38.0


## Skirting boards along the walls, and a wooden frame around every open doorway.
func _trim() -> void:
	_kit.at(0, 0, 0)
	# x or z of the wall's face, from, to, which way the wall runs
	for w: Array in [[-0.84, -15.85, -4.1, "z"], [-0.84, -2.4, -0.15, "z"], [1.84, -15.85, -11.1, "z"], [1.84, -8.9, -3.1, "z"], [1.84, -1.4, -0.15, "z"],
			[-1.16, -15.85, -4.1, "z"], [-1.16, -2.4, -0.15, "z"], [-9.84, -13.4, -5.9, "z"], [-9.84, -4.1, -0.15, "z"], [2.16, -15.85, -11.1, "z"], [2.16, -8.9, -6.3, "z"], [9.84, -14.8, -6.3, "z"], [9.84, -6.0, -0.15, "z"],
			[-15.84, -6.9, -0.85, "x"], [-15.84, 2.15, 7.9, "x"], [-0.16, -9.85, -1.15, "x"], [-0.16, 2.15, 9.85, "x"], [-6.31, 2.15, 9.85, "x"], [-5.99, 4.3, 9.85, "x"],
			[-11.99, -17.9, -10.2, "x"], [-2.01, -17.9, -10.2, "x"], [-17.99, -10.2, -2.1, "z"], [-10.16, -11.9, -5.9, "z"], [-10.16, -4.1, -2.1, "z"]]:
		var long: float = w[2] - w[1]
		var mid: float = (w[1] + w[2]) * 0.5
		if w[3] == "z":
			_kit.box(Vector3(w[0], 0.08, mid), Vector3(0.035, 0.14, long), _dark_wood)
		else:
			_kit.box(Vector3(mid, 0.08, w[0]), Vector3(long, 0.14, 0.035), _dark_wood)
	for d: Array in [[-1.0, -4.0, -2.5], [2.0, -3.0, -1.5]]:
		for z: float in [d[1], d[2]]:
			_kit.box(Vector3(d[0], 1.08, z), Vector3(0.38, 2.16, 0.09), _dark_wood)
		_kit.box(Vector3(d[0], 2.2, (d[1] + d[2]) * 0.5), Vector3(0.38, 0.1, 1.68), _dark_wood)


func _hall() -> void:
	# Pipes and a cable tray under the ceiling.
	_kit.at(0, 0, 0)
	for p: Array in [[1.72, 2.98, 0.055, _rust], [1.58, 3.02, 0.035, _green], [1.48, 3.05, 0.022, _black]]:
		_kit.bar(Vector3(p[0], p[1], -15.8), Vector3(p[0], p[1], -0.2), p[2], p[3], 10)
	for i in 8:
		_kit.box(Vector3(1.62, 2.93, -1.0 - i * 2.0), Vector3(0.42, 0.03, 0.05), _steel)
	_kit.bar(Vector3(1.72, 2.98, -12.4), Vector3(1.76, 0.1, -12.4), 0.045, _rust, 10)
	_kit.ring(Vector3(1.66, 1.3, -12.4), 0.055, 0.085, _red, Vector3(0, 0, PI / 2))
	# The notice board: what people pinned up in the last weeks.
	_kit.at(-0.82, 1.55, -8.0, 90)
	_kit.box(Vector3(0, 0, 0), Vector3(1.7, 1.0, 0.03), _cork)
	for e: Array in [[0.0, 0.51, 1.78, 0.05], [0.0, -0.51, 1.78, 0.05], [-0.865, 0.0, 0.05, 1.07], [0.865, 0.0, 0.05, 1.07]]:
		_kit.box(Vector3(e[0], e[1], 0.01), Vector3(e[2], e[3], 0.05), _dark_wood)
	for i in 15:
		var note := Vector3(_rng.randf_range(-0.7, 0.7), _rng.randf_range(-0.36, 0.36), 0.02 + i * 0.0012)
		var size := Vector3(_rng.randf_range(0.10, 0.24), _rng.randf_range(0.10, 0.30), 0.001)
		_kit.box(note, size, _paper if i % 3 else _paper_old, Vector3(0, 0, _rng.randf_range(-0.22, 0.22)))
		_kit.ball(note + Vector3(0, size.y * 0.42, 0.006), 0.009, _red)
	# A bench.
	_kit.at(-0.58, 0, -10.6, 90)
	for i in 4:
		_kit.box(Vector3(0, 0.45, -0.16 + i * 0.105), Vector3(1.6, 0.03, 0.09), _wood)
	for x: float in [-0.65, 0.65]:
		for z: float in [-0.14, 0.14]:
			_kit.bar(Vector3(x, 0.44, z), Vector3(x * 1.05, 0.0, z * 1.2), 0.017, _black)
	_kit.solid(self, Vector3(0, 0.24, 0), Vector3(1.6, 0.48, 0.42))
	# A stretcher nobody came back for, sheet half on the floor.
	_kit.at(-0.42, 0, -13.7, 4)
	_kit.box(Vector3(0, 0.78, 0), Vector3(0.62, 0.09, 1.9), _cream)
	for x: float in [-0.31, 0.31]:
		_kit.bar(Vector3(x, 0.72, -0.98), Vector3(x, 0.72, 0.98), 0.02, _steel)
		for z: float in [-0.75, 0.75]:
			_kit.bar(Vector3(x, 0.72, z), Vector3(x * 0.9, 0.1, z * 0.86), 0.016, _steel)
			_kit.tube(Vector3(x * 0.9, 0.075, z * 0.86), 0.07, 0.035, _black, Vector3(0, 0, PI / 2))
		_kit.bar(Vector3(x * 0.93, 0.35, -0.7), Vector3(x * 0.93, 0.35, 0.7), 0.012, _steel)
	_kit.sheet(func(u: float, v: float) -> Vector3:
		var out := (u - 0.35) * 1.15
		var drop := maxf(0.0, absf(out) - 0.33)
		return Vector3(clampf(out, -0.35, 0.35) + signf(out) * drop * (0.12 + 0.05 * sin(v * 23.0)), 0.84 - minf(drop * 1.15, 0.80) + 0.012 * sin(v * 17.0 + u * 9.0), (v - 0.5) * 1.5 + 0.03 * sin(u * 11.0)),
		22, 26, _cloth)
	_kit.solid(self, Vector3(0, 0.42, 0), Vector3(0.68, 0.86, 1.95))
	# Fire extinguisher, bucket of sand, and a clock that stopped at 3:17.
	_kit.at(1.73, 0, -4.4)
	_kit.tube(Vector3(0, 0.98, 0), 0.075, 0.42, _red)
	_kit.ball(Vector3(0, 1.19, 0), 0.074, _red, Vector3(1, 0.6, 1))
	_kit.tube(Vector3(0, 1.26, 0), 0.022, 0.08, _brass)
	_kit.box(Vector3(-0.03, 1.31, 0), Vector3(0.14, 0.018, 0.025), _black, Vector3(0, 0, 0.3))
	_kit.bar(Vector3(-0.03, 1.26, 0.03), Vector3(-0.05, 0.86, 0.075), 0.012, _black)
	_kit.box(Vector3(0.07, 1.0, 0), Vector3(0.04, 0.3, 0.1), _steel)
	_kit.at(1.62, 0, -5.0)
	_kit.tube(Vector3(0, 0.15, 0), 0.11, 0.3, _red, Vector3.ZERO, 0.15)
	_kit.ball(Vector3(0, 0.27, 0), 0.135, _card, Vector3(1, 0.35, 1))
	_boxes(1.45, -15.2, 3)


func _office() -> void:
	# On the desks (the notes and the tape machine keep their places).
	_kit.at(-4.62, 0.9, -11.12, 25)
	_lamp()
	_kit.at(-3.42, 0.9, -10.86, -20)
	_phone()
	_kit.at(-5.5, 0.9, -5.08, 172)
	_typewriter()
	_kit.at(-8.25, 0.9, -12.0, 90)
	_kit.box(Vector3(0, 0.02, 0), Vector3(0.5, 0.035, 0.19), _cream)
	for r in 4:
		for k in 12:
			_kit.box(Vector3(-0.21 + k * 0.038, 0.045, -0.065 + r * 0.038), Vector3(0.03, 0.016, 0.03), _black)
	for m: Array in [[-7.9, -12.7], [-4.45, -10.75], [-4.35, -5.2], [5.5, -3.3]]:
		_kit.at(m[0], 0.9, m[1], _rng.randf() * 360.0)
		_mug()
	for d: Array in [[-8.9, -12.75, 5], [-7.95, -9.95, 4], [-5.55, -4.7, 3], [-3.45, -11.2, 6]]:
		_kit.at(d[0], 0.9, d[1])
		for i: int in d[2]:
			_kit.box(Vector3(0, 0.008 + i * 0.014, 0), Vector3(0.24, 0.012, 0.32), _card if i % 2 else _paper_old, Vector3(0, _rng.randf_range(-0.3, 0.3), 0))
	# A coat stand by the door. The coat is still on it.
	_kit.at(-1.75, 0, -0.62)
	_kit.tube(Vector3(0, 0.95, 0), 0.022, 1.9, _dark_wood)
	for i in 4:
		var a := i * PI / 2 + 0.4
		var o := Vector3(cos(a), 0, sin(a))
		_kit.bar(Vector3(0, 0.25, 0), o * 0.28 + Vector3(0, 0.02, 0), 0.018, _dark_wood)
		_kit.bar(Vector3(0, 1.72, 0), o * 0.16 + Vector3(0, 1.86, 0), 0.012, _dark_wood)
	_kit.at(-1.75, 0, -0.62, 200)
	_kit.sheet(func(u: float, v: float) -> Vector3:
		var a := (u - 0.5) * 3.6
		var r := 0.10 + 0.13 * smoothstep(0.0, 0.25, v) + 0.03 * v + 0.018 * sin(u * 34.0) * v
		return Vector3(sin(a) * r, 1.78 - v * 1.12 - 0.05 * absf(sin(a)) * (1.0 - v), cos(a) * r * 0.7 + 0.03), 30, 12, _coat)
	# A map of the county: roads, the river, and pins.
	_kit.at(-4.0, 1.75, -15.82)
	_kit.box(Vector3.ZERO, Vector3(1.9, 1.25, 0.02), _paper_old)
	for e: Array in [[0.0, 0.63, 1.96, 0.05], [0.0, -0.63, 1.96, 0.05], [-0.955, 0.0, 0.05, 1.3], [0.955, 0.0, 0.05, 1.3]]:
		_kit.box(Vector3(e[0], e[1], 0.008), Vector3(e[2], e[3], 0.04), _dark_wood)
	for line in 7:
		var p := Vector3(-0.9, _rng.randf_range(-0.5, 0.5), 0.013)
		for q in 12:
			var n := p + Vector3(0.15, _rng.randf_range(-0.09, 0.09), 0)
			n.y = clampf(n.y, -0.55, 0.55)
			_kit.bar(p, n, 0.006 if line == 0 else 0.003, _sea if line == 0 else _black, 4)
			p = n
	for i in 8:
		_kit.ball(Vector3(_rng.randf_range(-0.25, 0.45), _rng.randf_range(-0.2, 0.35), 0.02), 0.014, _red)
	_boxes(-1.65, -8.6, 5)
	_boxes(-9.3, -7.9, 3)
	_bin(-3.0, -10.6)
	_bin(-6.3, -4.6)


func _kitchen() -> void:
	# Cupboards under and over a counter with a sink.
	_kit.at(6.4, 0, -5.7)
	_kit.box(Vector3(0, 0.44, 0), Vector3(3.7, 0.80, 0.52), _green)
	_kit.box(Vector3(0, 0.05, -0.03), Vector3(3.6, 0.1, 0.44), _black)
	_kit.box(Vector3(-0.98, 0.88, 0.02), Vector3(1.75, 0.045, 0.6), _cream)
	_kit.box(Vector3(1.27, 0.88, 0.02), Vector3(1.17, 0.045, 0.6), _cream)
	for i in 6:
		var x := -1.54 + i * 0.616
		_kit.box(Vector3(x, 0.45, 0.268), Vector3(0.56, 0.66, 0.018), _green)
		_kit.box(Vector3(x + 0.2, 0.68, 0.285), Vector3(0.02, 0.11, 0.02), _steel)
	# the sink and its tap
	for e: Array in [[0.29, 0.0, 0.62, 0.56], [0.29, 0.0, 0.0, 0.0]]:
		if e[2] > 0.0:
			_kit.box(Vector3(e[0], 0.72, e[1] + 0.02), Vector3(e[2], 0.03, e[3]), _steel)
	for e: Array in [[-0.10, 0.02, 0.05, 0.6], [0.67, 0.02, 0.05, 0.6]]:
		_kit.box(Vector3(e[0], 0.82, e[1]), Vector3(e[2], 0.17, e[3]), _steel)
	for z: float in [-0.25, 0.29]:
		_kit.box(Vector3(0.285, 0.82, z), Vector3(0.78, 0.17, 0.05), _steel)
	_kit.bar(Vector3(0.29, 0.9, -0.24), Vector3(0.29, 1.17, -0.24), 0.016, _steel)
	_kit.bar(Vector3(0.29, 1.17, -0.24), Vector3(0.29, 1.13, -0.04), 0.014, _steel)
	# a wall cupboard with one door hanging open, plates inside
	_kit.box(Vector3(-0.95, 1.82, -0.13), Vector3(1.7, 0.04, 0.3), _green)
	_kit.box(Vector3(-0.95, 2.4, -0.13), Vector3(1.7, 0.04, 0.3), _green)
	_kit.box(Vector3(-0.95, 2.1, -0.27), Vector3(1.7, 0.6, 0.02), _green)
	for x: float in [-1.79, -0.95, -0.11]:
		_kit.box(Vector3(x, 2.1, -0.13), Vector3(0.03, 0.6, 0.3), _green)
	_kit.box(Vector3(-1.37, 2.1, 0.03), Vector3(0.8, 0.58, 0.02), _green)
	_kit.box(Vector3(-0.72, 2.07, 0.36), Vector3(0.8, 0.58, 0.02), _green, Vector3(0, -1.25, -0.07))
	for i in 7:
		_kit.tube(Vector3(-0.5, 1.85 + i * 0.012, -0.12), 0.11, 0.008, _white)
	for i in 3:
		_kit.here = Transform3D(Basis(), Vector3(6.4 - 0.32 + i * 0.1, 1.84, -5.82))
		_mug()
	# coffee machine, kettle, tins, a dirty stack of plates
	_kit.at(5.0, 0.9, -5.76)
	_kit.box(Vector3(0, 0.02, 0.03), Vector3(0.24, 0.04, 0.3), _black)
	_kit.box(Vector3(0, 0.19, -0.08), Vector3(0.24, 0.36, 0.1), _black)
	_kit.box(Vector3(0, 0.35, 0.03), Vector3(0.24, 0.08, 0.3), _steel)
	_kit.tube(Vector3(0, 0.11, 0.05), 0.075, 0.13, _glass, Vector3.ZERO, 0.06)
	_kit.tube(Vector3(0, 0.07, 0.05), 0.07, 0.05, _leather)
	_kit.at(5.42, 0.9, -5.8, 30)
	_kit.ball(Vector3(0, 0.09, 0), 0.10, _steel, Vector3(1, 0.85, 1))
	_kit.bar(Vector3(0.08, 0.09, 0), Vector3(0.17, 0.16, 0), 0.014, _steel)
	_kit.ring(Vector3(0, 0.18, 0), 0.07, 0.085, _black, Vector3(PI / 2, 0, 0))
	for i in 5:
		_kit.at(7.35 + i * 0.13, 0.9, -5.84 + (i % 2) * 0.09)
		_kit.tube(Vector3(0, 0.055, 0), 0.042, 0.11, [_red, _steel, _card][i % 3])
	_kit.at(5.85, 0.9, -5.6)
	for i in 5:
		_kit.tube(Vector3(_rng.randf_range(-0.012, 0.012), 0.008 + i * 0.017, _rng.randf_range(-0.012, 0.012)), 0.12, 0.01, _white, Vector3(_rng.randf_range(-0.06, 0.06), 0, 0))
	_kit.at(6.4, 0, -5.7)
	_kit.solid(self, Vector3(0, 0.45, 0), Vector3(3.7, 0.9, 0.56))
	_bin(7.5, -1.2)
	_boxes(2.7, -0.75, 4)


func _director() -> void:
	# A worn red rug under the desk, a globe, two armchairs, portraits.
	_kit.at(5.6, 0.027, -11.2, 3)
	_kit.box(Vector3.ZERO, Vector3(4.2, 0.012, 3.0), _rug)
	for e: Array in [[0.0, 1.35, 3.95, 0.07], [0.0, -1.35, 3.95, 0.07], [-1.94, 0.0, 0.07, 2.77], [1.94, 0.0, 0.07, 2.77]]:
		_kit.box(Vector3(e[0], 0.003, e[1]), Vector3(e[2], 0.012, e[3]), _rug_edge)
	_kit.at(3.1, 0, -11.6)
	_kit.tube(Vector3(0, 0.62, 0), 0.02, 0.45, _brass)
	for i in 3:
		var a := i * TAU / 3
		_kit.bar(Vector3(0, 0.42, 0), Vector3(cos(a) * 0.26, 0, sin(a) * 0.26), 0.018, _dark_wood)
	_kit.ball(Vector3(0, 1.02, 0), 0.20, _sea)
	_kit.ring(Vector3(0, 1.02, 0), 0.215, 0.235, _brass, Vector3(PI / 2, 0, 0.4))
	for i in 26:
		var way := Vector3(_rng.randfn(), _rng.randfn() * 0.8, _rng.randfn()).normalized()
		_kit.ball(Vector3(0, 1.02, 0) + way * 0.176, _rng.randf_range(0.03, 0.055), _paper_old)
	_armchair(4.4, -7.35, 165)
	_armchair(2.95, -8.0, 120)
	for i in 3:
		_kit.at(3.9 + i * 1.35, 1.85, -6.33, 180)
		_kit.box(Vector3.ZERO, Vector3(0.56, 0.72, 0.02), _black)
		_kit.box(Vector3(0, 0, 0.012), Vector3(0.46, 0.62, 0.01), _leather if i == 1 else _paper_old)
		_kit.ball(Vector3(0, 0.08, 0.012), 0.085, _card, Vector3(0.85, 1.1, 0.08))
		_kit.ball(Vector3(0, -0.24, 0.012), 0.19, _coat, Vector3(1.0, 0.75, 0.05))
		for e: Array in [[0.0, 0.35, 0.62, 0.05], [0.0, -0.35, 0.62, 0.05], [-0.285, 0.0, 0.05, 0.7], [0.285, 0.0, 0.05, 0.7]]:
			_kit.box(Vector3(e[0], e[1], 0.015), Vector3(e[2], e[3], 0.045), _brass)
	_bin(7.35, -10.5)


func _infirmary() -> void:
	for i in 3:
		var z := -10.8 + i * 3.8
		# A curtain on a bent rail. The last one has come half off its rings.
		_kit.at(-13.2, 0, z, 90)
		_kit.bar(Vector3(-0.95, 2.22, 0), Vector3(0.95, 2.22, 0), 0.016, _steel)
		for x: float in [-0.95, 0.95]:
			_kit.bar(Vector3(x, 2.22, 0), Vector3(x, 3.2, 0), 0.012, _steel)
		var torn := i == 2
		_kit.sheet(func(u: float, v: float) -> Vector3:
			var wide := 1.15 if i == 1 else 1.7
			var wave := sin(u * 46.0) * 0.05 + sin(u * 21.0 + 1.0) * 0.03
			var fall := (0.55 * smoothstep(0.55, 1.0, u) * (1.0 - v * 0.4)) if torn else 0.0
			return Vector3((u - 0.5) * wide - 0.2, 2.18 - v * 1.75 - fall - 0.02 * absf(sin(u * 23.0)) * (1.0 - v), wave * (0.55 + 0.6 * v)), 64, 10, _cloth)
		for r in 9:
			if torn and r > 5:
				continue
			_kit.ring(Vector3(-0.9 + r * 0.17, 2.2, 0), 0.02, 0.026, _steel, Vector3(0, 0, PI / 2))
		# pillow, and a blanket pushed to the end of the bed
		_kit.at(-10.95, 0.7, z)
		_kit.ball(Vector3(0, 0.05, 0), 0.24, _white, Vector3(0.75, 0.26, 1.35))
		_kit.at(-11.95, 0.7, z)
		_kit.sheet(func(u: float, v: float) -> Vector3:
			var out := (v - 0.5) * 1.35
			var drop := maxf(0.0, absf(out) - 0.47)
			return Vector3((u - 0.5) * 0.75 + 0.03 * sin(v * 14.0), 0.045 + 0.022 * sin(u * 19.0 + v * 5.0) - drop * 1.4, clampf(out, -0.49, 0.49)), 18, 20, _coat if i == 1 else _cloth)
	for s: Array in [[-12.75, -9.9], [-12.75, -6.1]]:
		_kit.at(s[0], 0, s[1])
		_kit.tube(Vector3(0, 0.95, 0), 0.012, 1.85, _steel)
		for i in 5:
			var a := i * TAU / 5
			_kit.bar(Vector3(0, 0.1, 0), Vector3(cos(a) * 0.24, 0.03, sin(a) * 0.24), 0.011, _steel)
		_kit.bar(Vector3(-0.14, 1.86, 0), Vector3(0.14, 1.86, 0), 0.008, _steel)
		_kit.box(Vector3(0.13, 1.68, 0), Vector3(0.11, 0.2, 0.035), _glass)
		_kit.box(Vector3(0.13, 1.635, 0), Vector3(0.10, 0.10, 0.03), _leather)
		_kit.bar(Vector3(0.13, 1.58, 0), Vector3(0.05, 0.75, 0.05), 0.004, _glass, 5)
	# The nurse's trolley: bottles, a tray, scissors.
	_kit.at(-14.9, 0, -8.7, 12)
	for y: float in [0.3, 0.82]:
		_kit.box(Vector3(0, y, 0), Vector3(0.75, 0.025, 0.45), _steel)
		for e: Array in [[0.0, 0.22, 0.75, 0.012], [0.0, -0.22, 0.75, 0.012]]:
			_kit.box(Vector3(e[0], y + 0.04, e[1]), Vector3(e[2], 0.05, e[3]), _steel)
	for x: float in [-0.36, 0.36]:
		for z: float in [-0.21, 0.21]:
			_kit.bar(Vector3(x, 0.06, z), Vector3(x, 0.9, z), 0.012, _steel)
			_kit.tube(Vector3(x, 0.035, z), 0.035, 0.02, _black, Vector3(0, 0, PI / 2))
	for i in 9:
		var spot := Vector3(-0.28 + (i % 5) * 0.13, 0.0, -0.1 + floorf(i / 5.0) * 0.12)
		var tall := _rng.randf_range(0.09, 0.17)
		_kit.tube(spot + Vector3(0, 0.835 + tall * 0.5, 0), 0.028, tall, [_glass, _leather, _glass, _white][i % 4])
		_kit.tube(spot + Vector3(0, 0.845 + tall, 0), 0.013, 0.03, _black)
	_kit.solid(self, Vector3(0, 0.45, 0), Vector3(0.78, 0.9, 0.48))
	_wheelchair(-15.9, -5.0, 215)
	# An eye chart, and a sink on the wall.
	_kit.at(-17.97, 1.65, -7.4, 90)
	_kit.box(Vector3.ZERO, Vector3(0.5, 0.8, 0.012), _paper)
	var y := 0.3
	for row in 6:
		var size := 0.15 * pow(0.72, row)
		for k in row + 1:
			var x := (k - row * 0.5) * size * 1.7
			_kit.box(Vector3(x, y, 0.008), Vector3(size * 0.75, size * 0.2, 0.002), _black)
			_kit.box(Vector3(x - size * 0.28, y - size * 0.35, 0.008), Vector3(size * 0.2, size * 0.8, 0.002), _black)
			_kit.box(Vector3(x, y - size * 0.7, 0.008), Vector3(size * 0.75, size * 0.2, 0.002), _black)
		y -= size + 0.035
	_kit.at(-17.74, 0, -6.2, 90)
	_kit.box(Vector3(0, 0.84, 0), Vector3(0.55, 0.05, 0.42), _white)
	_kit.box(Vector3(0, 0.76, 0), Vector3(0.44, 0.13, 0.34), _white)
	_kit.bar(Vector3(0, 0.7, -0.05), Vector3(0, 0.05, -0.12), 0.022, _rust)
	_kit.bar(Vector3(0, 0.86, -0.16), Vector3(0, 1.02, -0.16), 0.014, _steel)
	_kit.bar(Vector3(0, 1.02, -0.16), Vector3(0, 0.99, -0.02), 0.012, _steel)
	_kit.solid(self, Vector3(0, 0.43, 0), Vector3(0.55, 0.86, 0.42))
	_boxes(-17.3, -2.75, 3)


## The broken edge of the roof that came down in the office: rubble, bent iron, plaster.
func _fallen_roof() -> void:
	_kit.at(-4.55, 1.2, -7.2, 12)
	_kit.here = _kit.here * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(40)), Vector3.ZERO)
	for side in 4:
		for i in 13:
			var k := _rng.randf_range(-1.0, 1.0)
			var edge := Vector3(k * 1.15, 0, 1.7) if side == 0 else Vector3(k * 1.15, 0, -1.7) if side == 1 else Vector3(1.15, 0, k * 1.7) if side == 2 else Vector3(-1.15, 0, k * 1.7)
			var big := _rng.randf_range(0.10, 0.30)
			_kit.box(edge + Vector3(_rng.randf_range(-0.05, 0.05), _rng.randf_range(-0.06, 0.07), _rng.randf_range(-0.05, 0.05)), Vector3(big, _rng.randf_range(0.10, 0.23), big * 0.9), _concrete,
					Vector3(_rng.randf_range(-0.5, 0.5), _rng.randf() * TAU, _rng.randf_range(-0.5, 0.5)))
	for i in 9:
		var x := -1.0 + i * 0.25
		_kit.bar(Vector3(x, 0.02, -1.6), Vector3(x + _rng.randf_range(-0.12, 0.12), _rng.randf_range(-0.12, 0.25), -2.15 - _rng.randf() * 0.35), 0.009, _rust, 5)
	_kit.at(-4.3, 0, -7.4)
	for i in 70:
		var out := _rng.randf()
		var a := _rng.randf() * TAU
		var big := _rng.randf_range(0.03, 0.17) * (1.2 - out * 0.7)
		_kit.box(Vector3(cos(a) * out * 2.2, big * 0.35, sin(a) * out * 2.0), Vector3(big, big * 0.7, big * 0.85), _concrete, Vector3(_rng.randf() * 0.8, _rng.randf() * TAU, _rng.randf() * 0.8))


# ---------------------------------------------------------------- single things

func _lamp() -> void:
	_kit.tube(Vector3(0, 0.012, 0), 0.085, 0.024, _green)
	_kit.bar(Vector3(0, 0.02, 0), Vector3(-0.07, 0.24, 0), 0.009, _brass)
	_kit.bar(Vector3(-0.07, 0.24, 0), Vector3(0.09, 0.38, 0), 0.009, _brass)
	_kit.tube(Vector3(0.11, 0.355, 0), 0.10, 0.10, _green, Vector3(0, 0, -0.35), 0.035)


func _phone() -> void:
	_kit.box(Vector3(0, 0.04, 0), Vector3(0.21, 0.08, 0.2), _black, Vector3(0.16, 0, 0))
	_kit.tube(Vector3(0, 0.088, 0.035), 0.055, 0.012, _steel, Vector3(0.16, 0, 0))
	_kit.bar(Vector3(-0.1, 0.13, -0.05), Vector3(0.1, 0.13, -0.05), 0.016, _black)
	for x: float in [-0.105, 0.105]:
		_kit.ball(Vector3(x, 0.115, -0.05), 0.032, _black)


func _typewriter() -> void:
	_kit.box(Vector3(0, 0.05, 0), Vector3(0.36, 0.09, 0.32), _green)
	_kit.box(Vector3(0, 0.12, -0.08), Vector3(0.34, 0.08, 0.14), _green)
	_kit.tube(Vector3(0, 0.175, -0.10), 0.024, 0.40, _black, Vector3(0, 0, PI / 2))
	_kit.box(Vector3(0, 0.25, -0.115), Vector3(0.21, 0.16, 0.002), _paper, Vector3(-0.15, 0, 0))
	for r in 4:
		for k in 10:
			_kit.tube(Vector3(-0.135 + k * 0.03 + r * 0.004, 0.105 - r * 0.006, 0.02 + r * 0.032), 0.010, 0.012, _black, Vector3.ZERO, -1.0, 8)


func _mug() -> void:
	_kit.tube(Vector3(0, 0.045, 0), 0.036, 0.09, _white)
	_kit.tube(Vector3(0, 0.0895, 0), 0.031, 0.002, _leather)
	_kit.ring(Vector3(0.042, 0.045, 0), 0.018, 0.026, _white, Vector3(PI / 2, 0, 0))


func _bin(x: float, z: float) -> void:
	_kit.at(x, 0, z)
	_kit.tube(Vector3(0, 0.16, 0), 0.12, 0.32, _steel, Vector3.ZERO, 0.155)
	for i in 6:
		_kit.ball(Vector3(_rng.randf_range(-0.08, 0.08), 0.31 + _rng.randf() * 0.04, _rng.randf_range(-0.08, 0.08)), 0.05, _paper, Vector3(1, 0.8, 1))
	for i in 3:
		_kit.ball(Vector3(_rng.randf_range(-0.4, 0.4), 0.03, _rng.randf_range(-0.4, 0.4)), 0.04, _paper)


## A leaning pile of archive boxes, in a corner.
func _boxes(x: float, z: float, many: int) -> void:
	for i in many:
		var level := floorf(i / 2.0)
		_kit.at(x + (i % 2) * 0.02 * (1 if x < 0 else -1), 0.14 + level * 0.28, z + (i % 2) * 0.44 - 0.2, _rng.randf_range(-9, 9))
		_kit.box(Vector3.ZERO, Vector3(0.33, 0.27, 0.42), _card)
		_kit.box(Vector3(0, 0.115, 0), Vector3(0.35, 0.06, 0.44), _card)
		_kit.box(Vector3(0, -0.02, 0.212), Vector3(0.14, 0.08, 0.002), _paper)
		_kit.box(Vector3(-0.167, -0.02, 0), Vector3(0.002, 0.08, 0.14), _paper)
	_kit.at(x, 0, z)
	_kit.solid(self, Vector3(0, 0.14 * ceilf(many / 2.0), 0), Vector3(0.36, 0.28 * ceilf(many / 2.0), 0.86))


func _armchair(x: float, z: float, turn: float) -> void:
	_kit.at(x, 0, z, turn)
	_kit.box(Vector3(0, 0.27, 0), Vector3(0.62, 0.22, 0.62), _leather)
	_kit.ball(Vector3(0, 0.39, 0.02), 0.31, _leather, Vector3(0.95, 0.32, 0.95))
	_kit.box(Vector3(0, 0.66, -0.31), Vector3(0.7, 0.72, 0.16), _leather, Vector3(-0.16, 0, 0))
	for s: float in [-0.37, 0.37]:
		_kit.box(Vector3(s, 0.4, 0), Vector3(0.14, 0.42, 0.66), _leather)
		_kit.tube(Vector3(s, 0.61, 0.01), 0.085, 0.68, _leather, Vector3(PI / 2, 0, 0))
		for q: float in [-0.27, 0.27]:
			_kit.tube(Vector3(s * 0.85, 0.08, q), 0.022, 0.16, _dark_wood)
	for i in 9:
		_kit.ball(Vector3(-0.22 + (i % 3) * 0.22, 0.55 + floorf(i / 3.0) * 0.16, -0.205 - floorf(i / 3.0) * 0.026), 0.013, _brass)
	_kit.solid(self, Vector3(0, 0.45, -0.05), Vector3(0.88, 0.9, 0.75))


func _wheelchair(x: float, z: float, turn: float) -> void:
	_kit.at(x, 0, z, turn)
	_kit.box(Vector3(0, 0.5, 0), Vector3(0.44, 0.03, 0.42), _leather)
	_kit.box(Vector3(0, 0.78, -0.22), Vector3(0.44, 0.42, 0.03), _leather, Vector3(-0.1, 0, 0))
	for s: float in [-0.27, 0.27]:
		_kit.ring(Vector3(s, 0.31, -0.08), 0.285, 0.31, _black, Vector3(0, 0, PI / 2))
		_kit.ring(Vector3(s * 1.13, 0.31, -0.08), 0.25, 0.262, _steel, Vector3(0, 0, PI / 2))
		for i in 8:
			var a := i * PI / 8
			_kit.bar(Vector3(s, 0.31 + sin(a) * 0.29, -0.08 + cos(a) * 0.29), Vector3(s, 0.31 - sin(a) * 0.29, -0.08 - cos(a) * 0.29), 0.003, _steel, 4)
		_kit.tube(Vector3(s * 0.85, 0.09, 0.32), 0.09, 0.025, _black, Vector3(0, 0, PI / 2))
		_kit.bar(Vector3(s * 0.85, 0.16, 0.3), Vector3(s * 0.85, 0.7, 0.2), 0.012, _steel)
		_kit.bar(Vector3(s * 0.85, 0.7, 0.22), Vector3(s * 0.85, 0.7, -0.24), 0.018, _black)
		_kit.bar(Vector3(s * 0.85, 0.2, -0.22), Vector3(s * 0.85, 1.0, -0.26), 0.012, _steel)
		_kit.bar(Vector3(s * 0.85, 1.0, -0.26), Vector3(s * 0.85, 1.0, -0.38), 0.016, _black)
		_kit.box(Vector3(s * 0.45, 0.13, 0.44), Vector3(0.16, 0.015, 0.14), _steel)
	_kit.solid(self, Vector3(0, 0.45, 0.02), Vector3(0.64, 0.9, 0.8))
