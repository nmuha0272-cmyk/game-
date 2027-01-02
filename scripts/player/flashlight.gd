class_name Flashlight
extends SpotLight3D
## Turns the flashlight on and off with the flashlight key (F).
## The battery drains while it's on and it flickers when nearly empty.
## Batteries (the gear item) recharge it. Only the owner tracks the charge;
## everyone else just sees whether it's on.

signal switched(is_on: bool)

## Your own body is on this layer, and your torch ignores it: it's strapped to
## your shoulder, so your invisible arm must not throw a huge shadow.
const OWN_BODY_LAYER := 1 << 4
const BEAM := preload("res://assets/textures/flashlight_beam.png")
## How quickly the beam follows where you look (higher = stiffer).
const FOLLOW := 15.0

@export var starts_on := false
## Seconds of light from a full battery.
@export var battery_life := 300.0
## Below this charge (0 to 1) the light starts to flicker.
@export var low_battery := 0.15
## An empty battery never leaves you in pitch black: this much of the light is left.
const EMBER := 0.2
const EYES := 1.7

## 0 = empty, 1 = full.
var charge := 1.0

var _base_energy := 0.0
var _base_range := 0.0
## A faint, wide glow around the beam, so its edge isn't a hard circle.
var _spill: SpotLight3D
var _aim := Quaternion.IDENTITY
var _dust: GPUParticles3D
var _click: AudioStreamPlayer3D
var _was_on := false
## True while you hold a weapon: then there's no hand left for the light (see weapon_controls.gd).
var weapon_out := false
## Your eyes get used to the dark a little while the light is put away, so you can see
## what's right in front of you. Only on your own screen.
var _eyes: OmniLight3D
## The light that comes back from the wall you shine at: it softly fills the room.
var _bounce: OmniLight3D
## Goes down when you stand close to what you light up, so the spot never burns out to white.
var _near := 1.0
## Further away than this, the beam has its full strength.
const NEAR_START := 5.0
const NEAR_LEAST := 0.2


func _ready() -> void:
	_base_energy = light_energy
	_base_range = spot_range
	visible = starts_on
	_was_on = visible
	_click = AudioStreamPlayer3D.new()
	_click.unit_size = 3.0
	_click.volume_db = -4.0
	add_child(_click)
	visibility_changed.connect(_on_switched)
	shadow_caster_mask = 0xFFFFFFFF & ~OWN_BODY_LAYER
	light_projector = BEAM
	light_size = 0.03  # softer shadows further from what makes them
	shadow_blur = 1.4
	_make_dust.call_deferred()
	_spill = SpotLight3D.new()
	_spill.light_color = light_color
	_spill.light_cull_mask = light_cull_mask
	_spill.spot_angle = 60.0
	_spill.spot_angle_attenuation = 1.5
	_spill.spot_range = 9.0
	_spill.light_volumetric_fog_energy = 0.0
	add_child(_spill)
	_eyes = OmniLight3D.new()
	_eyes.light_color = Color(0.55, 0.68, 0.85)
	_eyes.light_energy = 0.0
	_eyes.light_specular = 0.1
	_eyes.light_volumetric_fog_energy = 0.0
	_eyes.light_cull_mask = light_cull_mask
	_eyes.omni_range = 11.0
	_eyes.omni_attenuation = 0.7
	get_parent().add_child.call_deferred(_eyes)
	_bounce = OmniLight3D.new()
	_bounce.top_level = true
	_bounce.light_energy = 0.0
	_bounce.light_specular = 0.0
	_bounce.light_volumetric_fog_energy = 0.0
	_bounce.light_cull_mask = light_cull_mask
	_bounce.omni_range = 6.5
	_bounce.omni_attenuation = 0.9
	add_child(_bounce)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("flashlight") and not GameState.menu_open and not weapon_out:
		set_on(not visible)


## The click of the switch: everyone near you hears it.
func _on_switched() -> void:
	if visible == _was_on:
		return
	_was_on = visible
	_click.stream = SoundPack.pick(["flashlight_on" if visible else "flashlight_off"])
	if _click.stream and _click.is_inside_tree():
		_click.play()


func set_on(value: bool) -> void:
	visible = value
	switched.emit(value)


## The flashlight's full brightness, with the player's Settings choice
## (Settings > Flashlight brightness) applied. A brighter beam also reaches
## a bit further.
func _full_energy() -> float:
	var better := Upgrades.has("flashlight")
	spot_range = _base_range * sqrt(Settings.flashlight_brightness) * (Upgrades.LIGHT_REACH if better else 1.0)
	return _base_energy * Settings.flashlight_brightness * (Upgrades.LIGHT_POWER if better else 1.0)


## Dust floating in the air: you only see it where the beam lights it up.
func _make_dust() -> void:
	if not is_multiplayer_authority() or DisplayServer.get_name() == "headless":
		return
	_dust = GPUParticles3D.new()
	_dust.amount = 220
	_dust.lifetime = 9.0
	_dust.preprocess = 9.0
	_dust.visibility_aabb = AABB(Vector3(-5, -3, -9), Vector3(10, 6, 11))
	_dust.position = Vector3(0, 0, -3.2)
	var drift := ParticleProcessMaterial.new()
	drift.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	drift.emission_box_extents = Vector3(2.6, 1.5, 3.0)
	drift.gravity = Vector3(0.0, -0.012, 0.0)
	drift.spread = 180.0
	drift.initial_velocity_min = 0.01
	drift.initial_velocity_max = 0.06
	drift.turbulence_enabled = true
	drift.turbulence_noise_strength = 0.25
	drift.turbulence_noise_scale = 2.0
	drift.turbulence_influence_min = 0.02
	drift.turbulence_influence_max = 0.06
	drift.scale_min = 0.5
	drift.scale_max = 1.6
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
	fade.offsets = PackedFloat32Array([0.0, 0.2, 0.8, 1.0])
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	drift.color_ramp = ramp
	_dust.process_material = drift
	var speck := QuadMesh.new()
	speck.size = Vector2(0.007, 0.007)
	var soft := Gradient.new()
	soft.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var dot := GradientTexture2D.new()
	dot.gradient = soft
	dot.width = 32
	dot.height = 32
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(0.5, 0.0)
	var look := StandardMaterial3D.new()
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	look.vertex_color_use_as_albedo = true
	look.albedo_texture = dot
	look.albedo_color = Color(0.9, 0.88, 0.82)
	look.backlight_enabled = true
	look.backlight = Color(0.6, 0.58, 0.52)
	look.proximity_fade_enabled = true
	look.proximity_fade_distance = 0.15
	speck.material = look
	_dust.draw_pass_1 = speck
	_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(_dust)


func _process(delta: float) -> void:
	_eyes.light_energy = move_toward(_eyes.light_energy, EYES if weapon_out and is_multiplayer_authority() else 0.0, delta * EYES)
	if _dust:
		_dust.emitting = visible and Settings.graphics >= 1
		_dust.visible = visible
	var holder := get_parent() as Node3D
	if holder and is_multiplayer_authority():
		# The beam trails a little behind your eyes, like a hand would.
		var want := holder.global_basis.get_rotation_quaternion()
		if _aim.angle_to(want) > 0.7:
			_aim = want  # teleported, or a cutscene cut
		_aim = _aim.slerp(want, 1.0 - exp(-FOLLOW * delta))
		global_basis = Basis(_aim)
	if not visible:
		return
	_update_beam(delta)
	_spill.light_energy = light_energy * 0.07
	_update_near(delta)


## Looks how far away the thing in the beam is, dims the beam to fit, and lights the room with what bounces off.
func _update_near(delta: float) -> void:
	var mine := is_multiplayer_authority()
	var far := NEAR_START
	var hit := {}
	if mine:
		var way := -global_basis.z
		var ray := PhysicsRayQueryParameters3D.create(global_position, global_position + way * 9.0, 1)
		hit = get_world_3d().direct_space_state.intersect_ray(ray)
		if hit:
			far = global_position.distance_to(hit.position)
	_near = lerpf(_near, clampf(pow(far / NEAR_START, 0.95), NEAR_LEAST, 1.0), 1.0 - exp(-9.0 * delta))
	var strong := light_energy  # before the dimming
	light_energy *= _near
	_bounce.visible = mine and Settings.graphics >= 1
	if not _bounce.visible:
		return
	var glow := 0.0
	if hit:
		var spot: Vector3 = hit.position + hit.normal * 0.9
		_bounce.global_position = spot if _bounce.light_energy < 0.01 else _bounce.global_position.lerp(spot, 1.0 - exp(-12.0 * delta))
		glow = strong * 0.028 * clampf(1.0 - far / 9.0, 0.0, 1.0)
	_bounce.light_energy = lerpf(_bounce.light_energy, glow, 1.0 - exp(-10.0 * delta))
	_bounce.light_color = light_color * Color(1.0, 0.93, 0.8)


func _update_beam(delta: float) -> void:
	if not is_multiplayer_authority():
		# Other players' flashlights, as seen on this computer.
		light_energy = _full_energy()
		return
	if GameState.flashlight_drain:
		var before := charge
		charge = maxf(charge - delta / battery_life, 0.0)
		if before > 0.0 and charge <= 0.0:
			get_tree().call_group("player_hud", "show_message", "Your flashlight is almost dead. Find a battery!")
	if charge <= 0.0:
		light_energy = _full_energy() * EMBER * (randf_range(0.3, 0.8) if randf() < 0.06 else 1.0)
	elif charge < low_battery and randf() < 0.08:
		light_energy = _full_energy() * randf_range(0.1, 0.6)  # Dying battery flicker.
	elif _monster_near(7.0) and randf() < 0.12:
		light_energy = _full_energy() * randf_range(0.0, 0.3)  # Something is close...
	else:
		light_energy = _full_energy() * (0.6 + 0.4 * minf(charge / low_battery, 1.0))


## True if a monster is within this many meters (the flashlight starts to act up).
func _monster_near(meters: float) -> bool:
	for monster in get_tree().get_nodes_in_group("monsters"):
		if monster.global_position.distance_to(global_position) < meters:
			return true
	return false


## Host only: a Battery item was used on this flashlight.
func server_recharge() -> void:
	if multiplayer.is_server():
		_recharge.rpc()


@rpc("any_peer", "call_local", "reliable")
func _recharge() -> void:
	if multiplayer.get_remote_sender_id() == 1:
		charge = 1.0
