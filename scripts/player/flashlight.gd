class_name Flashlight
extends SpotLight3D
## Turns the flashlight on and off with the flashlight key (F).
## The battery drains while it's on and it flickers when nearly empty.
## Batteries (the gear item) recharge it. Only the owner tracks the charge;
## everyone else just sees whether it's on.

signal switched(is_on: bool)

@export var starts_on := false
## Seconds of light from a full battery.
@export var battery_life := 180.0
## Below this charge (0 to 1) the light starts to flicker.
@export var low_battery := 0.15

## 0 = empty, 1 = full.
var charge := 1.0

var _base_energy := 0.0
var _base_range := 0.0
## A faint, wide glow around the beam, so its edge isn't a hard circle.
var _spill: SpotLight3D


func _ready() -> void:
	_base_energy = light_energy
	_base_range = spot_range
	visible = starts_on
	_spill = SpotLight3D.new()
	_spill.light_color = light_color
	_spill.light_cull_mask = light_cull_mask
	_spill.spot_angle = 60.0
	_spill.spot_angle_attenuation = 1.5
	_spill.spot_range = 9.0
	_spill.light_volumetric_fog_energy = 0.0
	add_child(_spill)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("flashlight") and not GameState.menu_open:
		set_on(not visible)


func set_on(value: bool) -> void:
	if value and charge <= 0.0:
		get_tree().call_group("player_hud", "show_message", "Your flashlight battery is dead.")
		return
	visible = value
	switched.emit(value)


## The flashlight's full brightness, with the player's Settings choice
## (Settings > Flashlight brightness) applied. A brighter beam also reaches
## a bit further.
func _full_energy() -> float:
	spot_range = _base_range * sqrt(Settings.flashlight_brightness)
	return _base_energy * Settings.flashlight_brightness


func _process(delta: float) -> void:
	if not visible:
		return
	_update_beam(delta)
	_spill.light_energy = light_energy * 0.07


func _update_beam(delta: float) -> void:
	if not is_multiplayer_authority():
		# Other players' flashlights, as seen on this computer.
		light_energy = _full_energy()
		return
	if GameState.flashlight_drain:
		charge = maxf(charge - delta / battery_life, 0.0)
	if charge <= 0.0:
		set_on(false)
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
