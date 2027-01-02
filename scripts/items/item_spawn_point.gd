@tool
extends Marker3D
## Marks where an item appears when the level starts. Pick the item in the
## Inspector. The host's ItemSpawner creates the real item here.

@export_enum("battery", "fuse", "keycard_green", "keycard_yellow", "keycard_red",
		"crowbar", "flare", "grenade", "frag", "medkit", "bandage", "antiseptic", "gas_mask", "walkie", "reel_tape",
		"pouch", "backpack",
		"car_battery", "fuel_can", "ammo_38", "ammo_9mm", "ammo_12ga",
		"ammo_308", "ammo_556", "ammo_762", "ammo_dart",
		"weapon_revolver", "weapon_pistol", "weapon_suppressed_9mm",
		"weapon_shotgun", "weapon_smg", "weapon_rifle", "weapon_carbine", "weapon_assault", "weapon_service_rifle", "weapon_pocket", "weapon_tranq",
		"weapon_improvised_axe", "weapon_machete", "weapon_knife", "weapon_bayonet", "weapon_dagger", "weapon_shovel", "weapon_hatchet", "weapon_gear_axe", "reinforced_pipe", "floppy_disk", "brass_key", "brake_handle") var item_id := "battery"
## For reel tapes: which lore entry is recorded on it (lore/<id>.tres).
@export var lore_id := ""
