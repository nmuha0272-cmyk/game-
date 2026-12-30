extends Interactable
## The broken soda machine in Ward Zero. Kick it: it's loud (monsters hear it). Every third
## kick a can falls out, and you get your breath back.

const BANG := preload("res://assets/audio/door_pound.wav")

var _kicks := 0


func _on_interact(by: Player) -> void:
	_kicks += 1
	_kick.rpc(by.name.to_int(), _kicks % 3 == 0)
	get_tree().call_group("monsters", "hear_noise", global_position, 14.0)


@rpc("authority", "call_local", "reliable")
func _kick(id: int, can: bool) -> void:
	var sound := $Sound as AudioStreamPlayer3D
	sound.stream = BANG
	sound.pitch_scale = randf_range(1.2, 1.5)
	sound.play()
	var who := Player.find(get_tree(), id)
	if who == null or not who.is_multiplayer_authority():
		return
	if can:
		var breath := who.get_node_or_null("Stamina") as Stamina
		if breath:
			breath.current = breath.max_stamina
			breath.changed.emit(breath.current, breath.max_stamina)
	get_tree().call_group("player_hud", "show_message",
			"VOLT COLA. Best before 1979. You drink it anyway." if can else "BANG. That was loud. Nothing came out.")
