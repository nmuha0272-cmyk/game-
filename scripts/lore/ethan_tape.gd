class_name EthanTape
extends Interactable
## One of the cassette tapes Ethan left for Eli, still in the little recorder he took from the
## station's front desk. Press E: everybody nearby hears it (with subtitles), and it goes in the
## journal. Playing one makes noise, so look behind you first.
##
## His voice: put a recording in assets/audio/voice/ called ethan_tape_1.ogg (or .wav / .mp3), up
## to ethan_tape_7. Without one you hear the tape hiss and read the words.
##
## Tape 7 isn't there until all the others have been found. It isn't Ethan's.

const VOICE := "res://assets/audio/voice/ethan_tape_%d.%s"
const CLICK := preload("res://assets/audio/repair_click.wav")
const HISS := preload("res://assets/audio/radio_static.wav")
const LAST := 7
const HOW_MANY := 6

@export var number := 1
@export var hearing_range := 14.0
## How far away a monster can hear it.
@export var noise := 9.0

var entry: LoreEntry
var _playing := false
var _run := 0  # which time it's being played (so an old one knows it was stopped)
var _hiss := AudioStreamPlayer3D.new()
var _voice := AudioStreamPlayer3D.new()
var _reels: Array[Node3D] = []
var _dot: StandardMaterial3D
var _light := OmniLight3D.new()
var _clock := 0.0


func _ready() -> void:
	entry = Lore.get_entry("tape_ethan_%d" % number)
	_build()
	for sound: AudioStreamPlayer3D in [_hiss, _voice]:
		sound.position.y = 0.05
		sound.unit_size = 3.0
		sound.max_distance = hearing_range * 1.5
		add_child(sound)
	_hiss.stream = HISS
	_hiss.volume_db = -24.0
	for kind: String in ["ogg", "wav", "mp3"]:
		if ResourceLoader.exists(VOICE % [number, kind]):
			_voice.stream = load(VOICE % [number, kind])
			break
	if number == LAST:
		_show(false)
		GameState.journal_changed.connect(_look_for_the_others)
		_look_for_the_others()


## How many of Ethan's own tapes the team has found.
static func found() -> int:
	var count := 0
	for i in HOW_MANY:
		if "tape_ethan_%d" % (i + 1) in GameState.journal:
			count += 1
	return count


func _look_for_the_others() -> void:
	if visible or found() < HOW_MANY:
		return
	_show(true)
	_click(0.7)


func _show(there: bool) -> void:
	visible = there
	enabled = there
	(get_node("Shape") as CollisionShape3D).set_deferred("disabled", not there)


func get_prompt(_by: Player) -> String:
	if _playing:
		return "[E] Stop the tape"
	if entry.id in GameState.journal:
		return "[E] Play it again: %s" % entry.title
	return "[E] Play the tape"


func _on_interact(by: Player) -> void:
	if _playing:
		_stop.rpc()
		return
	var first := not entry.id in GameState.journal
	GameState.server_unlock_lore(entry.id, by.name.to_int())
	get_tree().call_group("monsters", "hear_noise", global_position, noise)
	_play.rpc(first)


@rpc("authority", "call_local", "reliable")
func _stop() -> void:
	_run += 1
	_playing = false
	_hiss.stop()
	_voice.stop()
	_click(0.9)
	get_tree().call_group("player_hud", "show_subtitle_near", global_position, hearing_range, "", "", 0.1)


@rpc("authority", "call_local", "reliable")
func _play(first: bool) -> void:
	_run += 1
	var mine := _run
	_playing = true
	_click(1.0)
	_hiss.play()
	if not await _wait(0.8, mine):
		return
	var lines := entry.text.split("\n", false)
	var letters := 0
	for line in lines:
		letters += _words(line)[1].length() + 14
	if _voice.stream:
		_voice.play()
	for line in lines:
		var said := _words(line)
		var seconds: float = 1.7 + 0.062 * said[1].length()
		if _voice.stream:  # shared out over the recording
			seconds = _voice.stream.get_length() * (said[1].length() + 14) / letters
		_subtitle(said[0], said[1], seconds)
		if not await _wait(seconds, mine):
			return
	_hiss.stop()
	_playing = false
	_click(0.9)
	if not first:
		return
	if number != LAST:
		get_tree().call_group("player_hud", "show_message", "Ethan's tapes: %d of %d" % [found(), HOW_MANY])
	# What they say about it.
	for line in entry.voice_line.split("\n", false):
		if not await _wait(0.7, mine):
			return
		var said := _words(line)
		var seconds: float = 1.7 + 0.062 * said[1].length()
		_subtitle(said[0], said[1], seconds)
		if not await _wait(seconds, mine):
			return


## "WHO: what they say" -> [who, what]
func _words(line: String) -> Array[String]:
	if line.begins_with("(") or not ":" in line:
		return ["", line]
	return [line.get_slice(":", 0).strip_edges().capitalize(), line.substr(line.find(":") + 1).strip_edges()]


func _subtitle(who: String, words: String, seconds: float) -> void:
	get_tree().call_group("player_hud", "show_subtitle_near", global_position, hearing_range, who, words, seconds)


## False when the tape was stopped (or the level went away) while waiting.
func _wait(seconds: float, mine: int) -> bool:
	await get_tree().create_timer(seconds).timeout
	return is_inside_tree() and mine == _run


func _click(pitch: float) -> void:
	var sound := AudioStreamPlayer3D.new()
	sound.stream = CLICK
	sound.pitch_scale = pitch
	sound.volume_db = -8.0
	sound.max_distance = 16.0
	sound.finished.connect(sound.queue_free)
	add_child(sound)
	sound.play()


func _process(delta: float) -> void:
	if not visible:
		return
	_clock += delta
	# A slow red blink, so you can find it in the dark. It stays on while it plays.
	var on := 1.0 if _playing or fmod(_clock, 2.4) < 0.22 else 0.0
	_dot.emission_energy_multiplier = 4.0 * on
	_light.light_energy = 0.35 * on
	if _playing:
		for reel in _reels:
			reel.rotate_y(-delta * 2.6)


## A flat 1980s recorder: speaker on the left, the tape behind a window, a row of keys in front.
func _build() -> void:
	var kit := ShapeKit.new()
	var shell := ShapeKit.surface("plaster", 5.0, Color(0.075, 0.072, 0.070), 0.7)
	var steel := ShapeKit.paint(Color(0.42, 0.41, 0.39), 0.35, 0.8)
	var dark := ShapeKit.paint(Color(0.012, 0.012, 0.013), 0.5)
	var paper := ShapeKit.paint(Color(0.62, 0.57, 0.44), 0.95)
	var tape := ShapeKit.paint(Color(0.055, 0.030, 0.018), 0.35)
	var white := ShapeKit.paint(Color(0.52, 0.50, 0.45), 0.6)
	var glass := ShapeKit.paint(Color(0.35, 0.40, 0.38, 0.16), 0.06)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	kit.box(Vector3(0, 0.024, 0), Vector3(0.150, 0.046, 0.262), shell)
	kit.box(Vector3(0, 0.024, 0), Vector3(0.153, 0.006, 0.265), steel)
	# speaker
	kit.box(Vector3(-0.004, 0.0475, -0.074), Vector3(0.112, 0.003, 0.092), dark)
	for i in 9:
		kit.box(Vector3(-0.004, 0.0495, -0.112 + i * 0.0095), Vector3(0.106, 0.003, 0.0035), steel)
	# the window, and the cassette under it with his label on
	kit.box(Vector3(-0.012, 0.0475, 0.050), Vector3(0.088, 0.003, 0.132), dark)
	kit.box(Vector3(-0.012, 0.0500, 0.050), Vector3(0.064, 0.004, 0.102), white)
	kit.box(Vector3(-0.030, 0.0524, 0.050), Vector3(0.022, 0.0012, 0.090), paper)
	kit.box(Vector3(-0.002, 0.0523, 0.050), Vector3(0.018, 0.0012, 0.052), tape)
	kit.box(Vector3(-0.012, 0.0560, 0.050), Vector3(0.088, 0.0015, 0.132), glass)
	# keys: six of them, the red one is "record"
	var red := ShapeKit.paint(Color(0.35, 0.020, 0.015), 0.45)
	for i in 6:
		kit.box(Vector3(0.060, 0.0510, -0.012 + i * 0.0215), Vector3(0.022, 0.009, 0.018), red if i == 0 else steel, Vector3(0, 0, -0.12))
	# the handle, folded down
	for z: float in [-0.120, 0.120]:
		kit.bar(Vector3(-0.076, 0.030, z), Vector3(-0.098, 0.012, z), 0.0045, steel, 6)
	kit.bar(Vector3(-0.098, 0.012, -0.120), Vector3(-0.098, 0.012, 0.120), 0.0065, dark, 8)
	kit.finish(self)
	for z: float in [0.028, 0.072]:
		var reel := Node3D.new()
		reel.position = Vector3(-0.002, 0.0530, z)
		add_child(reel)
		kit.ring(Vector3.ZERO, 0.0045, 0.0085, white)
		for k in 3:
			var a := k * TAU / 3.0
			kit.box(Vector3(cos(a), 0, sin(a)) * 0.0045, Vector3(0.004, 0.002, 0.0016), white, Vector3(0, -a, 0))
		kit.finish(reel)
		_reels.append(reel)
	var name_tag := Label3D.new()
	name_tag.text = ("E  %d" % number) if number != LAST else "E"
	name_tag.font_size = 40
	name_tag.pixel_size = 0.00056
	name_tag.outline_size = 0
	name_tag.shaded = true
	name_tag.modulate = Color(0.05, 0.05, 0.09)
	# (the last one is written backwards)
	name_tag.transform = Transform3D(Basis.from_euler(Vector3(-PI / 2, -PI / 2, 0)).scaled_local(Vector3(-1.0 if number == LAST else 1.0, 1, 1)), Vector3(-0.030, 0.0534, 0.050))
	name_tag.double_sided = true
	add_child(name_tag)
	_dot = ShapeKit.paint(Color(0.9, 0.03, 0.02), 0.4, 0.0, 1.0)
	var bulb := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.0042
	ball.height = 0.0084
	bulb.mesh = ball
	bulb.material_override = _dot
	bulb.position = Vector3(0.052, 0.0490, -0.060)
	add_child(bulb)
	_light.light_color = Color(1.0, 0.08, 0.04)
	_light.omni_range = 0.9
	_light.position = Vector3(0.052, 0.09, -0.060)
	add_child(_light)
	for part in find_children("*", "GeometryInstance3D", true, false):
		(part as GeometryInstance3D).visibility_range_end = 22.0
