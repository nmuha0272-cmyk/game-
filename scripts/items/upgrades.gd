class_name Upgrades
## The six things you can build at a workbench (every safe room has one). You pay with scrap
## parts. The whole team shares the scrap AND what gets built, and there is never enough scrap in
## a chapter for everything: talk about it.
##
## To change a price or how strong something is, change the numbers here. GameState keeps what the
## team has (so it's saved, and dying doesn't lose it).

## How many scrap parts there are in Chapter 1: tools/make_chapter1.py (search for "scrap").
const ORDER := ["flashlight", "bag", "pistol", "blade", "shoes", "aid"]
const INFO := {
	"flashlight": {"gain": "REACH  +45%", "name": "Flashlight", "cost": 3, "about": "A lens out of something bigger. The light reaches farther."},
	"bag": {"gain": "POCKETS  +1", "name": "Bag", "cost": 4, "about": "One more pocket, sewn from a mail sack."},
	"pistol": {"gain": "ROUNDS  +5", "name": "Pistol", "cost": 4, "about": "Longer magazines. Five more shots before you reload."},
	"blade": {"gain": "KNOCK BACK  x2", "name": "Blades & pipes", "cost": 4, "about": "Weight where it counts. What you hit stays back longer."},
	"shoes": {"gain": "NOISE  -40%", "name": "Soft shoes", "cost": 4, "about": "Rags and rubber under every sole. Running is quieter."},
	"aid": {"gain": "TIME  -50%", "name": "First aid", "cost": 3, "about": "Everything cut and folded. Making a Med Kit and helping someone up is twice as fast."},
}

const LIGHT_REACH := 1.45
const LIGHT_POWER := 1.2
const MORE_ROUNDS := 5
const MORE_ROUNDS_FOR := ["pistol", "suppressed_9mm"]
const QUIET := 0.6       ## running is heard this much as far
const QUIET_DB := -7.0
const AID_TIME := 0.5
const STAGGER := 0.95    ## seconds (it's 0.4 without)
const PUSH := 4.0        ## meters per second, dies out fast


static func has(id: String) -> bool:
	return GameState.upgrades.has(id)


## How many rounds fit in this gun right now.
static func rounds(weapon_id: String, normal: int) -> int:
	return normal + (MORE_ROUNDS if has("pistol") and weapon_id in MORE_ROUNDS_FOR else 0)


## Multiply the seconds of patching, making and helping up by this.
static func aid_time() -> float:
	return AID_TIME if has("aid") else 1.0
