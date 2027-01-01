class_name WardEnemy
extends Monster
## The ones you CAN kill: they get up in the old hospital while you work on its puzzles
## (ward_fight.gd sends them). They come straight at you, swing, and a few shots or blows put them
## down for good. Everybody's weapons, the camera flash and flares work on them like on any monster.
##
## A few of them wait in the level, asleep and out of sight, and get used again and again.
## What they look like is in enemy_model.gd (drop your own model in and it's used).

signal died

const REACH := 1.75
const WINDUP := 0.7     ## seconds between raising its arm and hitting you: step back!
const AFTER_SWING := 1.3
const CORPSE := 9.0

var _windup := 0.0
var _rest := 0.0
var _body_left := 0.0   ## seconds the body still lies there
var _shown := false
var _speed := 0.0
var _push := Vector3.ZERO
var _last_at := Vector3.ZERO
var alive_for := 0.0

@onready var model: EnemyModel = $Body
@onready var _voice: AudioStreamPlayer3D = $Voice


func _ready() -> void:
	super()
	_show_as(false)


## Every computer: there or not there.
func _show_as(there: bool) -> void:
	_shown = there
	visible = there or _body_left > 0.0
	$CollisionShape3D.set_deferred("disabled", not there)
	if there:
		add_to_group("monsters")
	elif is_in_group("monsters"):
		remove_from_group("monsters")


func is_free() -> bool:
	return state == State.DORMANT and _body_left <= 0.0


func is_up() -> bool:
	return state != State.DORMANT


## Host only: get up here and hunt.
func server_appear(at: Vector3, speed: float) -> void:
	health = max_health
	chase_speed = speed
	alive_for = 0.0
	_windup = 0.0
	_rest = 0.0
	_stagger_time = 0.0
	_push = Vector3.ZERO
	velocity = Vector3.ZERO
	global_position = at
	rotation.y = randf() * TAU
	_appear.rpc(at, randi())
	state = State.STARE
	_timer = 1.3


@rpc("authority", "call_local", "reliable")
func _appear(at: Vector3, dice: int) -> void:
	global_position = at
	_last_at = at
	_body_left = 0.0
	model.rise(dice)
	_say(["groan", "moan_1", "moan_2"], preload("res://assets/audio/monster_breath.wav"), 0.85)


func _say(sounds: Array, fallback: AudioStream, pitch: float) -> void:
	_voice.stream = SoundPack.pick(sounds, fallback)
	_voice.pitch_scale = pitch * randf_range(0.92, 1.08)
	_voice.play()


func _process(delta: float) -> void:
	if _body_left > 0.0:
		_body_left -= delta
		if _body_left <= 0.0 and not _shown:
			visible = false
	if _shown != (state != State.DORMANT):
		_show_as(state != State.DORMANT)
	if not visible:
		return
	_speed = lerpf(_speed, _last_at.distance_to(global_position) / maxf(delta, 0.001), clampf(delta * 8.0, 0.0, 1.0))
	_last_at = global_position
	model.move(delta, _speed, state)


func _physics_process(delta: float) -> void:
	if state != State.DORMANT:
		super(delta)
		if _push.length() > 0.2:
			move_and_collide(_push * delta)
			_push = _push.lerp(Vector3.ZERO, clampf(delta * 6.0, 0.0, 1.0))


func _think(delta: float) -> void:
	alive_for += delta
	_rest -= delta
	_timer -= delta
	if _stagger_time > 0.0:
		_stagger_time -= delta
		_windup = 0.0
		return
	match state:
		State.DORMANT:
			return
		State.BLOCKED:
			_hammer(delta)
			return
		State.CHASE:
			pass
		_:  # getting up, flashed, staring at a flare
			if _timer > 0.0:
				return
			state = State.CHASE
	target = _nearest_standing_player()
	if target == null:
		_windup = 0.0
		nav.target_position = global_position
		return
	nav.target_position = target.global_position
	var away := global_position.distance_to(target.global_position)
	if _windup > 0.0:
		_face(target.global_position, delta)
		_windup -= delta
		if _windup <= 0.0:
			_rest = AFTER_SWING
			if away < REACH + 0.35 and senses.can_see(target):
				_strike(target)
	elif away < REACH and _rest <= 0.0 and senses.can_see(target):
		_windup = WINDUP
		_swing.rpc()


func _face(at: Vector3, delta: float) -> void:
	var way := at - global_position
	rotation.y = lerp_angle(rotation.y, atan2(-way.x, -way.z), clampf(delta * 9.0, 0.0, 1.0))


func _strike(player: Player) -> void:
	match player.downed.server_hit():
		"down":
			_claw.rpc(player.name.to_int())
			_rest = 3.0
		"hurt":
			_claw.rpc(player.name.to_int())
			_rest = 2.2


## Somebody holds the door shut: hammer on it for a while.
func _hammer(delta: float) -> void:
	if not is_instance_valid(_blocked_door) or _blocked_door.is_open or _timer <= 0.0:
		_ignore_doors_time = 2.0
		state = State.CHASE
		return
	if not _blocked_door.is_held() and not _blocked_door.is_locked():
		_blocked_door.server_force_open()
		state = State.CHASE
		return
	_pound_timer -= delta
	if _pound_timer <= 0.0:
		_pound_timer = 1.0
		_blocked_door.pound()


func _current_speed() -> float:
	if _stagger_time > 0.0 or _windup > 0.0 or target == null and state == State.CHASE:
		return 0.0
	match state:
		State.CHASE:
			if target and global_position.distance_to(target.global_position) < REACH * 0.7:
				return 0.0
			return chase_speed * (0.35 if _rest > 0.0 else 1.0)
		State.DISTRACTED:
			return chase_speed * 0.6
	return 0.0


@rpc("authority", "call_local", "reliable")
func _swing() -> void:
	model.swing(WINDUP)
	_say(["grunt_1", "grunt_2", "grunt_3"], preload("res://assets/audio/monster_shriek.wav"), 0.9)


func take_damage(amount: float, _from: Node = null, armor_pierce := 0.0) -> void:
	if not multiplayer.is_server() or amount <= 0.0 or state == State.DORMANT:
		return
	health -= amount * (1.0 + clampf(armor_pierce, 0.0, 1.0) * 0.5)
	if health <= 0.0:
		state = State.DORMANT
		velocity = Vector3.ZERO
		_die.rpc()
		died.emit()
		return
	_hurt.rpc()
	_stagger(0.4)


## Host only: a heavy blade or pipe (built at the workbench) sends it stumbling back.
func server_knock_back(from: Vector3) -> void:
	if not multiplayer.is_server() or state == State.DORMANT:
		return
	_stagger(Upgrades.STAGGER)
	_push = from.direction_to(global_position) * Upgrades.PUSH
	_push.y = 0.0


@rpc("authority", "call_local", "reliable")
func _hurt() -> void:
	model.hurt()
	_say(["hurt"], preload("res://assets/audio/monster_screech.wav"), 1.0)


@rpc("authority", "call_local", "reliable")
func _die() -> void:
	_body_left = CORPSE
	model.die()
	_say(["moan_2", "groan"], preload("res://assets/audio/monster_shriek.wav"), 0.7)


## Host only: it gives up and is gone (it sinks back to wherever it came from).
func server_retire() -> void:
	if state != State.DORMANT:
		state = State.DORMANT
		_sink.rpc()


@rpc("authority", "call_local", "reliable")
func _sink() -> void:
	_body_left = 1.6
	model.sink()


# It always knows where you are, so none of this matters to it.
func hear_noise(_at: Vector3, _radius: float) -> void:
	pass


func hear_voice_position(_at: Vector3) -> void:
	pass


func server_saw_hide(_player: Player, _spot: HidingSpot) -> void:
	pass


func wake(_player: Player, _stare := 0.0) -> void:
	pass


func is_crawling() -> bool:
	return false


func get_aim_point() -> Vector3:
	return global_position + Vector3.UP * 1.6
