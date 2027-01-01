class_name BagMenu
extends MenuBase
## The bag (Tab): everything you carry, with pictures. The game doesn't stop while it's open.
##
## Top row: the 4 things you can have in your hand (keys 1-4). Under it: the bag itself.
## Click a thing to read about it. Drag it to another place to move it, or press 1-4 to put it
## on that key. Double click (or the button) uses it. It all really happens on the host.

const CARD := Vector2(132, 104)
const LOCKED := Color(1, 1, 1, 0.16)

static var _pictures := {}  # item id -> ImageTexture, drawn once

var _hands: HBoxContainer
var _bag: GridContainer
var _bag_title: Label
var _name: Label
var _about: Label
var _numbers: Label
var _picture: TextureRect
var _use: Button
var _hold: Button
var _give: Button
var _drop: Button
var _picked: Array = [true, 0]  # [is it one of the 4 in your hands?, number]
var _inventory: Inventory
var _studio: SubViewport
var _drawing := false


func _ready() -> void:
	add_to_group("bag")
	var box := make_panel(Vector2(980, 560))
	(box.get_parent().get_parent() as PanelContainer).add_theme_stylebox_override("panel", HudStyle.card(0.96))
	var head := HBoxContainer.new()
	box.add_child(head)
	var title := _label(head, HudStyle.TITLE, 34, HudStyle.BONE)
	title.text = "YOUR THINGS"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tip := _label(head, HudStyle.HEAD, 16, HudStyle.DIM)
	tip.text = "Drag to move    Double click to use    1-4 to put it on that key"
	tip.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	var halves := HBoxContainer.new()
	halves.size_flags_vertical = Control.SIZE_EXPAND_FILL
	halves.add_theme_constant_override("separation", 26)
	box.add_child(halves)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	left.custom_minimum_size.x = CARD.x * 5 + 32
	halves.add_child(left)
	_label(left, HudStyle.HEAD, 18, HudStyle.AMBER).text = "READY TO USE"
	_hands = HBoxContainer.new()
	_hands.add_theme_constant_override("separation", 8)
	left.add_child(_hands)
	_bag_title = _label(left, HudStyle.HEAD, 18, HudStyle.AMBER)
	_bag = GridContainer.new()
	_bag.columns = 5
	_bag.add_theme_constant_override("h_separation", 8)
	_bag.add_theme_constant_override("v_separation", 8)
	left.add_child(_bag)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	halves.add_child(right)
	_picture = TextureRect.new()
	_picture.custom_minimum_size = Vector2(210, 150)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	right.add_child(_picture)
	_name = _label(right, HudStyle.TITLE, 24, HudStyle.BONE)
	_numbers = _label(right, HudStyle.HEAD, 17, HudStyle.AMBER)
	_about = _label(right, HudStyle.HEAD, 17, HudStyle.DIM)
	_about.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for label: Label in [_name, _numbers, _about]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_use = _button(right, _use_it)
	_hold = _button(right, _hold_it)
	_give = _button(right, _give_it)
	_drop = _button(right, _drop_it)
	_button(right, close).text = "Close (Tab)"


func _label(parent: Control, font: Font, size_: int, color: Color) -> Label:
	var label := Label.new()
	HudStyle.text(label, font, size_, color, false)
	parent.add_child(label)
	return label


func _button(parent: Control, action: Callable) -> Button:
	var button := make_button(parent, "", action)
	button.focus_mode = Control.FOCUS_NONE  # (so Tab always closes the bag)
	return button


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("open_storage") and _in_game():
		if visible:
			close()
		elif not GameState.menu_open:
			_open_bag()
		get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
	elif visible and not event.is_echo():
		for i in Inventory.QUICK_SLOTS:
			if event.is_action_pressed("slot_%d" % (i + 1)):
				if not _item(_picked).is_empty():
					move(_picked, [true, i])
				get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if visible and (_inventory == null or not is_instance_valid(_inventory) or _inventory.player.is_downed):
		close()
	if visible and not _drawing:
		_draw_next_picture()


func _open_bag() -> void:
	var me := _me()
	if me == null or me.is_downed or not me.movement_enabled:
		return
	if _inventory != me.inventory:
		_inventory = me.inventory
		_inventory.changed.connect(_refresh)
	_picked = [true, _inventory.active_quick]
	open()
	_refresh()


func _me() -> Player:
	for player: Player in get_tree().get_nodes_in_group("players"):
		if player.is_multiplayer_authority():
			return player
	return null


func _item(place: Array) -> Dictionary:
	return _inventory.get_quick(place[1]) if place[0] else _inventory.get_storage(place[1])


func pick(place: Array) -> void:
	_picked = place
	_refresh()


## Put what's at one place at another (if something is there, they trade places).
func move(from: Array, to: Array) -> void:
	if from == to:
		return
	_picked = to
	_inventory.request_move(from[0], from[1], to[0], to[1])
	_refresh()


# ------------------------------------------------------------ the buttons

func _looking_at() -> Player:
	return _inventory.player.get_node("InventoryControls").get_teammate_in_reach()


func _use_it() -> void:
	var item := _item(_picked)
	if item.is_empty():
		return
	if Items.is_weapon(item):
		_hold_it()
		return
	if not Items.can_use(item):
		return
	var at: Object = _inventory.player.get_node("InventoryControls").interactor.get_collider()
	var place := _picked
	if str(item.id) in ["flare", "walkie", "medkit", "eli_phone"]:
		close()  # (you have to see what happens)
	_inventory.request_use_at(place[0], place[1], at.name.to_int() if at is Player else 0)


## Take it in your hand: on the key you have out now if it's in the bag.
func _hold_it() -> void:
	if _item(_picked).is_empty():
		return
	var key: int = _picked[1]
	if not _picked[0]:
		key = _inventory.active_quick
		for i in Inventory.QUICK_SLOTS:  # an empty key is better than trading
			if not _item([true, key]).is_empty() and _item([true, i]).is_empty():
				key = i
		move(_picked, [true, key])
	_inventory.select_quick(key)
	close()


func _give_it() -> void:
	var friend := _looking_at()
	if friend:
		_inventory.request_give_at(_picked[0], _picked[1], friend.name.to_int())


func _drop_it() -> void:
	_inventory.request_drop_at(_picked[0], _picked[1])


# ------------------------------------------------------------ showing it

func _refresh() -> void:
	if not visible or _inventory == null or not is_instance_valid(_inventory):
		return
	if not _picked[0] and not _inventory.is_valid_storage(_picked[1]):
		_picked = [true, _inventory.active_quick]
	for row: Container in [_hands, _bag]:
		for card in row.get_children():
			row.remove_child(card)
			card.queue_free()
	for i in Inventory.QUICK_SLOTS:
		_hands.add_child(_card([true, i]))
	var full := 0
	for i in Inventory.MAX_STORAGE:
		if i < _inventory.storage_count():
			_bag.add_child(_card([false, i]))
			full += 0 if _inventory.get_storage(i).is_empty() else 1
		else:
			_bag.add_child(_locked_card())
	_bag_title.text = "IN YOUR BAG   %d / %d" % [full, _inventory.storage_count()]
	if _inventory.storage_count() < Inventory.MAX_STORAGE:
		_bag_title.text += "     find pouches and backpacks for more room"
	_show_picked()


func _show_picked() -> void:
	var item := _item(_picked)
	var empty := item.is_empty()
	_picture.texture = null if empty else _pictures.get(item.id)
	_name.text = "Nothing here" if empty else str(Items.INFO[item.id].name)
	_about.text = "" if empty else str(Items.INFO[item.id].hint)
	_numbers.text = Items.numbers(item)
	_numbers.visible = not _numbers.text.is_empty()
	var friend := _looking_at()
	_use.visible = not empty and Items.can_use(item)
	_use.text = "Put it on" if item.has("pack_slots") else ("Load into your gun" if Items.is_ammo(item) else "Use")
	_hold.visible = not empty and not (_picked[0] and _picked[1] == _inventory.active_quick)
	_hold.text = "Take it in your hand"
	_give.visible = not empty and friend != null
	_give.text = "Give to %s" % (GameState.get_player_name(friend.name.to_int()) if friend else "")
	_drop.visible = not empty
	_drop.text = "Drop"


func _card(place: Array) -> Control:
	var item := _item(place)
	var card := BagCard.new()
	card.menu = self
	card.place = place
	card.custom_minimum_size = CARD
	card.full = not item.is_empty()
	var look := HudStyle.card(0.9)
	look.set_content_margin_all(5)
	look.bg_color = Color(0.1, 0.11, 0.115) if card.full else Color(0.04, 0.045, 0.05)
	if place == _picked:
		look.border_color = HudStyle.AMBER
		look.set_border_width_all(2)
	elif place[0] and place[1] == _inventory.active_quick:
		look.border_color = HudStyle.BONE
	card.add_theme_stylebox_override("panel", look)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 0)
	card.add_child(box)
	if place[0]:  # (room for the number)
		var gap := Control.new()
		gap.custom_minimum_size.y = 15
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(gap)
	var picture := TextureRect.new()
	picture.name = "Picture"
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.size_flags_vertical = Control.SIZE_EXPAND_FILL
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	box.add_child(picture)
	if card.full:
		picture.texture = _pictures.get(item.id)
		var words := _label(box, HudStyle.HEAD, 14, HudStyle.BONE)
		words.text = str(Items.INFO[item.id].name)
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if place[0]:
		var corner := _label(card, HudStyle.MONO, 15, HudStyle.AMBER)
		corner.text = "%d%s" % [place[1] + 1, "  in hand" if place[1] == _inventory.active_quick else ""]
		corner.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return card


func _locked_card() -> Control:
	var card := Panel.new()
	card.custom_minimum_size = CARD
	card.add_theme_stylebox_override("panel", HudStyle.card(0.4))
	card.modulate = LOCKED
	return card


# ------------------------------------------------------------ the pictures

## Takes a photo of the next thing that doesn't have one, in a little studio of its own.
func _draw_next_picture() -> void:
	if DisplayServer.get_name() == "headless":
		return
	for item: Dictionary in _inventory.quick_slots + _inventory.storage_slots:
		if not item.is_empty() and not _pictures.has(item.id):
			_drawing = true
			await _take_picture(str(item.id))
			_drawing = false
			_refresh()
			return


func _take_picture(id: String) -> void:
	if _studio == null:
		_build_studio()
	var thing := Items.make_mesh(id)
	var turn := Node3D.new()
	turn.add_child(thing)
	_studio.add_child(turn)
	var box := _bounds(thing)
	# Long things lie across the picture; flat things show their biggest side.
	var facing := Basis(Vector3.UP, PI / 2.0) if box.size.z > box.size.x else Basis.IDENTITY
	if box.size.y < 0.35 * minf(box.size.x, box.size.z):
		facing = Basis(Vector3.RIGHT, deg_to_rad(62.0)) * facing
	elif box.size.y > 2.6 * maxf(box.size.x, box.size.z):
		facing = Basis(Vector3.BACK, deg_to_rad(-38.0)) * Basis(Vector3.UP, deg_to_rad(24.0)) * facing
	else:
		facing = Basis(Vector3.UP, deg_to_rad(24.0)) * facing
	turn.basis = facing
	var seen := _bounds(turn)
	turn.position = -seen.get_center()
	var camera: Camera3D = _studio.get_node("Camera")
	camera.size = maxf(seen.size.y, seen.size.x / 1.4) * 1.12
	_studio.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for i in 3:
		await RenderingServer.frame_post_draw
	_pictures[id] = ImageTexture.create_from_image(_studio.get_texture().get_image())
	_studio.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_studio.remove_child(turn)
	turn.queue_free()


func _build_studio() -> void:
	_studio = SubViewport.new()
	_studio.size = Vector2i(308, 220)
	_studio.own_world_3d = true
	_studio.transparent_bg = true
	_studio.msaa_3d = Viewport.MSAA_4X
	add_child(_studio)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.72, 0.78, 0.86)
	world.environment.ambient_light_energy = 0.75
	_studio.add_child(world)
	for light: Array in [[Vector3(-42, 38, 0), 1.7, Color(1, 0.94, 0.84)], [Vector3(-12, -130, 0), 1.1, Color(0.6, 0.78, 1)]]:
		var lamp := DirectionalLight3D.new()
		lamp.rotation_degrees = light[0]
		lamp.light_energy = light[1]
		lamp.light_color = light[2]
		_studio.add_child(lamp)
	var camera := Camera3D.new()
	camera.name = "Camera"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.position.z = 4.0
	camera.near = 0.01
	_studio.add_child(camera)
	camera.current = true


func _bounds(thing: Node3D) -> AABB:
	var box := AABB()
	var first := true
	var parts := thing.find_children("*", "MeshInstance3D", true, false)
	if thing is MeshInstance3D:
		parts.append(thing)
	for part: MeshInstance3D in parts:
		var mine := part.global_transform * part.get_aabb()
		box = mine if first else box.merge(mine)
		first = false
	return box
