class_name MapMenu
extends MenuBase
## The map (M). The game doesn't stop while you look at it, so find a quiet spot first.
##
## Rooms the team has been in are filled in and have their name; the rest is only an outline.
## Weapons only show once someone has been in the room they are in.
## Safe rooms, weapons and the team are looked up in the level itself, so new ones
## show up here without any extra work. Monsters are never on it.
## The rooms come from map_data.gd, which tools/make_chapter1.py writes.

const SAFE := Color(0.30, 0.78, 0.50)
const GUN := Color(0.93, 0.69, 0.32)
const WALL := Color(0.62, 0.64, 0.60)
const SEEN := Color(0.20, 0.235, 0.24)
const UNSEEN := Color(0.085, 0.095, 0.10)
## Where to go for every goal in goals.gd (x, z, is it underground?).
const NEXT: Array = [[0, 22, false], [0.5, 0, false], [0.5, -2, false], [6, -11, false], [9, -15, false], [14, -42, true],
	[20.5, -42, true], [20.5, -78, true], [38, -68, true], [38, -68, true], [38, -56, true]]

var _seen: Dictionary:  # room name -> true (kept in GameState, so it is saved)
	get: return GameState.rooms_seen
var _level: Node
var _below := false
var _clock := 0.0
var _look := 0.0
var _page: Control
var _swap: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("menus")
	add_to_group("map")
	_page = Control.new()
	_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_page.draw.connect(_draw_page)
	add_child(_page)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 24)
	row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	row.add_theme_constant_override("separation", 12)
	add_child(row)
	_swap = make_button(row, "", func() -> void: _below = not _below)
	make_button(row, "Close (M)", close)
	hide()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("map") and _in_game():
		if visible:
			close()
		elif not GameState.menu_open:
			var me := _me()
			_below = me != null and _is_below(me)
			open()
		get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_clock += delta
	_look -= delta
	if _look <= 0.0:
		_look = 0.3
		_look_around()
	if visible:
		_swap.text = "Show above ground" if _below else "Show underground"
		_page.queue_redraw()


func _me() -> Player:
	for player: Player in get_tree().get_nodes_in_group("players"):
		if player.is_multiplayer_authority():
			return player
	return null


func _is_below(who: Node3D) -> bool:
	return who.global_position.y < -3.0


## Is there a map for the chapter they're in?
func has_map() -> bool:
	return _level != null and is_instance_valid(_level) and _level.has_node("Puzzles/SafeRoomJunction")


## Every computer keeps track of the rooms the team has been in by itself.
func _look_around() -> void:
	var players := get_tree().get_nodes_in_group("players")
	if players.is_empty():
		return
	var goals := get_tree().root.find_children("*", "Goals", true, false)
	_level = goals[0].get_parent() if not goals.is_empty() else null
	for player: Player in players:
		var at := Vector2(player.global_position.x, player.global_position.z)
		for room: Array in MapData.ROOMS:
			if room[5] == _is_below(player) and at.x >= room[1] and at.x <= room[3] and at.y >= room[2] and at.y <= room[4]:
				_seen[room[0]] = true


## Ethan's hideout isn't on the map until you find it.
func _secret(room: Array) -> bool:
	return room[0].begins_with("Hideout") and not _seen.has("Hideout")


## The (smallest) room a spot is in, "" if it isn't in any.
func _room_of(at: Vector3) -> String:
	var best := ""
	var smallest := INF
	for room: Array in MapData.ROOMS:
		if room[5] == (at.y < -3.0) and at.x >= room[1] and at.x <= room[3] and at.z >= room[2] and at.z <= room[4]:
			var area: float = (room[3] - room[1]) * (room[4] - room[2])
			if area < smallest:
				smallest = area
				best = room[0]
	return best


# ------------------------------------------------------------ drawing

func _draw_page() -> void:
	var page := _page.size
	_page.draw_rect(Rect2(Vector2.ZERO, page), Color(0.012, 0.014, 0.016, 0.96))
	_words(Vector2(40, 58), "MAP", HudStyle.TITLE, 38, HudStyle.BONE)
	_words(Vector2(122, 56), "UNDERGROUND" if _below else "ABOVE GROUND", HudStyle.HEAD, 24, HudStyle.RED)
	if not has_map():
		_words(Vector2(40, 110), "Nobody has drawn a map of this place.", HudStyle.HEAD, 22, HudStyle.DIM)
		return
	var world := Rect2(0.5, -100.5, 94, 98.5) if _below else Rect2(-19, -23.5, 36, 66)
	var paper := Rect2(40, 74, page.x - 80, page.y - 150)
	var scale_by := minf(paper.size.x / world.size.x, paper.size.y / world.size.y)
	var corner := paper.position + (paper.size - world.size * scale_by) / 2.0
	var spot := func(x: float, z: float) -> Vector2: return corner + (Vector2(x, z) - world.position) * scale_by
	# Walls first, then the floors over them: rooms that touch run into each other.
	for room: Array in MapData.ROOMS:
		if room[5] == _below and not _secret(room):
			_page.draw_rect(Rect2(spot.call(room[1], room[2]), Vector2(room[3] - room[1], room[4] - room[2]) * scale_by).grow(1.6),
					Color(WALL, 1.0 if _seen.has(room[0]) else 0.33))
	for room: Array in MapData.ROOMS:
		if room[5] == _below and not _secret(room):
			_page.draw_rect(Rect2(spot.call(room[1], room[2]), Vector2(room[3] - room[1], room[4] - room[2]) * scale_by),
					SEEN if _seen.has(room[0]) else UNSEEN)
	if not _below:  # (up here the rooms share their walls)
		for room: Array in MapData.ROOMS:
			if not room[5] and not _secret(room):
				_page.draw_rect(Rect2(spot.call(room[1], room[2]), Vector2(room[3] - room[1], room[4] - room[2]) * scale_by),
						Color(WALL, 0.8 if _seen.has(room[0]) else 0.33), false, 1.5)
	for room: Array in MapData.ROOMS:
		if room[5] == _below and not room[6].is_empty() and _seen.has(room[0]):
			var middle: Vector2 = spot.call((room[1] + room[3]) / 2.0, (room[2] + room[4]) / 2.0)
			_middle(middle + Vector2(0, -6), room[6], 13, Color(HudStyle.BONE, 0.85))
	for room: SafeRoom in get_tree().get_nodes_in_group("safe_rooms"):
		if (room.global_position.y < -3.0) == _below:
			var inside := room.to_global(Vector3(0, 0, SafeRoom.DEEP / 2.0))
			var c: Vector2 = spot.call(inside.x, inside.z)
			var half := Vector2(1.7, 1.7) * scale_by
			_page.draw_rect(Rect2(c - half, half * 2.0), Color(SAFE, 0.35))
			_page.draw_rect(Rect2(c - half, half * 2.0), SAFE, false, 2.0)
			_cross(c, 5.0, SAFE)
	for item in _level.find_child("Items", true, false).get_children():
		if Items.is_weapon(item.get("item")) and (item.global_position.y < -3.0) == _below \
				and _seen.has(_room_of(item.global_position)):
			_gun(spot.call(item.global_position.x, item.global_position.z), GUN)
	_draw_next(spot)
	var me := _me()
	for player: Player in get_tree().get_nodes_in_group("players"):
		if _is_below(player) != _below:
			continue
		var c: Vector2 = spot.call(player.global_position.x, player.global_position.z)
		if player == me:
			var ahead := Vector2(-player.global_basis.z.x, -player.global_basis.z.z).normalized()
			var side := ahead.orthogonal()
			_page.draw_colored_polygon(PackedVector2Array([c + ahead * 13, c - ahead * 8 + side * 8, c - ahead * 3, c - ahead * 8 - side * 8]), Color.WHITE)
			_middle(c + Vector2(0, 26), "YOU", 13, Color.WHITE)
		else:
			_page.draw_circle(c, 6.0, HudStyle.RED if player.is_downed or player.downed.is_hurt else Color(0.45, 0.72, 1.0))
			_middle(c + Vector2(0, 24), Characters.display_name(player.character) + (" (HURT)" if player.downed.is_hurt else ""), 13, Color(0.7, 0.85, 1.0))
	_draw_legend(Vector2(40, page.y - 40))


## What the team is trying to do. Where is for them to find out: only when they've been stuck for a long
## time, a diamond marks it.
func _draw_next(spot: Callable) -> void:
	var goals := _level.get_node_or_null("Goals")
	if goals == null:
		for child in _level.get_children():
			if child is Goals:
				goals = child
	if goals == null or goals._now < 0:
		return
	_words(Vector2(330, 56), "NOW:  " + Goals.GOALS[goals._now][0], HudStyle.HEAD, 22, HudStyle.BONE)
	if goals.stuck_for < Goals.LOST_AFTER:
		return
	var to: Array = NEXT[mini(goals._now, NEXT.size() - 1)]
	if to[2] != _below:
		return
	_diamond(spot.call(to[0], to[1]), 8.0 + 2.0 * sin(_clock * 4.0))
	# The elevator needs a few things. Once the old hospital is open, this is where to go in there.
	var door := _level.get_node_or_null("Puzzles/OldHospitalDoor")
	var step: int = goals.hospital_step()
	if Goals.GOALS[goals._now][2] == "gate:ConsolesEnabled" and door and door.is_open and step < Goals.HOSPITAL.size():
		var at: Vector2 = Goals.HOSPITAL[step][1]
		_diamond(spot.call(at.x, at.y), 8.0 + 2.0 * sin(_clock * 4.0))


func _draw_legend(at: Vector2) -> void:
	for line: Array in [["you", "You"], ["safe", "Safe room"], ["gun", "Weapon"]]:
		var c := at + Vector2(10, -6)
		match line[0]:
			"you": _page.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -9), c + Vector2(7, 7), c + Vector2(0, 3), c + Vector2(-7, 7)]), Color.WHITE)
			"next": _diamond(c, 8.0)
			"safe":
				_page.draw_rect(Rect2(c - Vector2(9, 9), Vector2(18, 18)), SAFE, false, 2.0)
				_cross(c, 5.0, SAFE)
			"gun": _gun(c, GUN)
		_words(at + Vector2(30, 0), line[1], HudStyle.HEAD, 18, HudStyle.BONE)
		at.x += 62.0 + HudStyle.HEAD.get_string_size(line[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x


func _diamond(c: Vector2, r: float) -> void:
	_page.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), HudStyle.RED)
	_page.draw_polyline(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0), c + Vector2(0, -r)]), HudStyle.BONE, 1.5)


## A little candle flame for the safe rooms.
func _cross(c: Vector2, r: float, color: Color) -> void:
	_page.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r * 1.5), c + Vector2(r * 0.8, 0), c + Vector2(r * 0.5, r), c + Vector2(-r * 0.5, r), c + Vector2(-r * 0.8, 0)]), color)


## A little pistol.
func _gun(c: Vector2, color: Color) -> void:
	_page.draw_circle(c, 11.0, Color(0, 0, 0, 0.75))
	_page.draw_rect(Rect2(c + Vector2(-7, -5), Vector2(14, 4)), color)
	_page.draw_colored_polygon(PackedVector2Array([c + Vector2(-6, -1), c + Vector2(-1, -1), c + Vector2(-3, 7), c + Vector2(-8, 7)]), color)


func _words(at: Vector2, text: String, font: Font, size_: int, color: Color) -> void:
	_page.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, color)


func _middle(at: Vector2, text: String, size_: int, color: Color) -> void:
	var wide := HudStyle.HEAD.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x
	_page.draw_string_outline(HudStyle.HEAD, at - Vector2(wide / 2.0, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, 4, Color(0, 0, 0, 0.8))
	_page.draw_string(HudStyle.HEAD, at - Vector2(wide / 2.0, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, color)
