class_name Monster
extends CharacterBody3D
## Subject 7, "the Long Man" (and the base for later monsters).
##
## The host runs all of the thinking and moving. Everyone else just sees the
## result through the MultiplayerSynchronizer (position, rotation, state).
##
##   PATROL ──hears something──> INVESTIGATE ──sees someone──> CHASE
##     ^                              │                          │
##     └────────── SEARCH <───────────┴────loses them────────────┘
## A camera flash puts it in STUNNED. Every bullet staggers it (it flinches and
## stops for a moment; enough gunfire drives it off for a while). A door the
## Guard is holding puts it in BLOCKED (it pounds on the door, then gives up).
## A locked door does too.
## A burning flare puts it in DISTRACTED: it stares at the flare and ignores
## players until it burns out. Catching a player downs them.
## STALK (the Long Man): if he finds you while you're NOT looking at him, he
## doesn't charge. He walks up behind you without a sound. Look at him and he
## stands perfectly still... look too long, or let him get close, and he runs.
## STARE: when it first spots you, it rises up to its full height and stares
## for a moment... then drops to all fours and charges.

enum State { DORMANT, PATROL, INVESTIGATE, CHASE, SEARCH, STUNNED, BLOCKED, DISTRACTED, STARE, STALK }

## Every monster type has its own way of dealing with a player who hides in a
## locker. This is set per monster scene (see scenes/monsters/*.tscn):
##  - DRAG (the Long Man): if he saw you climb in, or he is searching right
##    where you vanished and the locker is nearby, he rips the door open and
##    drags you out.
##  - OVERLOAD (the Wired): it feels the current in your body. It notices a
##    hidden player from further away and floods the locker, knocking you out.
##  - NONE: this monster ignores lockers completely.
enum HidingCounter { NONE, DRAG, OVERLOAD }

## Marker3D points it walks between while patrolling.
@export var patrol_points: Node3D
## Seconds after the level loads before it starts moving.
@export var start_delay := 8.0

@export_group("Hiding")
## How this monster counters players who hide in lockers (above).
@export var hiding_counter: HidingCounter = HidingCounter.DRAG
## How close it must come to a locker to check it while searching (meters).
## OVERLOAD senses hiders from twice this far.
@export var hiding_check_radius := 2.5

@export_group("Combat")
## How much gunfire it takes before it is driven off (it then recovers).
@export var max_health := 100.0
## Some monsters (an early scripted ambusher) leave the map for good when driven
## off instead of recovering to hunt again.
@export var leaves_when_beaten := false
## The Long Man: while he is close, he jumbles the Son's Sense (false echoes).
@export var scrambles_sense := false
## The Wired: while it is close, it reverses the Engineer's repairs.
@export var sabotages_repair := false

@export_group("Speed")
@export var patrol_speed := 2.0
@export var investigate_speed := 3.8
## Faster than walking (3.5), slower than sprinting (6), so stamina matters.
## Even Cole (slower, 5.1 sprint) can pull away for a few seconds.
@export var chase_speed := 6.4  # (players walk 8, sprint 12: the Long Man's scene has its own, faster speeds)
@export var search_speed := 2.6
@export var turn_speed := 6.0

@export_group("Behaviour")
@export var catch_distance := 1.4
## Seconds without seeing its target before it gives up the chase.
@export var lose_target_time := 3.0
## Seconds it spends searching before going back to patrolling.
@export var search_time := 10.0
## How far from the last known spot it wanders while searching.
@export var search_radius := 5.0
## Seconds it stands still, sniffing around, each time it gets to a spot while searching.
@export var sniff_time := 0.0
## Seconds it pounds on a held door before giving up.
@export var give_up_on_door_time := 6.0
## Seconds after catching someone during which it ignores everyone.
@export var catch_cooldown := 6.0
## How long it stands still after wounding someone (the next hit kills, so they need a head start).
@export var seconds_after_hit := 4.0
## The Long Man hates light: flash stuns last this many times longer.
@export var light_sensitivity := 1.5
## How long it stares at you after spotting you, before it charges.
@export var stare_time := 1.4

@export_group("Stalking")
## Sneaks up on players who aren't looking at it (the Long Man).
@export var can_stalk := false
@export var stalk_speed := 2.4
## Closer than this to somebody's back: it stops sneaking and attacks.
@export var stalk_attack_distance := 4.0
## Seconds (in total) you can look at it before it drops the act and charges.
@export var stalk_patience := 2.2
## Seconds before it tries sneaking again after a stalk.
@export var stalk_cooldown := 40.0
## Every time you shake it off, it searches this much longer (it learns).
@export var learns := 3.0

@export_group("Hunting")
## Follows the trail of somebody it lost (see MonsterScent).
@export var follows_scent := false
## Cuts corners: when you run out of sight it heads for where you're GOING, not where you were.
@export var thinks_ahead := false
## If nothing has happened for this long, it comes looking in the part of the level where the
## players are (0 = it only ever walks its patrol).
@export var restless_after := 0.0
## It needs this long to get up to full speed when it starts a chase (your head start).
@export var speeds_up_over := 0.0
## It only remembers which locker you got into if it saw you do it from this close.
@export var sees_hiding_within := 14.0
## After a chase or a catch it keeps its distance for this long, so you can breathe.
@export var rests_for := 40.0

## Once the team has reached this checkpoint it's awake for good: if they all go down and start
## again past the place where it first wakes up, it starts walking by itself (-1 = no).
@export var awake_from_checkpoint := -1
## ...this many seconds after they're back.
@export var awake_after := 25.0

## Synced to everyone so they can play the right sounds.
var state: State = State.DORMANT
var _hide_spot: HidingSpot = null
var target: Player = null
## Current health (host-side). Reset to max_health when driven off.
var health := 0.0

var is_stunned: bool:
	get:
		return state == State.STUNNED

var _timer := 0.0
## Seconds left before it stops flinching from the last bullet that hit it.
var _stagger_time := 0.0
var _unseen_time := 0.0
var _stalk_wait := 0.0     # until it may stalk again
var _stalk_left := 0.0     # gives up sneaking (and charges) after this long
var _looked_at := 0.0      # how long they have been looking at it
var _is_watched := false
var _sniff_left := 0.0     # standing still, sniffing
var _going := false        # on its way to a spot (it sniffs when it gets there)
var _escapes := 0          # how often players got away from it
var _last_known_position := Vector3.ZERO
var _patrol_index := 0
var _calm := 0.0           # seconds since anything happened between it and a player
var _last_heading := Vector3.ZERO  # which way its target was running when last seen
var _scent_when := 0.0     # the time of the last mark it followed
var _on_trail := false
var _stuck_for := 0.0      # how long it has been walking without getting anywhere
var _stuck_at := Vector3.ZERO
var _sidestep := 0.0       # seconds left of stepping around what it is stuck on
var _sidestep_way := 1.0
var _sidesteps := 0
var _free_for := 0
var _chasing_for := 0.0    # seconds since this chase began
var _prowling := false     # on its way to where the players are
var _blocked_door: Door = null
var _state_before_block: State = State.PATROL
var _pound_timer := 0.0
## After giving up on a held door, ignore doors for a moment so we can walk away.
var _ignore_doors_time := 0.0
var _ignore_players_time := 0.0
## Path blocked by solo split - monster patrols this area until cleared
var _blocked_path: Node3D = null
var _blocked_path_cleared: bool = false
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

@onready var nav: NavigationAgent3D = $NavigationAgent3D
@onready var senses: MonsterSenses = $Senses
@onready var door_probe: RayCast3D = $DoorProbe


func _ready() -> void:
	add_to_group("monsters")
	_timer = start_delay
	if awake_from_checkpoint >= 0 and GameState.checkpoint_order >= awake_from_checkpoint:
		_timer = awake_after
	health = max_health


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	if not is_on_floor():
		velocity.y -= _gravity * delta
	if follows_scent:
		MonsterScent.update(get_tree())
	_think(delta)
	_move(delta)


# ---------------------------------------------------------------- thinking

func _think(delta: float) -> void:
	# Staggered: a bullet knocked the wind out of it. It stands there, holding
	# its state (still angry, still hunting) until it shakes it off.
	if _stagger_time > 0.0:
		_stagger_time = maxf(_stagger_time - delta, 0.0)
		return
	_timer -= delta
	_stalk_wait -= delta
	_chasing_for = _chasing_for + delta if state == State.CHASE else 0.0
	_calm = _calm + delta if state == State.PATROL else minf(_calm, 0.0)
	match state:
		State.DORMANT:
			if _timer <= 0.0:
				_start_patrol()
			return
		State.STUNNED:
			if _timer <= 0.0:
				_start_search(_last_known_position)
			return
		State.BLOCKED:
			_think_blocked(delta)
			return
		State.DISTRACTED:
			if _timer <= 0.0:
				_start_search(_last_known_position)
			return
		State.STARE:
			_think_stare()
			return
		State.STALK:
			_think_stalk(delta)
			return

	# Handle blocked path patrol (solo splits)
	if is_blocking_path() and state == State.PATROL:
		_think_blocked_path_patrol(delta)
		return

	if _ignore_players_time > 0.0:
		_ignore_players_time -= delta
		_think_wander()
		return

	# Seeing someone always wins. Stick with the current target if we still see them.
	if target and senses.can_see(target):
		_chase(target)
	else:
		var seen := senses.find_visible_player()
		if seen:
			if state == State.CHASE:
				_chase(seen)
			elif _can_start_stalk(seen):
				_start_stalk(seen)
			else:
				_start_stare(seen)

	match state:
		State.CHASE:
			_think_chase(delta)
		State.PATROL, State.INVESTIGATE, State.SEARCH:
			var heard := senses.find_heard_player()
			if heard:
				_investigate(heard.global_position)
			_think_wander()


## Standing tall, staring at the player it just found. Then the chase begins.
func _think_stare() -> void:
	if not is_instance_valid(target) or target.is_downed:
		_start_search(_last_known_position)
		return
	_last_known_position = target.global_position
	var to_target := target.global_position - global_position
	rotation.y = lerp_angle(rotation.y, atan2(-to_target.x, -to_target.z), 0.15)
	if _timer <= 0.0:
		_chase(target)


func _can_start_stalk(player: Player) -> bool:
	return can_stalk and _stalk_wait <= 0.0 \
			and global_position.distance_to(player.global_position) > stalk_attack_distance + 1.5 \
			and not _somebody_is_looking()


func _start_stalk(player: Player) -> void:
	state = State.STALK
	target = player
	_stalk_left = 25.0
	_looked_at = 0.0
	_unseen_time = 0.0
	_is_watched = false
	_last_known_position = player.global_position


## Creeping up behind somebody. Frozen while anyone looks at it.
func _think_stalk(delta: float) -> void:
	if not is_instance_valid(target) or target.is_downed or HidingSpot.is_hidden(target):
		_stalk_wait = stalk_cooldown
		_start_search(_last_known_position)
		return
	_stalk_left -= delta
	_is_watched = _somebody_is_looking()
	if _is_watched:
		_looked_at += delta
	if senses.can_see(target):
		_unseen_time = 0.0
		_last_known_position = target.global_position
	else:
		_unseen_time += delta
	nav.target_position = _last_known_position
	var distance := global_position.distance_to(target.global_position)
	if _unseen_time > 5.0:
		_stalk_wait = stalk_cooldown
		_start_search(_last_known_position)
	elif _looked_at >= stalk_patience or _stalk_left <= 0.0 \
			or (_unseen_time == 0.0 and distance <= stalk_attack_distance):
		_stalk_wait = stalk_cooldown
		# A short stare first, so there is always a moment to run.
		_start_stare(target)
		_timer = 0.7


## Host only: is any standing player looking its way (with nothing between)?
func _somebody_is_looking() -> bool:
	for player: Player in get_tree().get_nodes_in_group("players"):
		if player.is_downed or HidingSpot.is_hidden(player):
			continue
		var to_me := global_position - player.global_position
		to_me.y = 0.0
		if to_me.length() > 26.0 or to_me.length() < 0.1:
			continue
		if (-player.global_basis.z).dot(to_me.normalized()) < 0.77:  # about 40 degrees
			continue
		var query := PhysicsRayQueryParameters3D.create(
				player.global_position + Vector3.UP * 1.5, global_position + Vector3.UP * 1.9)
		query.exclude = [player.get_rid(), get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		# (Things attached to him, like his photo box, don't block the view.)
		if hit.is_empty() or is_ancestor_of(hit.collider):
			return true
	return false


func _start_stare(player: Player) -> void:
	state = State.STARE
	target = player
	_timer = stare_time
	_last_known_position = player.global_position
	velocity = Vector3.ZERO


func _think_chase(delta: float) -> void:
	if not is_instance_valid(target) or target.is_downed:
		_start_search(_last_known_position)
		return
	# It knows which locker they climbed into: straight there to flush them out.
	if _hide_spot and is_instance_valid(_hide_spot) and HidingSpot.is_hidden(target):
		_go_to_hiding_spot(_hide_spot)
		return
	_hide_spot = null
	if senses.can_see(target):
		_unseen_time = 0.0
		_last_known_position = target.global_position
		_last_heading = Vector3(target.velocity.x, 0.0, target.velocity.z)
	else:
		_unseen_time += delta
		if _unseen_time > lose_target_time:
			_escapes += 1
			_start_search(_last_known_position)
			return
		if thinks_ahead and _unseen_time < 0.6:
			_last_known_position = target.global_position  # it still hears which way you turned
			if target.velocity.length() > 1.0:
				_last_heading = Vector3(target.velocity.x, 0.0, target.velocity.z)
	nav.target_position = _last_known_position
	if thinks_ahead and _unseen_time > 0.3 and global_position.distance_to(_last_known_position) < 6.0:
		nav.target_position = _on_map(_last_known_position + _last_heading * 0.9)
	if global_position.distance_to(target.global_position) <= catch_distance:
		_hit(target, false)


## Host only: walk to a locker and, once there, force the player inside out.
func _go_to_hiding_spot(spot: HidingSpot) -> void:
	if spot.occupant == 0:
		_hide_spot = null
		return
	var front: Vector3 = spot.global_transform * Vector3(0, 0, 0.9)
	nav.target_position = front
	if global_position.distance_to(front) <= catch_distance + 0.6:
		_flush_hider(spot)


## Host only: the counter. DRAG hauls them out; OVERLOAD floods the locker.
func _flush_hider(spot: HidingSpot) -> void:
	var caught: Player = spot.server_drag_out()
	_hide_spot = null
	if caught and not caught.is_downed:
		_hit(caught, hiding_counter == HidingCounter.OVERLOAD)
	else:
		_wander_off()


## Host only: it got somebody. The first time it only tears at them, and for a moment it stands
## over the blood: that's when you run. The second time they're dead.
func _hit(player: Player, overload: bool) -> void:
	match player.downed.server_hit():
		"down":
			if overload:
				_overload_scare.rpc_id(player.name.to_int())
			else:
				_jump_scare.rpc_id(player.name.to_int())
			_wander_off()
		"hurt":
			_claw.rpc(player.name.to_int())
			take_stun(seconds_after_hit)
			_last_known_position = player.global_position
			_ignore_players_time = seconds_after_hit


## Host only: is there somebody hiding in a locker near this point? How far
## it can sense them depends on the monster's counter.
func _find_hiding_spot_near(point: Vector3) -> HidingSpot:
	var reach := _sweep_radius()
	if reach <= 0.0:
		return null
	var best: HidingSpot = null
	var best_distance := reach
	for node in get_tree().get_nodes_in_group("hiding_spots"):
		var spot := node as HidingSpot
		if spot == null or spot.occupant == 0:
			continue
		var distance := point.distance_to(spot.global_position)
		if distance <= best_distance:
			best = spot
			best_distance = distance
	return best


func _sweep_radius() -> float:
	match hiding_counter:
		HidingCounter.DRAG:
			return hiding_check_radius
		HidingCounter.OVERLOAD:
			return hiding_check_radius * 2.0
	return 0.0


func _think_wander() -> void:
	if state in [State.INVESTIGATE, State.SEARCH] and not _on_trail and _sniffing():
		return
	match state:
		State.PATROL:
			if _getting_restless():
				_go_prowling()
			elif nav.is_navigation_finished():
				_prowling = false
				_next_patrol_point()
		State.INVESTIGATE:
			if nav.is_navigation_finished():
				_start_search(_last_known_position)
		State.SEARCH:
			# On the way to search, it also checks lockers near where it lost you.
			var spot: HidingSpot = _find_hiding_spot_near(_last_known_position) if _timer > 0.0 else null
			if spot:
				_go_to_hiding_spot(spot)
			elif _timer <= 0.0:
				_calm = -rests_for
				_start_patrol()
			elif follows_scent and _follow_scent():
				pass
			elif nav.is_navigation_finished():
				_wander_near(_last_known_position)


## Nose to the floor: walk from mark to mark along a player's trail. False = nothing to smell.
func _follow_scent() -> bool:
	if _on_trail and not nav.is_navigation_finished():
		return true
	var mark := MonsterScent.follow(global_position, _scent_when)
	if mark.is_empty():
		_on_trail = false
		return false
	if not _on_trail:
		_timer = maxf(_timer, 6.0)  # found something: it won't give up just yet
	_on_trail = true
	_scent_when = mark.when
	nav.target_position = mark.at
	return true


## Nothing has happened for a while and the players are somewhere else: go and find them.
func _getting_restless() -> bool:
	if restless_after <= 0.0 or _prowling or _calm < restless_after or _ignore_players_time > 0.0:
		return false
	var nearest := _nearest_standing_player()
	return nearest != null and global_position.distance_to(nearest.global_position) > 20.0 \
			and not _fight_at(nearest.global_position)


## Are they busy fighting the others there (ward_fight.gd)? Then it stays away.
func _fight_at(point: Vector3) -> bool:
	for fight: WardFight in get_tree().get_nodes_in_group("ward_fight"):
		if fight.covers(point):
			return true
	return false


## It doesn't know where you are. It picks a spot 12 to 18 meters from somebody, that it can
## walk to and that they can't see, and has a look around there.
func _go_prowling() -> void:
	_calm = 0.0
	var player := _nearest_standing_player()
	var map := get_world_3d().navigation_map
	for i in 12:
		var way := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(12.0, 18.0)
		var spot := NavigationServer3D.map_get_closest_point(map, player.global_position + way)
		var far := spot.distance_to(player.global_position)
		if far < 10.0 or far > 22.0 or absf(spot.y - global_position.y) > 2.0:
			continue
		if not _can_walk_to(spot):
			continue
		_prowling = true
		nav.target_position = spot
		return
	_calm = restless_after - 6.0  # no good spot: try again soon


func _can_walk_to(spot: Vector3) -> bool:
	var path := NavigationServer3D.map_get_path(get_world_3d().navigation_map, global_position, spot, true)
	return not path.is_empty() and path[-1].distance_to(spot) < 2.0 and _path_is_open(path)


## Its map goes straight through doors. Don't set off towards one that it can't open.
func _path_is_open(path: PackedVector3Array) -> bool:
	for i in range(1, path.size()):
		var query := PhysicsRayQueryParameters3D.create(path[i - 1] + Vector3.UP * 1.2, path[i] + Vector3.UP * 1.2)
		query.exclude = [get_rid()]
		var door := get_world_3d().direct_space_state.intersect_ray(query).get("collider") as Door
		if door and door.is_locked():
			return false
	return true


func _nearest_standing_player() -> Player:
	var best: Player = null
	for player: Player in get_tree().get_nodes_in_group("players"):
		if player.is_downed or HidingSpot.is_hidden(player) or SafeRoom.is_safe(player):
			continue
		if best == null or global_position.distance_to(player.global_position) < global_position.distance_to(best.global_position):
			best = player
	return best


func _on_map(point: Vector3) -> Vector3:
	return NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, point)


## True while it stands and sniffs. Starts each time it arrives somewhere.
func _sniffing() -> bool:
	if _sniff_left > 0.0:
		_sniff_left -= get_physics_process_delta_time()
		return _sniff_left > 0.0
	if not nav.is_navigation_finished():
		_going = true
	elif _going and sniff_time > 0.0:
		_going = false
		_sniff_left = sniff_time
		return true
	return false


func _think_blocked(delta: float) -> void:
	if not is_instance_valid(_blocked_door) or _blocked_door.is_open \
			or not (_blocked_door.is_held() or _blocked_door.is_locked()):
		# Nobody is holding it any more: open it and carry on.
		if is_instance_valid(_blocked_door):
			_blocked_door.server_force_open()
		state = _state_before_block
		return
	_pound_timer -= delta
	if _pound_timer <= 0.0:
		_pound_timer = 1.0
		_blocked_door.pound()
	if _timer <= 0.0:
		# Give up and go somewhere far from this door.
		_blocked_door = null
		_ignore_doors_time = 3.0
		_patrol_index = _farthest_patrol_point_from(global_position)
		state = State.PATROL
		nav.target_position = _patrol_position(_patrol_index)


## Monster patrols a blocked path area until solo objective complete.
## Stays near the blocked area, reacts to nearby players but doesn't chase far.
func _think_blocked_path_patrol(delta: float) -> void:
	if not is_instance_valid(_blocked_path) or _blocked_path_cleared:
		# Path cleared, resume normal behavior
		_blocked_path = null
		_blocked_path_cleared = false
		_ignore_players_time = 0.0
		return
	
	# Check for nearby players (react to close threats)
	var nearby_player := senses.find_visible_player()
	if nearby_player and global_position.distance_to(nearby_player.global_position) <= 8.0:
		# Close player - investigate but don't full chase
		_investigate(nearby_player.global_position)
		_ignore_players_time = 2.0
		return
	
	# Check for noise near the blocked path
	var heard := senses.find_heard_player()
	if heard and global_position.distance_to(heard.global_position) <= 10.0:
		_investigate(heard.global_position)
		return
	
	# Patrol around the blocked path area
	if nav.is_navigation_finished():
		# Pick a new point near the blocked path
		var patrol_pos := _blocked_path.global_position + Vector3(
			randf_range(-5.0, 5.0),
			0.0,
			randf_range(-5.0, 5.0)
		)
		nav.target_position = patrol_pos


# ---------------------------------------------------------------- state changes

func _start_patrol() -> void:
	state = State.PATROL
	target = null
	_patrol_index = _nearest_patrol_point()
	nav.target_position = _patrol_position(_patrol_index)


## Host only: chase this player right now, no staring (the final chase).
func server_force_chase(player: Player) -> void:
	if not multiplayer.is_server():
		return
	_ignore_players_time = 0.0
	_start_stare(player)
	_timer = stare_time


## Host only: someone is climbing into a locker. If it can see them doing it,
## it remembers which one. OVERLOAD (the Wired) also feels them climb in from
## close range even without a clear line of sight.
func server_saw_hide(player: Player, spot: HidingSpot) -> void:
	if not multiplayer.is_server() or state in [State.DORMANT, State.STUNNED, State.DISTRACTED]:
		return
	var distance := global_position.distance_to(player.global_position)
	var noticed := senses.can_see(player) and distance < sees_hiding_within
	if hiding_counter == HidingCounter.OVERLOAD and distance < hiding_check_radius:
		noticed = true
	if noticed:
		_hide_spot = spot
		_chase(player)


func _investigate(position_to_check: Vector3) -> void:
	if state != State.INVESTIGATE or position_to_check.distance_to(_last_known_position) > 2.0:
		_sniff_left = 0.0  # something new to check
	state = State.INVESTIGATE
	_last_known_position = position_to_check
	nav.target_position = position_to_check


func _chase(player: Player) -> void:
	state = State.CHASE
	target = player
	_unseen_time = 0.0
	_last_known_position = player.global_position


## After catching someone it stalks off to the far end of its patrol, giving
## the others a chance to help them up (instead of camping the body).
func _wander_off() -> void:
	state = State.PATROL
	_calm = -rests_for
	_prowling = false
	target = null
	_ignore_doors_time = 0.0
	_patrol_index = _farthest_patrol_point_from(global_position)
	nav.target_position = _patrol_position(_patrol_index)
	_ignore_players_time = catch_cooldown


## Host only: set a blocked path area for solo splits.
## Monster will patrol this area until cleared by solo player completing objective.
func server_set_blocked_path(blocked_area: Node3D) -> void:
	if not multiplayer.is_server():
		return
	_blocked_path = blocked_area
	_blocked_path_cleared = false
	
	# Start patrolling the blocked area
	if is_instance_valid(_blocked_path):
		# Use the blocked area's position as patrol center
		nav.target_position = _blocked_path.global_position
		state = State.PATROL
		_ignore_players_time = 0.0


## Host only: clear the blocked path (called when solo objective complete)
func server_clear_blocked_path() -> void:
	if not multiplayer.is_server():
		return
	_blocked_path = null
	_blocked_path_cleared = true
	# Monster resumes normal behavior
	_ignore_players_time = 0.0


## Check if currently patrolling a blocked path
func is_blocking_path() -> bool:
	return is_instance_valid(_blocked_path) and not _blocked_path_cleared


func _start_search(around: Vector3) -> void:
	_going = true
	_on_trail = false
	_scent_when = 0.0
	_prowling = false
	state = State.SEARCH
	target = null
	_timer = search_time + minf(_escapes * learns, 12.0)
	_last_known_position = around
	nav.target_position = around


## Host only: something made a loud noise (a door, a flash, a heavy object).
func hear_noise(noise_position: Vector3, radius: float) -> void:
	if not multiplayer.is_server() or _ignore_players_time > 0.0 or _fight_at(noise_position):
		return
	var mode = GameState.voice_mode if GameState else "normal"
	
	# Warden hears walkie-talkies through walls (handled by voice_chat multiplier)
	# Dual hunt: both monsters get the noise (handled by voice_chat multiplier)
	
	if state in [State.PATROL, State.INVESTIGATE, State.SEARCH] \
			and global_position.distance_to(noise_position) <= radius:
		_investigate(noise_position)


## Host only: Echo mimic - voice position reported for stalking
func hear_voice_position(voice_position: Vector3) -> void:
	if not multiplayer.is_server():
		return
	# Only Echo (or monsters with mimic ability) should react
	if state in [State.PATROL, State.INVESTIGATE, State.SEARCH]:
		# Echo stores voice positions to mimic later
		_last_known_position = voice_position
		_investigate(voice_position)


## Host only: wake up (if asleep) and hunt this player. Used by chase
## triggers, like the Long Man bursting out of his cell.
## stare_seconds > 0: it first stands and stares at them that long.
func wake(target_player: Player, stare_seconds := 0.0) -> void:
	if not multiplayer.is_server():
		return
	if state == State.DORMANT and is_instance_valid(target_player):
		if stare_seconds > 0.0:
			_start_stare(target_player)
			_timer = stare_seconds
		else:
			_chase(target_player)


## Host only: a burning flare nearby. Go stare at it until it burns out.
func distract(flare_position: Vector3, seconds: float) -> void:
	if not multiplayer.is_server() or state in [State.DORMANT, State.STUNNED]:
		return
	if state != State.DISTRACTED:
		nav.target_position = flare_position
	state = State.DISTRACTED
	target = null
	_last_known_position = flare_position
	_timer = seconds


## Host only: the Journalist's flash hit us.
func stun(seconds: float) -> void:
	if not multiplayer.is_server():
		return
	if target:
		_last_known_position = target.global_position
	target = null
	state = State.STUNNED
	_timer = seconds * light_sensitivity
	velocity = Vector3.ZERO


## Host only: a gunshot hit us. Enough damage drives it off for a while,
## and every hit staggers it: it flinches and stops dead for a moment.
## armor_pierce (0..1): heavy melee hits a bit harder (extra damage).
func take_damage(amount: float, from: Node = null, armor_pierce := 0.0) -> void:
	if not multiplayer.is_server() or amount <= 0.0:
		return
	amount *= 1.0 + clampf(armor_pierce, 0.0, 1.0) * 0.5
	if state == State.DORMANT and from is Player:
		_chase(from as Player)
	health -= amount
	_hit_flash.rpc()
	if health <= 0.0:
		health = max_health
		_drive_off()
		return
	_stagger(clampf(amount * 0.03, 0.3, 1.0))


## Host only: a blade made it bleed: a few small hits over the next seconds.
func apply_bleed(ticks := 3, damage_per_tick := 4.0) -> void:
	if not multiplayer.is_server():
		return
	for i in ticks:
		await get_tree().create_timer(1.0).timeout
		if not is_inside_tree():
			return
		take_damage(damage_per_tick)


## Host only: a bullet made it flinch. No state change, so it goes right back
## to what it was doing once it recovers (guns stun, they never kill it).
func _stagger(seconds: float) -> void:
	if state == State.DORMANT:
		return
	if target and is_instance_valid(target):
		_last_known_position = target.global_position
	_stagger_time = maxf(_stagger_time, seconds)
	velocity = Vector3.ZERO


## Host only: a tranquilizer dart. Stuns for a flat time (no light bonus),
## but it doesn't do damage.
func take_stun(seconds: float) -> void:
	if not multiplayer.is_server():
		return
	_last_known_position = target.global_position if target else global_position
	target = null
	state = State.STUNNED
	_timer = seconds
	velocity = Vector3.ZERO


## Host only: hurt too badly — it flees to recover instead of being killed
## (so a chase can always come back later). A scripted ambusher leaves entirely.
func _drive_off() -> void:
	if leaves_when_beaten:
		_leave.rpc()
		return
	_last_known_position = global_position
	target = null
	state = State.STUNNED
	_timer = 4.0
	velocity = Vector3.ZERO
	_ignore_players_time = catch_cooldown


## Sent by the host when this monster is beaten and gone for good. Runs on every
## computer: it vanishes and stops thinking (the node stays, harmless).
@rpc("authority", "call_local", "reliable")
func _leave() -> void:
	set_physics_process(false)
	visible = false
	remove_from_group("monsters")
	var shape := get_node_or_null("CollisionShape3D") as CollisionShape3D
	if shape:
		shape.set_deferred("disabled", true)
	if has_node("SenseGlow"):
		$SenseGlow.visible = false


## Sent by the host when a shot lands, so everyone sees and hears it.
@rpc("authority", "call_local", "reliable")
func _hit_flash() -> void:
	if has_node("Screech"):
		$Screech.play()
	var spark := OmniLight3D.new()
	spark.light_color = Color(1.0, 0.9, 0.75)
	spark.light_energy = 7.0
	spark.omni_range = 3.5
	spark.position = Vector3(0.0, 0.9 if is_crawling() else 1.6, -0.4)
	add_child(spark)
	var tween := create_tween()
	tween.tween_property(spark, "light_energy", 0.0, 0.2)
	tween.tween_callback(spark.queue_free)


# ---------------------------------------------------------------- moving

func _move(delta: float) -> void:
	var speed := _current_speed()
	var direction := Vector3.ZERO
	if speed > 0.0:
		if state == State.CHASE and target and senses.can_see(target):
			# Close enough to see them: go straight for them.
			direction = target.global_position - global_position
		elif not nav.is_navigation_finished():
			direction = nav.get_next_path_position() - global_position
	direction.y = 0.0

	if direction.length() > 0.05:
		direction = _around_corners(direction.normalized(), delta)
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
		var wanted_yaw := atan2(-direction.x, -direction.z)
		rotation.y = lerp_angle(rotation.y, wanted_yaw, clampf(turn_speed * delta, 0.0, 1.0))
		_check_for_door()
	else:
		velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
	move_and_slide()


## Caught on a corner or a pipe? Step to the side for a moment, then the other side. If that
## doesn't help, go somewhere else.
func _around_corners(direction: Vector3, delta: float) -> Vector3:
	if _sidestep > 0.0:
		_sidestep -= delta
		return (direction * 0.25 + direction.cross(Vector3.UP) * _sidestep_way).normalized()
	if global_position.distance_to(_stuck_at) > 0.5:
		_stuck_at = global_position
		_stuck_for = 0.0
		_free_for += 1
		if _free_for > 6:  # (well away from it)
			_sidesteps = 0
		return direction
	_stuck_for += delta
	if _stuck_for > 0.6:
		_stuck_for = 0.0
		_sidesteps += 1
		_free_for = 0
		_sidestep_way = -_sidestep_way
		_sidestep = 0.25 + 0.15 * _sidesteps
		if _sidesteps >= 6:
			_sidesteps = 0
			if state == State.PATROL:
				_prowling = false
				_next_patrol_point()
			elif state in [State.INVESTIGATE, State.SEARCH]:
				_start_search(global_position)
	return direction


func _current_speed() -> float:
	if _sniff_left > 0.0 and state in [State.INVESTIGATE, State.SEARCH]:
		return 0.0
	if _stagger_time > 0.0:
		return 0.0
	match state:
		State.PATROL: return investigate_speed if _prowling else patrol_speed
		State.INVESTIGATE: return investigate_speed
		State.CHASE:
			if _chasing_for < speeds_up_over:
				return chase_speed * lerpf(0.55, 1.0, _chasing_for / speeds_up_over)
			return chase_speed
		State.SEARCH: return search_speed * (1.35 if _on_trail else 1.0)
		State.DISTRACTED: return investigate_speed
		State.STALK: return 0.0 if _is_watched else stalk_speed
	return 0.0


## A closed door in front of us: open it, or pound on it if someone holds it.
func _check_for_door() -> void:
	if _ignore_doors_time > 0.0:
		_ignore_doors_time -= get_physics_process_delta_time()
		return
	var door := door_probe.get_collider() as Door
	if door == null or door.is_open:
		return
	if door.is_held() or door.is_locked():
		_blocked_door = door
		_state_before_block = state
		state = State.BLOCKED
		_timer = give_up_on_door_time
		_pound_timer = 0.0
		velocity = Vector3.ZERO
	else:
		door.server_force_open()


# ---------------------------------------------------------------- patrol helpers

func _patrol_position(index: int) -> Vector3:
	if not patrol_points or patrol_points.get_child_count() == 0:
		return global_position
	return patrol_points.get_child(index % patrol_points.get_child_count()).global_position


func _next_patrol_point() -> void:
	if patrol_points and patrol_points.get_child_count() > 0:
		var count := patrol_points.get_child_count()
		for i in count:  # skip the ones behind a door it can't open
			_patrol_index = (_patrol_index + 1) % count
			if _can_walk_to(_patrol_position(_patrol_index)):
				break
	nav.target_position = _patrol_position(_patrol_index)


func _nearest_patrol_point() -> int:
	var best := 0
	if patrol_points:
		for i in patrol_points.get_child_count():
			if global_position.distance_to(_patrol_position(i)) \
					< global_position.distance_to(_patrol_position(best)):
				best = i
	return best


func _farthest_patrol_point_from(point: Vector3) -> int:
	var best := _nearest_patrol_point()
	if patrol_points:
		for i in patrol_points.get_child_count():
			if point.distance_to(_patrol_position(i)) > point.distance_to(_patrol_position(best)) \
					and _can_walk_to(_patrol_position(i)):
				best = i
	return best


func _wander_near(center: Vector3) -> void:
	var offset := Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0)) * search_radius
	var map := get_world_3d().navigation_map
	nav.target_position = NavigationServer3D.map_get_closest_point(map, center + offset)


# ---------------------------------------------------------------- used by abilities

## True while it's on all fours (hunting). It stands up while waiting,
## pounding on a door, or flashed.
func is_crawling() -> bool:
	return has_node("CrawlBody") and not (state in [State.DORMANT, State.BLOCKED, State.STUNNED, State.STARE, State.STALK])


## The point the camera flash aims at (its head).
func get_aim_point() -> Vector3:
	return global_position + Vector3(0.0, 1.1 if is_crawling() else 2.3, 0.0)


## Sent by the host to the player it just caught.
@rpc("authority", "call_local", "reliable")
func _jump_scare() -> void:
	$Visuals.play_jump_scare()


## Everyone hears it; the one who got hit sees the claws.
@rpc("authority", "call_local", "reliable")
func _claw(id: int) -> void:
	if has_node("Screech"):
		$Screech.play()
	var player := Player.find(get_tree(), id)
	if player and player.is_multiplayer_authority():
		player.velocity += (player.global_position - global_position).normalized() * 7.0
		$Visuals.play_claws()


## Sent by the host to a player it just flushed out of a hiding spot. The Wired
## floods the locker with current: a hard blue flash as they go down.
@rpc("authority", "call_local", "reliable")
func _overload_scare() -> void:
	$Visuals.play_jump_scare()
	var flash := OmniLight3D.new()
	flash.light_color = Color(0.55, 0.75, 1.0)
	flash.light_energy = 8.0
	flash.omni_range = 7.0
	flash.position.y = 1.6
	add_child(flash)
	var tween := create_tween()
	tween.tween_property(flash, "light_energy", 0.0, 0.45)
	tween.tween_callback(flash.queue_free)


## Only the Son's computer calls this, so only he sees the glow.
func set_sensed(sensed: bool) -> void:
	$SenseGlow.visible = sensed
