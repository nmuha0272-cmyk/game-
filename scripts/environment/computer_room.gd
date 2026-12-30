class_name ComputerRoom
extends Node3D
## Site 12's computer room: two walls of machines from the 1970s, dead and dark. When
## the first player walks in, every screen wakes up at once with red words, the tapes
## start to turn, a few cables spark, and the red eye at the end opens and follows
## whoever is closest. The door is at +Z, the eye at -Z. Every computer does this by
## itself; it's only for looks (and it's all built here, from simple shapes).

const TALL := 3.1
const WIDE := 6.8
const NEAR_END := 6.1
const FAR_END := -6.9
const EYE := Vector3(0, 1.86, -5.98)
const FRONT := 2.42  # how far from the middle the machines' fronts are
const SCREEN := preload("res://assets/shaders/computer_screen.gdshader")
const LIGHTS := preload("res://assets/shaders/computer_lights.gdshader")
const IRIS := preload("res://assets/shaders/computer_eye.gdshader")
const WORDS := preload("res://assets/textures/gate/screens.png")
const PAGES: Array[Vector2] = [Vector2(0, 0), Vector2(1, 0), Vector2(2, 0), Vector2(0, 1), Vector2(1, 1), Vector2(3, 1)]

## Seconds since it woke up (-1: still asleep).
var awake := -1.0

var _rng := RandomNumberGenerator.new()
var _tools := {}  # material -> SurfaceTool: everything that never moves is one mesh
var _screens: Array = []  # [material, how far down the room]
var _boards: Array = []
var _reels: Array = []  # [node, speed]
var _glows: Array = []  # [light, how far down the room]
var _sparks: Array = []  # [particles, light, next time]
var _eye := Node3D.new()
var _iris := ShaderMaterial.new()
var _eye_light := OmniLight3D.new()
var _lamp := SpotLight3D.new()
var _hum := AudioStreamPlayer3D.new()
var _wait := 0.0

var _dark := _paint(Color(0.03, 0.032, 0.035), 0.45, 0.3)
var _chrome := _paint(Color(0.62, 0.63, 0.65), 0.28, 1.0)
var _tape := _paint(Color(0.2, 0.1, 0.06), 0.4)
var _paper := _paint(Color(0.42, 0.4, 0.34), 0.9)
var _cream := _surface("plaster", 1.3, Color(0.42, 0.41, 0.35))
var _blue := _surface("plaster", 1.3, Color(0.14, 0.2, 0.23))


func _ready() -> void:
	_rng.seed = 7
	_shell()
	var kinds := [0, 2, 1, 0, 2, 0, 1, 2, 0, 2, 1, 0, 2]
	for side: float in [-1.0, 1.0]:
		for i in kinds.size():
			_machine(Vector3(side * FRONT, 0, 5.55 - i * 0.95), -side * PI * 0.5, kinds[(i + (3 if side > 0.0 else 0)) % kinds.size()])
	_brain()
	_mess()
	_lighting()
	for look: Material in _tools:
		var node := MeshInstance3D.new()
		node.mesh = (_tools[look] as SurfaceTool).commit()
		node.material_override = look
		add_child(node)
	_tools.clear()
	_solid(Vector3(-2.9, 1.1, -0.2), Vector3(0.98, 2.2, 12.6))
	_solid(Vector3(2.9, 1.1, -0.2), Vector3(0.98, 2.2, 12.6))
	_solid(Vector3(0, 1.4, -6.35), Vector3(3.8, 2.8, 1.3))
	_hum.stream = preload("res://assets/audio/generator_hum.wav")
	_hum.volume_db = -9.0
	_hum.unit_size = 5.0
	_hum.max_distance = 22.0
	_hum.position = EYE
	add_child(_hum)
	show_moment(-1.0)


func _process(delta: float) -> void:
	# From far away none of it can be seen (it's behind a door and a corner): switch it off.
	var eye := get_viewport().get_camera_3d()
	var close := eye == null or eye.global_position.distance_to(global_position) < 26.0
	if close != visible:
		visible = close
	if awake < 0.0:
		_wait -= delta
		if _wait > 0.0:
			return
		_wait = 0.2
		for player: Node3D in get_tree().get_nodes_in_group("players"):
			var at := to_local(player.global_position)
			if absf(at.x) < WIDE * 0.5 and at.z < NEAR_END - 1.6 and at.z > FAR_END and absf(at.y) < 3.0:
				wake()
				return
		return
	awake += delta
	if not visible:
		return
	show_moment(awake)
	_look_around(delta)


## Everything turns on (once).
func wake() -> void:
	if awake >= 0.0:
		return
	awake = 0.0
	_say("res://assets/audio/repair_click.wav", 0.0, 0.7)
	_say("res://assets/audio/stinger.wav", -9.0, 0.75)
	_say("res://assets/audio/radio_static.wav", -14.0, 1.0)
	var voice := SoundPack.pick(["robot_1"], null)
	if voice:
		get_tree().create_timer(2.6).timeout.connect(func() -> void: _say_stream(voice, -2.0, 0.7))
	_hum.play()


## How the room looks this long after waking up (the trailer uses this too).
func show_moment(t: float) -> void:
	var clock := maxf(t, 0.0)
	for s: Array in _screens:
		var late := (NEAR_END - float(s[1])) * 0.028 + fposmod(float(s[1]) * 7.7, 1.0) * 0.12
		_switch_on(s[0], clampf((t - late) * 2.6, 0.0, 1.0), clock)
	for b: Array in _boards:
		_switch_on(b[0], clampf((t - (NEAR_END - float(b[1])) * 0.028) * 4.0, 0.0, 1.0), clock)
	for r: Array in _reels:
		(r[0] as Node3D).rotation.z = -float(r[1]) * clock
	for g: Array in _glows:
		var on := clampf((t - (NEAR_END - float(g[1])) * 0.03) * 4.0, 0.0, 1.0)
		(g[0] as OmniLight3D).light_energy = on * (0.8 + 0.3 * sin(clock * 31.0 + float(g[1])) * sin(clock * 17.0))
		(g[0] as OmniLight3D).visible = on > 0.0
	# The eye is barely open, then it sees you.
	var open := smoothstep(0.1, 0.5, t) * (0.55 + 0.12 * sin(clock * 2.0)) + smoothstep(2.4, 2.7, t) * 0.6
	_iris.set_shader_parameter("on", maxf(open, 0.06))
	_iris.set_shader_parameter("r", lerpf(0.34, 0.16, smoothstep(2.4, 2.65, t)))
	_eye_light.light_energy = maxf(open * 1.9, 0.12)
	_lamp.light_energy = 1.3 if t < 0.0 else (0.0 if t < 0.8 and fmod(t * 7.3, 1.0) > 0.5 else 0.35)
	for s: Array in _sparks:
		if t >= float(s[2]) and t >= 0.0:
			(s[0] as GPUParticles3D).restart()
			s[2] = t + _rng.randf_range(3.5, 14.0)
			(s[1] as OmniLight3D).light_energy = 5.0
		else:
			(s[1] as OmniLight3D).light_energy *= 0.72


func _switch_on(look: ShaderMaterial, on: float, clock: float) -> void:
	look.set_shader_parameter("on", on)
	look.set_shader_parameter("time", clock)


func _look_around(delta: float) -> void:
	var closest: Node3D = null
	for player: Node3D in get_tree().get_nodes_in_group("players"):
		if closest == null or player.global_position.distance_to(global_position) < closest.global_position.distance_to(global_position):
			closest = player
	if closest == null:
		return
	var to := (to_local(closest.global_position) + Vector3.UP * 1.5 - EYE).normalized()
	var turn := Vector3(clampf(-asin(to.y), -0.5, 0.5), clampf(atan2(to.x, to.z), -0.8, 0.8), 0)
	_eye.rotation = _eye.rotation.lerp(turn, clampf(delta * 3.0, 0.0, 1.0))


func _say(path: String, volume: float, pitch: float) -> void:
	_say_stream(load(path), volume, pitch)


func _say_stream(stream: AudioStream, volume: float, pitch: float) -> void:
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.volume_db = volume
	player.pitch_scale = pitch
	player.unit_size = 6.0
	player.position = Vector3(0, 1.8, -3.0)
	add_child(player)
	player.play()
	get_tree().create_timer(6.0).timeout.connect(player.queue_free)


# ---------------------------------------------------------------- building it

static func _paint(color: Color, rough: float, metal := 0.0) -> StandardMaterial3D:
	var look := StandardMaterial3D.new()
	look.albedo_color = color
	look.roughness = rough
	look.metallic = metal
	return look


static func _surface(picture: String, size: float, tint: Color) -> StandardMaterial3D:
	var look := StandardMaterial3D.new()
	look.albedo_texture = load("res://assets/textures/%s_albedo.jpg" % picture)
	look.normal_enabled = true
	look.normal_texture = load("res://assets/textures/%s_normal.jpg" % picture)
	look.roughness_texture = load("res://assets/textures/%s_rough.jpg" % picture)
	look.uv1_triplanar = true
	look.uv1_scale = Vector3.ONE * size
	look.albedo_color = tint
	return look


func _add(shape: Mesh, at: Transform3D, look: Material) -> void:
	if not _tools.has(look):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools[look] = tool
	(_tools[look] as SurfaceTool).append_from(shape, 0, at)


func _box(base: Transform3D, at: Vector3, size: Vector3, look: Material, turn := Vector3.ZERO) -> void:
	var shape := BoxMesh.new()
	shape.size = size
	_add(shape, base * Transform3D(Basis.from_euler(turn), at), look)


func _tube(base: Transform3D, at: Vector3, radius: float, long: float, look: Material, turn := Vector3.ZERO, sides := 24) -> void:
	var shape := CylinderMesh.new()
	shape.top_radius = radius
	shape.bottom_radius = radius
	shape.height = long
	shape.radial_segments = sides
	shape.rings = 1
	_add(shape, base * Transform3D(Basis.from_euler(turn), at), look)


func _quad(base: Transform3D, at: Vector3, size: Vector2, look: Material, turn := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var shape := QuadMesh.new()
	shape.size = size
	node.mesh = shape
	node.material_override = look
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.transform = base * Transform3D(Basis.from_euler(turn), at)
	add_child(node)
	return node


func _solid(at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var block := BoxShape3D.new()
	block.size = size
	shape.shape = block
	body.position = at
	body.add_child(shape)
	add_child(body)


func _glowing(code: Shader) -> ShaderMaterial:
	var look := ShaderMaterial.new()
	look.shader = code
	look.set_shader_parameter("seed", _rng.randf() * 40.0)
	return look


func _screen(base: Transform3D, at: Vector3, size: Vector2) -> void:
	_box(base, at + Vector3(0, 0, -0.02), Vector3(size.x + 0.13, size.y + 0.12, 0.05), _dark)
	var look := _glowing(SCREEN)
	look.set_shader_parameter("words", WORDS)
	look.set_shader_parameter("cell", PAGES[_rng.randi() % PAGES.size()])
	_quad(base, at + Vector3(0, 0, 0.012), size, look)
	_screens.append([look, (base * at).z])


func _board(base: Transform3D, at: Vector3, size: Vector2, grid: Vector2, turn := Vector3.ZERO) -> void:
	var look := _glowing(LIGHTS)
	look.set_shader_parameter("grid", grid)
	_quad(base, at, size, look, turn)
	_boards.append([look, (base * at).z])


func _reel(base: Transform3D, at: Vector3, r: float) -> void:
	var kept := _tools
	_tools = {}
	var none := Transform3D.IDENTITY
	_tube(none, Vector3.ZERO, r * 0.72, 0.03, _tape, Vector3(PI / 2, 0, 0))
	_tube(none, Vector3(0, 0, 0.022), r * 0.34, 0.02, _chrome, Vector3(PI / 2, 0, 0))
	var rim := TorusMesh.new()
	rim.inner_radius = r * 0.86
	rim.outer_radius = r
	rim.rings = 24
	rim.ring_segments = 6
	for z: float in [-0.022, 0.022]:
		_add(rim, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, z)), _chrome)
	for i in 3:
		_box(none, Vector3(0, 0, 0.024), Vector3(r * 1.9, r * 0.13, 0.006), _chrome, Vector3(0, 0, i * PI / 3))
	var wheel := Node3D.new()
	wheel.transform = base * Transform3D(Basis(), at)
	for look: Material in _tools:
		var part := MeshInstance3D.new()
		part.mesh = (_tools[look] as SurfaceTool).commit()
		part.material_override = look
		wheel.add_child(part)
	_tools = kept
	# The wheel turns inside a holder, so the holder can face any way.
	var holder := Node3D.new()
	holder.transform = wheel.transform
	wheel.transform = Transform3D.IDENTITY
	holder.add_child(wheel)
	add_child(holder)
	_reels.append([wheel, _rng.randf_range(2.5, 6.0) * (1.0 if _rng.randf() < 0.8 else -1.0)])


func _shell() -> void:
	var none := Transform3D.IDENTITY
	var middle := (NEAR_END + FAR_END) * 0.5
	var long := NEAR_END - FAR_END
	var tiles := _surface("lino_floor", 0.8, Color(0.5, 0.5, 0.5))
	tiles.roughness_texture = null
	tiles.roughness = 0.22
	tiles.metallic_specular = 0.7
	var concrete := _surface("concrete_wall", 0.5, Color(0.5, 0.5, 0.5))
	_box(none, Vector3(0, 0.004, middle), Vector3(WIDE, 0.02, long), tiles)
	_box(none, Vector3(0, TALL, middle), Vector3(WIDE, 0.04, long), concrete)
	_box(none, Vector3(0, TALL * 0.5, FAR_END + 0.02), Vector3(WIDE, TALL, 0.04), concrete)
	for side: float in [-1.0, 1.0]:
		_box(none, Vector3(side * (WIDE * 0.5 - 0.02), TALL * 0.5, middle), Vector3(0.04, TALL, long), concrete)
		_box(none, Vector3(side * 1.9, 2.88, middle), Vector3(0.45, 0.07, long), _dark)
		for q in 5:
			_tube(none, Vector3(side * 1.9 - 0.16 + q * 0.08, 2.95 + 0.01 * (q % 2), middle), 0.025, long, _dark, Vector3(PI / 2, 0, 0), 8)


## One cabinet. kind 0: tape reels, 1: boards of lights, 2: a screen.
func _machine(at: Vector3, turn: float, kind: int) -> void:
	var here := Transform3D(Basis(Vector3.UP, turn), at)
	var skin := _cream if _rng.randf() < 0.55 else _blue
	_box(here, Vector3(0, 1.06, -0.36), Vector3(0.92, 2.12, 0.7), skin)
	_box(here, Vector3(0, 0.05, -0.33), Vector3(0.94, 0.1, 0.7), _dark)
	_box(here, Vector3(0, 2.0, 0.0), Vector3(0.88, 0.14, 0.02), _dark)
	_box(here, Vector3(0, 1.42, -0.005), Vector3(0.84, 0.98, 0.02), _dark)
	match kind:
		0:
			for x: float in [-0.2, 0.2]:
				_reel(here, Vector3(x, 1.62, 0.04), 0.19)
				_tube(here, Vector3(x * 0.42, 1.36, 0.03), 0.02, 0.05, _chrome, Vector3(PI / 2, 0, 0), 10)
			_box(here, Vector3(0, 1.2, 0.03), Vector3(0.16, 0.13, 0.06), _chrome)
			_board(here, Vector3(0, 0.96, 0.02), Vector2(0.7, 0.09), Vector2(18, 2))
		1:
			_board(here, Vector3(0, 1.62, 0.008), Vector2(0.76, 0.46), Vector2(20, 11))
			_board(here, Vector3(0, 1.17, 0.008), Vector2(0.76, 0.28), Vector2(16, 5))
			for i in 9:
				_box(here, Vector3(-0.34 + i * 0.085, 0.99, 0.02), Vector3(0.03, 0.05, 0.03), _chrome)
		2:
			_screen(here, Vector3(0, 1.55, 0.02), Vector2(0.62, 0.5))
			_board(here, Vector3(0, 1.13, 0.01), Vector2(0.7, 0.16), Vector2(18, 3))
	_box(here, Vector3(0, 0.5, -0.004), Vector3(0.8, 0.72, 0.014), skin)
	for i in 6:
		_box(here, Vector3(0, 0.24 + i * 0.05, 0.006), Vector3(0.66, 0.014, 0.01), _dark)


## The big machine at the end of the room, with the eye.
func _brain() -> void:
	var here := Transform3D(Basis(), Vector3(0, 0, 0.14))
	_box(here, Vector3(0, 1.4, -6.6), Vector3(3.7, 2.8, 0.8), _blue)
	_box(here, Vector3(0, 1.75, -6.18), Vector3(3.5, 1.8, 0.05), _dark)
	_box(here, Vector3(0, 0.72, -5.85), Vector3(3.3, 0.1, 0.8), _cream, Vector3(0.16, 0, 0))
	_box(here, Vector3(0, 0.35, -5.95), Vector3(3.2, 0.7, 0.5), _blue)
	for side: float in [-1.0, 1.0]:
		_screen(here, Vector3(side * 1.22, 2.2, -6.12), Vector2(0.78, 0.6))
		_screen(here, Vector3(side * 1.22, 1.42, -6.12), Vector2(0.78, 0.6))
		_board(here, Vector3(side * 0.62, 1.8, -6.14), Vector2(0.2, 1.3), Vector2(4, 24))
	_board(here, Vector3(0, 0.8, -5.82), Vector2(3.0, 0.5), Vector2(46, 8), Vector3(-PI / 2 + 0.16, 0, 0))
	_tube(here, Vector3(0, 1.86, -6.12), 0.4, 0.1, _chrome, Vector3(PI / 2, 0, 0), 40)
	_tube(here, Vector3(0, 1.86, -6.08), 0.355, 0.1, _dark, Vector3(PI / 2, 0, 0), 40)
	_eye.position = EYE
	add_child(_eye)
	var glass := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.27
	ball.height = 0.54
	glass.mesh = ball
	glass.material_override = _paint(Color(0.012, 0.0, 0.0), 0.04, 0.4)
	_eye.add_child(glass)
	_iris.shader = IRIS
	var iris := _quad(Transform3D.IDENTITY, Vector3(0, 0, 0.28), Vector2(0.62, 0.62), _iris)
	iris.reparent(_eye, false)
	_eye_light.position = Vector3(0, 0, 0.5)
	_eye_light.light_color = Color(1, 0.05, 0.025)
	_eye_light.omni_range = 11.0
	_eye_light.light_volumetric_fog_energy = 1.8
	_eye_light.shadow_enabled = true
	_eye.add_child(_eye_light)


## Cables across the floor, old printouts, a chair somebody knocked over.
func _mess() -> void:
	var none := Transform3D.IDENTITY
	for i in 7:
		var at := Vector3(_rng.randf_range(-1.2, 1.2), 0.026, 5.0)
		var way := _rng.randf_range(-0.2, 0.2)
		for q in 34:
			var next := at + Vector3(sin(way) * 0.3, 0, -0.3)
			way += _rng.randf_range(-0.28, 0.28) - at.x * 0.05
			_tube(none, (at + next) * 0.5, 0.014, 0.42, _dark, Vector3(-PI / 2, atan2(at.x - next.x, at.z - next.z), 0), 6)
			at = next
	for i in 34:
		_box(none, Vector3(_rng.randf_range(-1.8, 1.8), 0.018 + i * 0.0003, _rng.randf_range(-5.0, 4.5)), Vector3(0.21, 0.002, 0.29), _paper, Vector3(0, _rng.randf() * TAU, 0))
	var chair := MeshInstance3D.new()
	chair.mesh = preload("res://assets/models/prop_chair.obj")
	chair.position = Vector3(1.15, 0.24, -2.1)
	chair.rotation = Vector3(0, 0.7, PI / 2)
	add_child(chair)


func _lighting() -> void:
	for i in 5:
		var glow := OmniLight3D.new()
		glow.position = Vector3(0, 1.7, 4.6 - i * 2.2)
		glow.light_color = Color(1, 0.1, 0.06)
		glow.omni_range = 5.0
		glow.light_volumetric_fog_energy = 0.5
		add_child(glow)
		_glows.append([glow, glow.position.z])
	_lamp.position = Vector3(0.4, 3.0, 1.5)
	_lamp.rotation.x = -PI / 2
	_lamp.spot_angle = 52.0
	_lamp.spot_range = 5.0
	_lamp.light_color = Color(0.55, 0.75, 1)
	_lamp.light_volumetric_fog_energy = 1.4
	add_child(_lamp)
	for i in 3:
		var cold := SpotLight3D.new()
		cold.position = Vector3(0, 3.05, 3.4 - i * 3.6)
		cold.rotation.x = -PI / 2
		cold.spot_angle = 68.0
		cold.spot_range = 4.6
		cold.light_color = Color(0.5, 0.72, 1)
		cold.light_energy = 0.55
		add_child(cold)
	for at: Vector3 in [Vector3(-1.75, 2.75, 0.9), Vector3(1.8, 2.8, -1.7), Vector3(-1.9, 1.9, -3.6)]:
		var spray := GPUParticles3D.new()
		spray.amount = 70
		spray.lifetime = 1.0
		spray.one_shot = true
		spray.explosiveness = 0.82
		spray.emitting = false
		spray.position = at
		var fly := ParticleProcessMaterial.new()
		fly.direction = Vector3(-signf(at.x) * 0.6, -0.1, 0.1)
		fly.spread = 55.0
		fly.initial_velocity_min = 0.8
		fly.initial_velocity_max = 3.6
		fly.gravity = Vector3(0, -7, 0)
		fly.particle_flag_align_y = true
		spray.process_material = fly
		var streak := BoxMesh.new()
		streak.size = Vector3(0.006, 0.055, 0.006)
		var hot := _paint(Color(1, 0.62, 0.25), 1.0)
		hot.emission_enabled = true
		hot.emission = Color(1, 0.62, 0.25)
		hot.emission_energy_multiplier = 9.0
		streak.material = hot
		spray.draw_pass_1 = streak
		add_child(spray)
		var flash := OmniLight3D.new()
		flash.light_color = Color(1, 0.75, 0.5)
		flash.light_energy = 0.0
		flash.omni_range = 4.5
		flash.position = at + Vector3(-signf(at.x) * 0.25, -0.1, 0)
		add_child(flash)
		_sparks.append([spray, flash, _rng.randf_range(0.1, 1.0)])
