class_name SmallLife
extends Node3D
## The small things that make a place feel real: dust drifting through the light, water
## dripping from the ceiling, lamps swinging on their cables, and rats that sniff about
## and run when you come near. Only for looks: every computer does this by itself.

const DRIP := preload("res://assets/audio/water_drip.wav")
const CREAK := preload("res://assets/audio/metal_creak.wav")
const SQUEAK := preload("res://assets/audio/rat_squeak.wav")
const NEAR := 15.0  # nothing moves further away than this

## Under the ceiling, about here (the exact ceiling and floor are found by themselves).
const DRIPS: Array[Vector3] = [Vector3(0.9, 1.5, -5.6), Vector3(-2.2, 1.5, -12.2), Vector3(6.0, 1.5, -7.0), Vector3(-15.6, 1.5, -7.2), Vector3(3.2, 1.5, -2.2),
	Vector3(8.2, -8, -40.2), Vector3(11.4, -8, -43.1), Vector3(18.6, -8, -40.6), Vector3(22.8, -8, -43.6), Vector3(8.4, -8, -58.6), Vector3(9.7, -8, -64.2), Vector3(8.0, -8, -71.4),
	Vector3(17.0, -8, -68.3), Vector3(25.4, -8, -67.9), Vector3(19.2, -8, -52.6), Vector3(25.8, -8, -51.8), Vector3(18.6, -8, -79.2), Vector3(23.0, -8, -76.6),
	Vector3(35.4, -8, -72.6), Vector3(41.8, -8, -67.4), Vector3(38.0, -8, -62.4), Vector3(54.8, -8, -66.0), Vector3(67.6, -8, -68.6), Vector3(75.6, -8, -64.0),
	Vector3(70.6, -8, -91.0), Vector3(54.0, -8, -87.4), Vector3(59.2, -8, -81.4), Vector3(38.6, -8, -91.4), Vector3(83.7, -8, -66.6), Vector3(83.2, -8, -79.6)]
## Where rats live: from one hiding place to the other, along a wall.
const RATS: Array = [[Vector3(-0.72, 0.02, -3.6), Vector3(-0.72, 0.02, -9.6)], [Vector3(-14.9, 0.02, -11.6), Vector3(-17.0, 0.02, -8.4)], [Vector3(4.35, -9, -44.2), Vector3(4.35, -9, -39.6)],
	[Vector3(7.3, -9, -69.6), Vector3(7.3, -9, -75.0)], [Vector3(14.0, -9, -68.7), Vector3(23.5, -9, -68.7)], [Vector3(16.8, -9, -44.4), Vector3(24.2, -9, -44.4)],
	[Vector3(34.6, -9, -60.3), Vector3(44.8, -9, -60.3)], [Vector3(51.0, -9, -66.6), Vector3(62.0, -9, -66.6)], [Vector3(66.2, -9, -90.7), Vector3(77.8, -9, -90.7)],
	[Vector3(50.6, -9, -81.5), Vector3(60.0, -9, -81.5)], [Vector3(66.4, -9, -73.4), Vector3(78.6, -9, -73.4)], [Vector3(82.4, -9, -62.95), Vector3(82.4, -9, -65.6)]]

var _rng := RandomNumberGenerator.new()
var _dust: GPUParticles3D
var _drips: Array = []  # {top, floor, wait, fall, drop, ring, look}
var _lamps: Array = []  # {light, hook, rest, size, speed, phase}
var _rats: Array[Rat] = []
var _clock := 0.0
var _creak_wait := 8.0


func _ready() -> void:
	_rng.randomize()
	_make_dust()
	for i in 2:
		await get_tree().physics_frame  # (so the ceilings and floors can be found)
	if not is_inside_tree():
		return
	for at in DRIPS:
		_make_drip(at)
	for way: Array in RATS:
		var rat := Rat.new()
		rat.ends = [way[0], way[1]]
		rat.voice = SQUEAK
		add_child(rat)
		_rats.append(rat)
	for light: OmniLight3D in get_parent().find_children("*", "OmniLight3D", true, false):
		if light.has_node("Cable"):
			_lamps.append({"light": light, "hook": light.position + Vector3(0, 0.55, 0), "size": _rng.randf_range(0.03, 0.10),
					"speed": _rng.randf_range(1.5, 2.1), "phase": _rng.randf() * TAU, "way": _rng.randf() * TAU, "push": 0.0})


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	_clock += delta
	var eye := camera.global_position
	_dust.global_position = eye
	_dust.emitting = eye.y < 3.2 and (eye.y < -1.0 or (eye.z < 0.0 and eye.z > -16.0 and eye.x < 10.0 and eye.x > -18.0))
	_dust.visible = _dust.emitting
	for drip: Dictionary in _drips:
		_drip(drip, eye, delta)
	for lamp: Dictionary in _lamps:
		_swing(lamp, eye, delta)
	for rat in _rats:
		rat.live(eye, -camera.global_basis.z, delta)


# ------------------------------------------------------------ dust

func _make_dust() -> void:
	var way := ParticleProcessMaterial.new()
	way.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	way.emission_box_extents = Vector3(5.5, 1.8, 5.5)
	way.direction = Vector3(1, 0.2, 0.4)
	way.spread = 180.0
	way.initial_velocity_min = 0.01
	way.initial_velocity_max = 0.06
	way.gravity = Vector3(0, -0.004, 0)
	way.turbulence_enabled = true
	way.turbulence_noise_strength = 0.12
	way.turbulence_noise_scale = 1.6
	way.turbulence_influence_min = 0.02
	way.turbulence_influence_max = 0.08
	way.scale_min = 0.5
	way.scale_max = 1.6
	var fade := Curve.new()
	fade.add_point(Vector2(0, 0))
	fade.add_point(Vector2(0.2, 1))
	fade.add_point(Vector2(0.8, 1))
	fade.add_point(Vector2(1, 0))
	var fading := CurveTexture.new()
	fading.curve = fade
	way.alpha_curve = fading
	var speck := QuadMesh.new()
	speck.size = Vector2.ONE * 0.011
	var look := StandardMaterial3D.new()
	look.albedo_color = Color(0.85, 0.80, 0.70, 0.55)
	look.albedo_texture = _soft_dot()
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.vertex_color_use_as_albedo = true
	look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	look.roughness = 1.0
	look.backlight_enabled = true  # it glows when a lamp is behind it
	look.backlight = Color(0.7, 0.65, 0.55)
	speck.material = look
	_dust = GPUParticles3D.new()
	_dust.amount = 260
	_dust.lifetime = 9.0
	_dust.preprocess = 6.0
	_dust.local_coords = false
	_dust.process_material = way
	_dust.draw_pass_1 = speck
	_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dust.visibility_aabb = AABB(Vector3(-8, -4, -8), Vector3(16, 8, 16))
	add_child(_dust)


static func _soft_dot() -> Texture2D:
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1, 1, 1, 0))
	var dot := GradientTexture2D.new()
	dot.gradient = fade
	dot.width = 32
	dot.height = 32
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(0.5, 0.0)
	return dot


# ------------------------------------------------------------ dripping water

func _make_drip(at: Vector3) -> void:
	var space := get_world_3d().direct_space_state
	var up := space.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + Vector3(0, 6, 0)))
	var down := space.intersect_ray(PhysicsRayQueryParameters3D.create(at, at - Vector3(0, 3, 0)))
	if down.is_empty():
		return
	var ground: Vector3 = down.position
	var top: Vector3 = up.position if not up.is_empty() else ground + Vector3(0, 3.1, 0)
	if top.y > 1.0:
		top.y = minf(top.y, StationDress.HIGH - 0.02)
	var water := ShapeKit.paint(Color(0.55, 0.60, 0.62), 0.05, 0.1)
	var drop := MeshInstance3D.new()
	var bead := SphereMesh.new()
	bead.radius = 0.011
	bead.height = 0.05
	bead.radial_segments = 8
	bead.rings = 4
	drop.mesh = bead
	drop.material_override = water
	drop.visible = false
	drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(drop)
	# a little puddle, with a ring that spreads when a drop lands
	var puddle := MeshInstance3D.new()
	var disc := PlaneMesh.new()
	disc.size = Vector2.ONE * _rng.randf_range(0.5, 0.95)
	puddle.mesh = disc
	var wet := StandardMaterial3D.new()
	wet.albedo_color = Color(0.015, 0.016, 0.017, 0.85)
	wet.albedo_texture = _soft_dot()
	wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wet.roughness = 0.04
	wet.metallic_specular = 0.8
	puddle.material_override = wet
	puddle.position = ground + Vector3(0, 0.024, 0)
	puddle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(puddle)
	var ring := MeshInstance3D.new()
	var hoop := TorusMesh.new()
	hoop.inner_radius = 0.92
	hoop.outer_radius = 1.0
	hoop.rings = 24
	hoop.ring_segments = 4
	ring.mesh = hoop
	var shine := StandardMaterial3D.new()
	shine.albedo_color = Color(0.6, 0.65, 0.68, 0.5)
	shine.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shine.roughness = 0.05
	ring.material_override = shine
	ring.position = puddle.position + Vector3(0, 0.002, 0)
	ring.visible = false
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	var sound := AudioStreamPlayer3D.new()
	sound.stream = DRIP
	sound.unit_size = 2.2
	sound.max_distance = 13.0
	sound.volume_db = -9.0
	sound.position = ground
	add_child(sound)
	_drips.append({"top": top, "ground": puddle.position, "wait": _rng.randf_range(0.2, 4.0), "gap": _rng.randf_range(1.4, 5.0), "fall": -1.0, "ring_age": 9.0,
			"drop": drop, "ring": ring, "shine": shine, "sound": sound})


func _drip(d: Dictionary, eye: Vector3, delta: float) -> void:
	var drop: MeshInstance3D = d.drop
	var ring: MeshInstance3D = d.ring
	if eye.distance_squared_to(d.ground) > NEAR * NEAR:
		drop.visible = false
		ring.visible = false
		return
	if d.fall < 0.0:
		# it grows at the ceiling, then lets go
		d.wait -= delta
		drop.visible = d.wait < 0.7
		drop.position = d.top
		drop.scale = Vector3.ONE * clampf(1.0 - d.wait / 0.7, 0.1, 1.0)
		if d.wait <= 0.0:
			d.fall = 0.0
	else:
		d.fall += delta
		drop.scale = Vector3(0.8, 1.3, 0.8)
		drop.position = d.top - Vector3(0, 4.9 * d.fall * d.fall, 0)
		if drop.position.y <= d.ground.y:
			drop.visible = false
			d.fall = -1.0
			d.wait = d.gap * _rng.randf_range(0.7, 1.3)
			d.ring_age = 0.0
			(d.sound as AudioStreamPlayer3D).pitch_scale = _rng.randf_range(0.85, 1.2)
			(d.sound as AudioStreamPlayer3D).play()
	d.ring_age += delta
	ring.visible = d.ring_age < 0.8
	if ring.visible:
		var k: float = d.ring_age / 0.8
		ring.scale = Vector3(0.02 + 0.20 * k, 0.05, 0.02 + 0.20 * k)
		(d.shine as StandardMaterial3D).albedo_color.a = 0.5 * (1.0 - k)


# ------------------------------------------------------------ swinging lamps

## They sway a little all the time, and more when somebody has just walked under them.
func _swing(lamp: Dictionary, eye: Vector3, delta: float) -> void:
	var light: OmniLight3D = lamp.light
	if not is_instance_valid(light) or light.global_position.distance_squared_to(eye) > NEAR * NEAR:
		return
	var flat := Vector2(light.global_position.x - eye.x, light.global_position.z - eye.z).length()
	if flat < 1.6 and absf(light.global_position.y - eye.y) < 3.0:
		lamp.push = minf(lamp.push + delta * 0.25, 0.16)
	else:
		lamp.push = maxf(lamp.push - delta * 0.012, 0.0)
	var angle: float = (lamp.size + lamp.push) * sin(_clock * lamp.speed + lamp.phase)
	var axis := Vector3(cos(lamp.way + _clock * 0.05), 0, sin(lamp.way + _clock * 0.05))
	var tilt := Basis(axis, angle)
	light.basis = tilt
	light.position = lamp.hook + tilt * Vector3(0, -0.55, 0)
	_creak_wait -= delta * (0.2 + lamp.push * 6.0)
	if _creak_wait < 0.0:
		_creak_wait = _rng.randf_range(12.0, 30.0)
		var creak := AudioStreamPlayer3D.new()
		creak.stream = CREAK
		creak.volume_db = -20.0
		creak.pitch_scale = _rng.randf_range(1.3, 1.8)
		creak.max_distance = 12.0
		creak.finished.connect(creak.queue_free)
		light.add_child(creak)
		creak.play()


# ------------------------------------------------------------ rats

## One rat. It sniffs about at one end of its way; when somebody comes near (or shines a
## light at it) it squeaks and runs to the other end, and stays gone for a while.
class Rat extends Node3D:
	enum { SNIFF, RUN, GONE }
	var ends: Array = []
	var voice: AudioStream
	var _state := SNIFF
	var _at := 0  # which end it's at
	var _left := 0.0
	var _time := randf() * 20.0
	var _body := Node3D.new()
	var _head: Node3D
	var _tail: Array[Node3D] = []
	var _legs: Array[Node3D] = []
	var _sound := AudioStreamPlayer3D.new()
	var _turn := 0.0

	func _ready() -> void:
		var fur := ShaderMaterial.new()
		fur.shader = preload("res://assets/shaders/rat_fur.gdshader")
		fur.set_shader_parameter("color", [Color(0.21, 0.17, 0.14), Color(0.16, 0.15, 0.145), Color(0.26, 0.20, 0.15)][randi() % 3])
		var skin := ShapeKit.paint(Color(0.32, 0.19, 0.16), 0.6)
		var eye := ShapeKit.paint(Color(0.09, 0.012, 0.01), 0.04, 0.0, 0.25)
		add_child(_body)
		var kit := ShapeKit.new()
		# hunched back, big behind, narrow neck: how far along, how high its middle is, how wide, how tall
		_skinned(_body, [[-0.112, 0.050, 0.016, 0.016], [-0.095, 0.049, 0.023, 0.024], [-0.070, 0.047, 0.029, 0.030], [-0.040, 0.049, 0.033, 0.036], [-0.005, 0.053, 0.039, 0.043],
				[0.030, 0.054, 0.045, 0.047], [0.060, 0.050, 0.043, 0.044], [0.082, 0.043, 0.033, 0.034], [0.098, 0.036, 0.018, 0.019], [0.106, 0.033, 0.006, 0.006]], fur)
		_head = Node3D.new()
		_head.position = Vector3(0, 0.050, -0.092)
		_body.add_child(_head)
		_skinned(_head, [[0.022, -0.001, 0.012, 0.014], [0.010, 0.001, 0.022, 0.023], [-0.008, 0.002, 0.025, 0.025], [-0.026, 0.000, 0.020, 0.021], [-0.044, -0.003, 0.013, 0.014],
				[-0.060, -0.005, 0.007, 0.008], [-0.069, -0.005, 0.003, 0.003]], fur)
		kit.ball(Vector3(0, -0.004, -0.068), 0.0045, skin)
		for side: float in [-1.0, 1.0]:
			kit.ball(Vector3(side * 0.020, 0.023, 0.006), 0.012, skin, Vector3(0.95, 1.0, 0.25))
			kit.ball(Vector3(side * 0.018, 0.009, -0.028), 0.0045, eye)
		kit.finish(_head)
		var last: Node3D = _body
		for i in 7:
			var piece := Node3D.new()
			piece.position = Vector3(0, 0.032, 0.095) if i == 0 else Vector3(0, 0, 0.026)
			last.add_child(piece)
			kit.bar(Vector3.ZERO, Vector3(0, -0.001, 0.028), 0.0052 - i * 0.0006, skin, 5)
			kit.finish(piece)
			_tail.append(piece)
			last = piece
		for i in 4:
			var leg := Node3D.new()
			leg.position = Vector3(-0.032 if i % 2 else 0.032, 0.026, -0.055 if i < 2 else 0.055)
			_body.add_child(leg)
			kit.bar(Vector3.ZERO, Vector3(0, -0.024, -0.004), 0.006, skin, 5)
			kit.ball(Vector3(0, -0.024, -0.010), 0.007, skin, Vector3(0.8, 0.4, 1.6))
			kit.finish(leg)
			_legs.append(leg)
		for part: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
			part.visibility_range_end = 14.0
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		scale = Vector3.ONE * randf_range(1.15, 1.5)
		_sound.stream = voice
		_sound.volume_db = -5.0
		_sound.max_distance = 14.0
		add_child(_sound)
		_at = randi() % 2
		_sit_down()

	## One smooth skin pulled over a row of rings.
	func _skinned(parent: Node3D, rings: Array, look: Material) -> void:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var sides := 14
		for ring: Array in rings:
			for k in sides:
				var a := TAU * k / sides
				tool.set_smooth_group(0)
				tool.add_vertex(Vector3(sin(a) * ring[2], ring[1] + cos(a) * ring[3], ring[0]))
		for r in rings.size() - 1:
			for k in sides:
				var a := r * sides + k
				var b := r * sides + (k + 1) % sides
				for corner: int in [a, b, a + sides, b, b + sides, a + sides]:
					tool.add_index(corner)
		tool.generate_normals()
		var part := MeshInstance3D.new()
		part.mesh = tool.commit()
		part.material_override = look
		parent.add_child(part)

	func _sit_down() -> void:
		_state = SNIFF
		# not right at its hole: a little way out
		position = (ends[_at] as Vector3).lerp(ends[1 - _at], randf_range(0.05, 0.3))
		_turn = randf() * TAU
		visible = true

	func live(eye: Vector3, looking: Vector3, delta: float) -> void:
		var gap := global_position.distance_to(eye)
		if _state == GONE:
			_left -= delta
			if _left <= 0.0 and gap > 9.0:
				_sit_down()
			return
		if gap > SmallLife.NEAR and _state == SNIFF:
			return
		_time += delta
		if _state == SNIFF:
			var seen := (global_position - eye).normalized().dot(looking) > 0.94
			if gap < 2.6 or (seen and gap < 5.5):
				_state = RUN
				_sound.pitch_scale = randf_range(0.9, 1.25)
				_sound.play()
			# nose up, nose down, a step, look around
			_head.rotation.x = 0.25 * sin(_time * 1.3) + 0.05 * sin(_time * 23.0)
			_head.rotation.y = 0.5 * sin(_time * 0.7) * sin(_time * 0.31)
			if fmod(_time, 5.0) < 0.5:
				_turn += delta * 1.8 * sin(_time * 0.37)
				position += Vector3(-sin(_turn), 0, -cos(_turn)) * delta * 0.10
			_pose(0.0)
		else:
			var goal: Vector3 = ends[1 - _at]
			var way := goal - position
			if way.length() < 0.12:
				_at = 1 - _at
				_state = GONE
				_left = randf_range(25.0, 70.0)
				visible = false
				return
			_turn = lerp_angle(_turn, atan2(-way.x, -way.z) + 0.12 * sin(_time * 9.0), minf(delta * 14.0, 1.0))
			position += way.normalized() * minf(delta * 3.4, way.length())
			_head.rotation = Vector3.ZERO
			_pose(1.0)

	func _pose(run_: float) -> void:
		rotation.y = _turn
		_body.position.y = 0.010 * run_ * absf(sin(_time * 24.0))
		_body.rotation.x = 0.10 * run_ * sin(_time * 24.0)
		for i in _legs.size():
			_legs[i].rotation.x = 0.9 * run_ * sin(_time * 48.0 + (0.0 if i in [0, 3] else PI))
		for i in _tail.size():
			_tail[i].rotation.y = 0.16 * sin(_time * (2.0 + 9.0 * run_) - i * 0.8)
			_tail[i].rotation.x = 0.03 if i > 0 else 0.14
