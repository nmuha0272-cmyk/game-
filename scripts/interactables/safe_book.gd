extends Interactable
## The open book in the safe room: write in it to save the game. If the team goes down,
## everyone comes back here.

@export var checkpoint: Checkpoint


func _on_interact(_by: Player) -> void:
	GameState.server_reach_checkpoint(checkpoint)
	_scribble.rpc()


@rpc("authority", "call_local", "reliable")
func _scribble() -> void:
	($Sound as AudioStreamPlayer3D).play()
