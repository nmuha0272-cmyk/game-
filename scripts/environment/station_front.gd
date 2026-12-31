class_name StationFront
extends Node3D
## What you see from the road: Blackwater was a state hospital long before it was a weather
## station. Two more floors of dark brick stand on top of the front rooms, with broken windows,
## a clock that stopped at 3:17, dead trees and what's left of the last people in the yard.
## In one window on the top floor somebody has a light on. Come closer and it goes out.
## Just for looks: nothing up there can be reached.

const LOW := 3.5  # the roof of the ground floor
const TALL := 3.25  # each floor
const TOP := LOW + 2 * TALL
const LEFT := -10.3
const RIGHT := 10.3
const FRONT := 0.30
const BACK := -5.0
const WIDE := 1.15  # the windows
const HIGH := 1.95
const SILL := 0.75
const COLUMNS: Array[float] = [-8.9, -6.6, -4.3, -1.1, 0.5, 2.1, 5.1, 6.95, 8.8]
const WATCHED := Vector2i(1, 1)  # the window with the light: column, floor
const LAMPS := 1 << 9  ## what throws a shadow in the light of _lamps()
const GRIME := preload("res://assets/textures/grime_noise.png")

var _kit := ShapeKit.new()
var _rng := RandomNumberGenerator.new()
var _brick := ShaderMaterial.new()
var _stone := ShapeKit.surface("concrete_wall", 0.45, Color(0.40, 0.38, 0.35), 0.9)
var _iron := BuildingParts.rust(Color(0.36, 0.31, 0.29))
var _frame := ShapeKit.surface("wood", 1.4, Color(0.30, 0.28, 0.25), 0.9)
var _board := ShapeKit.surface("wood", 0.9, Color(0.20, 0.17, 0.14), 0.95)
var _dark := ShapeKit.paint(Color(0.004, 0.004, 0.005), 1.0)
var _pane := ShapeKit.paint(Color(0.012, 0.015, 0.018), 0.07, 0.2)
var _cloth := ShapeKit.surface("plaster", 1.4, Color(0.26, 0.25, 0.22))
var _bark := ShapeKit.paint(Color(0.040, 0.034, 0.030), 0.75)
var _glow := StandardMaterial3D.new()
var _light := OmniLight3D.new()
var _somebody := Node3D.new()
var _clock := 0.0
var _seen := 0.0
var _gone := false


func _ready() -> void:
	_rng.seed = 317
	_brick.shader = preload("res://assets/shaders/brick.gdshader")
	_brick.set_shader_parameter("grime", GRIME)
	_cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	_walls()
	for floor_ in 2:
		for i in COLUMNS.size():
			_window(i, floor_)
	_tower()
	_chimney()
	_yard()
	_fire_escape()
	_metal()
	_lamps()
	_kit.finish(self)
	# only the building throws shadows in the two lamps' light: the trees and the grass cost too much
	for node: Node in get_children():
		if node is MeshInstance3D and node.material_override and node.material_override != _bark:
			node.layers |= LAMPS
	for wall: String in ["FrontW", "FrontE"]:
		var front := get_node_or_null("../" + wall) as GeometryInstance3D
		if front:
			front.layers |= LAMPS
	_litter()
	_puddles()
	_stains()
	_watcher()


# ------------------------------------------------------------ the building

func _walls() -> void:
	var deep := FRONT - BACK
	var middle := (FRONT + BACK) / 2.0
	for floor_ in 2:
		var y := LOW + floor_ * TALL
		# the front, built round its windows: under them, over them, and between them
		_kit.box(Vector3(0, y + SILL / 2.0, FRONT - 0.15), Vector3(RIGHT - LEFT, SILL, 0.30), _brick)
		var over := TALL - SILL - HIGH
		_kit.box(Vector3(0, y + TALL - over / 2.0, FRONT - 0.15), Vector3(RIGHT - LEFT, over, 0.30), _brick)
		var from := LEFT
		for i in COLUMNS.size() + 1:
			var to := COLUMNS[i] - WIDE / 2.0 if i < COLUMNS.size() else RIGHT
			_kit.box(Vector3((from + to) / 2.0, y + SILL + HIGH / 2.0, FRONT - 0.15), Vector3(to - from, HIGH, 0.30), _brick)
			if i < COLUMNS.size():
				from = COLUMNS[i] + WIDE / 2.0
		_kit.box(Vector3(0, y + 0.02, FRONT + 0.04), Vector3(RIGHT - LEFT + 0.2, 0.22, 0.14), _stone)
	for side: float in [LEFT + 0.12, RIGHT - 0.12]:
		_kit.box(Vector3(side, (LOW + TOP) / 2.0, middle), Vector3(0.24, TOP - LOW, deep), _brick)
	_kit.box(Vector3(0, (LOW + TOP) / 2.0, BACK), Vector3(RIGHT - LEFT, TOP - LOW, 0.24), _brick)
	_kit.box(Vector3(0, TOP + 0.05, middle), Vector3(RIGHT - LEFT, 0.12, deep), _stone)
	_kit.box(Vector3(0, LOW + 0.02, middle), Vector3(RIGHT - LEFT, 0.06, deep), _dark)
	_kit.box(Vector3(0, (LOW + TOP) / 2.0, FRONT - 1.9), Vector3(RIGHT - LEFT - 0.6, TOP - LOW, 0.05), _dark)  # (so you can't see through)
	# the edge of the roof, with a piece missing
	for part: Array in [[LEFT - 0.1, 3.9], [5.3, RIGHT + 0.1]]:
		var long: float = part[1] - part[0]
		_kit.box(Vector3((part[0] + part[1]) / 2.0, TOP + 0.32, FRONT + 0.02), Vector3(long, 0.55, 0.34), _brick)
		_kit.box(Vector3((part[0] + part[1]) / 2.0, TOP + 0.64, FRONT + 0.04), Vector3(long + 0.1, 0.12, 0.50), _stone)
	_kit.box(Vector3(4.6, TOP + 0.15, FRONT), Vector3(1.4, 0.2, 0.3), _brick, Vector3(0, 0, 0.12))
	_kit.box(Vector3(0, TOP - 0.10, FRONT + 0.10), Vector3(RIGHT - LEFT + 0.3, 0.16, 0.30), _stone)
	# long shallow pillars from the ground to the roof
	for x: float in [-10.05, -7.75, -5.45, -2.45, 3.45, 6.02, 7.87, 10.05]:
		_kit.box(Vector3(x, (LOW + TOP) / 2.0, FRONT + 0.05), Vector3(0.42, TOP - LOW, 0.12), _brick)
	# the pipe from the gutter came loose
	for x: float in [-9.7, 9.7]:
		_kit.bar(Vector3(x, LOW + 0.2, FRONT + 0.22), Vector3(x, TOP - 0.2, FRONT + 0.22), 0.055, _iron)
	_kit.bar(Vector3(3.45, TOP - 0.2, FRONT + 0.2), Vector3(4.2, LOW + 1.0, FRONT + 0.75), 0.055, _iron)


func _window(i: int, floor_: int) -> void:
	var x := COLUMNS[i]
	var y := LOW + floor_ * TALL + SILL + HIGH / 2.0
	var z := FRONT - 0.20
	_kit.box(Vector3(x, y - HIGH / 2.0 - 0.05, FRONT + 0.05), Vector3(WIDE + 0.25, 0.10, 0.22), _stone)
	_kit.box(Vector3(x, y + HIGH / 2.0 + 0.09, FRONT + 0.015), Vector3(WIDE + 0.30, 0.20, 0.06), _stone)
	for s: float in [-1.0, 1.0]:
		_kit.box(Vector3(x + s * (WIDE / 2.0 - 0.03), y, z), Vector3(0.07, HIGH, 0.07), _frame)
		_kit.box(Vector3(x, y + s * (HIGH / 2.0 - 0.03), z), Vector3(WIDE, 0.07, 0.07), _frame)
	_kit.box(Vector3(x, y + 0.12, z), Vector3(WIDE, 0.06, 0.06), _frame)
	var watched := Vector2i(i, floor_) == WATCHED
	var luck := _rng.randf()
	# thin bars, 3 across and 4 up; some panes are gone and some still have a piece of glass in a corner
	for a in 2:
		_kit.box(Vector3(x + (a - 0.5) * WIDE / 3.0, y, z), Vector3(0.028, HIGH, 0.03), _frame)
	for b: float in [-0.55, 0.56]:
		_kit.box(Vector3(x, y + b, z), Vector3(WIDE, 0.028, 0.03), _frame)
	if not watched:
		if luck < 0.22:  # boarded up
			for b in 4:
				_kit.box(Vector3(x + _rng.randf_range(-0.05, 0.05), y - 0.75 + b * 0.5 + _rng.randf_range(-0.08, 0.08), FRONT + 0.03), Vector3(WIDE + 0.3, 0.19, 0.035), _board, Vector3(0, 0, _rng.randf_range(-0.12, 0.12)))
		elif luck < 0.50:  # a rag of a curtain hangs out
			var from := x - WIDE / 2.0 + 0.1
			var long := _rng.randf_range(1.1, 1.9)
			_kit.sheet(func(u: float, v: float) -> Vector3:
				return Vector3(from + u * (0.55 - 0.25 * v) + 0.05 * sin(v * 5.0), y + HIGH / 2.0 - 0.1 - v * long * (1.0 - 0.18 * sin(u * 17.0) * v), FRONT - 0.32 + 0.45 * v * v + 0.05 * sin(u * 14.0 + v * 3.0)), 14, 12, _cloth)
	for a in 3:
		for b in 4:
			var at := Vector3(x + (a - 1) * WIDE / 3.0, [y - 0.76, y - 0.21, y + 0.34, y + 0.76][b], z - 0.01)
			var size := Vector2(WIDE / 3.0 - 0.03, [0.40, 0.50, 0.40, 0.36][b])
			var state := _rng.randf()
			if watched or state < 0.42:
				if not watched:
					_kit.box(at, Vector3(size.x, size.y, 0.006), _pane, Vector3(_rng.randf_range(-0.03, 0.03), _rng.randf_range(-0.04, 0.04), 0))
			elif state < 0.75:
				_shard(at, size)


## What's left of a pane: a sharp piece in one corner.
func _shard(at: Vector3, size: Vector2) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sx := 1.0 if _rng.randf() < 0.5 else -1.0
	var sy := 1.0 if _rng.randf() < 0.35 else -1.0
	var corner := at + Vector3(sx * size.x / 2.0, sy * size.y / 2.0, 0)
	var a := corner - Vector3(sx * size.x * _rng.randf_range(0.5, 1.0), 0, 0)
	var b := corner - Vector3(0, sy * size.y * _rng.randf_range(0.4, 1.0), 0)
	var c := (a + b + corner) / 3.0 + Vector3(-sx, -sy, 0) * 0.03
	for p: Vector3 in ([corner, a, c, corner, c, b] if sx * sy < 0.0 else [corner, c, a, corner, b, c]):
		tool.set_normal(Vector3.BACK)
		tool.set_uv(Vector2.ZERO)
		tool.add_vertex(p)
	tool.index()
	_kit.add(tool.commit(), Transform3D.IDENTITY, _pane)


## The middle sticks out and goes up higher, with a clock and the old name cut in stone.
func _tower() -> void:
	var x := 0.5
	var z := FRONT + 0.10
	_kit.box(Vector3(x, TOP + 1.35, z - 0.9), Vector3(5.0, 2.7, 2.0), _brick)
	_kit.box(Vector3(x, TOP + 2.75, z - 0.85), Vector3(5.3, 0.16, 2.3), _stone)
	# a low gable over it
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a := Vector3(x - 2.6, TOP + 2.83, z + 0.12)
	var b := Vector3(x + 2.6, TOP + 2.83, z + 0.12)
	var c := Vector3(x, TOP + 4.05, z + 0.12)
	var back := Vector3(0, 0, -2.0)
	for p: Vector3 in [a, c, b, a, a + back, c, c, a + back, c + back, c, c + back, b, b, c + back, b + back, a + back, b + back, c + back]:
		tool.add_vertex(p)
	tool.generate_normals()
	tool.index()
	_kit.add(tool.commit(), Transform3D.IDENTITY, _brick)
	for s: float in [-1.0, 1.0]:
		_kit.bar(Vector3(x + s * 2.7, TOP + 2.86, z + 0.10), Vector3(x, TOP + 4.12, z + 0.10), 0.10, _stone, 4)
	_kit.bar(Vector3(x, TOP + 4.0, z), Vector3(x, TOP + 5.3, z), 0.03, _iron)
	_kit.box(Vector3(x, TOP + 4.95, z), Vector3(0.55, 0.05, 0.05), _iron, Vector3(0, 0, 0.10))  # a cross, a little bent
	# the clock
	var face := Vector3(x, TOP + 1.62, z + 0.12)
	_kit.tube(face + Vector3(0, 0, 0.02), 0.86, 0.12, _stone, Vector3(PI / 2, 0, 0), -1.0, 40)
	var dial := ShapeKit.surface("plaster", 1.1, Color(0.46, 0.43, 0.34), 0.7)
	_kit.tube(face + Vector3(0, 0, 0.05), 0.76, 0.10, dial, Vector3(PI / 2, 0, 0), -1.0, 40)
	for hour in 12:
		var turn := hour * TAU / 12.0
		var way := Vector3(sin(turn), cos(turn), 0)
		_kit.box(face + way * 0.64 + Vector3(0, 0, 0.105), Vector3(0.045 if hour % 3 else 0.075, 0.16, 0.012), _iron, Vector3(0, 0, -turn))
	for hand: Array in [[(3.0 + 17.0 / 60.0) / 12.0, 0.36, 0.060], [17.0 / 60.0, 0.58, 0.040]]:
		var turn: float = hand[0] * TAU
		var way := Vector3(sin(turn), cos(turn), 0)
		_kit.bar(face + Vector3(0, 0, 0.125) - way * 0.10, face + Vector3(0, 0, 0.125) + way * hand[1], hand[2] / 2.0, _iron, 4)
	_words("BLACKWATER STATE HOSPITAL", Vector3(x, TOP + 0.42, z + 0.135), 0.0052)
	_words("1 9 3 1", Vector3(x, TOP + 3.20, z + 0.14), 0.0050)
	_kit.box(Vector3(x, TOP + 0.42, z + 0.10), Vector3(4.7, 0.50, 0.06), _stone)


func _words(words: String, at: Vector3, size: float) -> void:
	var label := Label3D.new()
	label.text = words
	label.position = at
	label.pixel_size = size
	label.font = preload("res://assets/fonts/Oswald-Regular.woff2")
	label.font_size = 52
	label.outline_size = 0
	label.shaded = true
	label.modulate = Color(0.045, 0.040, 0.036)
	add_child(label)


## The old boiler chimney behind it all.
func _chimney() -> void:
	_kit.tube(Vector3(7.6, 9.4, -14.6), 0.95, 12.0, _brick, Vector3.ZERO, 0.62, 18)
	for y: float in [6.0, 9.5, 13.0, 15.2]:
		_kit.ring(Vector3(7.6, y, -14.6), 0.88 - (y - 6.0) * 0.027, 0.97 - (y - 6.0) * 0.027, _iron)


## Water that ran down from every sill for sixty years.
func _stains() -> void:
	for floor_ in 2:
		for i in COLUMNS.size():
			if _rng.randf() < 0.65:
				HospitalPack.stain(self, "leak_a" if _rng.randf() < 0.5 else "leak_b", Vector3(COLUMNS[i] + _rng.randf_range(-0.3, 0.3), LOW + floor_ * TALL - 0.05, FRONT), Vector3.BACK, Vector2(1.3, 1.7))


# ------------------------------------------------------------ the metal

## Rusty stairs down the front, on the right. The last ladder hangs too high to reach.
func _fire_escape() -> void:
	var wall := FRONT + 0.12
	for floor_ in 2:
		var y := LOW + floor_ * TALL + 0.50
		var from := 6.15
		var to := 9.75
		for i in 31:  # the floor: iron strips with gaps between
			if i in ([8, 9, 17] if floor_ == 0 else [3, 19, 20, 21, 27]):
				continue  # rusted through
			var x := lerpf(from, to, i / 30.0)
			var deep := 0.62 if floor_ == 1 and x < 8.75 else 1.15  # (the stairs come up through the gap)
			_kit.box(Vector3(x, y, wall + deep / 2.0), Vector3(0.055, 0.03, deep), _iron, Vector3(_rng.randf_range(-0.03, 0.03), 0, _rng.randf_range(-0.25, 0.25)))
		for z: float in [wall + 0.04, wall + 0.60, wall + 1.13]:
			if floor_ == 0 or z < wall + 1.0:
				_kit.box(Vector3((from + to) / 2.0, y - 0.05, z), Vector3(to - from, 0.09, 0.05), _iron)
		_kit.box(Vector3(9.25, y - 0.05, wall + 1.13), Vector3(1.0, 0.09, 0.05), _iron)
		for x: float in [from + 0.05, 7.95, to - 0.05]:
			_kit.bar(Vector3(x, y - 0.06, wall + 1.08), Vector3(x, y - 1.05, wall), 0.028, _iron)
			_kit.box(Vector3(x, y - 1.05, wall), Vector3(0.12, 0.22, 0.03), _iron)
		for i in 7:
			var x := lerpf(from, to, i / 6.0)
			if i == 4 and floor_ == 0:
				continue
			_kit.bar(Vector3(x, y, wall + 1.13), Vector3(x + _rng.randf_range(-0.09, 0.09), y + 1.0, wall + 1.13 + _rng.randf_range(-0.03, 0.10)), 0.018, _iron, 5)
		for up: float in [0.5, 1.0]:
			# upstairs one end of the rail came off and hangs down
			var sag := 0.55 if floor_ == 1 else 0.0
			_kit.bar(Vector3(from, y + up - sag, wall + 1.13 + sag * 0.3), Vector3(7.95, y + up, wall + 1.13), 0.022, _iron, 6)
			_kit.bar(Vector3(7.95, y + up, wall + 1.13), Vector3(to, y + up, wall + 1.13), 0.022, _iron, 6)
			for x: float in [from, to]:
				_kit.bar(Vector3(x, y + up, wall), Vector3(x, y + up, wall + 1.13), 0.022, _iron, 6)
	var low := Vector3(6.5, LOW + 0.52, wall + 0.88)
	var high := Vector3(8.75, LOW + TALL + 0.50, wall + 0.88)
	for side: float in [-0.24, 0.24]:
		_kit.bar(low + Vector3(0, 0, side), high + Vector3(0, 0, side), 0.035, _iron, 6)
	for i in 12:
		if i not in [3, 7, 8]:  # steps are missing
			_kit.box(low.lerp(high, (i + 0.5) / 12.0), Vector3(0.20, 0.025, 0.48), _iron, Vector3(0.5 if i == 5 else 0.0, 0, 0))
	var top := Vector3(9.45, LOW + 0.50, wall + 1.20)
	var end := Vector3(9.62, 2.35, wall + 1.32)
	for side: float in [-0.2, 0.2]:
		_kit.bar(top + Vector3(side, 0.9, 0), end + Vector3(side, 0, 0), 0.020, _iron, 6)
	for i in 8:
		if i in [2, 5]:
			continue
		var at := (top + Vector3(0, 0.9, 0)).lerp(end, (i + 0.5) / 8.0)
		_kit.bar(at - Vector3(0.2, 0, 0), at + Vector3(0.2, 0, 0), 0.014, _iron, 5)


## Cages and plates over the windows, dishes and a rail on the roof, and what blocks the way in.
func _metal() -> void:
	for at: Vector2i in [Vector2i(0, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(5, 0), Vector2i(0, 1), Vector2i(4, 1), Vector2i(5, 1)]:
		var middle := Vector3(COLUMNS[at.x], LOW + at.y * TALL + SILL + HIGH / 2.0, FRONT + 0.17)
		var wide := WIDE + 0.16
		var high := HIGH + 0.12
		# most are torn, and two came off on one side and hang there
		var lean := Vector3.ZERO
		if at == Vector2i(2, 0):
			lean = Vector3(0.10, 0.05, 0.30)
		elif at == Vector2i(5, 1):
			lean = Vector3(0.14, -0.04, -0.22)
		var hang := Basis.from_euler(lean)
		if lean != Vector3.ZERO:
			middle += Vector3(0, -0.16, 0.12)
		BuildingParts.mesh(self, middle, wide, high, true, ["A", "B", "C", "", "B", "A", "C"][(at.x + at.y * 3) % 7], lean)
		for s: float in [-1.0, 1.0]:
			_kit.box(middle + hang * Vector3(s * wide / 2.0, 0, 0), Vector3(0.05, high + 0.05, 0.05), _iron, lean)
			_kit.box(middle + hang * Vector3(0, s * high / 2.0, 0), Vector3(wide, 0.05, 0.05), _iron, lean)
			for t: float in [-0.7, 0.7]:
				if lean == Vector3.ZERO:
					_kit.box(middle + Vector3(s * wide / 2.0, t, -0.08), Vector3(0.04, 0.04, 0.16), _iron)
	var plate := BuildingParts.rust(Color(0.29, 0.25, 0.235))
	for at: Array in [[2, 1, 0.03, 0.0], [6, 0, -0.05, -0.12]]:
		var middle := Vector3(COLUMNS[at[0]], LOW + at[1] * TALL + SILL + HIGH / 2.0 + at[3], FRONT + 0.19)
		var turn := Basis(Vector3.BACK, at[2])
		for half: float in [-0.5, 0.5]:
			# (the top half is peeling off)
			_kit.box(middle + turn * Vector3(0, half * 1.05, 0.10 if half > 0.0 else 0.0), Vector3(WIDE + 0.26, 1.08, 0.012), plate, Vector3(0.17 if half > 0.0 else 0.0, 0, at[2] + half * 0.10))
		for a: float in [-0.62, 0.62]:
			for b in 3:
				_kit.ball(middle + turn * Vector3(a, -0.92 + b * 0.46, 0.02), 0.022, _iron)
	for part: Array in [[LEFT, 3.8], [5.4, RIGHT]]:  # a rail on the edge of the roof
		for i in 6:
			var x := lerpf(part[0], part[1], i / 5.0)
			_kit.bar(Vector3(x, TOP + 0.6, FRONT - 0.05), Vector3(x + _rng.randf_range(-0.16, 0.16), TOP + 1.35, FRONT - 0.05 + _rng.randf_range(-0.05, 0.22)), 0.020, _iron, 5)
		for up: float in [1.0, 1.35]:  # broken in the middle: one end hangs over the edge
			var gap := lerpf(part[0], part[1], 0.55)
			_kit.bar(Vector3(part[0], TOP + up, FRONT - 0.05), Vector3(gap, TOP + up - 0.06, FRONT), 0.022, _iron, 6)
			_kit.bar(Vector3(gap + 0.5, TOP + up - 0.75, FRONT + 0.32), Vector3(part[1], TOP + up, FRONT - 0.05), 0.022, _iron, 6)
	# the weather station's dishes
	BuildingParts.part(self, "Dishes", Vector3(-7.4, TOP + 0.10, -1.2), 20.0, 1.7)
	BuildingParts.part(self, "Dishes", Vector3(-4.0, TOP + 0.10, -2.2), -35.0, 1.4)
	BuildingParts.part(self, "RoofHut", Vector3(7.6, TOP + 0.10, -1.6), 0.0, 1.5)
	# somebody tried to close this place
	BuildingParts.part(self, "Sign", Vector3(2.75, 1.45, 0.30), 0.0, 1.0)
	_block("Rail", Vector3(-2.7, 0.0, 4.6), 24.0, 1.2, Vector3(1.9, 1.05, 0.5))
	_block("Rail", Vector3(3.1, 0.0, 12.2), -68.0, 1.2, Vector3(1.9, 1.05, 0.5))
	_block("BarrierLong", Vector3(-5.2, 0.0, 23.7), 9.0, 1.25, Vector3(2.6, 0.9, 0.6))
	_block("BarrierLong", Vector3(5.3, 0.0, 23.9), -14.0, 1.25, Vector3(2.6, 0.9, 0.6))
	BuildingParts.part(self, "Cone", Vector3(-3.5, 0.02, 24.1), 10.0, 1.6)
	BuildingParts.part(self, "Cone", Vector3(3.5, 0.02, 24.4), 60.0, 1.6)
	# rusty wire you can really see on both sides of the gate, thick posts, and a warning
	for s: float in [-1.0, 1.0]:
		for half in 2:
			var wire := BuildingParts.mesh(self, Vector3(s * 3.22, 0.78 + half * 1.46, 22.07), 2.90, 1.46, false, ("A" if half == 0 else "") if s < 0.0 else ("B" if half == 0 else "C"))
			var plain := get_node_or_null("../../Exterior/FenceGate" + ("W" if s < 0.0 else "E")) as GeometryInstance3D
			if wire and plain:
				plain.layers = 0  # still in the way, but you see the torn wire and not our plain one
		_kit.box(Vector3(s * 1.65, 1.62, 22.0), Vector3(0.23, 3.24, 0.23), plate, Vector3(0.015, 0, -0.022 * s))
		_kit.box(Vector3(s * 1.65, 3.27, 22.0), Vector3(0.31, 0.06, 0.31), _iron)
		_kit.box(Vector3(s * 4.70, 1.52, 22.05), Vector3(0.12, 3.04, 0.12), plate, Vector3(0.05 * s, 0, 0.05))
		for up: float in [0.05, 1.51, 2.97]:
			if s > 0.0 and up > 2.0:  # the top one snapped, and one end hangs down
				_kit.bar(Vector3(1.7, up, 22.07), Vector3(2.9, up - 0.05, 22.09), 0.028, _iron, 6)
				_kit.bar(Vector3(3.25, up - 1.15, 22.34), Vector3(4.7, up, 22.07), 0.028, _iron, 6)
			else:
				_kit.bar(Vector3(s * 1.7, up, 22.07), Vector3(s * 4.7, up, 22.07), 0.028, _iron, 6)
	BuildingParts.part(self, "Sign", Vector3(-3.55, 1.72, 22.13), 0.0, 1.15)


## Two old lights still work: one over the iron stairs, and a floodlight in the grass.
func _lamps() -> void:
	var hot := ShapeKit.paint(Color(1.0, 0.80, 0.50), 0.4, 0.0, 4.0)
	var at := Vector3(7.87, LOW + 2.0 * TALL - 0.35, FRONT + 0.75)
	_kit.bar(at + Vector3(0, 0.12, -0.65), at + Vector3(0, 0.12, 0), 0.025, _iron, 6)
	_kit.tube(at + Vector3(0, 0.06, 0), 0.20, 0.12, _iron, Vector3.ZERO, 0.05)
	_kit.ball(at - Vector3(0, 0.03, 0), 0.055, hot)
	var stairs := OmniLight3D.new()
	stairs.light_color = Color(1.0, 0.74, 0.44)
	stairs.light_energy = 2.2
	stairs.omni_range = 9.0
	stairs.shadow_enabled = true
	stairs.shadow_caster_mask = LAMPS
	stairs.position = at + Vector3(0, -0.25, 0.75)
	add_child(stairs)
	var ground := Vector3(-6.2, 0.35, 6.2)
	_kit.box(ground, Vector3(0.42, 0.30, 0.22), _iron, Vector3(-0.75, 0, 0))
	_kit.box(ground - Vector3(0, 0.2, 0), Vector3(0.30, 0.30, 0.06), _iron)
	_kit.box(ground + Vector3(0, 0.08, -0.09), Vector3(0.34, 0.22, 0.02), hot, Vector3(-0.75, 0, 0))
	var flood := SpotLight3D.new()
	flood.light_color = Color(0.86, 0.90, 0.78)
	flood.light_energy = 5.0
	flood.spot_range = 17.0
	flood.spot_angle = 48.0
	flood.spot_attenuation = 0.8
	flood.shadow_enabled = true
	flood.shadow_caster_mask = LAMPS
	flood.position = ground + Vector3(0, 0.15, -0.25)
	add_child(flood)
	flood.basis = Basis.looking_at(Vector3(-4.6, 6.2, FRONT) - flood.position)


func _block(part: String, at: Vector3, turn: float, size: float, block: Vector3) -> void:
	if BuildingParts.part(self, part, at, turn, size):
		_kit.at(at.x, at.y, at.z, turn)
		_kit.solid(self, Vector3(0, block.y / 2.0, 0), block)
		_kit.here = Transform3D.IDENTITY


# ------------------------------------------------------------ the yard

func _yard() -> void:
	for tree: Array in [[-10.8, 11.5, 1.15], [-6.4, 18.2, 0.85], [12.8, 5.2, 1.0], [7.2, 18.6, 1.05], [-13.4, 3.4, 0.9], [-19.6, 2.6, 1.2], [18.6, 9.0, 1.1]]:
		_dead_tree(tree[0], tree[1], tree[2])
	# what was left behind when they emptied it
	_thing("Wheelchair_Steel_Navy_Sling_Broken", Vector3(-1.95, 0.0, 8.3), 158.0, Vector3(0.6, 0.8, 0.8))
	_thing("Trolley_Stretcher_Toppled", Vector3(4.9, 0.0, 3.6), 62.0, Vector3(1.9, 0.7, 1.2))
	_thing("Chair_Stacking_Grey_Steel_Toppled", Vector3(-4.4, 0.0, 2.5), 40.0, Vector3.ZERO)
	_thing("Bag_Waste_Yellow_Tied", Vector3(3.5, 0.0, 1.0), 20.0, Vector3.ZERO)
	_thing("Bag_Waste_Yellow_Tied", Vector3(4.1, 0.0, 1.35), 200.0, Vector3.ZERO)
	_thing("Box_Medical_Supply_Tipped_Spilled", Vector3(-2.7, 0.0, 1.3), 70.0, Vector3.ZERO)
	_thing("Wheel_Wheelchair_Detached", Vector3(-3.0, 0.02, 9.9), 0.0, Vector3.ZERO)
	_thing("Pillow_Ticking_Stained", Vector3(3.6, 0.02, 5.0), 110.0, Vector3.ZERO)
	for at: Vector3 in [Vector3(0.7, 0.035, 5.6), Vector3(-0.6, 0.035, 12.8)]:
		_thing("Papers_Scattered_Floor", at, _rng.randf() * 360.0, Vector3.ZERO)
	for i in 26:
		var side := -1.0 if i % 2 else 1.0
		_thing("Weeds_Clump_Pavement_Crack_A", Vector3(side * _rng.randf_range(1.0, 1.35), 0.01, 1.8 + i * 0.75), _rng.randf() * 360.0, Vector3.ZERO)
	# a row of small stones nobody put names on, along the west fence
	for i in 9:
		var at := Vector3(-13.2 + _rng.randf_range(-0.12, 0.12), 0.0, 7.0 + i * 1.35)
		var lean := Vector3(_rng.randf_range(-0.16, 0.16), PI / 2 + _rng.randf_range(-0.2, 0.2), _rng.randf_range(-0.14, 0.14))
		_kit.box(at + Vector3(0, 0.27, 0), Vector3(0.42, 0.62, 0.10), _stone, lean)
		_words_on_stone(str(i + 1), at, lean)


func _words_on_stone(number: String, at: Vector3, lean: Vector3) -> void:
	var label := Label3D.new()
	label.text = number
	label.font = preload("res://assets/fonts/Oswald-Regular.woff2")
	label.font_size = 48
	label.pixel_size = 0.0045
	label.outline_size = 0
	label.shaded = true
	label.modulate = Color(0.05, 0.045, 0.04)
	label.transform = Transform3D(Basis.from_euler(lean), at + Vector3(0, 0.27, 0)) * Transform3D(Basis(), Vector3(0, 0.10, 0.053))
	add_child(label)


func _thing(model: String, at: Vector3, turn: float, block: Vector3) -> void:
	if HospitalPack.prop(self, model, at, turn, Color(0.55, 0.54, 0.50)) and block != Vector3.ZERO:
		_kit.at(at.x, at.y, at.z, turn)
		_kit.solid(self, Vector3(0, block.y / 2.0, 0), block)
		_kit.here = Transform3D.IDENTITY


func _dead_tree(x: float, z: float, size: float) -> void:
	_branch(Vector3(x, -0.1, z), Vector3(_rng.randf_range(-0.12, 0.12), 1, _rng.randf_range(-0.12, 0.12)).normalized(), 2.6 * size, 0.23 * size, 5)
	_kit.solid(self, Vector3(x, 1.5, z), Vector3(0.45, 3.0, 0.45))


## A crooked limb, and smaller ones growing from it.
func _branch(from: Vector3, way: Vector3, long: float, thick: float, left: int) -> void:
	var at := from
	var parts := 3
	for i in parts:
		var next := at + way * long / parts
		var tip := thick * (1.0 - 0.32 * float(i + 1) / parts)
		_limb(at, next, thick * (1.0 - 0.32 * float(i) / parts), tip, 7 if left > 3 else (5 if left > 1 else 3))
		at = next
		way = (way + Vector3(_rng.randf_range(-0.28, 0.28), _rng.randf_range(-0.10, 0.16), _rng.randf_range(-0.28, 0.28))).normalized()
		if left > 0 and i > 0 and left < 5:
			_branch(at, _aside(way, 0.9), long * _rng.randf_range(0.45, 0.65), tip * 0.55, left - 2)
	if left > 0:
		for k in (3 if left > 3 else 2):
			_branch(at, _aside(way, 0.62), long * _rng.randf_range(0.62, 0.82), thick * 0.60, left - 1)


func _aside(way: Vector3, how: float) -> Vector3:
	var turn := _rng.randf() * TAU
	var side := way.cross(Vector3(cos(turn), 0.3, sin(turn))).normalized()
	return (way + side * how * _rng.randf_range(0.7, 1.3) + Vector3(0, 0.12, 0)).normalized()


func _limb(a: Vector3, b: Vector3, wide: float, thin: float, sides: int) -> void:
	var shape := CylinderMesh.new()
	shape.bottom_radius = wide
	shape.top_radius = thin
	shape.height = a.distance_to(b) * 1.04
	shape.radial_segments = sides
	shape.rings = 1
	shape.cap_bottom = false
	shape.cap_top = false
	_kit.add(shape, Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) / 2.0), _bark)


## Wet dead leaves all over the ground.
func _litter() -> void:
	var leaf := QuadMesh.new()
	leaf.size = Vector2(0.10, 0.075)
	leaf.orientation = PlaneMesh.FACE_Y
	var look := StandardMaterial3D.new()
	look.vertex_color_use_as_albedo = true
	look.roughness = 0.45
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	leaf.material = look
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = leaf
	many.instance_count = 2600
	for i in many.instance_count:
		var x := _rng.randf_range(-14.5, 14.5)
		var z := _rng.randf_range(0.5, 21.5)
		if i % 3 == 0:  # blown up against the wall
			z = 0.4 + absf(_rng.randfn(0.0, 0.7))
		var turned := Basis.from_euler(Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf() * TAU, _rng.randf_range(-0.3, 0.3))).scaled(Vector3.ONE * _rng.randf_range(0.6, 1.4))
		many.set_instance_transform(i, Transform3D(turned, Vector3(x, 0.034, z)))
		many.set_instance_color(i, [Color(0.090, 0.050, 0.022), Color(0.060, 0.036, 0.020), Color(0.12, 0.075, 0.025), Color(0.045, 0.035, 0.026)][_rng.randi() % 4])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 32.0
	add_child(node)


func _puddles() -> void:
	var water := ShaderMaterial.new()
	water.shader = preload("res://assets/shaders/rain_puddle.gdshader")
	water.set_shader_parameter("grime", GRIME)
	for p: Array in [[0.4, 9.6, 2.6, 3.4], [-0.5, 16.2, 2.2, 3.0], [1.2, 3.4, 2.0, 1.6], [-3.6, 5.6, 3.6, 2.6], [5.6, 8.4, 3.2, 4.0], [-7.4, 13.0, 3.8, 3.0], [0.3, 20.0, 3.2, 2.2], [9.6, 16.4, 3.0, 2.4]]:
		var node := MeshInstance3D.new()
		var flat := PlaneMesh.new()
		flat.size = Vector2(p[2], p[3])
		node.mesh = flat
		node.material_override = water
		node.position = Vector3(p[0], 0.030, p[1])
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)


# ------------------------------------------------------------ somebody up there

func _watcher() -> void:
	var x := COLUMNS[WATCHED.x]
	var y := LOW + WATCHED.y * TALL + SILL
	_glow.albedo_color = Color.BLACK
	_glow.emission_enabled = true
	_glow.emission = Color(1.0, 0.62, 0.28)
	var wall := MeshInstance3D.new()
	var flat := QuadMesh.new()
	flat.size = Vector2(2.6, 2.6)
	wall.mesh = flat
	wall.material_override = _glow
	wall.position = Vector3(x, y + 1.0, FRONT - 1.80)
	add_child(wall)
	_light.light_color = Color(1.0, 0.66, 0.34)
	_light.omni_range = 5.0
	_light.position = Vector3(x, y + 1.3, FRONT + 0.35)
	_light.light_volumetric_fog_energy = 2.0
	add_child(_light)
	# only a shape against the light: too tall, one hand on the glass
	var kit := ShapeKit.new()
	kit.ball(Vector3(0, 1.62, 0), 0.115, _dark, Vector3(0.85, 1.25, 0.9))
	kit.tube(Vector3(0, 1.42, 0), 0.05, 0.16, _dark)
	kit.ball(Vector3(0, 1.22, 0), 0.23, _dark, Vector3(1.0, 0.72, 0.5))
	kit.tube(Vector3(0, 0.65, 0), 0.21, 1.2, _dark, Vector3.ZERO, 0.17)
	kit.bar(Vector3(-0.20, 1.26, 0), Vector3(-0.27, 0.45, 0.02), 0.042, _dark)
	kit.bar(Vector3(0.20, 1.26, 0), Vector3(0.36, 1.02, 0.16), 0.042, _dark)
	kit.bar(Vector3(0.36, 1.02, 0.16), Vector3(0.33, 1.42, 0.26), 0.036, _dark)
	for f in 5:
		kit.bar(Vector3(0.33, 1.42, 0.27), Vector3(0.27 + f * 0.032, 1.60 - absf(f - 2) * 0.018, 0.285), 0.009, _dark, 4)
	kit.finish(_somebody)
	_somebody.position = Vector3(x - 0.10, y - 0.25, FRONT - 0.52)
	add_child(_somebody)


func _process(delta: float) -> void:
	_clock += delta
	if _gone:
		return
	var flame := 0.80 + 0.12 * sin(_clock * 7.3) + 0.08 * sin(_clock * 17.1)
	_glow.emission_energy_multiplier = 0.85 * flame
	_light.light_energy = 0.9 * flame
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	# Close enough to see it well, for a moment? Then it steps back, and the light goes out.
	var eye := camera.global_position
	if eye.y < -1.0 or eye.z < 0.5 or eye.z > 17.0:
		return
	var way := (_light.global_position - eye).normalized()
	if way.dot(-camera.global_basis.z) > 0.86 or eye.z < 7.0:
		_seen += delta
	if _seen > 1.6:
		_somebody.position.z = maxf(_somebody.position.z - delta * 1.1, FRONT - 1.6)
	if _seen > 2.5:
		_gone = true
		_glow.emission_energy_multiplier = 0.0
		_light.visible = false
		_somebody.visible = false
