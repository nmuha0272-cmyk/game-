extends Node3D
## What hangs from the ceilings of the tall rooms underground (air ducts, one of them torn
## down, cable bundles, chains and hooks), and the equipment on the lab's benches. Only for
## looks: nothing here stands on the floor, so nobody (and nothing) gets stuck on it.

const CEILING := -5.0

var _kit: ShapeKit
var _rng := RandomNumberGenerator.new()
var _tin := ShapeKit.surface("rusty_metal", 0.9, Color(0.62, 0.62, 0.60), 0.85)
var _rust := ShapeKit.surface("rusty_metal", 1.3, Color(0.60, 0.45, 0.36))
var _iron := ShapeKit.paint(Color(0.10, 0.095, 0.09), 0.5, 0.8)
var _black := ShapeKit.paint(Color(0.02, 0.02, 0.021), 0.55)
var _steel := ShapeKit.paint(Color(0.45, 0.47, 0.47), 0.32, 0.85)
var _enamel := ShapeKit.surface("plaster", 1.8, Color(0.50, 0.50, 0.43), 0.6)
var _glass := ShapeKit.paint(Color(0.5, 0.75, 0.62, 0.26), 0.05)
var _goo := ShapeKit.paint(Color(0.10, 0.26, 0.08), 0.12)
var _blood := ShapeKit.paint(Color(0.10, 0.006, 0.004), 0.15)
var _paper := ShapeKit.paint(Color(0.50, 0.46, 0.35), 0.95)


func _ready() -> void:
	_rng.seed = 612
	_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# x1, x2, z1, z2 of the rooms that are four meters tall
	_room([30.0, 46.0, -77.0, -59.0], func() -> void:
		_duct(Vector3(33.2, -5.5, -76.6), Vector3(33.2, -5.5, -59.4), 0.34, 3)
		_duct(Vector3(33.5, -5.5, -65.0), Vector3(45.6, -5.5, -65.0), 0.24, -1)
		for c: Array in [[36.2, -72.4, 1.5], [40.6, -70.6, 1.1], [41.4, -63.2, 1.7], [37.4, -61.8, 0.9]]:
			_chain(c[0], c[1], c[2])
		_wires(Vector3(30.2, -5.25, -73.5), Vector3(45.8, -5.25, -73.5), 5)
		_wires(Vector3(44.2, -5.2, -76.7), Vector3(44.2, -5.2, -59.3), 3))
	_room([64.0, 80.0, -74.0, -58.0], func() -> void:
		_duct(Vector3(64.4, -5.5, -68.6), Vector3(79.6, -5.5, -68.6), 0.36, -1)
		_duct(Vector3(74.6, -5.45, -73.6), Vector3(74.6, -5.45, -58.4), 0.22, 4)
		_wires(Vector3(64.2, -5.2, -63.4), Vector3(79.8, -5.2, -63.4), 6)
		_lab())
	_room([65.0, 79.0, -96.0, -84.0], func() -> void:
		_duct(Vector3(65.4, -5.5, -88.0), Vector3(78.6, -5.5, -88.0), 0.30, 5)
		_wires(Vector3(69.0, -5.2, -95.7), Vector3(69.0, -5.2, -84.3), 4))
	_room([38.0, 48.0, -97.0, -87.0], func() -> void:
		_duct(Vector3(46.2, -5.5, -96.6), Vector3(46.2, -5.5, -87.4), 0.32, -1)
		_wires(Vector3(38.2, -5.2, -88.4), Vector3(47.8, -5.2, -88.4), 4))
	_room([4.0, 14.0, -86.0, -76.0], func() -> void:
		_duct(Vector3(12.6, -5.5, -85.6), Vector3(12.6, -5.5, -76.4), 0.30, 2)
		for c: Array in [[6.4, -79.0, 1.9], [7.3, -82.6, 1.4], [10.9, -84.0, 1.7], [8.6, -77.6, 1.0]]:
			_chain(c[0], c[1], c[2], true))


## Everything in one room is one group of meshes, which switches off when you're far away.
func _room(size: Array, build: Callable) -> void:
	_kit = ShapeKit.new()
	var holder := Node3D.new()
	add_child(holder)
	build.call()
	_kit.finish(holder)
	for node in holder.get_children():
		if node is GeometryInstance3D:
			(node as GeometryInstance3D).visibility_range_end = 34.0 + maxf(size[1] - size[0], size[3] - size[2]) * 0.5


## A round air duct made of sections. Section `torn` has come loose and hangs down.
func _duct(from: Vector3, to: Vector3, radius: float, torn: int) -> void:
	_kit.here = Transform3D.IDENTITY
	var long := from.distance_to(to)
	var many := int(long / 1.9)
	var way := (to - from) / many
	var across := way.normalized().cross(Vector3.UP)
	for i in many:
		var a := from + way * i
		var b := a + way
		if i == torn:
			b += Vector3.DOWN * 1.05 + across * 0.25
			a += way * 0.06
		_kit.bar(a, b, radius, _tin, 20)
		var turned := Basis(Quaternion(Vector3.UP, (b - a).normalized()))
		for k: float in [0.0, 1.0]:
			var seam := TorusMesh.new()
			seam.inner_radius = radius * 0.98
			seam.outer_radius = radius * 1.07
			seam.rings = 20
			seam.ring_segments = 5
			_kit.add(seam, Transform3D(turned, a.lerp(b, k)), _rust)
		if i == torn or i == torn + 1:
			_kit.bar(a + Vector3.UP * radius, Vector3(a.x, CEILING, a.z), 0.008, _iron, 5)
			continue
		for side: float in [-1.0, 1.0]:
			_kit.bar(a + across * radius * side * 1.03, Vector3(a.x, CEILING, a.z) + across * radius * side * 1.03, 0.012, _iron, 6)
		_kit.bar(a - across * radius * 1.05 + Vector3.DOWN * radius, a + across * radius * 1.05 + Vector3.DOWN * radius, 0.014, _iron, 6)
		if i % 3 == 1:  # a grille
			var middle := a.lerp(b, 0.5) + Vector3.DOWN * radius
			var flat := Basis(across, Vector3.UP, way.normalized())
			for s in 6:
				var slat := BoxMesh.new()
				slat.size = Vector3(radius * 1.2, 0.012, 0.03)
				_kit.add(slat, Transform3D(flat, middle + way.normalized() * (s - 2.5) * 0.06), _black)


## A bundle of loose cables that sags between its hooks.
func _wires(from: Vector3, to: Vector3, many: int) -> void:
	_kit.here = Transform3D.IDENTITY
	var spans := int(from.distance_to(to) / 2.6)
	var across := (to - from).normalized().cross(Vector3.UP)
	for w in many:
		var off := across * (w - many * 0.5) * 0.045
		var thick := _rng.randf_range(0.009, 0.02)
		for s in spans:
			var a := from.lerp(to, float(s) / spans) + off
			var b := from.lerp(to, float(s + 1) / spans) + off
			var sag := _rng.randf_range(0.06, 0.30)
			var last := a
			for q in range(1, 9):
				var k := q / 8.0
				var next := a.lerp(b, k) + Vector3.DOWN * sag * 4.0 * k * (1.0 - k)
				_kit.bar(last, next, thick, _black, 5)
				last = next
	for s in spans + 1:
		var at := from.lerp(to, float(s) / spans)
		_kit.bar(at + across * 0.16, at - across * 0.16, 0.014, _iron, 5)
		_kit.bar(at, Vector3(at.x, CEILING, at.z), 0.012, _iron, 5)
	# one has snapped and dangles
	var end := from.lerp(to, 0.37)
	var last := end
	for q in 12:
		var next := last + Vector3(_rng.randf_range(-0.05, 0.05), -0.12, _rng.randf_range(-0.05, 0.05))
		_kit.bar(last, next, 0.013, _black, 5)
		last = next


func _chain(x: float, z: float, long: float, bloody := false) -> void:
	_kit.here = Transform3D.IDENTITY
	var links := int(long / 0.062)
	for i in links:
		var link := TorusMesh.new()
		link.inner_radius = 0.016
		link.outer_radius = 0.028
		link.rings = 10
		link.ring_segments = 5
		var turn := Basis(Vector3.UP, (i % 2) * PI / 2) * Basis(Vector3.RIGHT, PI / 2) * Basis().scaled(Vector3(1.0, 1.0, 1.5))
		_kit.add(link, Transform3D(turn, Vector3(x, CEILING - 0.03 - i * 0.062, z)), _iron)
	var low := CEILING - 0.05 - links * 0.062
	var last := Vector3(x, low, z)
	for i in 11:  # the hook
		var a := i / 10.0 * PI * 1.25
		var next := Vector3(x + sin(a) * 0.075 * (1.0 if i > 0 else 0.0), low - 0.12 + cos(a) * 0.075 - 0.02, z)
		_kit.bar(last, next, 0.015 - i * 0.0008, _blood if bloody and i > 5 else _iron, 7)
		last = next


func _lab() -> void:
	var top := -8.1
	for m: Array in [[76.6, -62.75, 200], [78.4, -69.3, 170], [67.2, -65.75, 80]]:  # microscopes
		_kit.at(m[0], top, m[1], m[2])
		_kit.box(Vector3(0, 0.015, 0), Vector3(0.15, 0.03, 0.2), _black)
		_kit.bar(Vector3(0, 0.03, -0.07), Vector3(0, 0.26, -0.05), 0.018, _black)
		_kit.bar(Vector3(0, 0.26, -0.06), Vector3(0, 0.21, 0.04), 0.016, _black)
		_kit.bar(Vector3(0, 0.12, 0.035), Vector3(0, 0.34, -0.035), 0.017, _steel, 12)
		_kit.box(Vector3(0, 0.1, 0.03), Vector3(0.11, 0.01, 0.1), _steel)
	for m: Array in [[78.7, -62.4], [76.7, -69.6]]:  # a machine for spinning blood
		_kit.at(m[0], top, m[1])
		_kit.box(Vector3(0, 0.09, 0), Vector3(0.36, 0.18, 0.34), _enamel)
		_kit.tube(Vector3(0, 0.21, 0), 0.15, 0.07, _enamel, Vector3.ZERO, 0.13)
		_kit.tube(Vector3(0, 0.25, 0), 0.02, 0.03, _black)
		for i in 3:
			_kit.tube(Vector3(-0.1 + i * 0.1, 0.07, 0.175), 0.018, 0.02, _black, Vector3(PI / 2, 0, 0))
	for m: Array in [[78.0, -62.75], [77.6, -69.4]]:  # racks of test tubes, not all of them empty
		_kit.at(m[0], top, m[1], _rng.randf_range(-15, 15))
		for y: float in [0.02, 0.09]:
			_kit.box(Vector3(0, y, 0), Vector3(0.3, 0.012, 0.08), _steel)
		for i in 7:
			_kit.tube(Vector3(-0.12 + i * 0.04, 0.08, 0), 0.012, 0.14, _glass, Vector3.ZERO, -1.0, 8)
			_kit.tube(Vector3(-0.12 + i * 0.04, 0.045, 0), 0.0105, 0.06, _blood if i % 3 == 0 else _goo, Vector3.ZERO, -1.0, 8)
	for i in 10:  # notes everywhere
		_kit.at([76.4, 79.1, 65.1][i % 3] + _rng.randf_range(-0.12, 0.12), top + 0.004 + i * 0.001, [-62.5, -69.5, -66.1][i % 3] + _rng.randf_range(-0.25, 0.25), _rng.randf() * 360)
		_kit.box(Vector3.ZERO, Vector3(0.21, 0.001, 0.29), _paper)
