class_name WorkbenchMenu
extends MenuBase
## The workbench screen: six paper notes lying on the bench, one for each thing you can build
## (scripts/items/upgrades.gd). The scrap and everything you build belong to the whole team.
## The game doesn't stop while it's open.

const PAPER := Color(0.76, 0.71, 0.58)
const INK := Color(0.11, 0.095, 0.075)
const STAMP := Color(0.55, 0.13, 0.09)
const NOTE := Vector2(316, 214)
const SIZE := Vector2(1100, 626)
const BUILD_TIME := 1.1  # seconds of hammering
const LOOKS := "res://assets/textures/workbench/"
const KNOCK := preload("res://assets/audio/repair_click.wav")
const PICK := preload("res://assets/audio/bag_move.wav")

var _bench: Workbench
var _player: Player
var _parts: Label
var _table: ColorRect
var _sound := AudioStreamPlayer.new()
var _building := ""  # what you are busy with
var _built := 0.0  # how far along, 0 to 1
var _hover := ""
var _notes := {}  # id -> {note, cost, button, stamp, bar, tilt, lift}


static func open_at(bench: Workbench, by: Player) -> void:
	var menu: WorkbenchMenu = null
	for each in bench.get_tree().get_nodes_in_group("workbench_menu"):
		menu = each
	if menu == null:
		var layer := CanvasLayer.new()
		layer.layer = 30
		bench.get_tree().root.add_child(layer)
		menu = WorkbenchMenu.new()
		menu.add_to_group("workbench_menu")
		layer.add_child(menu)
	menu._bench = bench
	menu._player = by
	menu._refresh()
	menu.open()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("menus")
	_sound.volume_db = -6.0
	add_child(_sound)
	var behind := ColorRect.new()
	behind.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	behind.color = Color(0.01, 0.008, 0.006, 0.74)
	add_child(behind)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	# The bench from above, under its lamp.
	_table = ColorRect.new()
	_table.custom_minimum_size = SIZE
	var look := ShaderMaterial.new()
	look.shader = load("res://assets/shaders/workbench_top.gdshader")
	look.set_shader_parameter("planks", load(LOOKS + "planks.jpg"))
	look.set_shader_parameter("size", SIZE)
	_table.material = look
	center.add_child(_table)

	var title := _label(_table, HudStyle.TITLE, 34, Color(PAPER, 0.95))
	title.text = "WORKBENCH"
	title.position = Vector2(44, 24)
	_parts = _label(_table, HudStyle.TITLE, 24, HudStyle.AMBER)
	_parts.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_parts.position = Vector2(SIZE.x - 344, 32)
	_parts.size.x = 300
	for i in Upgrades.ORDER.size():
		_build_note(i)
	var words := _label(_table, HudStyle.HEAD, 16, Color(PAPER, 0.72))
	words.text = "What gets built here is for the whole team. There won't be enough for all of it."
	words.position = Vector2(46, SIZE.y - 50)
	var leave := _button(_table, "Close  [Esc]", close)
	leave.size = Vector2(150, 36)
	leave.position = Vector2(SIZE.x - 194, SIZE.y - 56)
	GameState.upgrades_changed.connect(_refresh)
	hide()


func _label(parent: Control, font: Font, size_: int, color: Color) -> Label:
	var label := Label.new()
	HudStyle.text(label, font, size_, color, Color(color, 1.0) != INK and color != STAMP)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


## An ink button: dark on the paper, red when you point at it.
func _button(parent: Control, text: String, action: Callable) -> Button:
	var button := make_button(parent, text, action)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_override("font", HudStyle.HEAD)
	button.add_theme_font_size_override("font_size", 17)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = {"normal": Color(INK, 0.94), "hover": STAMP, "pressed": STAMP.darkened(0.3), "disabled": Color(INK, 0.10)}[state]
		box.border_color = Color(INK, 0.35)
		box.set_border_width_all(1)
		box.set_corner_radius_all(2)
		button.add_theme_stylebox_override(state, box)
	button.add_theme_color_override("font_color", PAPER)
	button.add_theme_color_override("font_hover_color", HudStyle.BONE)
	button.add_theme_color_override("font_disabled_color", Color(INK, 0.45))
	return button


func _build_note(number: int) -> void:
	var id: String = Upgrades.ORDER[number]
	var info: Dictionary = Upgrades.INFO[id]
	var note := Control.new()
	note.size = NOTE
	note.pivot_offset = NOTE / 2.0
	note.position = Vector2(46 + (number % 3) * (NOTE.x + 30), 84 + (number / 3) * (NOTE.y + 28))
	note.mouse_entered.connect(func() -> void: _hover = id)
	note.mouse_exited.connect(func() -> void: _hover = "" if _hover == id else _hover)
	_table.add_child(note)
	var shadow := Panel.new()
	var dark := StyleBoxFlat.new()
	dark.bg_color = Color(0, 0, 0, 0.5)
	dark.shadow_color = Color(0, 0, 0, 0.5)
	dark.shadow_size = 10
	dark.shadow_offset = Vector2(3, 6)
	shadow.add_theme_stylebox_override("panel", dark)
	shadow.size = NOTE
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note.add_child(shadow)
	var paper := TextureRect.new()
	paper.texture = load(LOOKS + "paper.jpg")
	paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	paper.size = NOTE
	paper.flip_h = number % 2 == 1
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note.add_child(paper)
	# a strip of tape at the top
	var tape := ColorRect.new()
	tape.color = Color(0.86, 0.80, 0.60, 0.55)
	tape.size = Vector2(74, 21)
	tape.position = Vector2(NOTE.x / 2.0 - 37, -11)
	tape.rotation_degrees = [-3.0, 2.0, -1.0, 3.0, -2.0, 1.5][number]
	tape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note.add_child(tape)

	var drawing := Control.new()
	drawing.size = Vector2(64, 52)
	drawing.scale = Vector2.ONE * 1.35
	drawing.position = Vector2(16, 20)
	drawing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drawing.draw.connect(_sketch.bind(drawing, id))
	note.add_child(drawing)
	var name_ := _label(note, HudStyle.TITLE, 24, INK)
	name_.text = (info.name as String).to_upper()
	name_.position = Vector2(118, 24)
	var gain := _label(note, HudStyle.MONO, 15, STAMP)
	gain.text = info.gain
	gain.position = Vector2(119, 61)
	var about := _label(note, HudStyle.HEAD, 16, Color(INK, 0.88))
	about.text = info.about
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.position = Vector2(18, 102)
	about.size = Vector2(NOTE.x - 36, 50)
	# the price: one little nut for every part
	var cost := Control.new()
	cost.position = Vector2(18, NOTE.y - 48)
	cost.size = Vector2(130, 32)
	cost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cost.draw.connect(_draw_cost.bind(cost, int(info.cost)))
	note.add_child(cost)
	var button := _button(note, "Build", func() -> void: _start(id))
	button.size = Vector2(112, 36)
	button.position = NOTE - Vector2(128, 50)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	HudStyle.bar(bar, STAMP)
	bar.position = NOTE - Vector2(128, 10)
	bar.size = Vector2(112, 4)
	note.add_child(bar)
	var stamp := Label.new()
	stamp.text = "BUILT"
	HudStyle.text(stamp, HudStyle.spaced(HudStyle.TITLE, 4), 34, Color(STAMP, 0.82), false)
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.border_color = Color(STAMP, 0.82)
	ring.set_border_width_all(4)
	ring.set_corner_radius_all(5)
	ring.content_margin_left = 14
	ring.content_margin_right = 10
	stamp.add_theme_stylebox_override("normal", ring)
	stamp.rotation_degrees = -9.0
	stamp.position = NOTE - Vector2(150, 58)
	stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note.add_child(stamp)
	_notes[id] = {"note": note, "cost": cost, "button": button, "bar": bar, "stamp": stamp, "tilt": [-1.3, 0.8, -0.5, 1.0, -0.9, 1.4][number], "lift": 0.0}


func _draw_cost(on: Control, price: int) -> void:
	for k in price:
		var at := Vector2(13 + k * 29, 16)
		var have := k < GameState.scrap
		var points := PackedVector2Array()
		for c in 7:
			points.append(at + Vector2.from_angle(c * TAU / 6.0 + 0.3) * 11.5)
		if have:
			on.draw_colored_polygon(points.slice(0, 6), INK)
			on.draw_circle(at, 4.6, PAPER, true, -1.0, true)
		on.draw_polyline(points, Color(INK, 1.0 if have else 0.45), 1.6, true)
		if not have:
			on.draw_arc(at, 4.6, 0.0, TAU, 16, Color(INK, 0.45), 1.4, true)


func _start(id: String) -> void:
	if _building.is_empty() and not Upgrades.has(id) and GameState.scrap >= int(Upgrades.INFO[id].cost):
		_building = id
		_built = 0.0
		_knock()


func _knock() -> void:
	_sound.stream = KNOCK
	_sound.pitch_scale = randf_range(0.8, 1.15)
	_sound.play()


func open() -> void:
	_building = ""
	super()
	_sound.stream = PICK
	_sound.pitch_scale = 1.0
	_sound.play()


func _refresh() -> void:
	_parts.text = "SCRAP PARTS   %d" % GameState.scrap
	for id: String in _notes:
		var built := Upgrades.has(id)
		var parts: Dictionary = _notes[id]
		if built and not parts.stamp.visible and visible:
			# the stamp comes down hard
			parts.stamp.pivot_offset = parts.stamp.size / 2.0
			parts.stamp.scale = Vector2.ONE * 1.9
			create_tween().tween_property(parts.stamp, "scale", Vector2.ONE, 0.14).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		parts.stamp.visible = built
		parts.cost.visible = not built
		parts.cost.queue_redraw()
		parts.button.visible = not built
		parts.button.disabled = GameState.scrap < int(Upgrades.INFO[id].cost)
		parts.note.modulate = Color(0.78, 0.76, 0.73) if built else Color.WHITE


func _process(delta: float) -> void:
	if not visible:
		return
	# You went down, left, or the level went away.
	if not is_instance_valid(_bench) or not is_instance_valid(_player) or _player.is_downed \
			or not _bench.is_inside_tree() or _bench.global_position.distance_to(_player.global_position) > 4.0:
		close()
		return
	if not _building.is_empty():
		var before := _built
		_built += delta / BUILD_TIME
		if int(before * 4.0) != int(_built * 4.0) and _built < 1.0:
			_knock()
		if _built >= 1.0 or Upgrades.has(_building) or GameState.scrap < int(Upgrades.INFO[_building].cost):
			if _built >= 1.0:
				GameState.request_upgrade(_building)
			_building = ""
	for id: String in _notes:
		var parts: Dictionary = _notes[id]
		var busy := id == _building
		parts.bar.visible = busy
		parts.bar.value = _built
		parts.button.text = "Building..." if busy else "Build"
		parts.lift = move_toward(parts.lift, 1.0 if busy or (id == _hover and not Upgrades.has(id)) else 0.0, delta * 7.0)
		parts.note.rotation_degrees = parts.tilt * (1.0 - parts.lift)
		parts.note.scale = Vector2.ONE * (1.0 + 0.025 * parts.lift)
		parts.note.z_index = 1 if parts.lift > 0.0 else 0


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact") or event.is_action_pressed("open_storage")):
		close()
		get_viewport().set_input_as_handled()


## Little pencil drawings, 64 x 52.
func _sketch(on: Control, id: String) -> void:
	var pen := func(points: Array, closed := false) -> void:
		var line := PackedVector2Array(points)
		if closed:
			line.append(points[0])
		on.draw_polyline(line, INK, 2.2, true)
	match id:
		"flashlight":
			pen.call([Vector2(2, 20), Vector2(26, 20), Vector2(34, 13), Vector2(34, 39), Vector2(26, 32), Vector2(2, 32)], true)
			pen.call([Vector2(12, 20), Vector2(12, 16), Vector2(18, 16), Vector2(18, 20)])
			for y: float in [-13.0, 0.0, 13.0]:
				pen.call([Vector2(40, 26 + y * 0.8), Vector2(61, 26 + y * 1.7)])
		"bag":
			pen.call([Vector2(12, 20), Vector2(17, 12), Vector2(47, 12), Vector2(52, 20), Vector2(54, 48), Vector2(10, 48)], true)
			pen.call([Vector2(25, 12), Vector2(25, 4), Vector2(39, 4), Vector2(39, 12)])
			pen.call([Vector2(20, 29), Vector2(44, 29), Vector2(44, 42), Vector2(20, 42)], true)
		"pistol":
			pen.call([Vector2(4, 10), Vector2(58, 10), Vector2(58, 21), Vector2(26, 21), Vector2(21, 46), Vector2(7, 46), Vector2(11, 21), Vector2(4, 19)], true)
			on.draw_arc(Vector2(29, 24), 7.0, -0.3, PI, 14, INK, 2.2, true)
			pen.call([Vector2(8, 50), Vector2(21, 50)])
		"blade":
			pen.call([Vector2(4, 46), Vector2(16, 34), Vector2(22, 40), Vector2(10, 51)], true)
			pen.call([Vector2(18, 33), Vector2(50, 4), Vector2(59, 4), Vector2(56, 14), Vector2(24, 39)], true)
		"shoes":
			pen.call([Vector2(6, 10), Vector2(24, 10), Vector2(28, 24), Vector2(52, 31), Vector2(58, 41), Vector2(5, 41)], true)
			pen.call([Vector2(5, 46), Vector2(58, 46)])
			pen.call([Vector2(25, 16), Vector2(19, 18)])
			pen.call([Vector2(27, 22), Vector2(21, 24)])
		"aid":
			# a rolled bandage
			on.draw_arc(Vector2(22, 26), 18.0, 0.0, TAU, 32, INK, 2.2, true)
			on.draw_arc(Vector2(22, 26), 10.0, 0.4, TAU, 24, INK, 1.8, true)
			on.draw_arc(Vector2(22, 26), 4.0, 0.0, TAU, 14, INK, 1.8, true)
			pen.call([Vector2(22, 44), Vector2(60, 44), Vector2(60, 33), Vector2(39, 33)])
