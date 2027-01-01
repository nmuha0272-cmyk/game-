class_name BagCard
extends PanelContainer
## One place in the bag (see bag_menu.gd): click it, double click it, or drag it to another one.

var menu: BagMenu
var place: Array
var full := false
var picture: TextureRect
var back: ColorRect


func _ready() -> void:
	mouse_entered.connect(func() -> void: back.material.set_shader_parameter("hover", 1.0))
	mouse_exited.connect(func() -> void: back.material.set_shader_parameter("hover", 0.0))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if event.double_click:
			menu.pick(place)
			menu._use_it()
		# (picking rebuilds the cards, and a drag has to start from a card that still exists)
		elif not full:
			menu.pick(place)
	elif event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT \
			and full and menu.visible and Rect2(Vector2.ZERO, size).has_point(event.position):
		accept_event()
		menu.pick(place)


func _get_drag_data(_at: Vector2) -> Variant:
	if not full:
		return null
	var ghost := TextureRect.new()
	ghost.texture = picture.texture
	ghost.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ghost.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ghost.size = Vector2(120, 86)
	ghost.position = -ghost.size / 2.0
	var holder := Control.new()
	holder.add_child(ghost)
	set_drag_preview(holder)
	return {"bag_place": place}


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return data is Dictionary and data.has("bag_place")


func _drop_data(_at: Vector2, data: Variant) -> void:
	menu.move(data.bag_place, place)
