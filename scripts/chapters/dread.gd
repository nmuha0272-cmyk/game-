class_name DreadDirector
extends Node
## Makes the game scarier. Runs on every player's own computer (each person gets
## their own scares) and does three things:
##  1. A HEARTBEAT that speeds up and gets louder the closer a monster is, with
##     a red pulse at the edges of the screen.
##  2. Now and then, a quiet scare: four knocks, something breathing right behind
##     you, lights dying around you, a far-off crash, or a tall dark shape standing
##     at the edge of your light that is gone when you look straight at it.
##  3. Nothing happens while the team is in a cutscene, downed, or in a menu.
## Turn the scares down or off in code with `scare_level` (0 = off, 1 = normal,
## 2 = more often).

@export var scare_level := 1.0

const KNOCK := preload("res://assets/audio/door_pound.wav")
const BREATH := preload("res://assets/audio/monster_breath.wav")
const SKITTER := preload("res://assets/audio/skitter.wav")
const CREAK := preload("res://assets/audio/metal_creak.wav")
const CLANK := preload("res://assets/audio/distant_clank.wav")
const FAR_ROAR := preload("res://assets/audio/creep_roar_far.wav")
const STINGER := preload("res://assets/audio/stinger.wav")
## How close (meters) a monster has to be before you hear your heart.
const HEART_RANGE := 22.0

var _player: Player
var _heart: AudioStreamPlayer
var _vignette: ColorRect
var _vig_mat: ShaderMaterial
var _beat_timer := 0.0
var _next_event := 30.0
var _fear := 0.0  # 0..1, smoothed
var _pulse := 0.0  # how red the screen edges are right now
var _figure: Node3D
var _busy := false  # is a cutscene playing? (looked up a few times a second)
var _busy_check := 0.0
var _figure_age := 0.0
var _phone_buzzes := 0


func _ready() -> void:
	_next_event = randf_range(25.0, 45.0)
	_build_heart()
	_build_vignette()


func _process(delta: float) -> void:
	if not is_instance_valid(_player):
		_player = _find_me()
		return
	_busy_check -= delta
	if _busy_check <= 0.0:
		_busy_check = 0.5
		_busy = SZCutsceneGuard.busy(get_tree())
	var live := _can_scare()
	_update_fear(delta, live)
	_update_heartbeat(delta)
	_update_figure(delta)
	if not live or scare_level <= 0.0:
		return
	_next_event -= delta * scare_level
	if _next_event <= 0.0:
		_next_event = randf_range(28.0, 55.0)
		_random_scare()


func _find_me() -> Player:
	for p: Node in get_tree().get_nodes_in_group("players"):
		if p is Player and p.is_multiplayer_authority():
			return p
	return null


func _can_scare() -> bool:
	if _player == null or GameState.menu_open or not _player.movement_enabled:
		return false
	if _player.downed.is_downed or _player.downed.is_out or _busy:
		return false
	return true


# ------------------------------------------------------------------ fear

func _update_fear(delta: float, live: bool) -> void:
	var target := 0.0
	if live:
		for m: Node in get_tree().get_nodes_in_group("monsters"):
			# Your heart doesn't warn you when he is sneaking up on you.
			if m is Monster and (m as Monster).state == Monster.State.STALK:
				continue
			if m is Node3D and m.visible:
				var d := (m as Node3D).global_position.distance_to(_player.global_position)
				target = maxf(target, 1.0 - clampf(d / HEART_RANGE, 0.0, 1.0))
	_fear = move_toward(_fear, target, delta * (0.6 if target > _fear else 0.25))


# ------------------------------------------------------------------ heartbeat

func _build_heart() -> void:
	_heart = AudioStreamPlayer.new()
	_heart.stream = _make_thump()
	_heart.volume_db = -80.0
	add_child(_heart)


## One "lub": a short low tone that drops in pitch.
func _make_thump() -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 0.32)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / rate
		var env := exp(-t * 14.0)
		var f := 62.0 + 70.0 * exp(-t * 30.0)
		var v := sin(TAU * f * t) * env
		# a second, softer thump right after (lub-DUB)
		var t2 := t - 0.16
		if t2 > 0.0:
			v += sin(TAU * (54.0 + 50.0 * exp(-t2 * 30.0)) * t2) * exp(-t2 * 16.0) * 0.7
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 30000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav


func _update_heartbeat(delta: float) -> void:
	if _fear < 0.05:
		_pulse = move_toward(_pulse, 0.0, delta * 2.0)
	else:
		_beat_timer -= delta
		if _beat_timer <= 0.0:
			_beat_timer = 60.0 / lerpf(62.0, 150.0, _fear)
			_heart.volume_db = lerpf(-22.0, 2.0, _fear)
			_heart.pitch_scale = lerpf(0.9, 1.15, _fear)
			_heart.play()
			_pulse = lerpf(0.25, 0.9, _fear)
		else:
			_pulse = move_toward(_pulse, 0.12 * _fear, delta * 1.6)
	_vig_mat.set_shader_parameter("strength", _pulse)


func _build_vignette() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 40
	add_child(layer)
	_vignette = ColorRect.new()
	_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = """shader_type canvas_item;
uniform float strength = 0.0;
void fragment() {
	float d = distance(UV, vec2(0.5));
	float edge = smoothstep(0.25, 0.85, d);
	COLOR = vec4(0.55, 0.0, 0.02, edge * strength);
}"""
	_vig_mat = ShaderMaterial.new()
	_vig_mat.shader = shader
	_vignette.material = _vig_mat
	layer.add_child(_vignette)


# ------------------------------------------------------------------ the scares

func _random_scare() -> void:
	var options := ["knocks", "breath", "lights", "crash", "figure", "figure", "skitter", "roar", "roar"]
	if SoundPack.has("moan_1"):
		options.append_array(["moan", "moan"])
	if SoundPack.has("eating_1"):
		options.append("eating")
	if _phone_buzzes < 2 and _player.character == Characters.Id.SON and _player.global_position.y < -4.0 and SoundPack.has("phone"):
		options.append("phone")
	match options.pick_random():
		"knocks": _knocks()
		"breath": _breath()
		"lights": _lights_die()
		"crash": _crash()
		"figure": _show_figure()
		"skitter": _skitter()
		"moan": _sound_at(SoundPack.pick(["moan_1", "moan_2", "groan"]), 15.0, randf_range(60.0, 300.0), 5.0)
		"eating": _eating()
		"phone": _phone()
		"roar": _sound_at(FAR_ROAR, 16.0, randf_range(70.0, 290.0), 8.0)  # it's awake, somewhere


## A sound at a spot around the player (distance meters, angle: 0 = ahead, 180 = behind).
func _sound_at(stream: AudioStream, meters: float, angle_deg: float, volume_db := 0.0) -> void:
	if not is_instance_valid(_player):
		return  # they left while a scare was still going
	var yaw := _player.global_rotation.y + deg_to_rad(angle_deg)
	var at := _player.global_position + Vector3(-sin(yaw), 1.2, -cos(yaw)) * meters
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.volume_db = volume_db
	p.unit_size = 6.0
	p.max_distance = 60.0
	add_child(p)
	p.global_position = at
	p.play()
	p.finished.connect(p.queue_free)


## Four knocks... wait... four knocks (like the pipes in the boiler room log).
func _knocks() -> void:
	var angle := randf_range(100.0, 260.0)
	for set_of_four in 2:
		for i in 4:
			_sound_at(KNOCK, 9.0, angle, -4.0)
			await get_tree().create_timer(0.45).timeout
		await get_tree().create_timer(2.4).timeout


func _breath() -> void:
	_sound_at(SoundPack.pick(["monster_breath"], BREATH) if randf() < 0.5 else BREATH, 1.4, 180.0 + randf_range(-30.0, 30.0), 3.0)


## Around the corner, it has caught something. Ripping... then it eats.
func _eating() -> void:
	var angle := randf_range(70.0, 290.0)
	_sound_at(SoundPack.pick(["rip_1", "rip_2", "rip_3", "rip_4", "rip_5", "rip_6"]), 11.0, angle, 5.0)
	await get_tree().create_timer(1.8).timeout
	_sound_at(SoundPack.pick(["eating_1", "eating_2"]), 11.0, angle, 3.0)


## Eli's phone buzzes in his pocket. There is no signal down here.
func _phone() -> void:
	_phone_buzzes += 1
	SoundPack.play(self, SoundPack.pick(["phone"]), -6.0)
	get_tree().call_group("player_hud", "show_message", "Your phone buzzes in your pocket. There's no signal down here.")


func _skitter() -> void:
	_sound_at(SKITTER, 6.0, randf_range(-150.0, 150.0), 0.0)


func _crash() -> void:
	_sound_at(CLANK, 14.0, randf_range(-180.0, 180.0), 4.0)
	await get_tree().create_timer(1.6).timeout
	if is_instance_valid(_player):
		_sound_at(CREAK, 10.0, randf_range(-180.0, 180.0), 0.0)


## The lights around you die for a moment, then stutter back.
func _lights_die() -> void:
	var lights: Array[Light3D] = []
	for node in get_parent().find_children("*", "Light3D", true, false):
		var l := node as Light3D
		if l.visible and l is OmniLight3D and l.global_position.distance_to(_player.global_position) < 16.0:
			lights.append(l)
	if lights.is_empty():
		return
	_sound_at(STINGER, 4.0, 0.0, -10.0)
	for step in [false, true, false, true, false]:
		for l in lights:
			if is_instance_valid(l):
				l.visible = step
		await get_tree().create_timer(randf_range(0.06, 0.18)).timeout
	await get_tree().create_timer(randf_range(1.5, 3.0)).timeout
	for l in lights:
		if is_instance_valid(l):
			l.visible = true


## A tall dark shape at the edge of your light. Look straight at it and it's gone.
func _show_figure() -> void:
	if _figure != null:
		return
	var cam := _player.get_node_or_null("Head/Camera3D") as Camera3D
	if cam == null:
		return
	var forward := -cam.global_transform.basis.z
	forward.y = 0.0
	forward = forward.normalized().rotated(Vector3.UP, deg_to_rad(randf_range(-35.0, 35.0)))
	var from := cam.global_position
	var to := from + forward * randf_range(8.0, 13.0)
	var space := _player.get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(from, to, 1, [_player.get_rid()])
	if not space.intersect_ray(ray).is_empty():
		return  # a wall in the way: try again next time
	var down := PhysicsRayQueryParameters3D.create(to, to + Vector3.DOWN * 3.0, 1, [_player.get_rid()])
	var floor_hit := space.intersect_ray(down)
	if floor_hit.is_empty():
		return
	_figure = _build_figure()
	add_child(_figure)
	_figure.global_position = floor_hit.position
	# It faces you.
	_figure.look_at(Vector3(from.x, _figure.global_position.y, from.z), Vector3.UP)
	_figure_age = 0.0
	_sound_at(CREAK, 7.0, 0.0, -6.0)


## Thin body, small head tilted to one side, arms down past the knees, dim eyes.
func _build_figure() -> Node3D:
	var root := Node3D.new()
	var black := StandardMaterial3D.new()
	black.albedo_color = Color.BLACK
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var eyes := StandardMaterial3D.new()
	eyes.albedo_color = Color(0.75, 0.72, 0.6)
	eyes.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_part(root, black, Vector3(0, 1.62, 0), 0.17, 1.0)          # body
	_part(root, black, Vector3(0.05, 2.32, 0), 0.115, 0.34)     # head
	for side: float in [-1.0, 1.0]:
		_part(root, black, Vector3(0.1 * side, 0.6, 0), 0.07, 1.2)          # leg
		_part(root, black, Vector3(0.25 * side, 1.3, 0), 0.045, 1.55, 4.0 * side)  # arm
		_part(root, eyes, Vector3(0.05 + 0.045 * side, 2.35, -0.112), 0.011, 0.022)
	return root


func _part(root: Node3D, mat: Material, at: Vector3, radius: float, height: float, tilt := 0.0) -> void:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = mat
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.position = at
	part.rotation_degrees.z = tilt
	root.add_child(part)


func _update_figure(delta: float) -> void:
	if _figure == null:
		return
	_figure_age += delta
	var cam := _player.get_node_or_null("Head/Camera3D") as Camera3D
	var gone := _figure_age > 6.0 or cam == null
	if cam != null and _figure_age > 0.4:
		var to_fig := (_figure.global_position + Vector3.UP * 1.6 - cam.global_position).normalized()
		gone = gone or (-cam.global_transform.basis.z).dot(to_fig) > 0.93
	if gone:
		_sound_at(BREATH, 1.2, 180.0, -2.0)
		_figure.queue_free()
		_figure = null
