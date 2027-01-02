class_name Weapons
## Every weapon in the game (firearms + melee). See GAME_PLAN.md for design.

const INFO := {
	"revolver": {
		"name": ".38 Revolver", "ammo": "38", "capacity": 6, "damage": 34.0,
		"noise": 30.0, "fire_delay": 0.45, "reload_time": 2.5, "auto": false,
		"pellets": 1, "hint": "Common sidearm. Loud.",
	},
	"pistol": {
		"name": "9mm Pistol", "ammo": "9mm", "capacity": 15, "damage": 22.0,
		"noise": 26.0, "fire_delay": 0.18, "reload_time": 1.6, "auto": false,
		"pellets": 1, "hint": "Semi-auto. Moderate noise.",
	},
	"pocket": {
		"name": "Pocket Pistol", "ammo": "9mm", "capacity": 8, "damage": 24.0,
		"noise": 22.0, "fire_delay": 0.16, "reload_time": 1.3, "auto": false,
		"pellets": 1, "hint": "Small and quick to reload. Only 8 shots.",
	},
	"suppressed_9mm": {
		"name": "Suppressed 9mm", "ammo": "9mm", "capacity": 12, "damage": 18.0,
		"noise": 8.0, "fire_delay": 0.2, "reload_time": 1.7, "auto": false,
		"pellets": 1, "suppressed": true, "hint": "Quiet. Rarer.",
	},
	"shotgun": {
		"name": "12ga Shotgun", "ammo": "12ga", "capacity": 6, "damage": 70.0,
		"noise": 34.0, "fire_delay": 0.8, "reload_time": 2.6, "auto": false,
		"pellets": 8, "hint": "Devastating up close. Very loud.",
	},
	"smg": {
		"name": "SMG", "ammo": "9mm", "capacity": 30, "damage": 14.0,
		"noise": 28.0, "fire_delay": 0.09, "reload_time": 2.0, "auto": true,
		"pellets": 1, "hint": "Full auto. Burns ammo fast. Loud.",
	},
	"rifle": {
		"name": "Bolt-Action Rifle", "ammo": "308", "capacity": 5, "damage": 55.0,
		"noise": 36.0, "fire_delay": 1.2, "reload_time": 3.0, "auto": false,
		"pellets": 1, "hint": "High damage at range. Very loud.",
	},
	"carbine": {
		"name": "Carbine", "ammo": "556", "capacity": 20, "damage": 20.0,
		"noise": 35.0, "fire_delay": 0.11, "reload_time": 2.3, "auto": true,
		"pellets": 1, "hint": "Full auto. Hits hard, and everything hears it.",
	},
	"service_rifle": {
		"name": "Service Rifle", "ammo": "556", "capacity": 20, "damage": 36.0,
		"noise": 36.0, "fire_delay": 0.24, "reload_time": 2.3, "auto": false,
		"pellets": 1, "hint": "One shot at a time. Every one counts.",
	},
	"assault": {
		"name": "Assault Rifle", "ammo": "762", "capacity": 30, "damage": 27.0,
		"noise": 38.0, "fire_delay": 0.13, "reload_time": 2.6, "auto": true,
		"pellets": 1, "hint": "Full auto. The hardest hitting and the loudest.",
	},
	"tranq": {
		"name": "Tranquilizer Gun", "ammo": "dart", "capacity": 1, "damage": 0.0,
		"stun": 5.0, "noise": 4.0, "fire_delay": 1.0, "reload_time": 2.2,
		"auto": false, "pellets": 1, "suppressed": true,
		"hint": "Stuns a monster for 5s. Silent. Extremely rare.",
	},
	"flare_gun": {
		"name": "Flare Gun", "ammo": "flare_shell", "capacity": 1, "damage": 5.0,
		"noise": 30.0, "fire_delay": 1.0, "reload_time": 2.4, "auto": false,
		"pellets": 1, "hint": "Lights the area and draws monsters. Loud.",
	},
	"knife": {
		"name": "Survival Knife", "type": "melee", "damage": 20.0, "speed": 2.0,
		"reach": 1.7, "max_durability": 170, "noise": 2.0,
		"bleed_chance": 0.25, "stab": true,
		"hint": "Very fast and quiet. You have to get close.",
	},
	"bayonet": {
		"name": "Bayonet", "type": "melee", "damage": 25.0, "speed": 1.7,
		"reach": 1.9, "max_durability": 150, "noise": 2.5,
		"bleed_chance": 0.25, "stab": true,
		"hint": "Fast and quiet, a little longer than a knife.",
	},
	"dagger": {
		"name": "Old Dagger", "type": "melee", "damage": 23.0, "speed": 1.8,
		"reach": 1.7, "max_durability": 90, "noise": 2.0,
		"bleed_chance": 0.7, "stab": true,
		"hint": "What it cuts keeps bleeding. It is old: it won't last.",
	},
	"shovel": {
		"name": "Trench Shovel", "type": "melee", "damage": 32.0, "speed": 0.95,
		"reach": 2.2, "max_durability": 190, "noise": 7.0,
		"knocks_back": true,
		"hint": "Hard enough to knock them back. Loud.",
	},
	"hatchet": {
		"name": "Hatchet", "type": "melee", "damage": 38.0, "speed": 1.0,
		"reach": 2.0, "max_durability": 140, "noise": 5.0,
		"bleed_chance": 0.2,
		"hint": "Lighter than the fire axe, and quicker.",
	},
	"reinforced_pipe": {
		"name": "Reinforced Pipe", "type": "melee", "damage": 30.0, "speed": 0.9,
		"reach": 2.2, "max_durability": 200, "noise": 4.0,
		"craft_time": 5.0,
		"hint": "Pipe wrapped in duct tape. 2x durability.",
	},
	"improvised_axe": {
		"name": "Fire Axe", "type": "melee", "damage": 45.0, "speed": 0.7,
		"reach": 2.2, "max_durability": 150, "noise": 6.0,
		"craft_time": 8.0,
		"hint": "An old, rusty fire axe. High damage, slow.",
	},
	"machete": {
		"name": "Machete", "type": "melee", "damage": 30.0, "speed": 1.3,
		"reach": 1.8, "max_durability": 120, "noise": 5.0,
		"bleed_chance": 0.25, "craft_time": 6.0,
		"hint": "Fast, causes bleeding.",
	},
	"gear_axe": {
		"name": "Gear Axe", "type": "melee", "damage": 55.0, "speed": 0.5,
		"reach": 2.4, "max_durability": 180, "noise": 8.0,
		"armor_pierce": 0.5, "craft_time": 10.0,
		"hint": "Heavy industrial axe. Pierces armor.",
	},
}

## Ammo types and their display names.
const AMMO := {
	"38": {"name": ".38 Rounds"},
	"9mm": {"name": "9mm Rounds"},
	"12ga": {"name": "12ga Shells"},
	"308": {"name": ".308 Rounds"},
	"556": {"name": "5.56 Rounds"},
	"762": {"name": "7.62 Rounds"},
	"dart": {"name": "Tranq Dart"},
	"flare_shell": {"name": "Flare Shell"},
}


static func display_name(id: String) -> String:
	return INFO[id].name if INFO.has(id) else "(no weapon)"


## The ammo type a firearm takes ("" if melee or unknown).
static func ammo_type(id: String) -> String:
	return INFO[id].get("ammo", "") if INFO.has(id) else ""


## True if this weapon ID is a melee weapon.
static func is_melee(id: String) -> bool:
	return INFO.has(id) and INFO[id].get("type", "") == "melee"


## Get full info dict for a firearm.
static func get_info(id: String) -> Dictionary:
	return INFO.get(id, {})


## Seconds from one swing to the next.
static func swing_time(id: String) -> float:
	return 0.8 / maxf(float(INFO.get(id, {}).get("speed", 1.0)), 0.1)


## Get full info dict for a melee weapon.
static func get_melee_info(id: String) -> Dictionary:
	return INFO.get(id, {})


## Real gun models: they replace the gray box (id -> [file, length in meters]).
## The model should point its muzzle toward -Z with the top up (like the box).
const MODELS := {
	"pistol": ["res://assets/models/weapons/cgtrader_optimized_Glock17.fbx", 0.22],  # Nasir's Glock 17
}

## The guns the team sent (tools/blender/make_weapon_pack.py). Private files: looked at first,
## and without them the lists below are used.
const PACK := {
	"pistol": "res://assets/models/weapons/pack_pistol.glb",
	"smg": "res://assets/models/weapons/pack_smg.glb",
	"carbine": "res://assets/models/weapons/pack_carbine.glb",
	"service_rifle": "res://assets/models/weapons/pack_m16.glb",
	"pocket": "res://assets/models/weapons/pack_pm.glb",
	"assault": "res://assets/models/weapons/pack_assault.glb",
	"shotgun": "res://assets/models/weapons/pack_shotgun.glb",
	# (the blades and tools: tools/blender/make_melee_pack.py)
	"knife": "res://assets/models/weapons/pack_knife.glb",
	"bayonet": "res://assets/models/weapons/pack_bayonet.glb",
	"dagger": "res://assets/models/weapons/pack_dagger.glb",
	"shovel": "res://assets/models/weapons/pack_shovel.glb",
	"hatchet": "res://assets/models/weapons/pack_hatchet.glb",
}

## The sent ammo: the calibre's name in assets/models/ammo/, and how big its box is.
const AMMO_MODELS := {
	"38": ["357mag", Vector3(0.064, 0.045, 0.141)],
	"9mm": ["9mm", Vector3(0.071, 0.031, 0.122)],
	"12ga": ["12x70", Vector3(0.109, 0.169, 0.125)],
	"308": ["308win", Vector3(0.160, 0.125, 0.123)],
	"556": ["556x45", Vector3(0.125, 0.034, 0.090)],
	"762": ["762x39", Vector3(0.070, 0.091, 0.096)],
}
## These guns throw out the empty casing (after so many seconds: a pump or a bolt takes a moment).
const THROWS_CASING := {"pistol": 0.0, "suppressed_9mm": 0.0, "smg": 0.0, "carbine": 0.0, "assault": 0.0, "service_rifle": 0.0, "pocket": 0.0, "shotgun": 0.38, "rifle": 0.55}


## "box", "round" or "case" of an ammo type: the path of its model, or "" when it isn't there.
static func ammo_model(type: String, what: String) -> String:
	if not AMMO_MODELS.has(type):
		return ""
	var path := "res://assets/models/ammo/%s_%s.glb" % [what, AMMO_MODELS[type][0]]
	return path if ResourceLoader.exists(path) else ""


## Deepwell's own weapons, made in Blender by tools/blender/make_weapons.py.
## They are already the right size, and held at their middle point (0, 0, 0).
## To use another model instead, put it in MODELS: that list is looked at first.
const OWN := {
	"fire_axe": "res://assets/models/weapons/fire_axe.glb",  # the real fire axe; if it's missing, the taped one is used
	"machete": "res://assets/models/weapons/own_machete.glb",
	"improvised_axe": "res://assets/models/weapons/own_improvised_axe.glb",
	"revolver": "res://assets/models/weapons/own_revolver.glb",
	"shotgun": "res://assets/models/weapons/own_shotgun.glb",
	"gear_axe": "res://assets/models/weapons/own_gear_axe.glb",
	"zombie_weapon": "res://assets/models/weapons/zombie_weapon.glb",  # the gear weapon the team sent; if it is missing, our own gear axe is used
	"reinforced_pipe": "res://assets/models/weapons/own_reinforced_pipe.glb",
	"rifle": "res://assets/models/weapons/own_rifle.glb",
	"smg": "res://assets/models/weapons/own_smg.glb",
	"tranq": "res://assets/models/weapons/own_tranq.glb",
	"suppressed_9mm": "res://assets/models/weapons/own_suppressed_9mm.glb",
}


const STEEL := Color(0.16, 0.165, 0.18)
const WORN := Color(0.36, 0.36, 0.37)
const WOOD := Color(0.27, 0.15, 0.075)
const BLACK := Color(0.055, 0.055, 0.06)
const TAPE := Color(0.52, 0.53, 0.55)


## The weapon's look: its real model if it has one (MODELS), or built from simple shapes.
## The muzzle (or the blade) points to -Z, the top is up.
static func make_mesh(id: String) -> Node3D:
	if PACK.has(id) and ResourceLoader.exists(PACK[id]):
		return (load(PACK[id]) as PackedScene).instantiate()
	id = {"carbine": "smg", "assault": "smg", "service_rifle": "rifle", "pocket": "pistol"}.get(id, id)
	if MODELS.has(id) and ResourceLoader.exists(MODELS[id][0]):
		var length: float = MODELS[id][1]
		var model := Items.fit_model(MODELS[id][0], Vector3(0.05, 0.14, length))
		for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			part.material_override = _material(BLACK)  # (the file comes without its colors: bright white)
		return model
	if id == "gear_axe" and ResourceLoader.exists(OWN["zombie_weapon"]):
		id = "zombie_weapon"
	if id == "improvised_axe" and ResourceLoader.exists(OWN["fire_axe"]):
		id = "fire_axe"
	if OWN.has(id) and ResourceLoader.exists(OWN[id]):
		return (load(OWN[id]) as PackedScene).instantiate()
	if INFO.get(id, {}).get("type", "") == "melee":
		return make_melee_mesh(id)
	var gun := Node3D.new()
	match id:
		"revolver":
			_add(gun, [_part(Vector3(0.026, 0.05, 0.11), Vector3(0, 0.0, 0.0), STEEL), _tube(0.011, 0.15, Vector3(0, 0.02, -0.125), STEEL),
				_part(Vector3(0.012, 0.018, 0.14), Vector3(0, 0.0, -0.12), STEEL), _tube(0.024, 0.05, Vector3(0, 0.0, 0.0), WORN),
				_part(Vector3(0.006, 0.012, 0.012), Vector3(0, 0.037, -0.19), BLACK), _part(Vector3(0.01, 0.03, 0.014), Vector3(0, 0.035, 0.06), WORN, 30)])
			_handle(gun, Vector3(0, -0.06, 0.075), Vector3(0.03, 0.11, 0.045), WOOD)
		"shotgun":
			_add(gun, [_part(Vector3(0.038, 0.06, 0.2), Vector3(0, 0, 0.02), STEEL), _tube(0.013, 0.52, Vector3(0, 0.017, -0.34), STEEL),
				_tube(0.012, 0.42, Vector3(0, -0.014, -0.29), BLACK), _tube(0.022, 0.15, Vector3(0, -0.014, -0.28), WOOD),
				_part(Vector3(0.036, 0.055, 0.13), Vector3(0, -0.018, 0.165), WOOD, 12), _part(Vector3(0.036, 0.1, 0.2), Vector3(0, -0.05, 0.315), WOOD, 5),
				_part(Vector3(0.038, 0.11, 0.014), Vector3(0, -0.058, 0.42), BLACK, 5)])
			_guard(gun, Vector3(0, -0.045, 0.08))
		"rifle":
			_add(gun, [_part(Vector3(0.034, 0.045, 0.22), Vector3(0, 0, 0.02), STEEL), _tube(0.0095, 0.56, Vector3(0, 0.012, -0.37), STEEL),
				_part(Vector3(0.038, 0.036, 0.44), Vector3(0, -0.022, -0.22), WOOD), _part(Vector3(0.036, 0.055, 0.14), Vector3(0, -0.025, 0.175), WOOD, 12),
				_part(Vector3(0.036, 0.105, 0.22), Vector3(0, -0.058, 0.335), WOOD, 5), _tube(0.015, 0.2, Vector3(0, 0.062, 0.0), BLACK),
				_tube(0.02, 0.05, Vector3(0, 0.062, -0.11), BLACK), _part(Vector3(0.012, 0.03, 0.014), Vector3(0, 0.038, -0.05), BLACK),
				_part(Vector3(0.012, 0.03, 0.014), Vector3(0, 0.038, 0.06), BLACK), _part(Vector3(0.055, 0.01, 0.01), Vector3(0.04, 0.01, 0.09), WORN),
				_part(Vector3(0.018, 0.018, 0.018), Vector3(0.07, 0.01, 0.09), BLACK)])
			_guard(gun, Vector3(0, -0.04, 0.07))
		"smg":
			_add(gun, [_part(Vector3(0.042, 0.06, 0.26), Vector3(0, 0, 0), STEEL), _tube(0.017, 0.13, Vector3(0, 0.008, -0.19), BLACK),
				_tube(0.008, 0.06, Vector3(0, 0.008, -0.28), WORN), _part(Vector3(0.026, 0.19, 0.036), Vector3(0, -0.12, -0.075), BLACK, 6),
				_part(Vector3(0.008, 0.01, 0.2), Vector3(0.015, 0.012, 0.22), STEEL), _part(Vector3(0.008, 0.01, 0.2), Vector3(-0.015, 0.012, 0.22), STEEL),
				_part(Vector3(0.042, 0.09, 0.012), Vector3(0, -0.02, 0.32), BLACK), _part(Vector3(0.01, 0.018, 0.02), Vector3(0, 0.038, -0.11), BLACK)])
			_handle(gun, Vector3(0, -0.075, 0.07), Vector3(0.032, 0.11, 0.045), BLACK)
			_guard(gun, Vector3(0, -0.042, 0.02))
		"suppressed_9mm":
			_add(gun, [_part(Vector3(0.028, 0.034, 0.19), Vector3(0, 0.014, 0), STEEL), _part(Vector3(0.026, 0.024, 0.16), Vector3(0, -0.012, 0.005), BLACK),
				_tube(0.016, 0.16, Vector3(0, 0.016, -0.175), BLACK), _part(Vector3(0.006, 0.01, 0.01), Vector3(0, 0.036, 0.08), WORN)])
			_handle(gun, Vector3(0, -0.07, 0.06), Vector3(0.03, 0.11, 0.045), BLACK)
			_guard(gun, Vector3(0, -0.035, 0.015))
		"tranq":
			_add(gun, [_part(Vector3(0.032, 0.05, 0.2), Vector3(0, 0, 0.02), Color(0.2, 0.25, 0.2)), _tube(0.012, 0.3, Vector3(0, 0.012, -0.22), STEEL),
				_tube(0.014, 0.16, Vector3(0, -0.022, -0.14), Color(0.55, 0.5, 0.2)), _tube(0.007, 0.03, Vector3(0, 0.012, -0.38), Color(0.75, 0.15, 0.1))])
			_handle(gun, Vector3(0, -0.07, 0.085), Vector3(0.032, 0.11, 0.045), BLACK)
			_guard(gun, Vector3(0, -0.035, 0.03))
		_:  # the flare gun (and anything new)
			_add(gun, [_part(Vector3(0.036, 0.055, 0.1), Vector3(0, 0, 0.02), Color(0.72, 0.2, 0.07)), _tube(0.021, 0.15, Vector3(0, 0.008, -0.1), Color(0.72, 0.2, 0.07)),
				_tube(0.024, 0.014, Vector3(0, 0.008, -0.17), BLACK), _part(Vector3(0.01, 0.025, 0.014), Vector3(0, 0.035, 0.065), WORN, 30)])
			_handle(gun, Vector3(0, -0.065, 0.055), Vector3(0.032, 0.1, 0.042), BLACK)
			_guard(gun, Vector3(0, -0.035, 0.01))
	return gun


static func make_melee_mesh(id: String) -> Node3D:
	var holder := Node3D.new()
	match id:
		"machete":
			_add(holder, [_part(Vector3(0.004, 0.05, 0.3), Vector3(0, 0, -0.17), WORN), _part(Vector3(0.0045, 0.062, 0.12), Vector3(0, -0.004, -0.36), WORN, -5),
				_part(Vector3(0.002, 0.008, 0.4), Vector3(0, -0.028, -0.21), Color(0.62, 0.62, 0.62)), _part(Vector3(0.026, 0.036, 0.13), Vector3(0, 0, 0.045), WOOD),
				_part(Vector3(0.03, 0.05, 0.012), Vector3(0, 0, -0.022), BLACK)])
			for z: float in [0.01, 0.045, 0.08]:
				holder.add_child(_part(Vector3(0.029, 0.008, 0.008), Vector3(0, 0, z), WORN))
		"knife", "bayonet", "dagger":
			_add(holder, [_part(Vector3(0.004, 0.032, 0.19), Vector3(0, 0, -0.11), WORN), _part(Vector3(0.014, 0.07, 0.01), Vector3(0, 0, -0.01), STEEL),
				_part(Vector3(0.024, 0.03, 0.11), Vector3(0, 0, 0.05), BLACK)])
		"shovel":
			_add(holder, [_tube(0.016, 0.42, Vector3(0, 0, 0.0), WOOD), _part(Vector3(0.006, 0.16, 0.2), Vector3(0, 0, -0.29), STEEL)])
		"hatchet":
			_add(holder, [_tube(0.016, 0.55, Vector3(0, 0, -0.05), WOOD), _part(Vector3(0.02, 0.17, 0.08), Vector3(0, -0.06, -0.29), STEEL)])
		"gear_axe":
			_add(holder, [_tube(0.017, 0.68, Vector3(0, 0, -0.08), STEEL), _tube(0.021, 0.16, Vector3(0, 0, 0.17), BLACK)])
			var gear := _tube(0.085, 0.028, Vector3(0, 0.05, -0.36), WORN)
			gear.rotation_degrees = Vector3(0, 0, 90)
			holder.add_child(gear)
			for i in 10:
				var a := TAU * i / 10.0
				holder.add_child(_part(Vector3(0.026, 0.024, 0.03), Vector3(0, 0.05 + sin(a) * 0.092, -0.36 + cos(a) * 0.092), WORN, rad_to_deg(-a)))
		_:  # a pipe, with or without an axe head taped on
			_add(holder, [_tube(0.015, 0.62, Vector3(0, 0, -0.1), WORN), _tube(0.019, 0.13, Vector3(0, 0, 0.14), TAPE)])
			if id == "improvised_axe":
				_add(holder, [_part(Vector3(0.026, 0.05, 0.06), Vector3(0, 0.005, -0.36), Color(0.45, 0.12, 0.08)), _part(Vector3(0.018, 0.07, 0.085), Vector3(0, -0.055, -0.36), Color(0.45, 0.12, 0.08)),
					_part(Vector3(0.008, 0.03, 0.125), Vector3(0, -0.102, -0.36), Color(0.6, 0.6, 0.6)), _tube(0.02, 0.03, Vector3(0, 0, -0.31), TAPE), _tube(0.02, 0.02, Vector3(0, 0, -0.405), TAPE)])
			else:
				_add(holder, [_tube(0.023, 0.05, Vector3(0, 0, -0.39), STEEL), _tube(0.019, 0.06, Vector3(0, 0, -0.3), TAPE)])
	return holder


## Ammo, the walkie-talkie and the torches, built from simple shapes (null: not one of those).
## They stand up, like their sizes in Items.INFO.
static func make_small_thing(id: String) -> Node3D:
	var brass := Color(0.72, 0.52, 0.2)
	var box := ammo_model(id.trim_prefix("ammo_"), "box")
	if not box.is_empty():
		return (load(box) as PackedScene).instantiate()
	var thing := Node3D.new()
	match id:
		"ammo_556", "ammo_762":
			_add(thing, [_part(Vector3(0.022, 0.15, 0.05), Vector3.ZERO, STEEL), _tube(0.004, 0.05, Vector3(0, 0.078, 0), brass)])
		"ammo_38":
			_add(thing, [_up(0.021, 0.014, Vector3(0, -0.012, 0), BLACK)])
			for i in 6:
				var at := Vector3(cos(TAU * i / 6.0), 0, sin(TAU * i / 6.0)) * 0.0135
				_add(thing, [_up(0.0052, 0.034, at + Vector3.UP * 0.005, brass), _up(0.004, 0.012, at + Vector3.UP * 0.026, Color(0.42, 0.3, 0.24))])
		"ammo_9mm":
			_add(thing, [_part(Vector3(0.022, 0.11, 0.034), Vector3.ZERO, STEEL), _part(Vector3(0.026, 0.01, 0.04), Vector3(0, -0.058, 0), BLACK)])
			var round := _tube(0.005, 0.026, Vector3(0, 0.059, 0), brass)
			thing.add_child(round)
		"ammo_12ga":
			for i in 6:
				var at := Vector3((i % 3 - 1) * 0.024, 0, (i / 3) * 0.024 - 0.012)
				_add(thing, [_up(0.0105, 0.045, at + Vector3.UP * 0.01, Color(0.62, 0.1, 0.07)), _up(0.0112, 0.016, at - Vector3.UP * 0.019, brass)])
		"ammo_308":
			_add(thing, [_part(Vector3(0.064, 0.012, 0.012), Vector3(0, -0.032, 0), WORN)])
			for i in 5:
				var at := Vector3((i - 2) * 0.0125, 0, 0)
				_add(thing, [_up(0.0055, 0.052, at, brass), _up(0.0035, 0.024, at + Vector3.UP * 0.037, Color(0.5, 0.33, 0.22))])
		"ammo_dart":
			_add(thing, [_up(0.0085, 0.06, Vector3.ZERO, Color(0.55, 0.75, 0.72)), _up(0.0015, 0.04, Vector3(0, 0.05, 0), WORN),
				_up(0.011, 0.022, Vector3(0, -0.04, 0), Color(0.8, 0.16, 0.1)), _up(0.0092, 0.008, Vector3(0, 0.03, 0), STEEL)])
		"ammo_flare_shell":
			_add(thing, [_up(0.02, 0.062, Vector3(0, 0.01, 0), Color(0.72, 0.2, 0.07)), _up(0.0212, 0.02, Vector3(0, -0.03, 0), brass), _up(0.0205, 0.008, Vector3(0, 0.03, 0), BLACK)])
		"walkie":
			_add(thing, [_part(Vector3(0.058, 0.125, 0.034), Vector3(0, -0.025, 0), Color(0.12, 0.13, 0.11)), _up(0.006, 0.09, Vector3(-0.019, 0.08, 0), BLACK),
				_up(0.008, 0.014, Vector3(0.014, 0.044, 0), BLACK), _part(Vector3(0.036, 0.018, 0.004), Vector3(0, 0.016, 0.017), Color(0.45, 0.55, 0.3)),
				_part(Vector3(0.008, 0.035, 0.014), Vector3(-0.031, 0.0, 0), Color(0.6, 0.15, 0.08))])
			for i in 5:
				thing.add_child(_part(Vector3(0.04, 0.003, 0.004), Vector3(0, -0.015 - i * 0.009, 0.017), BLACK))
		"flashlight", "heavy_flashlight":
			var big := id == "heavy_flashlight"
			var r := 0.034 if big else 0.017
			var h := 0.28 if big else 0.17
			_add(thing, [_up(r, h, Vector3(0, -0.02, 0), STEEL if not big else Color(0.25, 0.27, 0.22)), _up(r * 1.5, h * 0.2, Vector3(0, h * 0.5, 0), BLACK),
				_up(r * 1.3, 0.004, Vector3(0, h * 0.6 + 0.001, 0), Color(0.95, 0.92, 0.75)), _up(r * 1.08, h * 0.3, Vector3(0, -h * 0.25, 0), BLACK),
				_part(Vector3(r * 0.6, h * 0.1, r * 0.5), Vector3(0, h * 0.2, r), Color(0.6, 0.15, 0.08))])
		"bandage":
			var gauze := Color(0.86, 0.83, 0.74)
			# A roll: rings inside rings, and the loose end lying on the floor.
			for i in 6:
				var ring := _tube(0.026 - 0.004 * i, 0.06 + 0.0008 * i, Vector3.ZERO, gauze.darkened(0.22 if i % 2 == 1 else 0.0))
				(ring.mesh as CylinderMesh).radial_segments = 32
				ring.rotation_degrees = Vector3(0, 90, 90)
				thing.add_child(ring)
			_add(thing, [_part(Vector3(0.059, 0.0025, 0.045), Vector3(0, -0.0245, 0.024), gauze.darkened(0.06))])
		"brake_handle":
			var iron := Color(0.30, 0.30, 0.31)
			_add(thing, [_up(0.016, 0.24, Vector3(0, 0.0, 0), iron), _up(0.026, 0.10, Vector3(0, 0.12, 0), Color(0.5, 0.06, 0.04)), _up(0.030, 0.014, Vector3(0, 0.065, 0), iron),
				_part(Vector3(0.075, 0.05, 0.05), Vector3(0.012, -0.135, 0), iron), _part(Vector3(0.03, 0.03, 0.056), Vector3(0.04, -0.135, 0), BLACK)])
		"antiseptic":
			var glass := Color(0.33, 0.15, 0.05)
			_add(thing, [_up(0.021, 0.062, Vector3(0, -0.01, 0), glass), _up(0.011, 0.014, Vector3(0, 0.027, 0), glass), _up(0.0135, 0.014, Vector3(0, 0.04, 0), Color(0.85, 0.83, 0.78)),
				_up(0.0216, 0.032, Vector3(0, -0.013, 0), Color(0.83, 0.79, 0.66)), _up(0.0219, 0.006, Vector3(0, -0.004, 0), Color(0.15, 0.35, 0.3))])
		_:
			thing.free()
			return null
	return thing


## A round bar standing up.
static func _up(radius: float, length: float, pos: Vector3, color: Color) -> MeshInstance3D:
	var bar := _tube(radius, length, pos, color)
	bar.rotation_degrees.x = 0.0
	return bar


static func _add(to: Node3D, parts: Array) -> void:
	for part: Node3D in parts:
		to.add_child(part)


static func _handle(to: Node3D, at: Vector3, size: Vector3, color: Color) -> void:
	to.add_child(_part(size, at, color, -16))


## The trigger and the loop around it.
static func _guard(to: Node3D, at: Vector3) -> void:
	_add(to, [_part(Vector3(0.008, 0.004, 0.055), at + Vector3(0, -0.018, 0), BLACK), _part(Vector3(0.008, 0.03, 0.004), at + Vector3(0, -0.004, -0.027), BLACK),
		_part(Vector3(0.005, 0.02, 0.005), at + Vector3(0, -0.002, 0.005), WORN, 12)])


## A round bar along Z.
static func _tube(radius: float, length: float, pos: Vector3, color: Color) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 14
	mesh.rings = 1
	instance.mesh = mesh
	instance.rotation_degrees.x = 90.0
	instance.position = pos
	instance.material_override = _material(color)
	return instance


static func _part(size: Vector3, pos: Vector3, color: Color, tilt := 0.0) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.position = pos
	instance.rotation_degrees.x = tilt
	instance.material_override = _material(color)
	return instance


static func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	var metal := color == STEEL or color == WORN
	material.metallic = 0.75 if metal else 0.0
	material.roughness = 0.42 if metal else 0.62
	return material