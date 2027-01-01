class_name NurseCall
extends PuzzleInput
## The nurses' call board in the old hospital. Press it once and the bells start: one room
## rings, the board shows WHO is calling, and somebody has to go there and pull the cord next to the bed.
## Who sleeps where is for the players to find out: cards by the beds, the rules on the desk, their ears.
## Then another room rings. Every cord you pull wakes one of the patients (ward_fight.gd); the wrong
## cord, or a bell that rings too long, wakes another one. After the last call every bell rings at once,
## and when the last of them is down, the board is solved.

const CALLS := 5
const PATIENCE := 40.0  ## seconds a bell may ring before it wakes somebody
const NAMES: Array[String] = ["AVERY", "BLOOM", "CRANE", "DOYLE"]  ## who sleeps in room 1 to 4
## The lamps on the board, from left to right (not in the order of the rooms).
const LAMPS: Array[int] = [3, 1, 4, 2]
const BELL := preload("res://assets/audio/call_bell.wav")
## What you find in each room when you get there (room 1 to 4).
const FOUND: Array[String] = ["The bed is empty. The sheets are still warm.", "The cord is wet. Something was chewing on it.",
	"The bell stops. Under the bed, somebody breathes out.", "You pull the cord. Above you, the bed creaks."]
const AGAIN := "It rang again. You were only just in here."

## The cords, room 1 first.
@export var cords: Array[Node] = []
@export var fight: WardFight

var ringing := 0  ## the room that calls (0 = none)
var answered := 0

var _order: Array[int] = []
var _wait := 0.0
var _late := 0.0
var _ending := false
var _blink := 0.0
var _bulbs: Array[StandardMaterial3D] = []
var _bells: Array[AudioStreamPlayer3D] = []


func _ready() -> void:
	super()
	var wood := ShapeKit.surface("wood", 1.4, Color(0.30, 0.21, 0.15))
	var kit := ShapeKit.new()
	kit.box(Vector3.ZERO, Vector3(1.3, 0.72, 0.06), wood)
	kit.box(Vector3(0, 0, 0.032), Vector3(1.16, 0.58, 0.01), ShapeKit.paint(Color(0.03, 0.03, 0.035), 0.5))
	_say("CALLING", Vector3(0, 0.20, 0.045), 40)
	for i in 4:
		var x := -0.42 + i * 0.28
		kit.tube(Vector3(x, 0.02, 0.042), 0.062, 0.02, ShapeKit.paint(Color(0.35, 0.28, 0.14), 0.4, 0.7), Vector3(PI / 2, 0, 0))
		var glow := ShapeKit.paint(Color(0.12, 0.03, 0.02), 0.3)
		glow.emission_enabled = true
		glow.emission = Color(1.0, 0.16, 0.05)
		_bulbs.append(glow)
		var bulb := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.046
		ball.height = 0.092
		bulb.mesh = ball
		bulb.material_override = glow
		bulb.position = Vector3(x, 0.02, 0.05)
		add_child(bulb)
		_say(NAMES[LAMPS[i] - 1], Vector3(x, -0.13, 0.045), 36)
	kit.finish(self)
	for cord in cords:
		var bell := AudioStreamPlayer3D.new()
		bell.stream = BELL
		bell.unit_size = 4.0
		bell.max_distance = 34.0
		cord.add_child(bell)
		_bells.append(bell)
	if not multiplayer.is_server():
		_request_state.rpc_id(1)


func _say(words: String, at: Vector3, big: int) -> void:
	var label := Label3D.new()
	label.text = words
	label.font_size = big
	label.pixel_size = 0.002
	label.modulate = Color(0.78, 0.72, 0.55)
	label.outline_size = 0
	label.shaded = true
	label.position = at
	add_child(label)


@rpc("any_peer", "reliable")
func _request_state() -> void:
	if multiplayer.is_server():
		_show.rpc_id(multiplayer.get_remote_sender_id(), ringing, answered, "")


func can_interact(_by: Player) -> bool:
	return enabled and not is_active and ringing == 0 and answered == 0 and _wait <= 0.0


func _on_interact(_by: Player) -> void:
	_order = [1, 2, 3, 4]
	_order.shuffle()
	_order.append(_order[randi() % 3])  # one of them calls twice
	_wait = 2.0
	_show.rpc(0, 0, "The board hums. Somewhere down the hall, a bell takes a breath.")


## Host only: somebody pulled the cord in this room.
func server_pulled(room: int) -> void:
	if is_active or _ending or ringing == 0:
		return
	if room != ringing:
		_show.rpc(ringing, answered, "The bell doesn't stop. Another bed creaks.")
		if fight.alive() < 2:
			fight.add(1)
		return
	var found := AGAIN if _order.slice(0, answered).has(room) else FOUND[room - 1]
	_wait = 4.0
	_show.rpc(0, answered + 1, found)
	if answered < CALLS:
		fight.add(1)


@rpc("authority", "call_local", "reliable")
func _show(room: int, count: int, words: String) -> void:
	if room != ringing:
		_late = 0.0
	ringing = room
	answered = count
	if not words.is_empty():
		get_tree().call_group("player_hud", "show_message", words)


@rpc("authority", "call_local", "reliable")
func _all_ring() -> void:
	_ending = true
	ringing = 0
	get_tree().call_group("player_hud", "show_message", "Every bell rings at once.")


func _on_active_changed(active: bool) -> void:
	if active:
		_ending = false
		ringing = 0
		answered = CALLS
		for bell in _bells:
			bell.stop()


func _process(delta: float) -> void:
	_blink += delta
	for i in 4:
		var on := _ending or ringing == i + 1
		var lit := _ending or ringing == LAMPS[i]
		_bulbs[i].emission_energy_multiplier = 5.0 if lit and fmod(_blink, 0.5) < 0.32 else 0.0
		if on and not _bells[i].playing:
			_bells[i].pitch_scale = 0.96 + i * 0.03
			_bells[i].play()
		elif not on and _bells[i].playing:
			_bells[i].stop()
	if not multiplayer.is_server() or is_active:
		return
	if ringing > 0:
		_late += delta
		if _late > PATIENCE:
			_late = 0.0
			if fight.alive() == 0:
				fight.add(1)
	elif _wait > 0.0:
		_wait -= delta
		if _wait > 0.0:
			return
		if _ending:
			_wait = 0.5
			if fight.is_clear():
				server_set_active(true)
		elif answered >= CALLS:
			_wait = 4.5
			fight.add(2)
			_all_ring.rpc()
		else:
			_show.rpc(_order[answered], answered, "")
