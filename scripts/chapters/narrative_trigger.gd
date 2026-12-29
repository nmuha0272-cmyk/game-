extends Area3D
## Narrative trigger for Chapter 1 story beats.
## Place in the scene where specific story moments should trigger.

@export var trigger_type := "MENTOR_INTRO"
@export var checkpoint_order := 0
@export var requires_character: int = Characters.Id.NONE
@export var only_once := true

var _triggered := false

signal narrative_event(event_name: String)


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	# If this is a checkpoint-based trigger, listen for checkpoint reached
	if checkpoint_order > 0:
		# Restarted from this checkpoint (or a later one): it was already said.
		_triggered = GameState.checkpoint_order >= checkpoint_order
		# Find checkpoint nodes and connect
		for checkpoint in get_tree().get_nodes_in_group("checkpoints"):
			checkpoint.reached.connect(_on_checkpoint_reached)


func _on_body_entered(body: Node3D) -> void:
	if _triggered and only_once:
		return
	# Only a player walking in counts (walls and floors overlap these too).
	if not body is Player:
		return
	if requires_character != Characters.Id.NONE and (body as Player).character != requires_character:
		return
	_trigger()


func _on_checkpoint_reached(checkpoint: Checkpoint) -> void:
	if _triggered and only_once:
		return
	if checkpoint.order >= checkpoint_order:
		_trigger()


func _trigger() -> void:
	if _triggered and only_once:
		return
	_triggered = true
	narrative_event.emit(trigger_type)
	
	match trigger_type:
		"MENTOR_INTRO":
			_mentor_intro()
		"MENTOR_STAIRWELL":
			_mentor_stairwell()
		"ELI_LEG_INJURY":
			_eli_leg_injury()
		"ELI_RESCUE":
			_eli_rescue()
		"VIGIL_SURVEILLANCE":
			_vigil_surveillance()
		"ELI_COLE_PROMISE":
			_eli_cole_promise()


func _mentor_intro() -> void:
	_talk([
		["Cole", "Stay close, all of you. This place takes things from people.", 4.5],
		["Eli", "It already took Ethan.", 3.5],
		["Cole", "Then we take him back.", 3.5],
	])


func _mentor_stairwell() -> void:
	_talk([
		["Cole", "Flashlights drain faster down here. Watch your battery, kid.", 4.5],
		["Eli", "There's chalk on the wall. An E... that's how Ethan signs everything.", 5.0],
		["Eli", "And a number next to it. He's leaving me a trail.", 4.5],
		["Cole", "Then remember every number you see.", 4.0],
	])


## Eli's leg gets caught for a few seconds. It always comes free by itself, so
## nobody can get stuck here (not even when playing alone).
func _eli_leg_injury() -> void:
	var eli := _find_eli()
	if not eli:
		return
	_talk([
		["Eli", "AHH! My leg - something's got my leg!", 3.0],
		["Cole", "It's bed wire. Hold still... got it. Can you walk?", 4.0],
		["Eli", "I can walk. Look at the wire. Somebody set this up to catch something.", 5.0],
		["Eli", "Ethan. He was hiding in here.", 4.0],
	])
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.1, 0.1)
	light.light_energy = 0.5
	light.omni_range = 1.5
	light.position = Vector3(0, 0.5, 0)
	eli.add_child(light)
	var before := eli.speed_multiplier
	eli.speed_multiplier = 0.1
	await get_tree().create_timer(5.0).timeout
	if is_instance_valid(eli):
		eli.speed_multiplier = before
	if is_instance_valid(light):
		light.queue_free()


func _eli_rescue() -> void:
	_talk([
		["Eli", "Cole. That thing back there... it looked right at me. Like it knew me.", 5.0],
		["Cole", "It's been down here a long time. Don't look at it for long.", 4.5],
	])


func _vigil_surveillance() -> void:
	_talk([
		["Cole", "Eli. I saw your name in the personnel files. Yours and Ethan's.", 5.0],
		["Eli", "We were five when this place closed. Why would they have a file on us?", 5.0],
		["Nora", "There's a stamp on it. VIGIL. My informant said they never stopped watching.", 5.0],
		["Eli", "So they knew Ethan was coming. And they let him walk right in.", 5.0],
	])


func _eli_cole_promise() -> void:
	_talk([
		["Eli", "You used to work here. You knew what was down here when Ethan went missing.", 5.0],
		["Cole", "I knew. I should have told you the day he left.", 4.5],
		["Eli", "Why didn't you?", 3.0],
		["Cole", "Because you'd have come alone. Just like he did.", 4.5],
		["Cole", "I'm not losing both of you. We go down, we get your brother, we go home.", 5.5],
	])


## Plays a conversation: one line after the other, each long enough to read.
## Only one conversation at a time; the next one waits for its turn.
func _talk(lines: Array) -> void:
	var chapter := get_parent()
	while chapter.get_meta("talking", false):
		await get_tree().create_timer(0.5).timeout
	chapter.set_meta("talking", true)
	for line: Array in lines:
		_show_dialogue(line[0], line[1], line[2])
		await get_tree().create_timer(line[2] + 0.3).timeout
	chapter.set_meta("talking", false)


func _show_dialogue(speaker: String, text: String, duration: float) -> void:
	# Everyone near the speaker hears it. If nobody plays that character (solo,
	# or a small team), it's heard next to the first player instead.
	var speaker_player := _find_player_by_character_name(speaker)
	if speaker_player == null:
		speaker_player = get_tree().get_first_node_in_group("players") as Player
	var where := speaker_player.global_position if speaker_player else global_position
	# The triggers only exist on the host, so send the line to every player.
	GameState.server_say(speaker, text, duration, where, 30.0)


func _find_eli() -> Player:
	for player in get_tree().get_nodes_in_group("players"):
		if player.character == Characters.Id.SON:
			return player
	return null


func _find_cole() -> Player:
	for player in get_tree().get_nodes_in_group("players"):
		if player.character == Characters.Id.GUARD:
			return player
	return null


func _find_player_by_character(char_id: int) -> Player:
	for player in get_tree().get_nodes_in_group("players"):
		if player.character == char_id:
			return player
	return null


func _find_player_by_character_name(speaker_name: String) -> Player:
	var char_id := Characters.Id.NONE
	match speaker_name:
		"Eli", "Son":
			char_id = Characters.Id.SON
		"Nora", "Journalist":
			char_id = Characters.Id.JOURNALIST
		"Walter", "Engineer":
			char_id = Characters.Id.ENGINEER
		"Cole", "Guard":
			char_id = Characters.Id.GUARD
	if char_id == Characters.Id.NONE:
		return null
	return _find_player_by_character(char_id)