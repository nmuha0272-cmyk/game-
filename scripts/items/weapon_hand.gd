extends Node3D
## Shows the player's weapon in their hand while it's out (C puts it away), and hides it
## when holstered. The weapon is the item in the active quick slot.
## Built from boxes for now (no animations yet).
##
## When a monster is nearby, the weapon shakes with fear. Nora (journalist,
## not a soldier) shakes hardest.

## How each weapon is held: [moved by (metres), turned by (degrees)]. Guns point where you look;
## blades are raised across the screen, so you can see them.
const GUN_HOLD := [Vector3(-0.02, 0.05, 0.06), Vector3(3, 25, 0)]
const HOLD := {
	"machete": [Vector3(0.02, 0.0, 0.1), Vector3(38, 62, 8)],
	"improvised_axe": [Vector3(0.04, -0.04, 0.02), Vector3(50, 58, 10)],
	"reinforced_pipe": [Vector3(0.04, -0.04, 0.02), Vector3(50, 58, 10)],
	"gear_axe": [Vector3(0.04, -0.06, 0.0), Vector3(50, 58, 10)],
	"shotgun": [Vector3(-0.05, 0.04, 0.16), Vector3(4, 27, 0)],
	"rifle": [Vector3(-0.05, 0.04, 0.16), Vector3(4, 27, 0)],
	"smg": [Vector3(-0.03, 0.05, 0.08), Vector3(4, 27, 0)],
}

@export var controls: Node
@export var inventory: Inventory

var _shown := ""
var _rng := RandomNumberGenerator.new()
var _base_position := Vector3.ZERO


func _ready() -> void:
	if inventory:
		inventory.changed.connect(_refresh)
	_rng.randomize()
	_base_position = position
	_refresh()


func _process(_delta: float) -> void:
	# Drawing/holstering doesn't change the inventory, so check each frame
	# (cheap: it only rebuilds when the answer changes).
	_refresh()

	# Shake the weapon with fear when a monster is near.
	var fear: float = inventory.player.get_meta("fear", 0.0)
	if fear > 0.05:
		var shake := fear
		if inventory.player.character == Characters.Id.JOURNALIST:
			shake *= 1.8  # Nora shakes hardest - not trained with guns
		elif inventory.player.character == Characters.Id.SON:
			shake *= 0.6  # Eli's Army Reserve training steadies him
		shake = clampf(shake, 0.0, 1.0)
		var amp := shake * 0.10
		position = _base_position + Vector3(
			_rng.randf_range(-amp, amp),
			_rng.randf_range(-amp, amp),
			_rng.randf_range(-amp, amp))
	else:
		position = _base_position


func _refresh() -> void:
	var item: Dictionary = inventory.get_active_quick() if inventory else {}
	var drawn: bool = controls != null and controls.get("_drawn") == true
	var id: String = Items.weapon_id(item) if drawn else ""
	if id == _shown:
		return
	_shown = id
	for child in get_children():
		remove_child(child)
		child.queue_free()
	if id.is_empty() or not Weapons.INFO.has(id):
		return
	var weapon := Node3D.new()
	var hold: Array = HOLD.get(id, GUN_HOLD)
	weapon.position = hold[0]
	weapon.rotation_degrees = hold[1]
	weapon.add_child(Weapons.make_mesh(id))
	add_child(weapon)
	# A faint shine, so it's never just a black shape (the flashlight is away while it's out).
	var glint := OmniLight3D.new()
	glint.light_color = Color(0.8, 0.88, 1.0)
	glint.light_energy = 0.35
	glint.light_volumetric_fog_energy = 0.0
	glint.omni_range = 0.8
	glint.position = Vector3(-0.15, 0.3, 0.2)
	add_child(glint)
