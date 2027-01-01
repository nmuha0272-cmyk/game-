extends PuzzleInput
## The light box in the X-ray room. Hang up the films the team has found (any time, as many
## as you have). Each one shows a number somebody swallowed: the code of the surgeon's cabinet.

@export var films: Array[Node] = []
## The keypad whose code is on the films.
@export var source: Node

var _hung := 0  # one bit for every film

var _panels: Array = []  # [picture, number, its glowing back]
var _lamp := OmniLight3D.new()


func _ready() -> void:
	super()
	var kit := ShapeKit.new()
	var steel := ShapeKit.surface("rusty_metal", 1.2, Color(0.55, 0.56, 0.52))
	kit.box(Vector3(0, 0, -0.03), Vector3(2.5, 0.86, 0.08), steel)
	kit.box(Vector3(0, -0.45, 0.03), Vector3(2.5, 0.05, 0.12), steel)
	kit.finish(self)
	for i in 4:
		var x := -0.9 + i * 0.6
		var back := ShapeKit.paint(Color(0.55, 0.62, 0.64), 0.5)
		back.emission_enabled = true
		back.emission = Color(0.62, 0.80, 0.86)
		back.emission_energy_multiplier = 0.25
		_flat(Vector3(x, 0, 0.014), Vector2(0.54, 0.72), back)
		var print_ := StandardMaterial3D.new()
		print_.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		print_.albedo_texture = load("res://assets/textures/old_hospital/xray_%d.jpg" % (i + 1))
		var picture := _flat(Vector3(x, 0, 0.02), Vector2(0.52, 0.65), print_)
		var number := Label3D.new()
		number.font_size = 160
		number.pixel_size = 0.0012
		number.modulate = Color(1.0, 0.93, 0.72)
		number.outline_size = 44
		number.outline_modulate = Color(0.0, 0.01, 0.02, 0.95)
		number.position = Vector3(x + [0.0, 0.08, 0.03, 0.06][i], [0.12, -0.14, -0.10, 0.10][i], 0.026)
		add_child(number)
		_panels.append([picture, number, back])
	_lamp.light_color = Color(0.72, 0.88, 1.0)
	_lamp.omni_range = 4.5
	_lamp.position = Vector3(0, 0, 0.7)
	_lamp.shadow_enabled = false
	add_child(_lamp)
	source.code_changed.connect(_refresh.unbind(1))
	_refresh()
	if not multiplayer.is_server():
		_request_state.rpc_id(1)


func _flat(at: Vector3, size: Vector2, look: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = size
	node.mesh = quad
	node.material_override = look
	node.position = at
	add_child(node)
	return node


@rpc("any_peer", "reliable")
func _request_state() -> void:
	if multiplayer.is_server():
		_hang.rpc_id(multiplayer.get_remote_sender_id(), _hung)


func _found() -> int:
	var bits := 0
	for i in films.size():
		if films[i].is_active:
			bits |= 1 << i
	return bits


func _count(bits: int) -> int:
	return (bits & 1) + (bits >> 1 & 1) + (bits >> 2 & 1) + (bits >> 3 & 1)


func can_interact(_by: Player) -> bool:
	return enabled and not is_active


func get_prompt(_by: Player) -> String:
	if _found() & ~_hung:
		return "[E] Hang up the X-rays"
	return "Four X-rays go on here. %d hanging." % _count(_hung)


func _on_interact(_by: Player) -> void:
	var now := _hung | _found()
	if now == _hung:
		return
	_hang.rpc(now)
	if now == 15:
		server_set_active(true)
		GameState.server_announce("Four people. Each of them swallowed a number.")


@rpc("authority", "call_local", "reliable")
func _hang(bits: int) -> void:
	_hung = bits
	_refresh()


func _on_active_changed(active: bool) -> void:
	if active:
		_hung = 15
	_refresh()


func _refresh() -> void:
	if _panels.is_empty():
		return
	var code: String = source.get_display_code()
	for i in 4:
		var up := _hung >> i & 1 == 1
		(_panels[i][0] as Node3D).visible = up
		(_panels[i][1] as Label3D).visible = up
		(_panels[i][1] as Label3D).text = code.substr(i, 1)
		(_panels[i][2] as StandardMaterial3D).emission_energy_multiplier = 1.5 if up else 0.25
	_lamp.light_energy = 0.15 + 0.22 * _count(_hung)
