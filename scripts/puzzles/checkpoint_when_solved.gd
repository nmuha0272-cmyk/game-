extends Node
## When this puzzle is solved, the team's checkpoint moves (so dying right after
## doesn't send everybody back across the level).

@export var puzzle: Node
@export var checkpoint: Checkpoint

var _age := 0.0


func _ready() -> void:
	puzzle.active_changed.connect(_on_changed)


func _process(delta: float) -> void:
	_age += delta


func _on_changed(active: bool) -> void:
	# (Right after a restart the solved puzzles are put back: that doesn't count.)
	if active and multiplayer.is_server() and _age > 3.0:
		GameState.server_reach_checkpoint(checkpoint)
