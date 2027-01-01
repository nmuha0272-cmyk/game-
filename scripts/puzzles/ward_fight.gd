class_name WardFight
extends Node
## The fights in the old hospital. Every bell you answer and every X-ray you take wakes somebody
## up, so one of you fights while another one does the puzzle. This decides how many come, where they
## get up, and when it's over. Host only (the enemies tell everybody else themselves).
##
## With more players there are more of them. Somebody without a weapon can also just run: after a while
## they give up.

const GIVES_UP := 70.0
## While a fight is on, the big monster doesn't come to the noise from in here. One problem at a time.
const AREA := Rect2(50, -57, 44, 54)  # x, z

@export var enemies: Array[Node] = []
## Marker3Ds where they can get up.
@export var spots: Node3D
@export var slowest := 3.6
@export var fastest := 5.2

var _coming := 0
var _wait := 0.0
var _check := 0.0
var _told := false
var _nobody := 0.0  # seconds without a place for the next one
var _stuck := {}  # enemy -> [where it was, for how long]


func _ready() -> void:
	add_to_group("ward_fight")


## Host only: this many more, for one player (more players: more of them).
func add(many: int, words := "") -> void:
	if not multiplayer.is_server():
		return
	var team := get_tree().get_nodes_in_group("players").size()
	_coming += ceili(many * (1.0 + 0.5 * (team - 1)))
	_wait = maxf(_wait, 1.2)
	if not _told:
		_told = true
		words = "Something gets up."
	if not words.is_empty():
		GameState.server_announce(words)


func film_taken() -> void:
	add(1)


func films_hung() -> void:
	add(2, "The light box buzzes. They want their bones back.")


## Host only: everybody who's still up goes away (the Creep is coming: they don't want to be here either).
func server_stop() -> void:
	_coming = 0
	for enemy: WardEnemy in enemies:
		enemy.server_retire()


func alive() -> int:
	return enemies.filter(func(enemy: WardEnemy) -> bool: return enemy.is_up()).size()


func is_clear() -> bool:
	return _coming == 0 and alive() == 0


func covers(at: Vector3) -> bool:
	return not is_clear() and at.y < -3.0 and AREA.has_point(Vector2(at.x, at.z))


func _standing() -> Array:
	return get_tree().get_nodes_in_group("players").filter(func(player: Player) -> bool: return not player.is_downed)


func _process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	_wait -= delta
	if _coming > 0 and _wait <= 0.0:
		_wait = 0.5
		var at_once := mini(1 + get_tree().get_nodes_in_group("players").size(), enemies.size())
		if alive() < at_once:
			_nobody += 0.5
			if _bring_one():
				_coming -= 1
				_wait = 2.5
				_nobody = 0.0
			elif _nobody > 30.0 and not _standing().is_empty():
				# Nowhere to get up (everybody hides in the safe room, say): never keep the door shut for that.
				_coming -= 1
				_nobody = 0.0
	_check -= delta
	if _check <= 0.0:
		_check = 1.0
		_look_after_them()


func _bring_one() -> bool:
	var at: Variant = _find_spot()
	if at == null:
		return false
	for enemy: WardEnemy in enemies:
		if enemy.is_free():
			_stuck.erase(enemy)
			enemy.server_appear(at, randf_range(slowest, fastest))
			return true
	return false


## Near somebody, but not right next to anybody, where it can walk to them. Best where nobody is looking.
func _find_spot() -> Variant:
	var players := _standing().filter(func(player: Player) -> bool: return not SafeRoom.is_safe(player))
	if players.is_empty():
		return null
	var prey: Player = players.pick_random()
	var best: Variant = null
	var best_score := INF
	for spot: Marker3D in spots.get_children():
		var at := spot.global_position
		var near := INF
		for player: Player in players:
			near = minf(near, player.global_position.distance_to(at))
		if near < (5.0 if _nobody < 6.0 else 2.5) or near > 30.0 or enemies.any(func(enemy: WardEnemy) -> bool: return enemy.visible and enemy.global_position.distance_to(at) < 1.2):
			continue
		if not _walkable(at, prey.global_position):
			continue
		var score := absf(near - 9.0) + randf() * 5.0 + (9.0 if _seen(at, players) else 0.0)
		if score < best_score:
			best_score = score
			best = at
	return best


func _walkable(from: Vector3, to: Vector3) -> bool:
	var path := NavigationServer3D.map_get_path(spots.get_world_3d().navigation_map, from, to, true)
	return not path.is_empty() and path[-1].distance_to(to) < 2.0 and (enemies[0] as WardEnemy)._path_is_open(path)


func _seen(at: Vector3, players: Array) -> bool:
	for player: Player in players:
		var way := at - player.global_position
		if (-player.global_basis.z).dot(way.normalized()) < 0.5:
			continue
		var query := PhysicsRayQueryParameters3D.create(player.global_position + Vector3.UP * 1.5, at + Vector3.UP)
		query.exclude = [player.get_rid()]
		if spots.get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			return true
	return false


## Nobody gets lost: one that is stuck or left behind gets up somewhere closer.
func _look_after_them() -> void:
	for enemy: WardEnemy in enemies:
		if not enemy.is_up() or enemy.target == null:
			_stuck.erase(enemy)
			continue
		if enemy.alive_for > GIVES_UP:
			enemy.server_retire()
			continue
		var was: Array = _stuck.get(enemy, [enemy.global_position, 0])
		var far := enemy.global_position.distance_to(enemy.target.global_position)
		if enemy.global_position.distance_to(was[0]) > 0.7 or far < 2.5:
			was = [enemy.global_position, 0]
		else:
			was[1] += 1
		_stuck[enemy] = was
		if was[1] >= 5 or far > 34.0:
			var at: Variant = _find_spot()
			if at != null:
				_stuck.erase(enemy)
				enemy.server_appear(at, enemy.chase_speed)
