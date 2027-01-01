extends Node
## Solving this puzzle brings the monster: a few seconds later it comes out of the dark at
## `spot` and runs at whoever is closest. Only the first time, not when a saved game is put back.

@export var puzzle: PuzzleGate
@export var monster: Monster
@export var spot: Marker3D
@export var delay := 6.0
@export var message := ""
## Nobody may stand closer to the spot than this, or the monster starts from where it is.
@export var far_enough := 9.0


func _ready() -> void:
	if puzzle:
		puzzle.active_changed.connect(_solved)


func _solved(active: bool) -> void:
	# (`_was_solved` is already true when a save or a checkpoint puts the puzzle back.)
	if not active or not multiplayer.is_server() or puzzle._was_solved:
		return
	get_tree().call_group("ward_fight", "server_stop")
	await get_tree().create_timer(delay).timeout
	if not is_inside_tree() or not is_instance_valid(monster):
		return
	var who: Player = null
	var near := INF
	for player: Player in get_tree().get_nodes_in_group("players"):
		var away := player.global_position.distance_to(spot.global_position)
		if not player.is_downed and away < near:
			near = away
			who = player
	if who == null:
		return
	if near > far_enough:
		monster.global_position = spot.global_position
		monster.velocity = Vector3.ZERO
	if monster.state == Monster.State.DORMANT:
		monster.wake(who, 1.6)
	else:
		monster.server_force_chase(who)
	if not message.is_empty():
		GameState.server_announce(message)
