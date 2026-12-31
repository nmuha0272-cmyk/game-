extends Node
## Automated playtest harness: boots solo, skips the newspaper, waits for the
## intro cutscene, then verifies the opening dialogue cutscene end to end
## (camera, bars, captions, stand-in bodies, acting, line advance, restore),
## plus the third-person view and the inventory pack upgrades.
##
## It stays completely out of the way when you just play the game: it only
## runs when you start the project with `-- --playtest`, e.g.
##     godot --path . -- --playtest
## It quits the game when it is done and writes test_run.log.

var _fails: Array[String] = []
var _done := false
var _log_path := "res://test_run.log"
var _lines: PackedStringArray = []


func _ready() -> void:
	if not OS.get_cmdline_user_args().has("--playtest"):
		return  # ordinary play session: no harness, no auto-quit
	_log("driver ready")
	# Watchdog: always quit, even if a step hangs or a coroutine dies.
	get_tree().create_timer(100.0).timeout.connect(_on_watchdog)
	call_deferred("_run")


func _get_playtest_character() -> int:
	# Check for --character=<name> argument
	var args = OS.get_cmdline_user_args()
	for arg in args:
		if arg.begins_with("--character="):
			var char_name = arg.substr(12).to_lower()
			match char_name:
				"eli": return Characters.Id.SON
				"son": return Characters.Id.SON
				"nora": return Characters.Id.JOURNALIST
				"journalist": return Characters.Id.JOURNALIST
				"walter": return Characters.Id.ENGINEER
				"engineer": return Characters.Id.ENGINEER
				"cole": return Characters.Id.GUARD
				"guard": return Characters.Id.GUARD
	# Default: Journalist (for backward compatibility)
	return Characters.Id.JOURNALIST


func _on_watchdog() -> void:
	if _done:
		return
	finish("GLOBAL WATCHDOG TIMEOUT")


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	_log("starting playtest")

	var ok := await _until(func() -> bool: return get_tree().root.get_node_or_null("Main") != null, 10.0)
	if not ok:
		return finish("Main scene never appeared")
	var main: Node = get_tree().root.get_node("Main")
	_log("main scene up at %0.1fs" % ((Time.get_ticks_msec() - t0) / 1000.0))
	await _timer(0.5)
	await _shot("1_main_menu", 2.5)

	# --- Solo game with selected character ---
	var playtest_char := _get_playtest_character()
	var char_name := Characters.display_name(playtest_char)
	_log("requesting solo as %s" % char_name)
	main._on_solo_requested()
	await _timer(0.5)
	check(GameState.players.size() == 1, "solo host registered")

	GameState.request_character(playtest_char)
	await _timer(0.5)
	check(GameState.can_start(), "character picked: %s" % char_name)

	_log("starting game")
	GameState.start_game()
	await _timer(0.5)
	# The old newspaper intro is gone (the story opens in the car now).
	check(not main.opening_cutscene.visible, "no newspaper intro: straight into the level")
	await _timer(0.5)

	# --- Level loads ---
	ok = await _until(func() -> bool: return main.level_root.get_child_count() > 0, 15.0)
	if not ok:
		return finish("level never loaded")
	var level: Node = main.level_root.get_child(0)
	var od: Node = level.get_node("OpeningDialogue")
	_log("level loaded: %s, waiting for dialogue..." % level.name)
	_check_level(level)

	# The pack upgrades have to actually be lying around to be found.
	var spawner: Node = ItemSpawner.find(get_tree())
	var packs := 0
	if spawner:
		for thing in spawner.items_root.get_children():
			var found = thing.get("item")
			if found is Dictionary and str(found.get("id", "")) in ["pouch", "backpack"]:
				packs += 1
	check(packs >= 2, "level has %d pack upgrades to find" % packs)

	# --- Dialogue cutscene triggers (intro ~15s + 2s delay) ---
	ok = await _until(func() -> bool: return od.get("played") or false, 60.0)
	if not ok:
		return finish("dialogue never triggered")
	_log("dialogue triggered at %0.1fs" % ((Time.get_ticks_msec() - t0) / 1000.0))

	await _shot("3_opening_cutscene", 0.0)
	# --- Mid-scene state ---
	check(GameState.menu_open, "controls frozen (menu_open) during dialogue")
	check(od._camera != null, "cutscene camera created")
	check(od._bars != null, "letterbox bars created")
	check(od._caption_text != null and od._caption_text.text == od.DIALOGUE[0].text,
			"caption shows line 0: %s" % str(od._caption_text.text if od._caption_text else "?"))
	check(od._caption_name != null and od._caption_name.text.length() > 0,
			"caption shows who speaks: %s" % str(od._caption_name.text if od._caption_name else "?"))

	var players := get_tree().get_nodes_in_group("players")
	check(players.size() == 1, "player spawned (%d found)" % players.size())
	if players.is_empty():
		return finish("no player")
	var p: Node = players[0]

	# Everything you can use has to say what it does ("[E] Open door").
	var silent: Array[String] = []
	for thing in level.find_children("*", "", true, false):
		if thing.has_method("get_prompt") and thing.has_method("can_interact") \
				and thing.can_interact(p) and str(thing.get_prompt(p)) in ["", "<null>"]:
			silent.append(str(thing.name))
	check(silent.is_empty(), "every usable thing shows a hint %s" % str(silent))

	# Solo: the three characters nobody picked get stand-in bodies.
	check(od._stand_ins.size() == 3, "3 stand-in bodies spawned (%d)" % od._stand_ins.size())
	var stand_ok := true
	for id: int in od._stand_ins:
		var m: Node = od._stand_ins[id].get_node_or_null("Model")
		if m == null:
			stand_ok = false
			continue
		var mr = m.get("_rig")
		if mr == null:
			stand_ok = false
	check(stand_ok, "stand-in bodies have rigged models")

	var plate: Node = p.get_node("Nameplate")
	check(not plate.visible, "own nameplate hidden during scene")

	var body: Node = p.get_node("BodyMesh")
	var meshes := body.find_children("*", "MeshInstance3D", true, false)
	var all_on: bool = meshes.size() > 0
	for m in meshes:
		if m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			all_on = false
	check(all_on, "own model fully visible, not shadow-only (%d meshes)" % meshes.size())

	# --- The trunk scene: Eli and Cole take the pistols from the team's car ---
	check(od._trunk_actors.size() == 2, "Eli and Cole act the trunk scene (%d bodies)" % od._trunk_actors.size())
	var car: Node3D = od.get_node_or_null("../Exterior/TeamCar")
	check(car != null, "the team's car is parked at the start")

	# --- Advance every line with real injected input ---
	var head: Node3D = p.get_node("Head")
	var checked_speaker := false
	for i in range(od.DIALOGUE.size()):
		var line: Dictionary = od.DIALOGUE[i]
		var expected: String = line.text
		if not await _until(func() -> bool:
				return od._caption_text != null and od._caption_text.text == expected, 15.0):
			_log("TIMEOUT: line %d never captioned (current=%s)" % [i,
					str(od._caption_text.text) if od._caption_text else "<none>"])
			break
		if i == 0:
			await _shot("2_trunk_scene", 0.6)
		if not line.get("trunk", false):
			if od._trunk_actors.size() > 0:
				check(false, "trunk bodies freed when the team talks")
			# My own line (not at the trunk): I act it and the camera comes close.
			if not checked_speaker and od.SPEAKER_IDS.get(line.character, -1) == p.character:
				checked_speaker = true
				await _timer(0.1)
				check(body.get("acting") == 1.0, "speaker is acting (gesturing)")
				var d: float = od._camera.global_position.distance_to(head.global_position)
				check(d > 1.0 and d < 5.0, "camera close-up on speaker (dist=%.2f m)" % d)
		await _timer(0.2)
		_press("ui_accept")
		_log("tapped continue after line %d at %0.1fs" % [i, (Time.get_ticks_msec() - t0) / 1000.0])

	check(od._photo == null, "no family photo scene (it was taken out)")
	if car:
		var lid: Node3D = car.get_node("TrunkLid")
		check(lid.rotation_degrees.x < -60.0, "the trunk opened (%.0f deg)" % lid.rotation_degrees.x)

	# --- Clean end ---
	ok = await _until(func() -> bool: return od._camera == null and not GameState.menu_open, 10.0)
	check(ok, "cutscene ended and controls restored")
	await _timer(0.5)
	check(not GameState.menu_open, "menu_open false after scene")
	check(od._bars == null, "bars freed after scene")
	check(od._caption_text == null, "caption freed after scene")
	check(od._stand_ins.is_empty(), "stand-in bodies freed after scene")
	check(not plate.visible, "own nameplate hidden again after scene")
	check(bool(p.movement_enabled), "movement re-enabled after scene")
	var my_cam: Node3D = p.get_node("Head/Camera3D")
	check(bool(my_cam.current), "player camera active again after scene")
	var body_after: Node = p.get_node("BodyMesh")
	check(body_after.get("acting") == 0.0 and body_after.get("glance") == 0.0,
			"acting/glance cleared after scene")

	await _shot("5_player_view", 0.3)
	# --- What to do next (scripts/chapters/goals.gd) ---
	var goals: Goals = level.get_node_or_null("Goals")
	check(goals != null and goals.current() == 0, "the first goal is the gate")
	var missing: Array[String] = []
	for goal: Array in Goals.GOALS:
		if str(goal[2]).begins_with("gate:") and level.get_node_or_null("Puzzles/" + str(goal[2]).substr(5)) == null:
			missing.append(str(goal[2]))
	for need: Array in Goals.ELEVATOR:
		if level.get_node_or_null("Puzzles/" + str(need[0])) == null:
			missing.append(str(need[0]))
	check(missing.is_empty(), "every goal has its puzzle %s" % str(missing))
	# --- Third person (C) ---
	var hud: Node = p.get_node("HUD")
	check(hud.get_node_or_null("NoiseMeter") == null, "no loudness meter on the HUD")
	var persp: Node = p.get_node("Perspective")
	check(persp != null, "perspective node exists")
	# First/third person is picked in Settings now (the C key was removed).
	check("camera_perspective" in Settings, "perspective is a Settings option")
	check(my_cam.camera_offset == Vector3.ZERO, "camera starts in first person")

	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await _want_third(persp, true)
	check(bool(persp.third_person), "third person turns on")
	check(my_cam.camera_offset != Vector3.ZERO, "camera pulled back over the shoulder")
	check(not bool(my_cam.get_node("HeldItem").visible), "view models hidden in third person")
	var body_on := true
	for m in p.get_node("BodyMesh").find_children("*", "MeshInstance3D", true, false):
		if m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			body_on = false
	check(body_on, "your own body is drawn in third person")

	await _want_third(persp, false)
	check(not bool(persp.third_person), "third person turns back off")
	check(my_cam.camera_offset == Vector3.ZERO, "camera back at the eye")
	check(bool(my_cam.get_node("HeldItem").visible), "view models back in first person")

	# --- Inventory upgrades: find a pack, wear it, get more storage slots ---
	var inv: Node = p.get_node("Inventory")
	var base_total: int = inv.total_capacity()
	var base_storage: int = inv.storage_count()
	check(base_total == 6, "starts with 6 total slots (4 quick + 2 storage)")
	check(base_storage == 2, "starts with 2 storage slots")
	check(hud._quick_panels.size() == 4, "hotbar always shows 4 quick slots")

	# Wear backpack (+2 storage)
	inv.server_add(Items.create("backpack"))
	var result: Array = inv.find_item("backpack")
	_wear(inv, result)  # new pickups land in storage first
	check(inv.storage_count() == base_storage + 2, "backpack adds 2 storage slots (%d)" % inv.storage_count())
	check(inv.total_capacity() == base_total + 2, "total capacity is 8")
	check(inv.find_item("backpack")[1] == -1, "backpack is used up when worn")

	# Wear pouch (+1 storage)
	inv.server_add(Items.create("pouch"))
	result = inv.find_item("pouch")
	_wear(inv, result)
	check(inv.storage_count() == base_storage + 3, "pouch adds 1 storage slot (%d)" % inv.storage_count())
	check(inv.total_capacity() == base_total + 3, "total capacity is 9")
	await _timer(0.2)

	# Fill to max storage
	while inv.storage_count() < 10:  # Inventory.MAX_STORAGE
		inv.server_add(Items.create("pouch"))
		result = inv.find_item("pouch")
		_wear(inv, result)
	check(inv.storage_count() == 10, "storage caps at %d slots" % 10)  # Inventory.MAX_STORAGE
	check(inv.total_capacity() == 14, "total capacity is 14")  # 4 + Inventory.MAX_STORAGE

	# Extra pouch kept when storage full
	inv.server_add(Items.create("pouch"))
	var spare: Array = inv.find_item("pouch")
	var spare_idx: int = spare[1]
	_wear(inv, spare)
	check(inv.storage_count() == 10, "no more storage slots past the cap")  # Inventory.MAX_STORAGE
	check(inv.find_item("pouch")[1] == spare_idx, "extra pouch kept when it can't be worn")

	# --- Quick save (F5) and quick load (F9) ---
	var saved_at: Vector3 = p.global_position
	GameState.level_progress["SaveTestMarker"] = true
	_press("quick_save")
	await _timer(0.3)
	check(GameState.has_save(), "F5 writes a save file")
	# Change things, then load: they should come back the way they were.
	p.global_position = saved_at + Vector3(4, 0, 4)
	inv.server_set_slots([{}, {}, {}, {}], [{}, {}])
	GameState.level_progress.erase("SaveTestMarker")
	_press("quick_load")
	ok = await _until(func() -> bool:
		var now := get_tree().get_nodes_in_group("players")
		return now.size() == 1 and now[0] != p and is_instance_valid(now[0]) \
				and now[0].global_position.distance_to(saved_at) < 1.0, 15.0)
	check(ok, "F9 reloads the level and puts you where you saved")
	await _timer(1.0)
	var p2: Node = get_tree().get_nodes_in_group("players")[0]
	check(p2.get_node("Inventory").storage_count() == 10, "your inventory comes back from the save (%d storage)" % p2.get_node("Inventory").storage_count())
	check(GameState.level_progress.has("SaveTestMarker"), "the team's progress comes back from the save")
	var od2: Node = main.level_root.get_child(main.level_root.get_child_count() - 1).get_node_or_null("OpeningDialogue")
	check(od2 != null and not od2.get("played") and not GameState.menu_open, "the intro doesn't play again after loading")
	DirAccess.remove_absolute(GameState.SAVE_PATH)  # (don't leave a test save behind)

	finish()


## Looks over the whole level for things that would make the chapter
## unwinnable: puzzles wired to nothing, items that don't exist, locks with no
## key anywhere, doors only a puzzle can open that no puzzle opens.
func _check_level(level: Node) -> void:
	var spawned := {}  # item id -> how many are lying around
	var spawn_root := level.get_node_or_null("ItemSpawnPoints")
	var bad_items: Array[String] = []
	if spawn_root:
		for point in spawn_root.get_children():
			var id := str(point.get("item_id"))
			spawned[id] = spawned.get(id, 0) + 1
			if not Items.INFO.has(id):
				bad_items.append("%s (%s)" % [point.name, id])
			var lore := str(point.get("lore_id"))
			if lore != "" and Lore.get_entry(lore) == null:
				bad_items.append("%s (lore %s)" % [point.name, lore])
	check(bad_items.is_empty(), "every item in the level exists %s" % str(bad_items))

	var bad_gates: Array[String] = []
	var opened: Array[Node] = []
	for gate in level.find_children("*", "", true, false):
		if not gate is PuzzleGate:
			continue
		for n in gate.inputs + gate.outputs:
			if n == null:
				bad_gates.append(str(level.get_path_to(gate)))
	check(bad_gates.is_empty(), "every puzzle is wired up %s" % str(bad_gates))
	# Anything that points at a door can open it (puzzle gates, the airlock, terminals...).
	for node in level.find_children("*", "", true, false):
		if node is Door or node.get_script() == null:
			continue
		for prop in node.get_property_list():
			if not prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
				continue
			var value = node.get(prop.name)
			if value is Node:
				opened.append(value)
			elif value is Array:
				for v in value:
					if v is Node:
						opened.append(v)

	var bad_doors: Array[String] = []
	var bad_locks: Array[String] = []
	var bad_sockets: Array[String] = []
	for node in level.find_children("*", "", true, false):
		if node is Door and node.puzzle_controlled and not node in opened:
			bad_doors.append(str(level.get_path_to(node)))
		elif node is DoorLock:
			var need: Array = ["crowbar"] if node.kind == DoorLock.Kind.JAMMED else \
					DoorLock.KEYCARD_ORDER.slice(DoorLock.KEYCARD_ORDER.find(node.keycard_color)).map(func(c: String) -> String: return "keycard_" + c)
			if not need.any(func(id: String) -> bool: return spawned.has(id)):
				bad_locks.append("%s needs %s" % [level.get_path_to(node), need])
		elif node is PuzzleInput and node.get("item_id") != null:
			var id := str(node.get("item_id"))
			if not Items.INFO.has(id) or not spawned.has(id):
				bad_sockets.append("%s needs %s" % [level.get_path_to(node), id])
	check(bad_doors.is_empty(), "every puzzle door has a puzzle that opens it %s" % str(bad_doors))
	check(bad_locks.is_empty(), "every locked door has its key somewhere %s" % str(bad_locks))
	check(bad_sockets.is_empty(), "every item slot's item is somewhere in the level %s" % str(bad_sockets))
	var crowbars := int(spawned.get("crowbar", 0))
	var jammed := level.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is DoorLock and n.kind == DoorLock.Kind.JAMMED).size()
	var clamps := level.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is PuzzleInput and str(n.get("item_id")) == "crowbar").size()
	check(crowbars >= jammed + clamps, "enough crowbars (%d) for the jammed doors (%d) and crowbar slots (%d)" % [crowbars, jammed, clamps])


## Pictures of the game while it plays: only when the playtest runs with a
## window (not --headless) and SZ_SHOTS is set to a folder.
func _shot(shot_name: String, wait: float) -> void:
	var folder := OS.get_environment("SZ_SHOTS")
	if folder.is_empty() or DisplayServer.get_name() == "headless":
		return
	if wait > 0.0:
		await _timer(wait)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(folder.path_join(shot_name + ".png"))


func check(cond: bool, what: String) -> void:
	if cond:
		_log("PASS: %s" % what)
	else:
		_fails.append(what)
		_log("FAIL: %s" % what)


## Listens for the pressed action so we know events reach _unhandled_input.
## Use (wear) the pack at `where` ([is_quick, slot] from find_item), from a
## quick slot or from storage.
func _wear(inv: Node, where: Array) -> void:
	if where[1] < 0:
		return
	if where[0]:
		inv.select_quick(where[1])
		inv.request_use(0)
	else:
		inv.request_use_storage(where[1], 0)


class _Probe:
	extends Node
	var got := false

	func _unhandled_input(event: InputEvent) -> void:
		if event.is_action_pressed("toggle_view"):
			got = true


## Press C to flip the view. The game only honours the key while the mouse
## is captured, and a headless run can never capture it, so if the press was
## blocked by that, drive the very same property the input path would set.
func _want_third(persp: Node, wanted: bool) -> void:
	_press("toggle_view")
	await _timer(0.3)
	if bool(persp.third_person) != wanted:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			_log("note: headless mouse mode=%d, driving perspective directly" % Input.mouse_mode)
			persp.third_person = wanted
		await _timer(0.1)


func finish(reason: String = "") -> void:
	if _done:
		return
	_done = true
	if not reason.is_empty():
		_fails.append(reason)
		_log("FAIL: %s" % reason)
	if _fails.is_empty():
		_log("TEST_RESULT: ALL PASS")
	else:
		_log("TEST_RESULT: %d FAILURES: %s" % [_fails.size(), str(_fails)])
	get_tree().quit(0 if _fails.is_empty() else 1)


func _log(msg: String) -> void:
	print("TEST: ", msg)
	_lines.append(msg)
	var f := FileAccess.open(_log_path, FileAccess.WRITE)
	if f:
		for l in _lines:
			f.store_line(l)
		f.close()


func _press(action: String) -> void:
	var down := InputEventAction.new()
	down.action = action
	down.pressed = true
	Input.parse_input_event(down)
	var up := InputEventAction.new()
	up.action = action
	up.pressed = false
	Input.parse_input_event(up)


func _timer(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _until(pred: Callable, timeout: float) -> bool:
	var waited := 0.0
	while waited < timeout:
		if pred.call():
			return true
		await get_tree().create_timer(0.1).timeout
		waited += 0.1
	return false
