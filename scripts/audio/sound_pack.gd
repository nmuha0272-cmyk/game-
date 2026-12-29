class_name SoundPack
extends RefCounted
## The downloaded sound effects (tools/make_sound_pack.py puts them in
## assets/audio/pack/). They aren't in the public project, so everything that uses
## one also has a sound of our own to fall back on, or stays quiet.

const FOLDER := "res://assets/audio/pack/%s.wav"


static func has(sound: String) -> bool:
	return ResourceLoader.exists(FOLDER % sound)


## One of these sounds at random, or `fallback` when none of them are there.
static func pick(sounds: Array, fallback: AudioStream = null) -> AudioStream:
	var there := sounds.filter(func(sound: String) -> bool: return has(sound))
	if there.is_empty():
		return fallback
	return load(FOLDER % there.pick_random()) as AudioStream


## A sound that goes round and round (the car's engine).
static func looped(sound: String) -> AudioStream:
	var stream := pick([sound]) as AudioStreamWAV
	if stream == null:
		return null
	stream = stream.duplicate()
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = int(stream.get_length() * stream.mix_rate)
	return stream


## Plays a sound once, not from any place in the world. Cleans itself up.
static func play(parent: Node, stream: AudioStream, volume_db := 0.0, pitch := 1.0) -> void:
	if stream == null or not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch
	parent.add_child(player)
	player.play()
	player.finished.connect(player.queue_free)
