extends Interactable
## Chew a leaf: your wounds close, your hands stop shaking and you get your breath back.


func _on_interact(by: Player) -> void:
	by.downed.server_set_hurt(false)
	_chew.rpc(by.name.to_int())


@rpc("authority", "call_local", "reliable")
func _chew(id: int) -> void:
	($Sound as AudioStreamPlayer3D).play()
	var who := Player.find(get_tree(), id)
	if who == null or not who.is_multiplayer_authority():
		return
	for part in who.get_children():
		if part is Stamina:
			part.current = part.max_stamina
			part.changed.emit(part.current, part.max_stamina)
		elif "fear" in part:
			part.fear = 0.0
	get_tree().call_group("player_hud", "show_message", "It tastes awful. But the pain fades and your hands stop shaking.")
