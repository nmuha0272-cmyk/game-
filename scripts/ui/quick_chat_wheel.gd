extends CanvasLayer
## Quick chat for players without a microphone: hold the right mouse button, move the mouse
## towards what you want to say, let go. Let go in the middle to say nothing.
##
## You can keep walking while it's open; only looking around stops. The lines and the sending are
## in game_state.gd (QUICK_CHAT): this node only exists on your own computer, so it can't send.

const RING := 168.0       ## how far the words are from the middle
const HUB := 62.0
const MOUSE_REACH := 90.0 ## how far you have to move the mouse, at most
const DEAD_ZONE := 26.0

var is_open := false
var picked := -1

var _mouse := Vector2.ZERO  # (the real mouse is locked to the middle while you play)
var _wheel: Control
var _shown := 0.0
var _font: Font
var _grow: Array[float] = []

@onready var _player: Player = get_parent().player


func _ready() -> void:
	layer = 5
	_font = HudStyle.spaced(HudStyle.HEAD, 1)
	_grow.resize(GameState.QUICK_CHAT.size())
	_grow.fill(0.0)
	_wheel = Control.new()
	_wheel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_wheel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wheel.draw.connect(_draw_wheel)
	_wheel.hide()
	add_child(_wheel)


func _can_open() -> bool:
	return not GameState.menu_open and not _player.is_downed and _player.movement_enabled \
			and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED


# (_input comes first: nothing on the screen can swallow the button, and the camera never sees
# the mouse moves while the wheel is open.)
func _input(event: InputEvent) -> void:
	if not is_open:
		if event.is_action_pressed("quick_chat") and not event.is_echo() and _can_open():
			is_open = true
			picked = -1
			_mouse = Vector2.ZERO
			_wheel.show()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		_mouse = (_mouse + event.relative).limit_length(MOUSE_REACH)
		_pick()
		get_viewport().set_input_as_handled()
	elif event.is_action_released("quick_chat"):
		_say()
		get_viewport().set_input_as_handled()


## Which word are you pointing at? 0 is at the top, then clockwise.
func _pick() -> void:
	var before := picked
	picked = -1
	if _mouse.length() >= DEAD_ZONE:
		var part := TAU / GameState.QUICK_CHAT.size()
		picked = posmod(roundi((_mouse.angle() + PI / 2.0) / part), GameState.QUICK_CHAT.size())
	if picked != before and picked >= 0:
		_wheel.queue_redraw()


func _say() -> void:
	is_open = false
	if picked >= 0:
		GameState.request_quick_chat(picked)


func _process(delta: float) -> void:
	# A menu opened, you went down, or the game lost the mouse: put it away without saying anything.
	if is_open and not _can_open():
		is_open = false
		picked = -1
	_shown = move_toward(_shown, 1.0 if is_open else 0.0, delta * 9.0)
	if _shown <= 0.0:
		_wheel.hide()
		return
	for i in _grow.size():
		_grow[i] = move_toward(_grow[i], 1.0 if i == picked else 0.0, delta * 10.0)
	_wheel.queue_redraw()


func _draw_wheel() -> void:
	var middle := _wheel.size / 2.0
	var show := smoothstep(0.0, 1.0, _shown)
	var size := 0.88 + 0.12 * show
	_wheel.draw_set_transform(middle, 0.0, Vector2.ONE * size)
	var count: int = GameState.QUICK_CHAT.size()
	var part := TAU / count
	_wheel.draw_arc(Vector2.ZERO, RING, 0.0, TAU, 96, Color(0.02, 0.022, 0.025, 0.62 * show), 92.0, true)
	for i in count:
		var angle := part * i - PI / 2.0
		var way := Vector2.from_angle(angle)
		var edge := Vector2.from_angle(angle + part / 2.0)
		_wheel.draw_line(edge * (RING - 46.0), edge * (RING + 46.0), Color(HudStyle.BONE, 0.10 * show), 1.0, true)
		var on := _grow[i]
		if on > 0.0:
			_wheel.draw_arc(Vector2.ZERO, RING, angle - part / 2.0, angle + part / 2.0, 24, Color(HudStyle.RED, 0.42 * on * show), 92.0, true)
			_wheel.draw_arc(Vector2.ZERO, RING + 47.0, angle - part / 2.0, angle + part / 2.0, 24, Color(HudStyle.BONE, 0.9 * on * show), 2.0, true)
		var words := (GameState.QUICK_CHAT[i] as String).split(" ")
		var lines: Array = [GameState.QUICK_CHAT[i]] if GameState.QUICK_CHAT[i].length() < 8 else [words[0], " ".join(words.slice(1))]
		for k in lines.size():
			_words(lines[k], way * RING + Vector2(0, 6.0 + (k - (lines.size() - 1) / 2.0) * 21.0), 17, Color(HudStyle.BONE, (0.72 + 0.28 * on) * show))
	_wheel.draw_circle(Vector2.ZERO, HUB, Color(0.02, 0.022, 0.025, 0.62 * show), true, -1.0, true)
	_words("LET GO" if picked >= 0 else "SAY", Vector2(0, -3), 15, Color(HudStyle.BONE, 0.6 * show))
	_words("to say it" if picked >= 0 else "what?", Vector2(0, 17), 15, Color(HudStyle.BONE, 0.6 * show))
	if _mouse.length() > 4.0:
		_wheel.draw_circle(_mouse.normalized() * (HUB + 8.0), 4.0, Color(HudStyle.BONE, 0.9 * show), true, -1.0, true)


func _words(text: String, at: Vector2, size: int, color: Color) -> void:
	var wide := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_wheel.draw_string(_font, at - Vector2(wide / 2.0, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
