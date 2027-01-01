extends Node
## Inventory controls: 1/2/3/4 (or the mouse wheel) = what you hold, G = drop, T = give.
## The bag itself (Tab) is in scripts/ui/bag_menu.gd.
## Only does anything on your own player.

@export var inventory: Inventory
@export var interactor: Interactor

func _unhandled_input(event: InputEvent) -> void:
	if not inventory.player.is_multiplayer_authority() or inventory.player.is_downed:
		return
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return

	# Quick slot selection: 1, 2, 3, 4
	for i in Inventory.QUICK_SLOTS:
		var action := "slot_%d" % (i + 1)
		if InputMap.has_action(action) and event.is_action_pressed(action):
			inventory.select_quick(i)
			return

	# The mouse wheel goes to the next thing you carry.
	var step := int(event.is_action_pressed("slot_next")) - int(event.is_action_pressed("slot_prev"))
	if step != 0:
		for i in range(1, Inventory.QUICK_SLOTS):
			var at := posmod(inventory.active_quick + step * i, Inventory.QUICK_SLOTS)
			if not inventory.get_quick(at).is_empty():
				inventory.select_quick(at)
				break
		return

	if event.is_action_pressed("use_item") and not _is_melee_or_gun_drawn():
		var looked_at := interactor.get_collider()
		inventory.request_use(looked_at.name.to_int() if looked_at is Player else 0)
	elif event.is_action_pressed("drop_item"):
		inventory.request_drop()
	elif event.is_action_pressed("give_item"):
		var teammate := get_teammate_in_reach()
		if teammate:
			inventory.request_give(teammate.name.to_int())


func _is_melee_or_gun_drawn() -> bool:
	# Check if active quick item is a weapon (gun or melee) that should handle left-click
	var item := inventory.get_active_quick()
	if item.is_empty() or not item.has("weapon"):
		return false
	return true


## The teammate you're looking at, if they're close enough to hand things to.
func get_teammate_in_reach() -> Player:
	var looked_at := interactor.get_collider()
	if looked_at is Player and looked_at != inventory.player and not looked_at.is_downed \
			and looked_at.global_position.distance_to(inventory.player.global_position) <= 3.0:
		return looked_at
	return null


func _is_eli_cole_pair(p1: Player, p2: Player) -> bool:
	var c1 = p1.character
	var c2 = p2.character
	return (c1 == Characters.Id.SON and c2 == Characters.Id.GUARD) or \
	       (c1 == Characters.Id.GUARD and c2 == Characters.Id.SON)


func get_give_prompt() -> String:
	var teammate := get_teammate_in_reach()
	if teammate and _is_eli_cole_pair(inventory.player, teammate):
		var item := inventory.get_active_quick()
		if Items.is_ammo(item):
			return "[T] Give %s to %s  (Bond bonus: +1 mag)" % [Items.display_name(item), GameState.get_player_name(teammate.name.to_int())]
		elif item.get("id") == "bandage":
			return "[T] Give %s to %s  (Bond bonus: +1 bandage)" % [Items.display_name(item), GameState.get_player_name(teammate.name.to_int())]
	return ""
