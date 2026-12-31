extends Label3D
## A warning sign that is only true until a puzzle is solved ("door held shut by water
## pressure"): a PuzzleGate output that hides it.


func puzzle_set(active: bool) -> void:
	if multiplayer.is_server():
		_set_done.rpc(active)


@rpc("authority", "call_local", "reliable")
func _set_done(value: bool) -> void:
	visible = not value
