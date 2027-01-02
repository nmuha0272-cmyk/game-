class_name BagMenu
extends MenuBase
## The bag (Tab): everything you carry, with pictures. The game doesn't stop while it's open.
##
## Top row: the 4 things you can have in your hand (keys 1-4). Under it: the bag itself.
## Click a thing to read about it. Drag it to another place to move it, or press 1-4 to put it
## on that key. Double click (or the button) uses it. It all really happens on the host.

const CARD := Vector2(136, 112)
const SIZE := Vector2(1140, 610)
const TAPE := Color(0.76, 0.71, 0.58)
const INK := Color(0.11, 0.095, 0.075)
const SOUNDS := {
	"open": preload("res://assets/audio/bag_open.wav"), "close": preload("res://assets/audio/bag_close.wav"),
	"move": preload("res://assets/audio/bag_move.wav"), "click": preload("res://assets/audio/repair_click.wav"),
}

static var _pictures := {}  # item id -> ImageTexture, drawn once

var _behind: ColorRect
var _cloth: ColorRect
var _hands: HBoxContainer
var _bag: GridContainer
var _bag_title: Label
var _title: Label
var _kind: Label
var _name: Label
var _about: Label
var _numbers: Label
var _left_bar: ProgressBar
var _use: Button
var _hold: Button
var _give: Button
var _drop: Button
var _making := -1  # which recipe you are busy with
var _made := 0.0  # how far along, 0 to 1
var _makes: Array = []  # for every recipe: {needs, made, button, bar, words}
var _health: Label
var _picked: Array = [true, 0]  # [is it one of the 4 in your hands?, number]
var _inventory: Inventory
var _studio: SubViewport  # takes the little pictures
var _stage: SubViewport  # the big one that turns
var _shown: Node3D
var _shown_id := ""
var _facing := Basis.IDENTITY
var _clock := 0.0
var _drawing := false
var _sound: AudioStreamPlayer


func _ready() -> void:
	add_to_group("bag")
	add_to_group("menus")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sound = AudioStreamPlayer.new()
	_sound.volume_db = -5.0
	add_child(_sound)
	_behind = ColorRect.new()
	_behind.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_behind.material = _shader("res://assets/shaders/bag_behind.gdshader")
	_behind.material.set_shader_parameter("amount", 1.0)
	add_child(_behind)
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(middle)
	_cloth = ColorRect.new()
	_cloth.custom_minimum_size = SIZE
	_cloth.pivot_offset = SIZE / 2.0
	_cloth.material = _shader("res://assets/shaders/bag_cloth.gdshader")
	_cloth.material.set_shader_parameter("cloth", load("res://assets/textures/eli_canvas_albedo.jpg"))
	_cloth.material.set_shader_parameter("leather", load("res://assets/models/item_pack/backpack_leather.jpg"))
	_cloth.material.set_shader_parameter("size", SIZE)
	middle.add_child(_cloth)

	# Left: the pockets.
	_title = _label(_cloth, HudStyle.TITLE, 32, Color(TAPE, 0.92))
	_title.position = Vector2(38, 26)
	var tip := _label(_cloth, HudStyle.HEAD, 15, Color(TAPE, 0.6))
	tip.text = "Drag to move   ·   Double click to use   ·   1-4 to put it on that key"
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tip.position = Vector2(300, 42)
	tip.size.x = 442
	_hands = HBoxContainer.new()
	_hands.add_theme_constant_override("separation", 6)
	_hands.position = Vector2(36, 88)
	_cloth.add_child(_hands)
	_bag_title = _label(_cloth, HudStyle.HEAD, 16, Color(0.9, 0.82, 0.64))
	_bag_title.position = Vector2(44, 224)
	_bag = GridContainer.new()
	_bag.columns = 5
	_bag.add_theme_constant_override("h_separation", 6)
	_bag.add_theme_constant_override("v_separation", 8)
	_bag.position = Vector2(36, 268)
	_cloth.add_child(_bag)
	_cloth.material.set_shader_parameter("strap_y", 237.0)
	_cloth.material.set_shader_parameter("strap_to", 752.0)

	_health = _label(_cloth, HudStyle.HEAD, 16, HudStyle.BONE)
	_health.position = Vector2(470, 224)
	_health.size.x = 268
	_health.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for i in Items.RECIPES.size():
		_build_recipe(i, 508.0 + i * 82.0)

	# Right: the thing itself, turning in the light, and its paper label.
	_stage = _build_studio(Vector2i(700, 460))
	for lamp in _stage.find_children("*", "DirectionalLight3D", false, false):
		lamp.light_energy *= 1.5
	var view := TextureRect.new()
	view.texture = _stage.get_texture()
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	view.position = Vector2(772, 30)
	view.size = Vector2(336, 220)
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cloth.add_child(view)
	var paper := PanelContainer.new()
	var sheet := StyleBoxFlat.new()
	sheet.bg_color = TAPE
	sheet.set_corner_radius_all(2)
	sheet.shadow_color = Color(0, 0, 0, 0.55)
	sheet.shadow_size = 9
	sheet.shadow_offset = Vector2(2, 4)
	sheet.set_content_margin_all(14)
	sheet.content_margin_top = 10
	paper.add_theme_stylebox_override("panel", sheet)
	paper.position = Vector2(780, 258)
	paper.custom_minimum_size = Vector2(320, 158)
	paper.rotation_degrees = -0.7
	_cloth.add_child(paper)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 1)
	paper.add_child(lines)
	_kind = _label(lines, HudStyle.MONO, 12, Color(0.55, 0.13, 0.09))
	_name = _label(lines, HudStyle.TITLE, 25, INK)
	_numbers = _label(lines, HudStyle.MONO, 14, INK)
	_left_bar = ProgressBar.new()
	_left_bar.show_percentage = false
	_left_bar.max_value = 1.0
	_left_bar.custom_minimum_size.y = 5
	HudStyle.bar(_left_bar, Color(0.55, 0.13, 0.09))
	(_left_bar.get_theme_stylebox("background") as StyleBoxFlat).bg_color = Color(INK, 0.25)
	lines.add_child(_left_bar)
	_about = _label(lines, HudStyle.HEAD, 16, Color(INK, 0.85))
	for label: Label in [_name, _numbers, _about]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var row := GridContainer.new()
	row.columns = 2
	row.position = Vector2(780, 446)
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 8)
	_cloth.add_child(row)
	_use = _button(row, _use_it)
	_hold = _button(row, _hold_it)
	_give = _button(row, _give_it)
	_drop = _button(row, _drop_it)
	_button(row, close).text = "Close  [Tab]"
	hide()


## "Bandage + Antiseptic = Med Kit  [Make it]", under the pockets.
func _build_recipe(number: int, y: float) -> void:
	var recipe: Dictionary = Items.RECIPES[number]
	var x := 44.0
	var head := _label(_cloth, HudStyle.TITLE, 20, Color(TAPE, 0.92))
	head.text = "MAKE"
	head.position = Vector2(x, y + 22)
	x += 62.0
	var parts := {"needs": [], "number": number}
	var all: Array = recipe.needs + [recipe.makes]
	for i in all.size():
		if i > 0:
			var sign := _label(_cloth, HudStyle.TITLE, 26, Color(TAPE, 0.8))
			sign.text = "=" if i == all.size() - 1 else "+"
			sign.position = Vector2(x + 2, y + 15)
			x += 24.0
		var spot := Control.new()
		spot.position = Vector2(x, y)
		spot.size = Vector2(108, 76)
		spot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cloth.add_child(spot)
		var back := ColorRect.new()
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		back.material = _shader("res://assets/shaders/bag_pocket.gdshader")
		back.material.set_shader_parameter("size", spot.size)
		back.size = spot.size
		spot.add_child(back)
		var picture := TextureRect.new()
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.position = Vector2(12, 9)
		picture.size = Vector2(84, 42)
		spot.add_child(picture)
		var words := _label(spot, HudStyle.HEAD, 13, Color(TAPE, 0.9))
		words.position = Vector2(4, 51)
		words.size.x = 100
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var part := {"id": all[i], "picture": picture, "words": words, "back": back}
		if i == all.size() - 1:
			parts.made = part
		else:
			parts.needs.append(part)
		x += 112.0
	var button := _button(_cloth, func() -> void: _start_making(number))
	button.position = Vector2(x + 14, y + 12)
	button.custom_minimum_size = Vector2(150, 38)
	parts.button = button
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	HudStyle.bar(bar, HudStyle.AMBER)
	bar.position = Vector2(x + 14, y + 55)
	bar.size = Vector2(150, 5)
	_cloth.add_child(bar)
	parts.bar = bar
	_makes.append(parts)


func _start_making(number: int) -> void:
	if _making >= 0 or not _inventory.can_make(number):
		return
	_making = number
	_made = 0.0
	_play("open")
	_show_recipes()


func _keep_making(delta: float) -> void:
	if _making < 0:
		return
	if not _inventory.can_make(_making):  # (you dropped something)
		_making = -1
		_show_recipes()
		return
	var before := _made
	_made += delta / (float(Items.RECIPES[_making].seconds) * Upgrades.aid_time())
	_makes[_making].bar.value = _made
	if floorf(before * 3.0) != floorf(_made * 3.0) and _made < 1.0:
		_play("move")
	if _made >= 1.0:
		var done := _making
		_making = -1
		_play("close")
		_inventory.request_make(done)
		_show_recipes()


func _show_recipes() -> void:
	var have: Array = (_inventory.quick_slots + _inventory.storage_slots).map(func(item: Dictionary) -> String: return str(item.get("id", "")))
	for parts: Dictionary in _makes:
		var ready := _inventory.can_make(parts.number)
		for part: Dictionary in parts.needs + [parts.made]:
			var got: bool = ready if part == parts.made else part.id in have
			part.picture.texture = _pictures.get(part.id)
			part.picture.modulate = Color.WHITE if got else Color(0.35, 0.35, 0.35, 0.55)
			part.words.text = str(Items.INFO[part.id].name) + ("" if got or part == parts.made else " (find it)")
			part.words.add_theme_color_override("font_color", Color(TAPE, 1.0 if got else 0.5))
			part.back.material.set_shader_parameter("picked", 1.0 if ready and part == parts.made else 0.0)
		parts.button.disabled = not ready or _making >= 0
		parts.button.text = "Making it..." if _making == parts.number else "Make it"
		parts.button.modulate.a = 1.0 if ready else 0.45
		parts.bar.visible = _making == parts.number
		parts.bar.value = _made if _making == parts.number else 0.0


func _exit_tree() -> void:
	_pictures.clear()


func _shader(path: String) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load(path)
	return material


func _label(parent: Control, font: Font, size_: int, color: Color) -> Label:
	var label := Label.new()
	HudStyle.text(label, font, size_, color, false)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func _button(parent: Control, action: Callable) -> Button:
	var button := make_button(parent, "", action)
	button.focus_mode = Control.FOCUS_NONE  # (so Tab always closes the bag)
	button.custom_minimum_size = Vector2(156, 38)
	button.add_theme_font_override("font", HudStyle.HEAD)
	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_color_override("font_color", Color(0.9, 0.85, 0.72))
	button.add_theme_color_override("font_hover_color", Color(1, 0.8, 0.42))
	for state: Array in [["normal", 0.55, Color(0.5, 0.43, 0.3, 0.55)], ["hover", 0.8, Color(0.95, 0.66, 0.25)], ["pressed", 0.95, Color(0.95, 0.66, 0.25)], ["disabled", 0.4, Color(0.5, 0.43, 0.3, 0.35)]]:
		var look := StyleBoxFlat.new()
		look.bg_color = Color(0.03, 0.026, 0.018, state[1])
		look.border_color = state[2]
		look.set_border_width_all(1)
		look.set_corner_radius_all(3)
		button.add_theme_stylebox_override(state[0], look)
	return button


func _play(what: String) -> void:
	_sound.stream = SOUNDS[what]
	_sound.pitch_scale = randf_range(0.94, 1.06)
	_sound.play()


func close() -> void:
	if visible:
		_play("close")
	_making = -1
	super()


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


func _process(delta: float) -> void:
	if visible:
		_clock += delta
		_keep_making(delta)
		var torch: Vector2 = Vector2(0.42, 0.42).lerp(_cloth.get_local_mouse_position() / SIZE, 0.45)
		_cloth.material.set_shader_parameter("torch", torch.clamp(Vector2.ZERO, Vector2.ONE) + Vector2(sin(_clock * 1.3), cos(_clock * 1.7)) * 0.006)
		if _shown:  # (it swings from side to side, so you never see a card from its thin edge)
			_shown.basis = Basis(Vector3.UP, sin(_clock * 0.8) * 0.75) * _facing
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
		me.downed.changed.connect(_refresh)
	_picked = [true, _inventory.active_quick]
	_title.text = str({Characters.Id.SON: "ELI'S BAG", Characters.Id.GUARD: "COLE'S BAG", Characters.Id.JOURNALIST: "NORA'S BAG", Characters.Id.ENGINEER: "WALTER'S BAG"}.get(me.character, "YOUR BAG"))
	open()
	_play("open")
	_refresh()
	var show_up := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	show_up.tween_property(_cloth, "scale", Vector2.ONE, 0.22).from(Vector2(0.95, 0.95))
	show_up.tween_property(_cloth, "modulate:a", 1.0, 0.16).from(0.0)
	show_up.tween_property(_behind.material, "shader_parameter/amount", 1.0, 0.22).from(0.0)


func _me() -> Player:
	for player: Player in get_tree().get_nodes_in_group("players"):
		if player.is_multiplayer_authority():
			return player
	return null


func _item(place: Array) -> Dictionary:
	return _inventory.get_quick(place[1]) if place[0] else _inventory.get_storage(place[1])


func pick(place: Array) -> void:
	if place != _picked:
		_play("click")
	_picked = place
	_refresh()


## Put what's at one place at another (if something is there, they trade places).
func move(from: Array, to: Array) -> void:
	if from == to:
		return
	_picked = to
	_play("move")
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
	if str(item.id) in ["flare", "grenade", "frag", "walkie", "medkit", "eli_phone"]:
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
	_bag_title.text = "IN THE BAG   %d / %d" % [full, _inventory.storage_count()]
	if GameState.scrap > 0:
		_bag_title.text += "   ·   SCRAP PARTS  %d" % GameState.scrap
	elif _inventory.storage_count() < Inventory.MAX_STORAGE:
		_bag_title.text += "      find pouches and backpacks to open more pockets"
	_show_picked()
	_show_recipes()
	var hurt := _inventory.player.downed.is_hurt
	_health.text = "YOU'RE HURT: USE A MED KIT" if hurt else "HEALTH: FINE"
	_health.add_theme_color_override("font_color", Color(1.0, 0.36, 0.26) if hurt else Color(0.62, 0.78, 0.5))


func _show_picked() -> void:
	var item := _item(_picked)
	var empty := item.is_empty()
	_show_big("" if empty else str(item.id))
	_kind.text = "" if empty else _kind_of(item)
	_name.text = "Empty pocket" if empty else str(Items.INFO[item.id].name)
	_about.text = "Nothing in here." if empty else str(Items.INFO[item.id].hint)
	_numbers.text = Items.numbers(item)
	_numbers.visible = not _numbers.text.is_empty()
	var left := Items.how_full(item)
	_left_bar.visible = left >= 0.0
	_left_bar.value = left
	var friend := _looking_at()
	_use.visible = not empty and Items.can_use(item)
	_use.text = "Patch yourself up" if str(item.get("id", "")) == "medkit" and friend == null else "Put it on" if item.has("pack_slots") else ("Load your gun" if Items.is_ammo(item) else "Use")
	_hold.visible = not empty and not (_picked[0] and _picked[1] == _inventory.active_quick)
	_hold.text = "Take in hand"
	_give.visible = not empty and friend != null
	_give.text = "Give to %s" % (GameState.get_player_name(friend.name.to_int()) if friend else "")
	_give.clip_text = true
	_drop.visible = not empty
	_drop.text = "Drop"


func _kind_of(item: Dictionary) -> String:
	if Items.is_weapon(item):
		return "WEAPON"
	if Items.is_ammo(item):
		return "AMMO"
	if item.has("pack_slots"):
		return "MORE ROOM"
	if str(item.id) in ["medkit", "gas_mask", "bandage", "antiseptic"]:
		return "STAY ALIVE"
	if str(item.id).begins_with("keycard") or str(item.id).begins_with("gem") or str(item.id) in ["brass_key", "fuse", "floppy_disk", "reel_tape", "fuel_can", "car_battery"]:
		return "IT OPENS SOMETHING"
	return "TOOL"


func _card(place: Array) -> Control:
	var item := _item(place)
	var card := BagCard.new()
	card.menu = self
	card.place = place
	card.custom_minimum_size = CARD
	card.full = not item.is_empty()
	var in_hand: bool = place[0] and place[1] == _inventory.active_quick
	card.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	card.back = _pocket(card)
	card.back.material.set_shader_parameter("full", 1.0 if card.full else 0.0)
	card.back.material.set_shader_parameter("picked", 1.0 if place == _picked else 0.0)
	card.back.material.set_shader_parameter("held", 1.0 if in_hand else 0.0)
	var space := Control.new()
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(space)
	if card.full:
		for shadow: bool in [true, false]:
			var picture := TextureRect.new()
			picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
			picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			picture.texture = _pictures.get(item.id)
			picture.position = Vector2(12, 12) + (Vector2(3, 6) if shadow else Vector2.ZERO)
			picture.size = CARD - Vector2(24, 44)
			picture.modulate = Color(0, 0, 0, 0.55) if shadow else Color.WHITE
			space.add_child(picture)
			card.picture = picture
		# Its name, on a piece of tape.
		var tape := Panel.new()
		var strip := StyleBoxFlat.new()  # (not a ColorRect: this one has smooth edges when it's crooked)
		strip.bg_color = TAPE.lightened(0.12) if place == _picked else TAPE.darkened(0.1)
		strip.set_corner_radius_all(1)
		tape.add_theme_stylebox_override("panel", strip)
		tape.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tape.position = Vector2(13, CARD.y - 32)
		tape.size = Vector2(CARD.x - 26, 19)
		tape.rotation_degrees = [-0.9, 0.6, -0.4, 1.0, 0.3][(place[1] + int(place[0]) * 2) % 5]
		space.add_child(tape)
		var words := _label(tape, HudStyle.HEAD, 13, INK)
		words.text = str(Items.INFO[item.id].name)
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var count := Items.short_number(item)
		if not count.is_empty():
			var corner := _label(space, HudStyle.MONO, 13, Color(0.93, 0.86, 0.68))
			corner.text = count
			corner.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			corner.position = Vector2(CARD.x - 74, 11)
			corner.size.x = 60
	if place[0]:
		var key := _label(space, HudStyle.TITLE, 19, HudStyle.AMBER if in_hand else Color(TAPE, 0.65))
		key.text = str(place[1] + 1)
		key.position = Vector2(15, 7)
		if in_hand:
			var hand := _label(space, HudStyle.HEAD, 12, HudStyle.AMBER)
			hand.text = "IN HAND"
			hand.position = Vector2(29, 13)
	return card


func _pocket(parent: Control) -> ColorRect:
	var back := ColorRect.new()
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.material = _shader("res://assets/shaders/bag_pocket.gdshader")
	back.material.set_shader_parameter("size", CARD)
	parent.add_child(back)
	return back


func _locked_card() -> Control:
	var card := PanelContainer.new()
	card.custom_minimum_size = CARD
	card.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_pocket(card).material.set_shader_parameter("closed", 1.0)
	return card


# ------------------------------------------------------------ the pictures

## Takes a photo of the next thing that doesn't have one, in a little studio of its own.
func _draw_next_picture() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var wanted: Array = _inventory.quick_slots + _inventory.storage_slots
	for recipe: Dictionary in Items.RECIPES:
		for id: String in recipe.needs + [recipe.makes]:
			wanted.append({"id": id})
	for item: Dictionary in wanted:
		if not item.is_empty() and not _pictures.has(item.id):
			_drawing = true
			await _take_picture(str(item.id))
			_drawing = false
			_refresh()
			return


func _take_picture(id: String) -> void:
	if _studio == null:
		_studio = _build_studio(Vector2i(308, 220))
	var turn := Node3D.new()
	var thing := Items.make_mesh(id)
	turn.add_child(thing)
	_studio.add_child(turn)
	turn.basis = _best_side(_bounds(thing))
	var seen := _bounds(turn)
	turn.position = -seen.get_center()
	(_studio.get_node("Camera") as Camera3D).size = maxf(seen.size.y, seen.size.x / 1.4) * 1.12
	_studio.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for i in 3:
		await RenderingServer.frame_post_draw
	_pictures[id] = ImageTexture.create_from_image(_studio.get_texture().get_image())
	_studio.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_studio.remove_child(turn)
	turn.queue_free()


## Long things lie across the picture; flat things show their biggest side.
func _best_side(box: AABB) -> Basis:
	var facing := Basis(Vector3.UP, PI / 2.0) if box.size.z > box.size.x else Basis.IDENTITY
	if box.size.y < 0.35 * minf(box.size.x, box.size.z):
		return Basis(Vector3.RIGHT, deg_to_rad(62.0)) * facing
	if box.size.y > 2.6 * maxf(box.size.x, box.size.z):
		return Basis(Vector3.BACK, deg_to_rad(-38.0)) * Basis(Vector3.UP, deg_to_rad(24.0)) * facing
	return Basis(Vector3.UP, deg_to_rad(24.0)) * facing


## The big one on the right.
func _show_big(id: String) -> void:
	if id == _shown_id:
		return
	_shown_id = id
	if _shown:
		_shown.queue_free()
		_shown = null
	if id.is_empty():
		return
	_shown = Node3D.new()
	var thing := Items.make_mesh(id)
	_shown.add_child(thing)
	_stage.add_child(_shown)
	var box := _bounds(thing)
	thing.position -= box.get_center()
	_facing = _best_side(box)
	_shown.basis = _facing
	var seen := _bounds(_shown)
	(_stage.get_node("Camera") as Camera3D).size = maxf(seen.size.y * 1.1, Vector2(seen.size.x, seen.size.z).length() / 1.52) * 1.06
	_clock = 0.0


func _build_studio(pixels: Vector2i) -> SubViewport:
	var studio := SubViewport.new()
	studio.size = pixels
	studio.own_world_3d = true
	studio.transparent_bg = true
	studio.msaa_3d = Viewport.MSAA_4X
	add_child(studio)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.7, 0.72, 0.7)
	world.environment.ambient_light_energy = 0.5
	studio.add_child(world)
	for light: Array in [[Vector3(-42, 38, 0), 2.1, Color(1, 0.9, 0.74)], [Vector3(-12, -140, 0), 0.9, Color(0.6, 0.72, 0.85)]]:
		var lamp := DirectionalLight3D.new()
		lamp.rotation_degrees = light[0]
		lamp.light_energy = light[1]
		lamp.light_color = light[2]
		studio.add_child(lamp)
	var camera := Camera3D.new()
	camera.name = "Camera"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.position.z = 4.0
	camera.near = 0.01
	studio.add_child(camera)
	camera.current = true
	return studio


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
