class_name Items
## Every gear item in the game, in one place. An item in an inventory is a
## small Dictionary like {"id": "gas_mask", "filter": 45.0}.

const INFO := {
	"battery": {
		"name": "Battery", "shape": "cylinder", "size": Vector3(0.025, 0.09, 0),
		"color": Color(0.85, 0.7, 0.15), "model": "res://assets/models/item_pack/battery.glb",
		"hint": "Click to recharge your flashlight.",
	},
	"fuse": {
		"name": "Fuse", "shape": "cylinder", "size": Vector3(0.025, 0.1, 0),
		"color": Color(0.85, 0.8, 0.65), "model": "res://assets/models/light/fuse.glb",
		"hint": "Fits into fuse boxes to power doors and machines.",
	},
	"keycard_green": {
		"name": "Green Keycard", "shape": "box", "size": Vector3(0.085, 0.006, 0.055),
		"color": Color(0.15, 0.6, 0.2), "model": "res://assets/models/item_pack/keycard_green.glb",
		"hint": "Opens Green security doors. Just carry it.",
	},
	"keycard_yellow": {
		"name": "Yellow Keycard", "shape": "box", "size": Vector3(0.085, 0.006, 0.055),
		"color": Color(0.85, 0.75, 0.1), "model": "res://assets/models/item_pack/keycard_yellow.glb",
		"hint": "Opens Yellow (and Green) security doors. Just carry it.",
	},
	"keycard_red": {
		"name": "Red Keycard", "shape": "box", "size": Vector3(0.085, 0.006, 0.055),
		"color": Color(0.75, 0.1, 0.08), "model": "res://assets/models/item_pack/keycard_red.glb",
		"hint": "Opens every security door. Just carry it.",
	},
	"brass_key": {
		"name": "Brass Key", "shape": "box", "size": Vector3(0.025, 0.004, 0.07),
		"color": Color(0.75, 0.6, 0.2), "model": "res://assets/models/item_pack/brass_key.glb",
		"hint": "A janitor's key on a bloody ring. It opens the janitor's closet.",
	},
	"floppy_disk": {
		"name": "Floppy Disk", "shape": "box", "size": Vector3(0.09, 0.004, 0.094),
		"color": Color(0.08, 0.1, 0.25), "model": "res://assets/models/item_pack/floppy_disk.glb",
		"hint": "An old 3.5\" disk, labeled RECORDS. Old computers can still read it.",
	},
	"crowbar": {
		"name": "Crowbar", "shape": "box", "size": Vector3(0.13, 0.62, 0.038),
		"color": Color(0.55, 0.12, 0.08), "best_model": "res://assets/models/weapons/pack_crowbar.glb", "model": "res://assets/models/item_pack/crowbar.glb", "lies": true, "hand_turn": Vector3(-16, 32, -14), "hand_move": Vector3(-0.03, -0.12, -0.1),
		"hint": "Pries open jammed doors (breaks after one use).",
	},
	"grenade": {
		"name": "Stick Grenade", "shape": "cylinder", "size": Vector3(0.031, 0.37, 0),
		"color": Color(0.2, 0.21, 0.12), "model": "res://assets/models/weapons/pack_grenade.glb", "lies": true, "hand_turn": Vector3(-20, 0, 14),
		"hint": "Old war stock. Click to throw: it goes off after 3 seconds. Stay away from it, and from each other.",
	},
	"frag": {
		"name": "Hand Grenade", "shape": "cylinder", "size": Vector3(0.036, 0.118, 0),
		"color": Color(0.27, 0.25, 0.12), "model": "res://assets/models/weapons/pack_rgd.glb", "lies": true, "hand_turn": Vector3(-12, 30, 8),
		"hint": "Small, so it flies further. Click to throw: it goes off after 3 seconds. Stay away from it, and from each other.",
	},
	"flare": {
		"name": "Flare", "shape": "cylinder", "size": Vector3(0.02, 0.22, 0),
		"color": Color(0.8, 0.15, 0.1), "model": "res://assets/models/item_pack/flare.glb", "lies": true, "hand_turn": Vector3(-20, 0, 14),
		"hint": "Click to throw. Lights the area and distracts monsters for 10 seconds.",
	},
	# The Director's four stones (they open his private room in the Archive hall).
	"gem_red": {
		"name": "Red Stone", "shape": "box", "size": Vector3(0.07, 0.035, 0.1),
		"color": Color(0.8, 0.08, 0.08), "model": "res://assets/models/item_pack/gem_red.glb",
		"hint": "A cut red stone, warm to the touch. Four empty settings wait for it in the Archive hall.",
	},
	"gem_blue": {
		"name": "Blue Stone", "shape": "box", "size": Vector3(0.07, 0.035, 0.1),
		"color": Color(0.1, 0.25, 0.85), "model": "res://assets/models/item_pack/gem_blue.glb",
		"hint": "A cut blue stone, warm to the touch. Four empty settings wait for it in the Archive hall.",
	},
	"gem_yellow": {
		"name": "Yellow Stone", "shape": "box", "size": Vector3(0.07, 0.035, 0.1),
		"color": Color(0.9, 0.75, 0.1), "model": "res://assets/models/item_pack/gem_yellow.glb",
		"hint": "A cut yellow stone, warm to the touch. Four empty settings wait for it in the Archive hall.",
	},
	"gem_green": {
		"name": "Green Stone", "shape": "box", "size": Vector3(0.07, 0.035, 0.1),
		"color": Color(0.1, 0.7, 0.25), "model": "res://assets/models/item_pack/gem_green.glb",
		"hint": "A cut green stone, warm to the touch. Four empty settings wait for it in the Archive hall.",
	},
	"eli_phone": {
		"name": "Eli's Phone", "shape": "box", "size": Vector3(0.076, 0.009, 0.152),
		"color": Color(0.05, 0.06, 0.09), "model": "res://assets/models/phone/eli_phone.glb", "model_turn": Vector3(55, 0, 0),
		"hint": "Click to read Ethan's last messages. No service out here.",
	},
	"dog_tags": {
		"name": "Dog Tags", "shape": "box", "size": Vector3(0.05, 0.004, 0.03),
		"color": Color(0.65, 0.65, 0.58), "shiny": true,
		"hint": "Ethan's dog tags. Eli's older twin left them behind the day he went missing.",
	},
	"flashlight": {
		"name": "Flashlight", "shape": "cylinder", "size": Vector3(0.035, 0.24, 0),
		"color": Color(0.2, 0.22, 0.24),
		"hint": "Eli's flashlight. Click a battery to keep the beam going.",
	},
	"heavy_flashlight": {
		"name": "Heavy Flashlight", "shape": "cylinder", "size": Vector3(0.08, 0.38, 0),
		"color": Color(0.28, 0.3, 0.26),
		"hint": "Cole's heavy torch from the trunk. Cuts through the dark and the fog.",
	},
	"film_camera": {
		"name": "Film Camera", "shape": "box", "size": Vector3(0.14, 0.09, 0.06),
		"color": Color(0.16, 0.16, 0.18),
		"hint": "Nora's camera. Click to photograph evidence and stun what you find.",
	},
	"wrench": {
		"name": "Wrench", "shape": "box", "size": Vector3(0.05, 0.34, 0.04),
		"color": Color(0.5, 0.52, 0.54), "shiny": true,
		"hint": "Walter's wrench. Click to repair a machine or panel he can reach.",
	},
	"medkit": {
		"name": "Med Kit", "shape": "box", "size": Vector3(0.2, 0.15, 0.08),
		"color": Color(0.85, 0.85, 0.82), "model": "res://assets/models/item_pack/medkit.glb",
		"hint": "Click when you're hurt to patch yourself up, or look at a hurt friend to help them.",
	},
	"gas_mask": {
		"name": "Gas Mask", "shape": "box", "size": Vector3(0.18, 0.2, 0.2),
		"color": Color(0.2, 0.26, 0.2), "model": "res://assets/models/item_pack/gas_mask.glb",
		"hint": "Protects you in toxic gas while the filter lasts. Just carry it.",
		"extra": {"filter": 45.0},
	},
	"walkie": {
		"name": "Walkie-Talkie", "shape": "box", "size": Vector3(0.06, 0.18, 0.04),
		"color": Color(0.1, 0.1, 0.1),
		"hint": "Click to radio your team (they see where you are). Careful: the Long Man hears the static!",
	},
	# --- Pack upgrades: found in the world, click to wear. They never go
	# away, they just make the inventory bigger (see Inventory.MAX_SLOTS).
	"pouch": {
		"name": "Field Pouch", "shape": "box", "size": Vector3(0.17, 0.13, 0.1),
		"color": Color(0.42, 0.34, 0.2), "model": "res://assets/models/item_pack/pouch.glb",
		"hint": "Click to strap it on: 1 more place in your bag.",
		"extra": {"pack_slots": 1},
	},
	"backpack": {
		"name": "Backpack", "shape": "box", "size": Vector3(0.3, 0.42, 0.24),
		"color": Color(0.24, 0.32, 0.24), "model": "res://assets/models/item_pack/backpack.glb",
		"hint": "Click to strap it on: 2 more places in your bag.",
		"extra": {"pack_slots": 2},
	},
	"reel_tape": {
		"name": "Reel Tape", "shape": "cylinder", "size": Vector3(0.07, 0.02, 0),
		"color": Color(0.35, 0.22, 0.12), "model": "res://assets/models/item_pack/reel_tape.glb", "hand_turn": Vector3(68, 0, 12),
		"hint": "Play it on a tape machine to hear what's on it.",
	},
	"car_battery": {
		"name": "Car Battery", "shape": "box", "size": Vector3(0.32, 0.22, 0.18),
		"color": Color(0.12, 0.12, 0.14),
		"hint": "Heavy! Powers a heavy machine. Only the Guard can carry it at full speed.",
		"heavy": true,
	},
	"brake_handle": {
		"name": "Brake Handle", "shape": "box", "size": Vector3(0.07, 0.34, 0.07),
		"color": Color(0.5, 0.09, 0.06),
		"hint": "The elevator's emergency brake. It fits by the elevator: without it, nothing goes up or down.",
	},
	"fuel_can": {
		"name": "Fuel Can", "shape": "box", "size": Vector3(0.28, 0.36, 0.16),
		"color": Color(0.7, 0.12, 0.08), "model": "res://assets/models/item_pack/fuel_can.glb",
		"hint": "Fuel for the power room generator.",
	},
	"ammo_38": {
		"name": ".38 Rounds", "shape": "box", "size": Vector3(0.04, 0.11, 0.04),
		"color": Color(0.75, 0.65, 0.3), "shiny": true,
		"hint": "Reloads your .38 Revolver. Click to add to your gun.",
		"extra": {"ammo_type": "38", "rounds": 6},
	},
	"ammo_9mm": {
		"name": "9mm Rounds", "shape": "box", "size": Vector3(0.035, 0.13, 0.025),
		"color": Color(0.6, 0.6, 0.62), "shiny": true,
		"hint": "Reloads 9mm weapons. Click to add to your gun.",
		"extra": {"ammo_type": "9mm", "rounds": 15},
	},
	"ammo_12ga": {
		"name": "12ga Shells", "shape": "cylinder", "size": Vector3(0.02, 0.11, 0),
		"color": Color(0.7, 0.2, 0.12),
		"hint": "Reloads the shotgun. Click to add to your gun.",
		"extra": {"ammo_type": "12ga", "rounds": 6},
	},
	"ammo_308": {
		"name": ".308 Rounds", "shape": "box", "size": Vector3(0.02, 0.12, 0.02),
		"color": Color(0.7, 0.55, 0.25), "shiny": true,
		"hint": "Reloads the bolt-action rifle. Click to add to your gun.",
		"extra": {"ammo_type": "308", "rounds": 5},
	},
	"ammo_556": {
		"name": "5.56 Rounds", "shape": "box", "size": Vector3(0.03, 0.16, 0.05),
		"color": Color(0.35, 0.36, 0.25),
		"hint": "Reloads the carbine. Click to add to your gun.",
		"extra": {"ammo_type": "556", "rounds": 20},
	},
	"ammo_762": {
		"name": "7.62 Rounds", "shape": "box", "size": Vector3(0.03, 0.16, 0.05),
		"color": Color(0.42, 0.33, 0.22),
		"hint": "Reloads the assault rifle. Click to add to your gun.",
		"extra": {"ammo_type": "762", "rounds": 15},
	},
	"ammo_dart": {
		"name": "Tranq Dart", "shape": "cylinder", "size": Vector3(0.015, 0.12, 0),
		"color": Color(0.3, 0.7, 0.6), "shiny": true,
		"hint": "Reloads the tranquilizer gun. Click to add to your gun.",
		"extra": {"ammo_type": "dart", "rounds": 1},
	},
	"ammo_flare_shell": {
		"name": "Flare Shell", "shape": "cylinder", "size": Vector3(0.022, 0.09, 0),
		"color": Color(0.8, 0.25, 0.1),
		"hint": "Reloads the flare gun. Click to add to your gun.",
		"extra": {"ammo_type": "flare_shell", "rounds": 1},
	},
	# --- Weapons lying in the world (armories, dead security). Picking one up
	# puts it in your single weapon slot; you can drop it again like any item.
	"weapon_revolver": {
		"name": ".38 Revolver", "shape": "box", "size": Vector3(0.24, 0.14, 0.05),
		"color": Color(0.32, 0.3, 0.3),
		"hint": "C takes it out (your light goes away). Left click to fire.",
		"extra": {"weapon": "revolver", "loaded": 6, "reserve": {"38": 6}},
	},
	"weapon_pistol": {
		"name": "9mm Pistol", "shape": "box", "size": Vector3(0.24, 0.14, 0.05),
		"color": Color(0.28, 0.28, 0.3),
		"hint": "C takes it out (your light goes away). Left click to fire.",
		"extra": {"weapon": "pistol", "loaded": 15, "reserve": {"9mm": 15}},
	},
	"weapon_suppressed_9mm": {
		"name": "Suppressed 9mm", "shape": "box", "size": Vector3(0.34, 0.14, 0.05),
		"color": Color(0.22, 0.24, 0.24),
		"hint": "Quiet. C takes it out (your light goes away).",
		"extra": {"weapon": "suppressed_9mm", "loaded": 12, "reserve": {"9mm": 12}},
	},
	"weapon_shotgun": {
		"name": "12ga Shotgun", "shape": "box", "size": Vector3(0.55, 0.14, 0.05),
		"color": Color(0.3, 0.22, 0.16),
		"hint": "Devastating up close. C takes it out (your light goes away).",
		"extra": {"weapon": "shotgun", "loaded": 6, "reserve": {"12ga": 6}},
	},
	"weapon_smg": {
		"name": "SMG", "shape": "box", "size": Vector3(0.4, 0.18, 0.06),
		"color": Color(0.2, 0.2, 0.22),
		"hint": "Full auto. C takes it out (your light goes away).",
		"extra": {"weapon": "smg", "loaded": 30, "reserve": {"9mm": 30}},
	},
	"weapon_rifle": {
		"name": "Bolt-Action Rifle", "shape": "box", "size": Vector3(0.6, 0.14, 0.05),
		"color": Color(0.26, 0.2, 0.14),
		"hint": "High damage at range. C takes it out (your light goes away).",
		"extra": {"weapon": "rifle", "loaded": 5, "reserve": {"308": 5}},
	},
	"weapon_carbine": {
		"name": "Carbine", "shape": "box", "size": Vector3(0.6, 0.2, 0.06),
		"color": Color(0.16, 0.16, 0.17),
		"hint": "Full auto, and very loud. C takes it out (your light goes away).",
		"extra": {"weapon": "carbine", "loaded": 20, "reserve": {"556": 20}},
	},
	"weapon_service_rifle": {
		"name": "Service Rifle", "shape": "box", "size": Vector3(0.66, 0.2, 0.06),
		"color": Color(0.12, 0.12, 0.12),
		"hint": "One strong shot at a time. C takes it out (your light goes away).",
		"extra": {"weapon": "service_rifle", "loaded": 20, "reserve": {"556": 0}},
	},
	"weapon_pocket": {
		"name": "Pocket Pistol", "shape": "box", "size": Vector3(0.16, 0.12, 0.03),
		"color": Color(0.22, 0.22, 0.23),
		"hint": "Small, and quick to reload. C takes it out (your light goes away).",
		"extra": {"weapon": "pocket", "loaded": 8, "reserve": {"9mm": 0}},
	},
	"weapon_assault": {
		"name": "Assault Rifle", "shape": "box", "size": Vector3(0.62, 0.22, 0.06),
		"color": Color(0.3, 0.17, 0.09),
		"hint": "Full auto. Hits the hardest, and everything hears it. C takes it out (your light goes away).",
		"extra": {"weapon": "assault", "loaded": 30, "reserve": {"762": 0}},
	},
	"weapon_tranq": {
		"name": "Tranquilizer Gun", "shape": "box", "size": Vector3(0.28, 0.14, 0.05),
		"color": Color(0.2, 0.32, 0.3),
		"hint": "Stuns a monster. C takes it out (your light goes away).",
		"extra": {"weapon": "tranq", "loaded": 1, "reserve": {"dart": 1}},
	},
	# (The flare gun is not in the game any more. It stays listed so old saves still load.)
	"weapon_flare_gun": {
		"name": "Flare Gun", "shape": "box", "size": Vector3(0.24, 0.16, 0.05),
		"color": Color(0.5, 0.2, 0.12),
		"hint": "Lights the area and draws monsters. C takes it out (your light goes away).",
		"extra": {"weapon": "flare_gun", "loaded": 1, "reserve": {"flare_shell": 1}},
	},
	# --- Craftable Melee Weapons ---
	"weapon_improvised_axe": {
		"name": "Fire Axe", "shape": "box", "size": Vector3(0.6, 0.18, 0.08),
		"color": Color(0.35, 0.25, 0.15),
		"hint": "An old, rusty fire axe. Hits hard, but slow. C takes it out (your light goes away).",
		"extra": {"weapon": "improvised_axe", "durability": 150, "max_durability": 150},
	},
	"weapon_machete": {
		"name": "Machete", "shape": "box", "size": Vector3(0.5, 0.1, 0.04),
		"color": Color(0.25, 0.25, 0.28),
		"hint": "Fast, causes bleeding. C takes it out (your light goes away).",
		"extra": {"weapon": "machete", "durability": 120, "max_durability": 120},
	},
	"weapon_knife": {
		"name": "Survival Knife", "shape": "box", "size": Vector3(0.31, 0.07, 0.035),
		"color": Color(0.3, 0.3, 0.3),
		"hint": "Very fast and quiet. C takes it out (your light goes away).",
		"extra": {"weapon": "knife", "durability": 170, "max_durability": 170},
	},
	"weapon_bayonet": {
		"name": "Bayonet", "shape": "box", "size": Vector3(0.33, 0.08, 0.035),
		"color": Color(0.3, 0.3, 0.3),
		"hint": "Fast and quiet. C takes it out (your light goes away).",
		"extra": {"weapon": "bayonet", "durability": 150, "max_durability": 150},
	},
	"weapon_dagger": {
		"name": "Old Dagger", "shape": "box", "size": Vector3(0.33, 0.1, 0.03),
		"color": Color(0.3, 0.3, 0.3),
		"hint": "What it cuts keeps bleeding. It won't last long. C takes it out (your light goes away).",
		"extra": {"weapon": "dagger", "durability": 90, "max_durability": 90},
	},
	"weapon_shovel": {
		"name": "Trench Shovel", "shape": "box", "size": Vector3(0.64, 0.18, 0.05),
		"color": Color(0.3, 0.3, 0.3),
		"hint": "Knocks them back. Loud. C takes it out (your light goes away).",
		"extra": {"weapon": "shovel", "durability": 190, "max_durability": 190},
	},
	"weapon_hatchet": {
		"name": "Hatchet", "shape": "box", "size": Vector3(0.62, 0.19, 0.06),
		"color": Color(0.3, 0.3, 0.3),
		"hint": "Hits hard, and quicker than the fire axe. C takes it out (your light goes away).",
		"extra": {"weapon": "hatchet", "durability": 140, "max_durability": 140},
	},
	"weapon_gear_axe": {
		"name": "Gear Axe", "shape": "box", "size": Vector3(0.7, 0.22, 0.1),
		"color": Color(0.3, 0.3, 0.35),
		"hint": "Heavy industrial axe. C takes it out (your light goes away).",
		"extra": {"weapon": "gear_axe", "durability": 180, "max_durability": 180},
	},
	# --- Crafting Ingredients ---
	"bandage": {
		"name": "Bandage", "shape": "box", "size": Vector3(0.08, 0.04, 0.02),
		"color": Color(0.9, 0.9, 0.85),
		"hint": "Clean cloth on a roll. With Antiseptic you can make a Med Kit.",
		"extra": {"max_stack": 10},
	},
	"antiseptic": {
		"name": "Antiseptic", "shape": "cylinder", "size": Vector3(0.025, 0.08, 0),
		"color": Color(0.6, 0.8, 0.9),
		"hint": "It burns like hell, so it works. With a Bandage you can make a Med Kit.",
		"extra": {"max_stack": 10},
	},
	"gunpowder": {
		"name": "Gunpowder", "shape": "cylinder", "size": Vector3(0.04, 0.1, 0),
		"color": Color(0.2, 0.18, 0.15),
		"hint": "Crafting ingredient. Combine with Empty Shells to make Ammo.",
		"extra": {"max_stack": 10},
	},
	"empty_shells": {
		"name": "Empty Shells", "shape": "box", "size": Vector3(0.06, 0.04, 0.06),
		"color": Color(0.65, 0.55, 0.4),
		"hint": "Crafting ingredient. Combine with Gunpowder to make Ammo.",
		"extra": {"max_stack": 10},
	},
	"duct_tape": {
		"name": "Duct Tape", "shape": "cylinder", "size": Vector3(0.05, 0.03, 0),
		"color": Color(0.7, 0.6, 0.2),
		"hint": "Crafting ingredient. Used in many recipes.",
		"extra": {"max_stack": 10},
	},
	"pipe": {
		"name": "Pipe", "shape": "cylinder", "size": Vector3(0.03, 0.4, 0),
		"color": Color(0.4, 0.35, 0.3),
		"hint": "Crafting ingredient. Base for melee weapons.",
		"extra": {"max_stack": 10},
	},
	"alarm_clock": {
		"name": "Alarm Clock", "shape": "box", "size": Vector3(0.1, 0.08, 0.1),
		"color": Color(0.5, 0.5, 0.55),
		"hint": "Crafting ingredient. Combine with Battery to make a Sound Lure.",
		"extra": {"max_stack": 5},
	},
	"cloth": {
		"name": "Cloth", "shape": "box", "size": Vector3(0.15, 0.02, 0.1),
		"color": Color(0.8, 0.75, 0.7),
		"hint": "Crafting ingredient. Combine with Alcohol + Lighter for Fire Bottle.",
		"extra": {"max_stack": 10},
	},
	"alcohol": {
		"name": "Alcohol", "shape": "cylinder", "size": Vector3(0.04, 0.15, 0),
		"color": Color(0.7, 0.85, 0.95),
		"hint": "Crafting ingredient. Combine with Cloth + Lighter for Fire Bottle.",
		"extra": {"max_stack": 10},
	},
	"lighter": {
		"name": "Lighter", "shape": "box", "size": Vector3(0.03, 0.05, 0.015),
		"color": Color(0.2, 0.2, 0.2),
		"hint": "Crafting ingredient. Combine with Cloth + Alcohol for Fire Bottle.",
		"extra": {"max_stack": 5},
	},
	"axe_head": {
		"name": "Axe Head", "shape": "box", "size": Vector3(0.18, 0.12, 0.04),
		"color": Color(0.35, 0.35, 0.38),
		"hint": "Crafting ingredient. Combine with Pipe + Duct Tape for Improvised Axe.",
		"extra": {"max_stack": 5},
	},
	"scrap_metal": {
		"name": "Scrap Metal", "shape": "box", "size": Vector3(0.12, 0.08, 0.04),
		"color": Color(0.45, 0.45, 0.48),
		"hint": "Crafting ingredient. Combine for Machete.",
		"extra": {"max_stack": 10},
	},
	"heavy_pipe": {
		"name": "Heavy Pipe", "shape": "cylinder", "size": Vector3(0.05, 0.5, 0),
		"color": Color(0.3, 0.28, 0.25),
		"hint": "Crafting ingredient. Combine with Gears + Duct Tape for Gear Axe.",
		"extra": {"max_stack": 5},
	},
	"gears": {
		"name": "Gears", "shape": "box", "size": Vector3(0.08, 0.08, 0.03),
		"color": Color(0.4, 0.4, 0.42),
		"hint": "Crafting ingredient. Combine with Heavy Pipe + Duct Tape for Gear Axe.",
		"extra": {"max_stack": 5},
	},
	# --- Recipe Notes (pickup to unlock for team) ---
	"recipe_ammo": {
		"name": "Note: Ammo Recipe", "shape": "paper",
		"color": Color(0.8, 0.75, 0.5),
		"hint": "Shows how to craft ammo: Gunpowder + Empty Shells.",
		"extra": {"recipe_unlock": "ammo"},
	},
	"recipe_axe": {
		"name": "Note: Axe Recipe", "shape": "paper",
		"color": Color(0.8, 0.75, 0.5),
		"hint": "Shows how to craft an Improvised Axe: Pipe + Axe Head + Duct Tape.",
		"extra": {"recipe_unlock": "improvised_axe"},
	},
	"recipe_machete": {
		"name": "Note: Machete Recipe", "shape": "paper",
		"color": Color(0.8, 0.75, 0.5),
		"hint": "Shows how to craft a Machete: Scrap Metal x2 + Duct Tape + Pipe.",
		"extra": {"recipe_unlock": "machete"},
	},
	"recipe_gear_axe": {
		"name": "Note: Gear Axe Recipe", "shape": "paper",
		"color": Color(0.8, 0.75, 0.5),
		"hint": "Shows how to craft a Gear Axe: Heavy Pipe + Gears + Duct Tape.",
		"extra": {"recipe_unlock": "gear_axe"},
	},
	# --- Throwable Outputs ---
	"sound_lure": {
		"name": "Sound Lure", "shape": "cylinder", "size": Vector3(0.06, 0.12, 0),
		"color": Color(0.7, 0.6, 0.2),
		"hint": "Throw to create a loud noise distraction for 8 seconds.",
		"extra": {"throwable": "sound_lure"},
	},
	"fire_bottle": {
		"name": "Fire Bottle", "shape": "cylinder", "size": Vector3(0.07, 0.18, 0),
		"color": Color(0.8, 0.2, 0.1),
		"hint": "Throw to create a wall of fire monsters won't cross for 8 seconds.",
		"extra": {"throwable": "fire_bottle"},
	},
	# --- Melee Outputs (reinforced pipe) ---
	"reinforced_pipe": {
		"name": "Reinforced Pipe", "shape": "cylinder", "size": Vector3(0.04, 0.55, 0),
		"color": Color(0.45, 0.35, 0.25),
		"hint": "Heavy pipe, lasts long. C takes it out (your light goes away).",
		"extra": {"weapon": "reinforced_pipe", "durability": 200, "max_durability": 200},
	},
}

## How much slower everyone except the Guard moves while carrying something heavy.
const HEAVY_SPEED_MULTIPLIER := 0.55


## A fresh item of this type, ready to put in an inventory.
static func create(id: String) -> Dictionary:
	var item := {"id": id}
	# Deep copy: nested data (like a gun's spare ammo) must not be shared.
	item.merge(INFO[id].get("extra", {}).duplicate(true))
	return item


static func display_name(item: Dictionary) -> String:
	if item.is_empty():
		return ""
	var text: String = INFO[item.id].name
	if item.has("filter"):
		text += " (%ds)" % ceili(item.filter)
	return text


static func is_heavy(item: Dictionary) -> bool:
	return not item.is_empty() and INFO[item.id].get("heavy", false)


## True if the item in hand is a weapon (gun or melee).
static func is_weapon(item: Dictionary) -> bool:
	return not item.is_empty() and item.has("weapon")


## What you can make in the bag (Tab): what it takes, and what you get.
const RECIPES := [
	{"makes": "medkit", "needs": ["bandage", "antiseptic"], "seconds": 3.0},
]

const USABLE := ["battery", "medkit", "flare", "grenade", "frag", "pouch", "backpack", "walkie", "eli_phone"]


## Does something happen when you use it? (The rest you just carry: keys, fuses...)
static func can_use(item: Dictionary) -> bool:
	return not item.is_empty() and (str(item.id) in USABLE or is_ammo(item))


## Things you want in your hand in a hurry.
static func wants_hand(item: Dictionary) -> bool:
	return is_weapon(item) or str(item.get("id", "")) in ["flare", "grenade", "frag", "medkit", "film_camera"]


## What's left in it, in words ("" if it doesn't count anything).
static func numbers(item: Dictionary) -> String:
	if item.is_empty():
		return ""
	if is_melee(item):
		return "Condition: %d%%" % roundi(100.0 * float(item.get("durability", 0)) / maxf(float(item.get("max_durability", 1)), 1.0))
	if is_weapon(item):
		var spare := 0
		for kind in item.get("reserve", {}):
			spare += int(item.reserve[kind])
		return "Loaded: %d     Spare: %d" % [int(item.get("loaded", 0)), spare]
	if is_ammo(item):
		return "Rounds: %d" % int(item.get("rounds", 0))
	if item.has("filter"):
		return "Filter: %d seconds left" % ceili(item.filter)
	return "Heavy: it slows you down" if is_heavy(item) else ""


## How much is left in it, 0 to 1 (-1 if it doesn't wear out).
static func how_full(item: Dictionary) -> float:
	if is_melee(item):
		return float(item.get("durability", 0)) / maxf(float(item.get("max_durability", 1)), 1.0)
	if item.has("filter"):
		return item.filter / float(INFO[item.id].extra.filter)
	return -1.0


## The little number on its pocket in the bag.
static func short_number(item: Dictionary) -> String:
	if is_melee(item):
		return "%d%%" % roundi(how_full(item) * 100.0)
	if is_weapon(item):
		return str(int(item.get("loaded", 0)))
	if is_ammo(item):
		return "x%d" % int(item.get("rounds", 0))
	return "%ds" % ceili(item.filter) if item.has("filter") else ""


## True if the item is an ammo box (ammo_38, ammo_9mm, etc.).
static func is_ammo(item: Dictionary) -> bool:
	return not item.is_empty() and item.id.begins_with("ammo_")


## The weapon id inside a weapon item ("" if it isn't one).
static func weapon_id(item: Dictionary) -> String:
	return str(item.get("weapon", "")) if is_weapon(item) else ""


## True if the weapon is a melee weapon (vs firearm).
static func is_melee(item: Dictionary) -> bool:
	if not is_weapon(item):
		return false
	var w_id := weapon_id(item)
	return Weapons.is_melee(w_id)


## The item's 3D look: its real model if it has one (see "model"), sized to
## fit, or else a simple shape. layers: which render layers it's drawn on.
## True for guns, blades and clubs: anything you hold as a weapon.
static func is_weapon_item(id: String) -> bool:
	var info: Dictionary = INFO.get(id, {})
	return not str(info.get("weapon", info.get("extra", {}).get("weapon", ""))).is_empty()


static func make_mesh(id: String, layers := 1) -> Node3D:
	var info: Dictionary = INFO[id]
	var weapon := str(info.get("weapon", info.get("extra", {}).get("weapon", "")))
	if not weapon.is_empty():
		return Weapons.make_mesh(weapon)
	# ("best_model": a private file that is used when it's there)
	var path: String = info.get("best_model", "")
	if path.is_empty() or not ResourceLoader.exists(path):
		path = info.get("model", "")
	if not path.is_empty() and ResourceLoader.exists(path):
		var model := fit_model(path, get_bounds(id), info.get("model_turn", Vector3.ZERO), info.get("tint", Color.WHITE))
		for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			part.layers = layers
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return model
	var built := Weapons.make_small_thing(id)
	if built:
		for part: MeshInstance3D in built.find_children("*", "MeshInstance3D", true, false):
			part.layers = layers
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return built
	var instance := MeshInstance3D.new()
	if info.shape == "cylinder":
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = info.size.x
		cylinder.bottom_radius = info.size.x
		cylinder.height = info.size.y
		instance.mesh = cylinder
	else:
		var box := BoxMesh.new()
		box.size = info.size
		instance.mesh = box
	var material := StandardMaterial3D.new()
	material.albedo_color = info.color
	material.roughness = 0.6
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.layers = layers
	return instance


## A model (.glb) turned by `turn` (degrees) and shrunk so its longest side
## matches the longest side of `bounds`, centred on the origin.
static func fit_model(path: String, bounds: Vector3, turn := Vector3.ZERO, tint := Color.WHITE) -> Node3D:
	var holder := Node3D.new()
	var model: Node3D = (load(path) as PackedScene).instantiate()
	holder.add_child(model)
	var box := AABB()
	var first := true
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var xf := Transform3D.IDENTITY
		var node: Node = part
		while node != model and node is Node3D:
			xf = (node as Node3D).transform * xf
			node = node.get_parent()
		var part_box := xf * part.get_aabb()
		box = part_box if first else box.merge(part_box)
		first = false
		if tint != Color.WHITE and part.mesh:
			for i in part.mesh.get_surface_count():
				var mat := part.mesh.surface_get_material(i)
				if mat is StandardMaterial3D:
					var tinted := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
					tinted.albedo_color = tinted.albedo_color * tint
					part.set_surface_override_material(i, tinted)
	var turn_basis := Basis.from_euler(turn * (PI / 180.0))
	var turned := Transform3D(turn_basis) * box
	var longest := maxf(turned.size.x, maxf(turned.size.y, turned.size.z))
	var scale := maxf(bounds.x, maxf(bounds.y, bounds.z)) / maxf(longest, 0.0001)
	model.transform = Transform3D(turn_basis.scaled(Vector3.ONE * scale), -turned.get_center() * scale)
	return holder


## Size of a box that fits around the item (used for its collision shape).
static func get_bounds(id: String) -> Vector3:
	var info: Dictionary = INFO[id]
	var ammo := id.trim_prefix("ammo_")
	if id.begins_with("ammo_") and not Weapons.ammo_model(ammo, "box").is_empty():
		return Weapons.AMMO_MODELS[ammo][1]
	if info.shape == "cylinder":
		return Vector3(info.size.x * 2.0, info.size.y, info.size.x * 2.0)
	return info.size
