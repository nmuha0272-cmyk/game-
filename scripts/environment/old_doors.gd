class_name OldDoors
extends Node3D
## Two locked iron doors with a row of dirty glass blocks above them, and an orange light behind the
## glass. The glass starts higher than a person can reach. Now and then somebody walks past behind it,
## so they must be very tall. (Behind this wall is only the office. There are no doors on that side.)
##
## Stands against a wall and faces +Z. Every computer does this by itself: it's only for looks.

const WIDE := 2.70
const SPOTS: Array[float] = [-0.67, 0.67]  # the middle of each door
const DOOR := Vector2(0.96, 2.04)
const GLASS := Vector2(2.55, 0.90)
const GLASS_Y := 2.21
const GRIME := preload("res://assets/textures/grime_noise.png")
const POUND := preload("res://assets/audio/door_pound.wav")
const BREATH := preload("res://assets/audio/monster_breath.wav")

@export var first_number := 105
@export var signs: Array[String] = ["STAFF ONLY", "KEEP LOCKED"]
## A note on the second door. With one, somebody knocks on it from inside when you stand close.
@export_multiline var note := ""

var _kit := ShapeKit.new()
var _paint := ShaderMaterial.new()
var _frame := ShaderMaterial.new()
var _glass := ShaderMaterial.new()
var _iron := ShapeKit.surface("rusty_metal", 1.6, Color(0.34, 0.31, 0.29))
var _steel := ShapeKit.paint(Color(0.20, 0.195, 0.185), 0.42, 0.8)
var _black := ShapeKit.paint(Color(0.012, 0.011, 0.010), 0.9)
var _leaf := Node3D.new()  # the second door: it shakes
var _light := OmniLight3D.new()
var _sound := AudioStreamPlayer3D.new()
var _rng := RandomNumberGenerator.new()
var _clock := 0.0
var _wait := 1.0  # until somebody walks past
var _walk := -1.0  # how far they are, 0 to 1
var _way := 1.0
var _close := 0.0
var _knock := -1.0  # seconds since the knocking started
var _knocks := 0
var _shake := 0.0


func _ready() -> void:
	_rng.seed = first_number
	_clock = first_number * 1.7
	_paint.shader = preload("res://assets/shaders/old_paint.gdshader")
	_paint.set_shader_parameter("grime", GRIME)
	_frame.shader = _paint.shader
	_frame.set_shader_parameter("grime", GRIME)
	_frame.set_shader_parameter("paint", Color(0.27, 0.28, 0.275))
	for look: ShaderMaterial in [_paint, _frame]:
		look.set_shader_parameter("floor_y", global_position.y)
	_surround()
	_window()
	_door(SPOTS[0])
	_kit.finish(self)
	add_child(_leaf)
	_leaf.position = Vector3(SPOTS[1] - DOOR.x / 2.0, 0, 0.05)  # turns on its hinges
	_door(SPOTS[1] - _leaf.position.x, -0.05)
	_kit.finish(_leaf)
	for i in 2:
		_plates(i)
	_kit.solid(self, Vector3(0, 1.1, 0.02), Vector3(WIDE, 2.2, 0.14))
	_light.light_color = Color(1.0, 0.45, 0.13)
	_light.omni_range = 3.4
	_light.position = Vector3(0.25, 2.55, 0.42)
	_light.distance_fade_enabled = true
	_light.distance_fade_begin = 20.0
	add_child(_light)
	_sound.unit_size = 2.5
	_sound.max_distance = 16.0
	add_child(_sound)
	for child: Node in get_children() + _leaf.get_children():
		if child is GeometryInstance3D:
			(child as GeometryInstance3D).visibility_range_end = 34.0
	_shine(1.0)


## The iron frame in the wall, with pillars between.
func _surround() -> void:
	for x: float in [-WIDE / 2.0 + 0.095, 0.0, WIDE / 2.0 - 0.095]:
		var wide := 0.36 if x == 0.0 else 0.19
		_kit.box(Vector3(x, 1.08, 0.045), Vector3(wide, 2.16, 0.15), _frame)
	_kit.box(Vector3(0, 1.08, 0.012), Vector3(WIDE, 2.14, 0.02), _black)  # what you see in the gaps
	_kit.box(Vector3(0, 2.135, 0.05), Vector3(WIDE, 0.13, 0.17), _frame)
	_kit.box(Vector3(0, GLASS_Y + GLASS.y + 0.02, 0.05), Vector3(WIDE, 0.05, 0.15), _frame)
	for x: float in [-WIDE / 2.0 + 0.035, 0.0, WIDE / 2.0 - 0.035]:
		_kit.box(Vector3(x, GLASS_Y + GLASS.y / 2.0, 0.05), Vector3(0.15 if x == 0.0 else 0.07, GLASS.y, 0.13), _frame)
	for i in 14:  # rivets
		_kit.ball(Vector3(-WIDE / 2.0 + 0.10 + i * (WIDE - 0.2) / 13.0, 2.135, 0.137), 0.012, _iron)


func _window() -> void:
	_glass.shader = preload("res://assets/shaders/glass_blocks.gdshader")
	_glass.set_shader_parameter("grime", GRIME)
	_glass.set_shader_parameter("size", GLASS)
	_glass.set_shader_parameter("seed", float(first_number % 17))
	var flat := QuadMesh.new()
	flat.size = GLASS
	var pane := MeshInstance3D.new()
	pane.mesh = flat
	pane.material_override = _glass
	pane.position = Vector3(0, GLASS_Y + GLASS.y / 2.0, 0.055)
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pane)


func _door(x: float, z := 0.0) -> void:
	_kit.at(x, 0, z)
	var h := DOOR.y
	_kit.box(Vector3(0, h / 2.0 + 0.012, 0.045), Vector3(DOOR.x, h, 0.05), _paint)
	# a raised edge all round, and one across
	for s: float in [-1.0, 1.0]:
		_kit.box(Vector3(s * (DOOR.x / 2.0 - 0.055), h / 2.0, 0.074), Vector3(0.09, h - 0.03, 0.012), _paint)
	for y: float in [0.065, 0.92, h - 0.055]:
		_kit.box(Vector3(0, y, 0.074), Vector3(DOOR.x - 0.02, 0.09, 0.012), _paint)
	for s: float in [-1.0, 1.0]:
		for i in 9:
			_kit.ball(Vector3(s * (DOOR.x / 2.0 - 0.055), 0.12 + i * 0.225, 0.080), 0.009, _iron)
	_kit.box(Vector3(0, 0.23, 0.083), Vector3(DOOR.x - 0.10, 0.24, 0.006), _iron)  # kick plate
	# a hatch to look in, shut and bolted from this side
	_kit.box(Vector3(0, 1.30, 0.078), Vector3(0.34, 0.17, 0.016), _iron)
	_kit.box(Vector3(0, 1.30, 0.088), Vector3(0.27, 0.105, 0.012), _paint)
	_kit.bar(Vector3(-0.10, 1.215, 0.096), Vector3(0.13, 1.215, 0.096), 0.008, _steel, 6)
	# the handle, the lock and a big bolt
	_kit.box(Vector3(0.375, 1.02, 0.083), Vector3(0.065, 0.24, 0.010), _steel)
	_kit.bar(Vector3(0.375, 1.07, 0.085), Vector3(0.375, 1.07, 0.135), 0.011, _steel)
	_kit.bar(Vector3(0.375, 1.07, 0.135), Vector3(0.255, 1.065, 0.135), 0.011, _steel)
	_kit.box(Vector3(0.375, 0.965, 0.089), Vector3(0.012, 0.028, 0.002), _black)
	_kit.bar(Vector3(0.22, 1.60, 0.098), Vector3(0.53, 1.60, 0.098), 0.014, _iron)
	for bx: float in [0.27, 0.41]:
		_kit.box(Vector3(bx, 1.60, 0.088), Vector3(0.03, 0.06, 0.035), _iron)
	for y: float in [0.30, 1.05, 1.80]:  # hinges
		_kit.tube(Vector3(-DOOR.x / 2.0 - 0.005, y, 0.08), 0.017, 0.13, _steel)
	_kit.here = Transform3D.IDENTITY


## The number, a little sign, and the note.
func _plates(i: int) -> void:
	var on: Node3D = _leaf if i == 1 else self
	var shift := Vector3(SPOTS[i], 0, 0) - on.position * (1.0 if i == 1 else 0.0)
	var enamel := ShapeKit.paint(Color(0.46, 0.44, 0.37), 0.35)
	var kit := ShapeKit.new()
	kit.box(shift + Vector3(-0.02, 1.80, 0.082), Vector3(0.19, 0.115, 0.005), _black)
	kit.box(shift + Vector3(-0.02, 1.80, 0.084), Vector3(0.175, 0.10, 0.005), enamel)
	_text(on, str(first_number + i), shift + Vector3(-0.02, 1.80, 0.088), 0.0019, Color(0.05, 0.05, 0.05))
	var tilt := _rng.randf_range(-0.05, 0.05)
	kit.box(shift + Vector3(-0.02, 1.52, 0.082), Vector3(0.36, 0.115, 0.004), enamel, Vector3(0, 0, tilt))
	kit.box(shift + Vector3(-0.02, 1.565, 0.0845), Vector3(0.36, 0.018, 0.002), ShapeKit.paint(Color(0.30, 0.035, 0.025), 0.5), Vector3(0, 0, tilt))
	_text(on, signs[i % signs.size()], shift + Vector3(-0.02, 1.507, 0.086), 0.00105, Color(0.06, 0.05, 0.05), tilt)
	if note and i == 1:
		kit.box(shift + Vector3(-0.09, 1.08, 0.084), Vector3(0.25, 0.23, 0.001), ShapeKit.paint(Color(0.56, 0.52, 0.40), 0.95), Vector3(0, 0, 0.06))
		kit.box(shift + Vector3(-0.09, 1.19, 0.086), Vector3(0.09, 0.03, 0.001), ShapeKit.paint(Color(0.42, 0.36, 0.20, 1.0), 0.4), Vector3(0, 0, -0.1))
		_text(on, note, shift + Vector3(-0.09, 1.075, 0.087), 0.00072, Color(0.16, 0.02, 0.015), 0.06)
	kit.finish(on)


func _text(on: Node3D, words: String, at: Vector3, size: float, color: Color, tilt := 0.0) -> void:
	var label := Label3D.new()
	label.text = words
	label.font = preload("res://assets/fonts/Oswald-Regular.woff2")
	label.font_size = 48
	label.pixel_size = size
	label.outline_size = 0
	label.shaded = true
	label.double_sided = false
	label.modulate = color
	label.position = at
	label.rotation.z = tilt
	on.add_child(label)


# ------------------------------------------------------------ behind the glass

func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var eye := to_local(camera.global_position)
	if eye.length() > 18.0:
		return
	_clock += delta
	# an old lamp: mostly steady, sometimes it dips
	var flame := 0.92 + 0.05 * sin(_clock * 9.0) + 0.03 * sin(_clock * 23.0)
	if fmod(_clock, 11.3) < 0.35:
		flame *= 0.45 + 0.4 * absf(sin(_clock * 31.0))
	if _knock >= 0.0:
		flame *= _knocking(delta)
	elif _walk >= 0.0:
		_walking(delta)
	else:
		_waiting(delta, eye)
	_shine(flame)
	_shake = move_toward(_shake, 0.0, delta * 4.0)
	_leaf.rotation.y = -0.012 * _shake * absf(sin(_clock * 60.0))


func _shine(flame: float) -> void:
	_glass.set_shader_parameter("glow", flame)
	_light.light_energy = 0.85 * flame


func _waiting(delta: float, eye: Vector3) -> void:
	if eye.z < 0.0 or eye.y < 0.0:
		return  # in the office, or downstairs
	if note and _knocks == 0:
		_close = _close + delta if Vector2(eye.x - SPOTS[1], eye.z).length() < 1.7 else 0.0
		if _close > 0.8:
			_knock = 0.0
			return
	if eye.length() < 6.5:
		_wait -= delta
		if _wait <= 0.0:
			_walk = 0.0
			_way = 1.0 if _rng.randf() < 0.5 else -1.0
			_wait = _rng.randf_range(35.0, 80.0)


## Slowly past, dragging one leg.
func _walking(delta: float) -> void:
	_walk += delta * (0.13 + 0.09 * sin(_walk * 40.0))
	_glass.set_shader_parameter("who", _way * lerpf(-1.75, 1.75, _walk))
	_glass.set_shader_parameter("bob", 0.035 * sin(_walk * 40.0))
	_glass.set_shader_parameter("there", 1.0)
	if _walk > 0.35 and not _sound.playing and _knocks < 3:
		_say(BREATH, -14.0, 0.7)
	if _walk >= 1.0:
		_walk = -1.0
		_glass.set_shader_parameter("there", 0.0)


## Three knocks. It stands right behind the door. Then the light goes out, and it's gone.
func _knocking(delta: float) -> float:
	_knock += delta
	_glass.set_shader_parameter("who", SPOTS[1])
	_glass.set_shader_parameter("bob", 0.0)
	_glass.set_shader_parameter("there", smoothstep(0.0, 0.5, _knock) if _knock < 4.0 else 0.0)
	if _knocks < 3 and _knock > 0.9 + _knocks * 0.75:
		_knocks += 1
		_shake = 1.0
		_say(POUND, -5.0, 1.15 - _knocks * 0.08)
	if _knock > 5.6:
		_knock = -1.0
		_wait = 40.0
	return 0.0 if _knock > 3.7 and _knock < 5.2 else 1.0


func _say(what: AudioStream, loud: float, pitch: float) -> void:
	_sound.stream = what
	_sound.volume_db = loud
	_sound.pitch_scale = pitch
	_sound.position = Vector3(SPOTS[1], 1.4, 0.1)
	_sound.play()
