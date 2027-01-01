extends Node3D
## Shows the selected gear item in your left hand (lower left of the screen).
## Every computer shows it, so you can see what teammates are holding.

@export var inventory: Inventory

var _shown_id := ""
var _glint: OmniLight3D


func _ready() -> void:
	inventory.changed.connect(_refresh)
	# A little light of its own (only on the item), so it's never a black shape.
	_glint = OmniLight3D.new()
	_glint.light_cull_mask = 2
	_glint.light_color = Color(1.0, 0.93, 0.82)
	_glint.light_energy = 0.3
	_glint.light_volumetric_fog_energy = 0.0
	_glint.omni_range = 0.9
	_glint.position = Vector3(0.2, 0.3, 0.25)
	add_child(_glint)
	_refresh()


func _refresh() -> void:
	var item: Dictionary = inventory.get_active_quick()
	# Weapons are shown by WeaponHand instead (in the right hand, when drawn).
	var id: String = "" if Items.is_weapon(item) else str(item.get("id", ""))
	if id == "flashlight" and inventory.player.is_multiplayer_authority():
		id = ""  # you only see its light
	if id == _shown_id:
		return
	_shown_id = id
	_glint.visible = id != ""
	for child in get_children():
		if child != _glint:
			child.queue_free()
	if id.is_empty():
		return
	# Same trick as the character's held item: the flashlight skips layer 2.
	var held := Items.make_mesh(id, 2)
	held.rotation_degrees = Items.INFO[id].get("hand_turn", Vector3.ZERO)
	held.position = Items.INFO[id].get("hand_move", Vector3.ZERO)
	add_child(held)
