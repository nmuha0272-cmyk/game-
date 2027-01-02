extends Node
## Weapon/melee controls for the active quick slot item.
## C = take it out / put it away, R = reload (guns), left-click = fire/swing. 1-4 picks which one.
## You only have hands for one thing: taking a weapon out puts the flashlight away, and the
## flashlight button (F) puts the weapon away.
## Only does anything on your own player.

@export var inventory: Inventory

var _cooldown := 0.0
var _drawn := false
var _held := ""  # the weapon that is out (or put away) now
var _was_out := false
var _light_before := false  # was the flashlight on when the weapon came out?
var _told := 0  # how many times the game said which button takes it out


func _ready() -> void:
	inventory.changed.connect(_on_inventory_changed)


func _unhandled_input(event: InputEvent) -> void:
	if not inventory.player.is_multiplayer_authority() or inventory.player.is_downed:
		return
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return

	if event.is_action_pressed("flashlight") and _drawn:
		_light_before = true
		_toggle_drawn()
		return
	if event.is_action_pressed("weapon_toggle") and not _pick_a_weapon():
		_say("You have no weapon.")
		return

	var item := inventory.get_active_quick()
	if item.is_empty() or not item.has("weapon"):
		return

	var is_melee := Items.is_melee(item)

	if event.is_action_pressed("weapon_toggle"):
		_toggle_drawn()
	elif event.is_action_pressed("use_item") and not _drawn:
		_say_button(item)
	elif event.is_action_pressed("reload") and not is_melee:
		_request_reload()
	elif event.is_action_pressed("drop_weapon"):
		_request_drop()
	elif event.is_action_pressed("use_item") and _drawn:
		if is_melee:
			_request_swing()
		else:
			if int(item.get("loaded", 0)) <= 0:
				_hand().play_sound("gun_empty", -8.0)
			_request_fire()


func _process(_delta: float) -> void:
	# (First, and for everybody: the host keeps the time for the other players' weapons too.)
	_cooldown = maxf(0.0, _cooldown - _delta)
	if inventory.player.is_multiplayer_authority() and _drawn != _was_out:
		_was_out = _drawn
		_swap_light()
	if not inventory.player.is_multiplayer_authority() or inventory.player.is_downed:
		return

	var item := inventory.get_active_quick()
	if item.is_empty() or not item.has("weapon") or not _drawn:
		return

	var is_melee := Items.is_melee(item)
	if not is_melee:
		# Full-auto guns
		if Weapons.get_info(Items.weapon_id(item)).get("auto", false) and Input.is_action_pressed("use_item") \
				and _cooldown <= 0.0 and int(item.get("loaded", 0)) > 0:
			_request_fire()
			if not multiplayer.is_server():
				_cooldown = float(Weapons.get_info(Items.weapon_id(item)).fire_delay)


func _on_inventory_changed() -> void:
	# Picking another weapon while one is out swaps them. Anything else puts it away.
	var item := inventory.get_active_quick()
	var now := "" if item.is_empty() or not item.has("weapon") else "%d %s" % [inventory.active_quick, item.weapon]
	if now == _held:
		return
	_held = now
	_drawn = _drawn and not now.is_empty()
	if inventory.player.is_multiplayer_authority():
		_send_drawn.call_deferred()
		if not now.is_empty() and not _drawn and _told < 3:
			_told += 1
			_say_button(item)


## True if the chosen slot has a weapon. If not, it picks the first one you carry.
func _pick_a_weapon() -> bool:
	if Items.is_weapon(inventory.get_active_quick()):
		return true
	for i in Inventory.QUICK_SLOTS:
		if Items.is_weapon(inventory.get_quick(i)):
			inventory.select_quick(i)
			return true
	return false


## One thing in your hands at a time. The light comes back when the weapon is put away.
func _swap_light() -> void:
	var light := inventory.player.flashlight
	if light == null:
		return
	if _drawn:
		_light_before = light.visible
		light.set_on(false)
	elif _light_before and not inventory.player.is_downed:
		light.set_on(true)
	light.weapon_out = _drawn


func _say_button(item: Dictionary) -> void:
	_say("[%s] Take out: %s" % [Settings.action_key_text("weapon_toggle"), Items.display_name(item)])


func _say(words: String) -> void:
	get_tree().call_group("player_hud", "show_message", words)


func _toggle_drawn() -> void:
	_drawn = not _drawn
	_request_set_drawn(_drawn)


## (A moment later, so it must send what's true by then, not what was true before.)
func _send_drawn() -> void:
	_request_set_drawn(_drawn)


func _request_set_drawn(drawn: bool) -> void:
	if multiplayer.is_server():
		_server_set_drawn(drawn)
	else:
		_request_drawn.rpc_id(1, drawn)


func _request_fire() -> void:
	if multiplayer.is_server():
		_server_fire()
	else:
		_request_fire_rpc.rpc_id(1)


func _request_swing() -> void:
	if multiplayer.is_server():
		_server_swing()
	else:
		_request_swing_rpc.rpc_id(1)


func _request_reload() -> void:
	if multiplayer.is_server():
		_server_reload()
	else:
		_request_reload_rpc.rpc_id(1)


func _request_drop() -> void:
	if multiplayer.is_server():
		_server_drop()
	else:
		_request_drop_rpc.rpc_id(1)


# ------------------------------------------------------------- RPCs (host receives)

@rpc("any_peer", "reliable")
func _request_drawn(drawn: bool) -> void:
	if multiplayer.is_server() and multiplayer.get_remote_sender_id() == inventory.player.get_multiplayer_authority():
		_server_set_drawn(drawn)

@rpc("any_peer", "reliable")
func _request_fire_rpc() -> void:
	if multiplayer.is_server() and multiplayer.get_remote_sender_id() == inventory.player.get_multiplayer_authority():
		_server_fire()

@rpc("any_peer", "reliable")
func _request_swing_rpc() -> void:
	if multiplayer.is_server() and multiplayer.get_remote_sender_id() == inventory.player.get_multiplayer_authority():
		_server_swing()

@rpc("any_peer", "reliable")
func _request_reload_rpc() -> void:
	if multiplayer.is_server() and multiplayer.get_remote_sender_id() == inventory.player.get_multiplayer_authority():
		_server_reload()

@rpc("any_peer", "reliable")
func _request_drop_rpc() -> void:
	if multiplayer.is_server() and multiplayer.get_remote_sender_id() == inventory.player.get_multiplayer_authority():
		_server_drop()


# ------------------------------------------------------------- Host-only execution

func _server_set_drawn(drawn: bool) -> void:
	if not multiplayer.is_server():
		return
	var item := inventory.get_active_quick()
	if item.is_empty() or not item.has("weapon"):
		return
	_drawn = drawn
	_sync_drawn(drawn)


func _server_fire() -> void:
	if not multiplayer.is_server():
		return
	var item := inventory.get_active_quick()
	if item.is_empty() or not item.has("weapon") or Items.is_melee(item) or not _drawn:
		return
	if _cooldown > 0.0:
		return

	var data := Weapons.get_info(Items.weapon_id(item))
	if not data:
		return

	var capacity: int = int(data.get("capacity", 0))
	var loaded := int(item.get("loaded", capacity))
	if loaded <= 0:
		return  # (the bottom right corner says EMPTY)

	_cooldown = float(data.get("fire_delay", 0.2))
	loaded -= 1
	item.loaded = loaded
	_fire_shot(data)
	_sync_item(item)
	_show.rpc("shot", Items.weapon_id(item))


func _server_swing() -> void:
	if not multiplayer.is_server():
		return
	var item := inventory.get_active_quick()
	if item.is_empty() or not item.has("weapon") or not Items.is_melee(item) or not _drawn:
		return
	if _cooldown > 0.0:
		return

	var weapon_id := Items.weapon_id(item)
	var data := Weapons.get_melee_info(weapon_id)
	if not data:
		return

	# "speed" 2.0 is twice as fast as 1.0
	_cooldown = Weapons.swing_time(weapon_id)
	_show.rpc("swing_" + _swing_melee(data, weapon_id, item), weapon_id)


func _server_reload() -> void:
	if not multiplayer.is_server():
		return
	var item := inventory.get_active_quick()
	if item.is_empty() or not item.has("weapon") or Items.is_melee(item):
		return

	var weapon_id := Items.weapon_id(item)
	var data := Weapons.get_info(weapon_id)
	if not data:
		return

	var capacity := Upgrades.rounds(weapon_id, int(data.get("capacity", 0)))
	var loaded := int(item.get("loaded", data.get("capacity", 0)))
	if loaded >= capacity:
		return

	var ammo_type: String = str(data.get("ammo", ""))
	var reserve: Dictionary = item.get("reserve", {})
	var have := int(reserve.get(ammo_type, 0))
	if have <= 0:
		return  # (the bottom right corner says NO AMMO)

	var take := mini(capacity - loaded, have)
	loaded += take
	reserve[ammo_type] = have - take
	item.loaded = loaded
	item.reserve = reserve
	_sync_item(item)
	_show.rpc("reload", weapon_id)


## Host only: drop the gun/melee weapon in the active quick slot (going down).
func server_drop_active_weapon() -> void:
	_server_drop()


func _server_drop() -> void:
	if not multiplayer.is_server():
		return
	var item := inventory.get_active_quick()
	if item.is_empty() or not item.has("weapon"):
		return
	_drawn = false
	_sync_drawn(false)
	inventory.server_remove(true, inventory.active_quick)
	ItemSpawner.find(inventory.player.get_tree()).server_drop(item, inventory.player)


# ------------------------------------------------------------- Helpers

func _hand() -> Node3D:
	return inventory.player.get_node("Head/Camera3D/WeaponHand")


## The host tells everybody that this player fired, swung or reloaded: they all see and hear it.
@rpc("any_peer", "call_local", "reliable")
func _show(what: String, weapon_id: String) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	if what == "shot":
		_hand().fired(weapon_id)
	elif what.begins_with("swing_"):
		_hand().swung(weapon_id, what.trim_prefix("swing_"))
	else:
		_hand().play_sound("gun_reload", -6.0)


func _fire_shot(data: Dictionary) -> void:
	var camera := inventory.player.get_node_or_null("Head/Camera3D") as Camera3D
	if camera == null:
		return
	var origin := camera.global_position
	var basis := camera.global_transform.basis
	var forward := -basis.z
	var pellets := int(data.get("pellets", 1))
	var space := inventory.player.get_world_3d().direct_space_state
	for i in pellets:
		var direction := forward
		if pellets > 1:
			direction = (forward
					+ basis.x * randf_range(-0.06, 0.06)
					+ basis.y * randf_range(-0.06, 0.06)).normalized()
		var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * 120.0)
		query.exclude = [inventory.player.get_rid()]
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			continue
		var monster := hit.get("collider") as Monster
		if monster == null:
			continue
		if data.has("stun"):
			monster.take_stun(float(data.stun))
		else:
			monster.take_damage(float(data.damage), inventory.player)
	inventory.player.get_tree().call_group("monsters", "hear_noise", origin, float(data.get("noise", 20.0)))


func _swing_melee(data: Dictionary, weapon_id: String, item: Dictionary) -> String:
	var camera := inventory.player.get_node_or_null("Head/Camera3D") as Camera3D
	if camera == null:
		return "miss"
	var origin := camera.global_position
	var basis := camera.global_transform.basis
	var forward := -basis.z
	var reach := float(data.get("reach", 2.0))
	var space := inventory.player.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(origin, origin + forward * reach)
	query.exclude = [inventory.player.get_rid()]
	var hit := space.intersect_ray(query)
	var result := "miss"
	if not hit.is_empty():
		var monster := hit.get("collider") as Monster
		result = "hit" if monster else "wall"
		if monster:
			var damage := float(data.get("damage", 25.0))
			if data.has("armor_pierce"):
				monster.take_damage(damage, inventory.player, float(data.armor_pierce))
			else:
				monster.take_damage(damage, inventory.player)
			if (Upgrades.has("blade") or data.get("knocks_back", false)) and monster is WardEnemy:
				(monster as WardEnemy).server_knock_back(origin)
			# Bleed chance
			if data.has("bleed_chance") and randf() < float(data.bleed_chance):
				monster.apply_bleed()
		# Hit something solid - make noise
		inventory.player.get_tree().call_group("monsters", "hear_noise", origin, float(data.get("noise", 4.0)))
	else:
		# Miss - lighter noise
		inventory.player.get_tree().call_group("monsters", "hear_noise", origin, float(data.get("noise", 4.0)) * 0.5)

	# Decrease durability
	var max_dur := int(data.get("max_durability", 100))
	var cur_dur := int(item.get("durability", max_dur))
	cur_dur = max(0, cur_dur - 1)
	item.durability = cur_dur
	item.max_durability = max_dur
	_sync_item(item)

	if cur_dur <= 0:
		inventory.server_tell("Your %s broke." % data.name)
		inventory.server_remove(true, inventory.active_quick)
		_drawn = false
		_sync_drawn(false)
	return result


## The bullets in the gun that is out, for the bottom right corner of the screen:
## [in the gun, spare], or [] when no gun is out.
func ammo_now() -> Array:
	var item := inventory.get_active_quick()
	if not _drawn or item.is_empty() or not item.has("weapon") or Items.is_melee(item):
		return []
	var data := Weapons.get_info(Items.weapon_id(item))
	var reserve: Dictionary = item.get("reserve", {})
	return [int(item.get("loaded", data.get("capacity", 0))), int(reserve.get(str(data.get("ammo", "")), 0))]


# ------------------------------------------------------------- Sync

func _sync_drawn(drawn: bool) -> void:
	_sync_item_data({"drawn": drawn})


func _sync_item(item: Dictionary) -> void:
	_sync_item_data(item)


func _sync_item_data(data: Dictionary) -> void:
	if multiplayer.is_server():
		_receive_item.rpc(data)
	else:
		_request_sync.rpc_id(1, data)


@rpc("any_peer", "reliable")
func _request_sync(data: Dictionary) -> void:
	if multiplayer.is_server() and multiplayer.get_remote_sender_id() == inventory.player.get_multiplayer_authority():
		_receive_item.rpc(data)


@rpc("any_peer", "call_local", "reliable")
func _receive_item(data: Dictionary) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	if data.has("drawn"):
		_drawn = data.drawn
	# If full item data sent, update the active quick slot
	if data.has("id") and data.has("weapon"):
		# Find and update the item in our inventory (quick slots)
		for i in Inventory.QUICK_SLOTS:
			var slot_item := inventory.get_quick(i)
			if not slot_item.is_empty() and slot_item.get("weapon") == data.get("weapon"):
				if data.has("loaded"):
					slot_item.loaded = data.loaded
				if data.has("reserve"):
					slot_item.reserve = data.reserve
				if data.has("durability"):
					slot_item.durability = data.durability
				if data.has("max_durability"):
					slot_item.max_durability = data.max_durability
				break
	inventory.changed.emit()