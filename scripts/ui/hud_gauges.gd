class_name HudGauges
extends Control
## Bottom left: the flashlight's battery (five cells) and your ability (a thin
## line that fills up again). Both fade away while nothing is happening.

var player: Player
var ability_holder: Node

var _alpha := 1.0
var _awake := 5.0
var _last_charge := 1.0
var _last_on := false
var _last_ready := true
var _name_font: Font


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(260, 74)


func _ready() -> void:
	_name_font = HudStyle.spaced(HudStyle.HEAD, 2)


func wake(seconds := 4.0) -> void:
	_awake = maxf(_awake, seconds)


func _process(delta: float) -> void:
	if player == null:
		return
	var charge := player.flashlight.charge
	var on := player.flashlight.visible
	var ability: Ability = ability_holder.ability
	var ready := ability == null or ability.is_ready_to_use()
	if on != _last_on or ready != _last_ready or floorf(charge * 5.0) != floorf(_last_charge * 5.0):
		wake()
	if not ready or charge < player.flashlight.low_battery:
		wake(1.0)
	if player.downed.is_hurt:
		wake(1.0)
	_last_on = on
	_last_ready = ready
	_last_charge = charge
	_awake -= delta
	_alpha = move_toward(_alpha, 1.0 if _awake > 0.0 else 0.0, delta * (5.0 if _awake > 0.0 else 0.8))
	modulate.a = _alpha
	visible = _alpha > 0.01
	if visible:
		queue_redraw()


func _draw() -> void:
	if player == null:
		return
	var charge := player.flashlight.charge
	var low := charge < player.flashlight.low_battery
	var blink := low and fmod(Time.get_ticks_msec() / 1000.0, 1.0) > 0.6
	if player.downed.is_hurt:
		# A heart line that jumps, like on a monitor.
		var line := PackedVector2Array()
		var now := Time.get_ticks_msec() / 1000.0 * 1.15
		for i in 37:
			var beat := fposmod(i / 36.0 * 1.6 - now, 1.0)
			var jump := 11.0 * exp(-pow((beat - 0.5) * 26.0, 2.0)) - 6.0 * exp(-pow((beat - 0.57) * 26.0, 2.0))
			line.append(Vector2(i * 2.0, -18.0 - jump))
		draw_polyline(line, Color(0, 0, 0, 0.5), 4.0)
		draw_polyline(line, HudStyle.RED, 1.8, true)
		_words(Vector2(86, -12), "HURT", HudStyle.RED)
	# The battery.
	var at := Vector2(0, 8)
	var color := HudStyle.RED if low else HudStyle.BONE
	draw_rect(Rect2(at + Vector2(-3, -3), Vector2(78, 22)), Color(0, 0, 0, 0.4))
	draw_rect(Rect2(at, Vector2(68, 16)), Color(color, 0.75), false, 1.0)
	draw_rect(Rect2(at + Vector2(69, 4), Vector2(3, 8)), Color(color, 0.75))
	for i in 5:
		var full := clampf(charge * 5.0 - i, 0.0, 1.0)
		if full > 0.0 and not blink:
			draw_rect(Rect2(at + Vector2(3 + i * 13, 3), Vector2(10.0 * full, 10)), Color(color, 0.95 if player.flashlight.visible else 0.45))
	_words(at + Vector2(86, 14), "FLASHLIGHT", color)
	# The ability.
	var ability: Ability = ability_holder.ability
	if ability == null:
		return
	at = Vector2(0, 42)
	var ready := ability.is_ready_to_use()
	_words(at + Vector2(86, 14), String(ability.ability_name).to_upper(), HudStyle.BONE if ready else HudStyle.DIM)
	draw_rect(Rect2(at + Vector2(0, 7), Vector2(72, 3)), Color(0, 0, 0, 0.6))
	var total := maxf(ability.cooldown_left, 0.001)
	_longest = maxf(_longest, total) if not ready else 0.001
	var part := 1.0 if ready else 1.0 - ability.cooldown_left / maxf(_longest, 0.001)
	draw_rect(Rect2(at + Vector2(0, 7), Vector2(72.0 * part, 3)), HudStyle.AMBER if ready else HudStyle.DIM)


var _longest := 0.001


func _words(at: Vector2, words: String, color: Color) -> void:
	draw_string_outline(_name_font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 5, Color(0, 0, 0, 0.6))
	draw_string(_name_font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, color)
