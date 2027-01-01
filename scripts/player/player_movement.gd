class_name Player
extends CharacterBody3D
## Moves the player around: walking, sprinting (uses stamina) and crouching.
## Only the computer that owns this player runs the movement. Everyone else
## receives the position through the MultiplayerSynchronizer.

## How fast you still are when you are hurt.
const HURT_SPEED := 0.88

@export var walk_speed := 8.0
@export var sprint_speed := 12.0
@export var crouch_speed := 4.0
## How quickly the player speeds up and slows down. Higher = snappier.
@export var acceleration := 18.0
## How hard a jump pushes you up. Higher = you jump higher.
@export var jump_velocity := 4.5

@export_group("Crouch")
@export var stand_height := 1.8
@export var crouch_height := 1.0
## How fast the camera slides down/up when crouching.
@export var crouch_transition_speed := 10.0

## Which character this is (see characters.gd). Set by the spawner.
var character: int = Characters.Id.NONE
## The locker this player is hiding in (only set on their own computer).
var hiding_spot: Node3D = null
## Extra slow-down from abilities, e.g. 0.6 while the Guard moves something heavy.
var speed_multiplier := 1.0
## True while this player's flashlight is on (monsters spot you more easily).
var flashlight_on: bool:
	get:
		return flashlight != null and flashlight.visible
## True if knocked down (see downed_state.gd).
var is_downed: bool:
	get:
		return downed != null and downed.is_downed
## Can be disabled during cutscenes or dialogue.
var movement_enabled := true

# These are synced over the network so other players see/hear us correctly.
var is_sprinting := false
var is_grounded := true
var is_crouching := false:
	set(value):
		is_crouching = value
		if is_node_ready():
			_apply_crouch_shape()

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _head_stand_y := 0.0

@onready var stamina: Stamina = $Stamina
@onready var head: Node3D = $Head
@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var body_mesh: CharacterModel = $BodyMesh
@onready var downed: DownedState = $Downed
@onready var flashlight: Flashlight = $Head/Camera3D/Flashlight
@onready var inventory: Inventory = $Inventory


## Finds the player with this network ID (or null).
static func find(tree: SceneTree, id: int) -> Player:
	for player in tree.get_nodes_in_group("players"):
		if player.name == str(id):
			return player
	return null


func _enter_tree() -> void:
	# The player's name is the network ID of the person who controls it.
	var id := name.to_int()
	if id > 0:
		set_multiplayer_authority(id)


func _ready() -> void:
	add_to_group("players")
	_apply_character_color()
	_head_stand_y = head.position.y
	_apply_crouch_shape()
	downed.changed.connect(_apply_crouch_shape)


## Enable or disable player movement (for cutscenes, dialogue, etc.)
func set_movement_enabled(enabled: bool) -> void:
	movement_enabled = enabled


func _physics_process(delta: float) -> void:
	if not is_multiplayer_authority():
		return

	_handle_sync_walk()

	var carrier := downed.get_carrier()
	if carrier:
		_follow_carrier(carrier, delta)
		return

	if is_instance_valid(hiding_spot):
		# Hiding in a locker: stand still inside it (you can still look around).
		velocity = Vector3.ZERO
		global_position = hiding_spot.inside_position()
		is_sprinting = false
		stamina.draining = false
		return

	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif Input.is_action_just_pressed("jump") and not is_crouching and movement_enabled \
			and not $Head/Camera3D/InteractRay.is_busy():  # (Space is for the timing bar then)
		# Jump off the floor. The gravity above is skipped on the floor, so we
		# replace the (near-zero) downward speed with an upward push.
		velocity.y = jump_velocity

	_update_crouch(delta)

	if is_downed:
		# Downed players can't move. They just lie there.
		is_sprinting = false
		stamina.draining = false
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		is_grounded = is_on_floor()
		return

	# Input.get_vector gives x = left/right, y = forward/back (forward is negative).
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if GameState.menu_open or not movement_enabled:
		input = Vector2.ZERO
	var direction := (transform.basis * Vector3(input.x, 0.0, input.y)).normalized()

	var moving_forward := input.y < -0.1
	# Nobody but the Guard can sprint while carrying something heavy.
	var too_heavy := inventory.speed_multiplier() < 1.0
	is_sprinting = Input.is_action_pressed("sprint") and moving_forward \
			and not is_crouching and not too_heavy and stamina.can_sprint() and movement_enabled
	stamina.draining = is_sprinting

	var speed := walk_speed
	if is_crouching:
		speed = crouch_speed
	elif is_sprinting:
		speed = sprint_speed
	speed *= Characters.get_value(character, "speed_multiplier", 1.0) * speed_multiplier
	speed *= inventory.speed_multiplier()
	speed *= _dragging_speed_multiplier()
	if downed.is_hurt and downed.safe_left <= 0.0:  # (right after the hit you run on pure fear)
		speed *= HURT_SPEED

	var weight := clampf(acceleration * delta, 0.0, 1.0)
	velocity.x = lerpf(velocity.x, direction.x * speed, weight)
	velocity.z = lerpf(velocity.z, direction.z * speed, weight)

	move_and_slide()
	is_grounded = is_on_floor()


func _update_crouch(delta: float) -> void:
	var wants_crouch := Input.is_action_pressed("crouch") and movement_enabled
	if wants_crouch and not is_crouching:
		is_crouching = true
	elif not wants_crouch and is_crouching and _can_stand_up():
		is_crouching = false

	# Slide the head smoothly to its new height.
	var target_y := _head_stand_y
	if is_downed:
		target_y = 0.35
	elif is_crouching:
		target_y -= stand_height - crouch_height
	head.position.y = lerpf(head.position.y, target_y,
			clampf(crouch_transition_speed * delta, 0.0, 1.0))


## Shrinks or grows the body. Runs automatically when crouching or downed changes.
func _apply_crouch_shape() -> void:
	var height := crouch_height if (is_crouching or is_downed) else stand_height
	var capsule := collision_shape.shape as CapsuleShape3D
	capsule.height = height
	# Keep the bottom of the capsule on the floor.
	collision_shape.position.y = height / 2.0
	if is_downed:
		# Lie on the floor, on our back.
		body_mesh.scale.y = 1.0
		body_mesh.rotation_degrees = Vector3(90, 0, 0)
		body_mesh.position = Vector3(0, 0.14, -0.9)
	else:
		# The model stands on the floor; crouching squashes it down.
		body_mesh.rotation_degrees = Vector3.ZERO
		body_mesh.scale.y = height / stand_height
		body_mesh.position = Vector3.ZERO


## True if there is room above our head to stand back up.
func _can_stand_up() -> bool:
	return not test_move(global_transform, Vector3.UP * (stand_height - crouch_height))


## While being carried, ride on the carrier's back instead of moving ourselves.
func _follow_carrier(carrier: Player, delta: float) -> void:
	global_transform = carrier.global_transform.translated_local(Vector3(0.0, 0.5, 0.6))
	velocity = carrier.velocity
	is_grounded = false
	head.position.y = lerpf(head.position.y, 0.4, clampf(crouch_transition_speed * delta, 0.0, 1.0))


# Teammates can look at a downed player and hold E to help them up.
# (The Interactor calls these, just like on doors and switches.)
func can_interact(by: Player) -> bool:
	return downed.can_be_helped(by)


func get_hold_time(_by: Player) -> float:
	return DownedState.HELP_UP_TIME * Upgrades.aid_time()


func get_prompt(by: Player) -> String:
	return downed.get_help_prompt(by)


func interact(by: Player) -> void:
	downed.request_help_up(by)


## Builds this character's 3D model (Eli, the Journalist, the Engineer or Cole).
func _apply_character_color() -> void:
	body_mesh.setup(character, is_multiplayer_authority())


## Dragging heavy furniture without being the Guard (the backup) is very slow.
## Also stops us bumping into the thing we're dragging.
func _dragging_speed_multiplier() -> float:
	var multiplier := 1.0
	for heavy: HeavyObject in get_tree().get_nodes_in_group("heavy_objects"):
		if heavy.mover_id == name.to_int():
			add_collision_exception_with(heavy)
			if character != Characters.Id.GUARD:
				multiplier = 0.4
		elif heavy in get_collision_exceptions():
			remove_collision_exception_with(heavy)
	return multiplier


func _handle_sync_walk() -> void:
	if not movement_enabled or is_downed:
		return
	
	var sync_node = get_node_or_null("MovementSync")
	if not sync_node:
		return
	
	# Toggle sync walk with Shift+F (or dedicated key)
	if Input.is_action_just_pressed("sync_walk"):
		if sync_node.is_syncing():
			sync_node.stop_sync()
		else:
			# Find teammate in reach
			var interactor = get_node_or_null("Head/Camera3D/InteractRay") as Interactor
			if interactor:
				var target = interactor.get_collider()
				if target is Player and target != self and not target.is_downed:
					if target.global_position.distance_to(global_position) <= 2.0:
						sync_node.start_sync(target)
