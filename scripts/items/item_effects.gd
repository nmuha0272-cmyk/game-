class_name ItemEffects
## What happens when a player uses (left-clicks) the item in their hand.
## Runs on the HOST. Returns true if the item gets used up.
##
## Some items work without clicking: keycards and crowbars are checked by
## doors, gas masks by toxic gas, and fuses / tapes / car batteries will be
## used by machines in Phases 8 and 9.


static func server_use(item: Dictionary, player: Player, target_id: int) -> bool:
	match item.id:
		"battery":
			player.flashlight.server_recharge()
			player.inventory.server_tell("Flashlight recharged.")
			return true
		"medkit":
			var target := Player.find(player.get_tree(), target_id)
			if target and target.is_downed and not target.downed.is_out \
					and target.global_position.distance_to(player.global_position) <= 1.6:
				target.downed.server_set_downed(false)
				return true
			if target and target.downed.is_hurt and target.global_position.distance_to(player.global_position) <= 3.0:
				target.downed.server_set_hurt(false)
				player.inventory.server_tell("You patched up %s." % GameState.get_player_name(target.name.to_int()))
				return true
			if player.downed.is_hurt:
				player.downed.server_set_hurt(false)
				return true
			player.inventory.server_tell("Nobody is hurt. Save it: you'll need it.")
		"flare":
			ItemSpawner.find(player.get_tree()).server_throw_flare(player)
			return true
		"grenade", "frag":
			ItemSpawner.find(player.get_tree()).server_throw_grenade(player, str(item.id))
			return true
		"pouch", "backpack":
			# Wearing a pack adds gear slots; the item itself is used up.
			# (slots are appended, so the slot holding it is still valid after.)
			var added := player.inventory.server_expand(int(item.get("pack_slots", 1)))
			if added <= 0:
				player.inventory.server_tell("Your pack is already as big as it gets.")
				return false
			player.inventory.server_tell("Strapped on the %s: +%d gear slot%s. You now carry %d items." % [
					Items.display_name(item), added, "" if added == 1 else "s",
					player.inventory.slot_count()])
			return true
		"walkie":
			_radio_call(player)
		"eli_phone":
			_read_phone(player)
		"ammo_38", "ammo_9mm", "ammo_12ga", "ammo_308", "ammo_556", "ammo_762", "ammo_dart", "ammo_flare_shell":
			# The rounds go into the spare ammo of a gun you carry that takes them.
			var gun: Dictionary = player.inventory.find_gun_for_ammo(str(item.ammo_type))
			if gun.is_empty():
				player.inventory.server_tell("You don't have a gun that takes %s." % \
						Weapons.AMMO.get(item.ammo_type, {}).get("name", "this ammo"))
				return false
			var reserve: Dictionary = gun.get("reserve", {}).duplicate()
			reserve[item.ammo_type] = int(reserve.get(item.ammo_type, 0)) + int(item.rounds)
			gun.reserve = reserve
			player.inventory.server_refresh()
			player.inventory.server_tell("Added %d x %s to your %s." % [
					int(item.rounds), Weapons.AMMO.get(item.ammo_type, {}).get("name", "ammo"),
					Weapons.display_name(Items.weapon_id(gun))])
			return true
		_:
			player.inventory.server_tell(Items.INFO[item.id].hint)
	return false


const RADIO_LINES := [
	"Can anyone hear me? Over.",
	"I found something. Come to me.",
	"Where are you? Over.",
	"It's close... stay quiet.",
	"HELP! It's coming!",
]
## How far away the Long Man hears a walkie-talkie crackle (meters).
const RADIO_NOISE := 16.0


const PHONE_MESSAGES := [
	"ETHAN, 21 days ago: \"stopped for gas. almost there. dont worry about me little bro\"",
	"YOU, 20 days ago: \"where are you??\"  (not delivered)",
	"YOU, 16 days ago: \"Ethan answer me.\"  (not delivered)",
	"No service. 9% battery. The clock says 3:17. It has said 3:17 since you got here.",
]


## Eli's phone: each click shows the next message. Down in the tunnels there
## is no signal at all... and still, one more message comes in.
static func _read_phone(player: Player) -> void:
	var page: int = player.get_meta("phone_page", 0)
	player.set_meta("phone_page", page + 1)
	if player.global_position.y < -4.0 and page >= 2 and not player.get_meta("phone_scare", false):
		player.set_meta("phone_scare", true)
		player.inventory.server_tell("1 NEW MESSAGE.  ETHAN, now: \"dont turn around\"")
		return
	player.inventory.server_tell(PHONE_MESSAGES[page % PHONE_MESSAGES.size()])


## The walkie-talkie: every click sends the next message to everyone else
## with a walkie, and shows them where you are. But BOTH radios crackle out
## loud, and the Long Man can hear that static...
static func _radio_call(sender: Player) -> void:
	var tree := sender.get_tree()
	var sender_name := GameState.get_player_name(sender.name.to_int())
	var index: int = sender.get_meta("radio_line", 0)
	sender.set_meta("radio_line", index + 1)
	var line: String = RADIO_LINES[index % RADIO_LINES.size()]
	var anyone := false
	for other: Player in tree.get_nodes_in_group("players"):
		if other != sender and other.inventory.has_item("walkie") and not other.is_downed:
			other.inventory.server_radio("Radio, %s: \"%s\"" % [sender_name, line], sender.global_position, sender_name)
			tree.call_group("monsters", "hear_noise", other.global_position, RADIO_NOISE)
			anyone = true
	if anyone:
		sender.inventory.server_radio("You (radio): \"%s\"   (it can hear the static...)" % line, Vector3.INF, "")
	else:
		sender.inventory.server_radio("Radio: only static... nobody else has a walkie-talkie.", Vector3.INF, "")
	tree.call_group("monsters", "hear_noise", sender.global_position, RADIO_NOISE)
