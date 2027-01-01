class_name Goals
extends Node
## Tells you what to do next, in a few words at the top left. It shows when the goal changes, when
## you open your things (E) or the journal (J), and then gets out of the way. If the team is
## stuck on the same goal for a while, a tip appears under it. Also shows a button the first time
## you need it ("[F] Flashlight" when you stand in the dark, and so on).
##
## Every computer works this out for itself from what the team has done, so nothing is sent over
## the network, and it's right after loading a save too.

const TIP_AFTER := 150.0  # seconds on the same goal
const SHOWS_FOR := 9.0

## goal, tip, and how you know it's done: "gate:Name" (a puzzle in Puzzles), "gates:A,B" (all of
## them), or the name of a test below. A goal is also done when any later one is.
const GOALS: Array = [
	["Get through the gate", "One of you lifts it. Somebody else jams it open with the crowbar by the car.", "past_gate"],
	["Get inside the hospital", "The front door is jammed. Pry it open with a crowbar.", "inside"],
	["Turn the power on", "Look for the old terminal and the breaker near the front door.", "gate:EntrancePower"],
	["Get into the director's office", "The door code shows on his screen, but only while a tape plays AND somebody holds the power switch in the hall.", "gate:OfficeGate"],
	["Find the way down", "He hid something behind the filing cabinet. The lock needs a keycard.", "below"],
	["Open the power room", "It's right by the stairs. The reader wants a keycard: search the side rooms.", "gate:PowerDoorGate"],
	["Get the power back on", "Put fuel in the generator, then set the breakers like the picture on the wall.", "gate:PowerRestored"],
	["Follow Ethan into the tunnels", "The way is flooded. The pump room can drain it.", "gate:DrainGate"],
	["Wake up the elevator", "", "gate:ConsolesEnabled"],
	["Turn both keys at the same time", "One person at each console. Count out loud: 3, 2, 1.", "gate:DualKey"],
	["Get in the elevator!", "", "never"],
]
## What the elevator needs, as a list you can tick off.
const ELEVATOR: Array = [["PowerGate", "Power (2 fuses and the generator)"], ["OverrideRead", "The director's order"], ["ElevatorKeySlot", "The elevator key"],
	["DormBreakers", "The dorm breakers"], ["CommsGate", "An OK over the radio"],
	["BrakeSlot", "The brake handle"]]
## The way to the brake handle, step by step: [puzzle that ends the step, what to do, where (x and z)].
const HOSPITAL: Array = [["CallGate", "old hospital, past Ward Zero: answer every bell", Vector2(89.4, -49.0)], ["XrayBox", "find the 4 X-rays and hang them on the light box", Vector2(83.6, -9.5)],
	["CabinetGate", "the numbers open the surgeon's cabinet", Vector2(71.0, -6.5)], ["ShortcutGate", "bring it to the elevator: the way out is WEST", Vector2(53.0, -32.8)],
	["BrakeSlot", "put it in by the elevator", Vector2(41.4, -60.0)]]

static var _taught := {}  # buttons you've been shown since the game started

var _now := -1
var _time := 0.0
var _show := 0.0
var _check := 0.0
var _done_count := -1
var _box: VBoxContainer
var _goal: Label
var _tip: Label
var _keys: KeyPrompt
var _keys_for := 0.0
var _dark := 0.0
var _played := 0.0
var _puzzles: Node


func _ready() -> void:
	_puzzles = get_node_or_null("../Puzzles")
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_box = VBoxContainer.new()
	_box.position = Vector2(46, 40)
	_box.custom_minimum_size.x = 430
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_theme_constant_override("separation", 3)
	_box.modulate.a = 0.0
	layer.add_child(_box)
	_goal = Label.new()
	HudStyle.text(_goal, HudStyle.spaced(HudStyle.HEAD, 1), 25)
	_box.add_child(_goal)
	var line := ColorRect.new()
	line.color = HudStyle.RED
	line.custom_minimum_size = Vector2(46, 2)
	line.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_box.add_child(line)
	_tip = Label.new()
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	HudStyle.text(_tip, HudStyle.HEAD, 18, Color(HudStyle.BONE, 0.82))
	_box.add_child(_tip)
	_keys = KeyPrompt.new()
	_keys.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_keys.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_keys.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_keys.offset_top = -92.0
	_keys.offset_bottom = -58.0
	_keys.modulate.a = 0.0
	layer.add_child(_keys)


func _me() -> Player:
	for player: Player in get_tree().get_nodes_in_group("players"):
		if player.is_multiplayer_authority():
			return player
	return null


## The step of HOSPITAL the team is on (past the end: done).
func hospital_step() -> int:
	for i in HOSPITAL.size():
		if not _solved(HOSPITAL[i][0]) and not _solved("BrakeSlot"):
			return i
	return HOSPITAL.size()


## The goal the team is on (its place in GOALS).
func current() -> int:
	for i in range(GOALS.size() - 1, -1, -1):
		if _is_done(GOALS[i][2]):
			return mini(i + 1, GOALS.size() - 1)
	return 0


func _is_done(how: String) -> bool:
	if how.begins_with("gate:"):
		return _solved(how.substr(5))
	for player: Player in get_tree().get_nodes_in_group("players"):
		var at := player.global_position
		match how:
			"past_gate":
				if at.z < 21.0:
					return true
			"inside":
				if not OutsideLook.is_outside(at + Vector3.UP):
					return true
			"below":
				if at.y < -3.0:
					return true
	return false


func _solved(puzzle: String) -> bool:
	var node := _puzzles.get_node_or_null(puzzle) if _puzzles else null
	return node != null and node.get("is_active") == true


func _process(delta: float) -> void:
	var me := _me()
	var busy := GameState.menu_open or me == null or me.is_downed or not me.movement_enabled
	var looking: bool = me != null and (_things_open(me) or _journal_open())
	if me and not busy:
		_played += delta
		_time += delta
		_show -= delta
		_check -= delta
		if _check <= 0.0:
			_check = 0.5
			_look_again()
		_teach(me, delta)
	elif not looking:
		_keys_for = 0.0
	var up := me != null and (looking or (not busy and _show > 0.0))
	_box.modulate.a = move_toward(_box.modulate.a, 1.0 if up else 0.0, delta * 2.2)
	_keys.modulate.a = move_toward(_keys.modulate.a, 1.0 if _keys_for > 0.0 and not busy else 0.0, delta * 3.0)


func _things_open(_who: Player) -> bool:
	for bag: Control in get_tree().get_nodes_in_group("bag"):
		if bag.visible:
			return true
	return false


func _journal_open() -> bool:
	for journal: Control in get_tree().get_nodes_in_group("journal"):
		if journal.visible:
			return true
	return false


func _look_again() -> void:
	var next := maxi(current(), _now)  # (walking back to the car doesn't undo a goal)
	var done := 0
	if next < GOALS.size() and GOALS[next][2] == "gate:ConsolesEnabled":
		for need: Array in ELEVATOR:
			done += 10 if _solved(need[0]) else 0
		done += hospital_step()
	if next != _now:
		_now = next
		_done_count = done
		_time = 0.0
		_show = SHOWS_FOR
		_write(false)
	elif done != _done_count:
		_done_count = done
		_show = SHOWS_FOR
		_write(false)
	elif _time > TIP_AFTER:
		_time = 0.0
		_show = SHOWS_FOR + 5.0
		_write(true)


func _write(with_tip: bool) -> void:
	_goal.text = GOALS[_now][0]
	_tip.text = GOALS[_now][1] if with_tip else ""
	if GOALS[_now][2] == "gate:ConsolesEnabled":
		var lines: PackedStringArray = []
		for need: Array in ELEVATOR:
			var words: String = need[1]
			if need[0] == "BrakeSlot" and not _solved("BrakeSlot"):
				words += " (%s)" % HOSPITAL[hospital_step()][1]
			lines.append(("[x]  " if _solved(need[0]) else "[  ]  ") + words)
		_tip.text = "\n".join(lines)
	_tip.visible = not _tip.text.is_empty()


# ------------------------------------------------------------ buttons

func _teach(me: Player, delta: float) -> void:
	_keys_for -= delta
	var torch := me.get_node_or_null("Head/Flashlight") as Flashlight
	if torch == null:
		var found := me.find_children("*", "Flashlight", true, false)
		torch = found[0] if not found.is_empty() else null
	if torch:
		if torch.visible:
			_taught["flashlight"] = true
			if _keys.has_meta("flashlight"):
				_keys_for = 0.0
				_keys.remove_meta("flashlight")
		elif not _taught.has("flashlight"):
			_dark += delta * (3.0 if not OutsideLook.is_outside(me.global_position + Vector3.UP) else 1.0)
			if _dark > 4.0:
				_say([["flashlight", "Flashlight"]])
				_keys.set_meta("flashlight", true)
				_keys_for = 1.0  # (until you do it)
				return
	if _keys_for > 0.0:
		return
	if _played > 14.0 and not _taught.has("sprint"):
		_taught["sprint"] = true
		_say([["sprint", "Run (loud)"], ["crouch", "Sneak (quiet)"]])
	elif _played > 30.0 and not _taught.has("things"):
		_taught["things"] = true
		_say([["open_storage", "Your things"], ["journal", "Notes and tapes"], ["map", "Map"]])


func _say(buttons: Array) -> void:
	var words := ""
	for b: Array in buttons:
		words += "[%s] %s     " % [Settings.action_key_text(b[0]), b[1]]
	_keys.show_text(words.strip_edges())
	_keys_for = 7.0
