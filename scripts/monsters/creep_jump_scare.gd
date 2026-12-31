class_name CreepJumpScare
extends CanvasLayer
## The Creep's jump scare, only on the caught player's screen:
##   1. Everything goes black. A neck cracks. He has no eyes: only wet teeth catch a little light.
##   2. A wet breath... the teeth tip sideways...
##   3. SLAM: the light snaps on and it's screaming in your face.
##   4. It bites down: claw marks, blood on the glass, black.
##
## It happens in its own little dark world (a SubViewport), so walls can never
## be in the way and the player's camera isn't touched. Add one to the tree and
## it plays, then deletes itself. The trailer moves `time` by hand instead
## (set `by_hand`).

## When each part starts, in seconds. Two flashes only, far apart: fast
## flickering can make people with photosensitive epilepsy ill.
const TEETH := 0.15
const TILT := 0.55
const SLAM := 0.95
const BITE := 2.05
const BLACK := 2.25
const END := 3.5

const ATTACK := preload("res://assets/audio/creep_attack.wav")
const CRACK := preload("res://assets/audio/neck_crack.wav")
const BREATH := preload("res://assets/audio/monster_breath.wav")
const POUND := preload("res://assets/audio/door_pound.wav")
const SPLATS: Array[Texture2D] = [
	preload("res://assets/textures/decals/blood_splat_a.png"),
	preload("res://assets/textures/decals/blood_splat_b.png"),
	preload("res://assets/textures/decals/blood_drip.png"),
]

var time := 0.0
var by_hand := false

var _beast: CreepRig
var _camera: Camera3D
var _key: SpotLight3D
var _under: OmniLight3D
var _view: TextureRect
var _flash: ColorRect
var _black: ColorRect
var _done := {}


func _ready() -> void:
	layer = 40
	var stage := SubViewport.new()
	stage.own_world_3d = true
	stage.size = get_viewport().get_visible_rect().size
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(stage)

	# On the camera, not in a WorldEnvironment: the graphics settings turn
	# fog on in those, and this has to be pitch black.
	var dark := Environment.new()
	dark.background_mode = Environment.BG_COLOR
	dark.background_color = Color.BLACK
	dark.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	dark.ambient_light_color = Color.BLACK
	dark.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	dark.glow_enabled = true  # the wet shine
	dark.glow_intensity = 0.35
	dark.glow_bloom = 0.0
	dark.glow_hdr_threshold = 1.3

	_camera = Camera3D.new()
	_camera.environment = dark
	_camera.near = 0.02
	stage.add_child(_camera)
	_camera.make_current()
	_beast = CreepRig.new()  # the model faces +Z: straight at the camera
	stage.add_child(_beast)
	_beast.play("Idle1", 0.5, 0.0)

	# Your torch, from just beside your head, and a red bounce from below.
	_key = SpotLight3D.new()
	_key.position = Vector3(0.3, 0.26, 0.2)
	_key.light_color = Color(1.0, 0.94, 0.85)
	_key.spot_angle = 50.0
	_key.spot_range = 6.0
	_key.shadow_enabled = true
	stage.add_child(_key)
	_under = OmniLight3D.new()
	_under.position = Vector3(0.0, -0.55, 0.05)
	_under.light_color = Color(1.0, 0.25, 0.15)
	_under.omni_range = 3.0
	stage.add_child(_under)

	_view = TextureRect.new()
	_view.texture = stage.get_texture()
	_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fill(_view)
	_flash = ColorRect.new()
	_flash.color = Color(0.8, 0.0, 0.0, 0.0)
	_fill(_flash)
	_black = ColorRect.new()
	_black.color = Color.BLACK
	_fill(_black)
	_pose(0.0)


func _process(delta: float) -> void:
	if by_hand:
		return
	time += delta
	step(delta)
	if time >= END:
		queue_free()


## Shows the moment `time`.
func step(delta: float) -> void:
	if _once("crack", 0.0):
		_sound(CRACK, 4.0, 0.7)
	if _once("breath", TEETH):
		_sound(BREATH, 8.0, 0.65)
	if _once("tilt", TILT):
		_sound(CRACK, 8.0, 0.9)
	if _once("slam", SLAM):
		_sound(ATTACK, 9.0, 1.0)
		_beast.play("Roar", 1.6, 0.0, 1.25)
		_flash.color = Color(1.0, 0.9, 0.85, 0.35)
	if _once("hold", SLAM + 0.18):
		_beast.play("Roar", 0.22)  # mouth as wide as it goes: hold the scream
	if _once("bite", BITE):
		_sound(POUND, 9.0, 0.6)
		_sound(CRACK, 8.0, 0.55)
		SoundPack.play(self, SoundPack.pick(["bite"]), 6.0, 0.85)
		SoundPack.play(self, SoundPack.pick(["wet_3", "wet_4"]), 5.0, 0.9)
		# In the dark afterwards, you hear it eat (this outlives the picture).
		SoundPack.play(get_parent(), SoundPack.pick(["wet_long"]), 2.0, 0.9)
		_beast.play("Roar", 1.0)
		_flash.color = Color(0.75, 0.0, 0.0, 0.8)
		_claws()
		_blood()
	_flash.color.a = maxf(_flash.color.a - delta * 3.0, 0.0)
	_pose(delta)


func _pose(_delta: float) -> void:
	var slammed := time >= SLAM
	var since := maxf(time - SLAM, 0.0)
	# Before: far off and black, only its wet teeth. It creeps a little closer.
	var tilt := 0.0
	var at := Vector3(0.0, 0.1, lerpf(-1.9, -1.35, clampf(time / SLAM, 0.0, 1.0)))
	var shake := Vector3.ZERO
	if not slammed:
		tilt = -28.0 * smoothstep(TILT, TILT + 0.07, time)
	else:
		# After: it covers the distance in a tenth of a second, then keeps
		# pushing in until it has you.
		var rush := 1.0 - pow(1.0 - clampf(since / 0.1, 0.0, 1.0), 3.0)
		var push := clampf((time - SLAM) / (BITE - SLAM), 0.0, 1.0)
		var bite := clampf((time - BITE) / 0.16, 0.0, 1.0)
		at = Vector3(0.04, lerpf(0.05, -0.01, push), lerpf(-1.35, lerpf(-0.9, -0.76, push), rush) + 0.16 * bite)
		tilt = lerpf(-28.0, 7.0 * sin(since * 13.0), rush)
		var strength := 0.012 + 0.04 * exp(-since * 5.0) + 0.035 * bite
		shake = Vector3(randf_range(-1, 1), randf_range(-1, 1), 0.0) * strength
	_beast.rotation_degrees.z = tilt
	# Keep its head in front of you, whatever the animation does.
	_beast.position = at - _beast.transform.basis * _beast.head_position() + shake
	_camera.fov = 58.0 + 26.0 * exp(-since * 7.0) if slammed else 58.0
	_camera.rotation.z = randf_range(-0.03, 0.03) * exp(-since * 2.0) if slammed else 0.0
	_key.light_energy = 3.2 if slammed else 0.0
	_under.light_energy = 0.7 if slammed else 0.16 * smoothstep(TEETH, TEETH + 0.3, time)
	_black.color.a = 1.0 - smoothstep(TEETH, TEETH + 0.25, time) if time < BLACK else 1.0


## True the first time `time` has passed `when`.
func _once(what: String, when: float) -> bool:
	if time < when or what in _done:
		return false
	_done[what] = true
	return true


func _sound(stream: AudioStream, volume_db: float, pitch: float) -> void:
	var sound := AudioStreamPlayer.new()
	sound.stream = stream
	sound.volume_db = volume_db
	sound.pitch_scale = pitch
	add_child(sound)
	sound.play()


func _fill(control: Control) -> void:
	control.set_anchors_preset(Control.PRESET_FULL_RECT)
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(control)


## Four torn claw marks across the screen: thin, thick, thin, never straight.
func _claws() -> void:
	var size := get_viewport().get_visible_rect().size
	for k in 4:
		var top := PackedVector2Array()
		var bottom := PackedVector2Array()
		var from := Vector2(size.x * (0.2 + k * 0.17), -20.0)
		var to := Vector2(size.x * (0.02 + k * 0.19), size.y * randf_range(0.85, 1.05))
		for i in 25:
			var along := i / 24.0
			var middle := from.lerp(to, along) + Vector2(sin(along * 3.0) * size.x * 0.03, 0.0)
			var wide := size.y * 0.022 * sin(along * PI) * randf_range(0.6, 1.25)
			top.append(middle - Vector2(wide, 0.0))
			bottom.insert(0, middle + Vector2(wide, 0.0))
		var shape := top + bottom
		for look in [[1.7, Color(0.3, 0.0, 0.0, 0.75)], [1.0, Color(0.04, 0.0, 0.0, 1.0)]]:
			var mark := Polygon2D.new()
			var points := PackedVector2Array()
			for i in shape.size():
				var other := shape[shape.size() - 1 - i]
				var middle := (shape[i] + other) * 0.5
				points.append(middle + (shape[i] - middle) * float(look[0]))
			mark.polygon = points
			mark.color = look[1]
			add_child(mark)
	move_child(_black, -1)


## Blood hits the glass.
func _blood() -> void:
	var size := get_viewport().get_visible_rect().size
	for i in 7:
		var splat := TextureRect.new()
		splat.texture = SPLATS[i % SPLATS.size()]
		splat.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		splat.mouse_filter = Control.MOUSE_FILTER_IGNORE
		splat.modulate = Color(0.8, 0.5, 0.5, 0.95)
		splat.size = Vector2.ONE * size.y * randf_range(0.35, 0.8)
		splat.position = Vector2(randf_range(-0.1, 0.9) * size.x, randf_range(-0.2, 0.8) * size.y) - splat.size * 0.25
		add_child(splat)
	move_child(_black, -1)
