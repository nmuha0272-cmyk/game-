extends Node3D
## Shows the character's permanent item (camera or wrench; for friends also the flashlight) in the lower right of the first-person view.

## Render layer for held items. The flashlight is set to skip this layer,
## so the item right in front of the lens doesn't get blasted white.
const HELD_ITEM_LAYER := 2

@export var player: Player


func _ready() -> void:
	var character := player.character
	if not Characters.INFO.has(character):
		return
	# You never see a flashlight in your own hand, only its light. (Friends still see yours.)
	if player.is_multiplayer_authority() and "flashlight" in Characters.INFO[character].held_item:
		return
	var scene: PackedScene = load(Characters.INFO[character].held_item)
	var item := scene.instantiate()
	add_child(item)
	for mesh in item.find_children("*", "GeometryInstance3D"):
		mesh.layers = HELD_ITEM_LAYER
		if player.is_multiplayer_authority():
			# It's right in front of your own beam: its shadow would be a big black club on every wall.
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# A little light of its own (only on the item), so it's never a black shape.
	var glint := OmniLight3D.new()
	glint.light_cull_mask = HELD_ITEM_LAYER
	glint.light_color = Color(1.0, 0.93, 0.82)
	glint.light_energy = 0.16
	glint.light_volumetric_fog_energy = 0.0
	glint.omni_range = 0.9
	glint.position = Vector3(-0.22, 0.3, 0.12)
	add_child(glint)


## Only one thing at a time: a weapon that's out takes this thing's place.
func _process(_delta: float) -> void:
	# (Only what's inside: third person hides this whole node by itself.)
	var show_it: bool = not player.get_node("WeaponControls").get("_drawn")
	for child: Node3D in get_children():
		child.visible = show_it
