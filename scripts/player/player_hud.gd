extends CanvasLayer
## The on-screen overlay: crosshair, prompts, stamina, ability cooldown,
## progress bar, gear hotbar (4 quick slots), flashlight battery, messages,
## camera-flash whiteout, toxic gas warning, and the "you are down" screen.
## Only your own player has a HUD.

@export var player: Player
@export var stamina: Stamina
@export var interactor: Interactor
@export var ability_holder: Node

@onready var prompt_label: Label = $Prompt
@onready var stamina_bar: ProgressBar = $StaminaBar
@onready var ability_label: Label = $AbilityLabel
@onready var action_bar: ProgressBar = $ActionBar
@onready var status_label: Label = $StatusLabel
@onready var message_label: Label = $MessageLabel
@onready var flash_overlay: ColorRect = $FlashOverlay
@onready var downed_overlay: ColorRect = $DownedOverlay
@onready var gas_overlay: ColorRect = $GasOverlay
@onready var hotbar: BoxContainer = $Hotbar  # the 4 quick slots, down the right side
@onready var battery_label: Label = $BatteryLabel
@onready var subtitle_label: Label = $SubtitleLabel
@onready var quick_chat_wheel: Node = $QuickChatWheel
@onready var storage_panel: PanelContainer = $StoragePanel

var _quick_panels: Array[PanelContainer] = []
var _quick_labels: Array[Label] = []
var _storage_slots: Array[PanelContainer] = []
var _storage_labels: Array[Label] = []
var _durability_bar: ProgressBar = null
var _durability_bg: PanelContainer = null
var _storage_grid: GridContainer = null
var _storage_vbox: VBoxContainer = null

var _message_tween: Tween
var _prompt: KeyPrompt
var _gauges: HudGauges
var _hotbar_awake := 5.0
var _subtitle_left := 0.0


func _ready() -> void:
	add_to_group("player_hud")
	stamina.changed.connect(_on_stamina_changed)
	_on_stamina_changed(stamina.current, stamina.max_stamina)
	message_label.modulate.a = 0.0
	flash_overlay.modulate.a = 0.0
	_dress_up()
	_build_quick_hotbar()
	_build_storage_panel()
	_build_durability_bar()

	player.get_node("Inventory").changed.connect(_refresh_all)
	_refresh_all()


## Fonts, sizes and places. (The nodes themselves are in ui/player_hud.tscn.)
func _dress_up() -> void:
	prompt_label.hide()
	_prompt = KeyPrompt.new()
	_prompt.set_anchors_preset(Control.PRESET_CENTER)
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt.position.y += 54.0
	add_child(_prompt)
	ability_label.hide()
	battery_label.hide()
	_gauges = HudGauges.new()
	_gauges.player = player
	_gauges.ability_holder = ability_holder
	_gauges.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_gauges.position = Vector2(44, -104)
	add_child(_gauges)

	var cross := $Crosshair as ColorRect
	cross.color = Color(HudStyle.BONE, 0.55)
	cross.offset_left = -1.5
	cross.offset_top = -1.5
	cross.offset_right = 1.5
	cross.offset_bottom = 1.5
	HudStyle.text(status_label, HudStyle.HEAD, 20, HudStyle.AMBER)
	HudStyle.text(message_label, HudStyle.spaced(HudStyle.HEAD, 1), 23)
	message_label.offset_top = 64.0
	# A long message wraps in the middle of the screen: it never runs into the goal on the left.
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message_label.set_anchor_and_offset(SIDE_LEFT, 0.5, -290.0)
	message_label.set_anchor_and_offset(SIDE_RIGHT, 0.5, 290.0)
	HudStyle.text(subtitle_label, HudStyle.HEAD, 24, Color(0.97, 0.95, 0.9))
	subtitle_label.offset_top = -170.0
	subtitle_label.offset_bottom = -110.0
	HudStyle.bar(stamina_bar)
	stamina_bar.offset_top = -40.0
	stamina_bar.offset_bottom = -37.0
	stamina_bar.offset_left = -110.0
	stamina_bar.offset_right = 110.0
	HudStyle.bar(action_bar, HudStyle.RED)
	var check := SkillCheck.new()
	add_child(check)
	check.setup(interactor)
	action_bar.offset_top = 92.0
	action_bar.offset_bottom = 96.0
	storage_panel.add_theme_stylebox_override("panel", HudStyle.card(0.94))


func _process(_delta: float) -> void:
	var target := interactor.current_target
	var teammate: Player = player.get_node("InventoryControls").get_teammate_in_reach()
	var held := player.inventory.get_active_quick()
	_prompt.visible = not player.is_downed and (target != null or (teammate != null and not held.is_empty()))
	if target:
		_prompt.show_text(target.get_prompt(player))
	elif _prompt.visible:
		var give_prompt: String = player.get_node("InventoryControls").get_give_prompt()
		_prompt.show_text(give_prompt if give_prompt != "" else "[T] Give %s to %s" % [Items.display_name(held),
				GameState.get_player_name(teammate.name.to_int())])
	($Crosshair as ColorRect).color.a = 1.0 if target else 0.4

	# The item list shows when something changes, then gets out of the way.
	_hotbar_awake -= _delta
	hotbar.modulate.a = move_toward(hotbar.modulate.a, 1.0 if _hotbar_awake > 0.0 or storage_panel.visible else 0.0,
			_delta * (6.0 if _hotbar_awake > 0.0 else 0.8))

	var ability: Ability = ability_holder.ability
	if ability:
		action_bar.visible = ability.progress >= 0.0
		action_bar.value = maxf(ability.progress, 0.0) * 100.0
		status_label.text = ability.status_text
	if interactor.hold_progress >= 0.0:
		action_bar.visible = true
		action_bar.value = interactor.hold_progress * 100.0

	# (Playing alone, it stays up by itself, so there is nothing to hold.)
	if status_label.text.is_empty() and not GameState.is_solo() and HoldSwitch.held_by(player):
		status_label.text = "Holding it up. Stay still!   [E] Let go"
	_show_gas_warning()
	downed_overlay.visible = player.is_downed
	if player.downed.is_out:
		var watching: String = player.get_node("Spectator").watched_name()
		status_label.text = "You bled out. You'll be back at the next checkpoint." + \
				("\nWatching %s (click to switch)" % watching if not watching.is_empty() else "")
	elif player.is_downed:
		status_label.text = "You died... and so did everyone."

	if _subtitle_left > 0.0:
		_subtitle_left -= _delta
		if _subtitle_left <= 0.0:
			subtitle_label.text = ""

	# Quick chat wheel input
	if Input.is_action_just_pressed("quick_chat"):
		quick_chat_wheel.toggle()

	_update_durability_bar()


func _show_gas_warning() -> void:
	var in_gas := false
	for gas in get_tree().get_nodes_in_group("toxic_gas"):
		if gas.contains(player):
			in_gas = true
	gas_overlay.visible = in_gas and not player.is_downed
	if not gas_overlay.visible:
		return
	var mask := player.inventory.find_working_gas_mask()
	if mask[1] >= 0:
		var item := player.inventory.get_quick(mask[1]) if mask[0] else player.inventory.get_storage(mask[1])
		status_label.text = "Toxic gas! Gas mask filter: %ds" % ceili(item.filter)
	else:
		status_label.text = "TOXIC GAS! Get out, or find a gas mask!"


func _build_quick_hotbar() -> void:
	for child in hotbar.get_children():
		hotbar.remove_child(child)
		child.queue_free()
	_quick_panels.clear()
	_quick_labels.clear()

	# Four quick slots down the right side: a number and a name, nothing else.
	hotbar.offset_left = -324.0
	hotbar.offset_right = -44.0
	for i in Inventory.QUICK_SLOTS:
		var panel := PanelContainer.new()
		panel.custom_minimum_size = Vector2(280, 0)
		panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_END
		row.add_theme_constant_override("separation", 12)
		panel.add_child(row)
		var item_label := Label.new()
		HudStyle.text(item_label, HudStyle.spaced(HudStyle.HEAD, 1), 19)
		row.add_child(item_label)
		var key_label := Label.new()
		key_label.text = str(i + 1)
		HudStyle.text(key_label, HudStyle.MONO, 14, HudStyle.DIM)
		row.add_child(key_label)
		hotbar.add_child(panel)
		_quick_panels.append(panel)
		_quick_labels.append(item_label)


func _build_storage_panel() -> void:
	storage_panel.visible = false
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	storage_panel.add_child(vbox)

	var title := Label.new()
	title.text = "BAG     click an item, then a quick slot, to swap them"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	HudStyle.text(title, HudStyle.spaced(HudStyle.HEAD, 1), 18)
	vbox.add_child(title)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(400, 300)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)

	_storage_grid = grid
	_storage_vbox = vbox


func _build_durability_bar() -> void:
	# Created dynamically when melee is equipped
	_durability_bg = PanelContainer.new()
	_durability_bg.custom_minimum_size = Vector2(160, 6)
	_durability_bg.add_theme_constant_override("margin_left", 2)
	_durability_bg.add_theme_constant_override("margin_right", 2)
	_durability_bg.add_theme_constant_override("margin_top", 2)
	_durability_bg.add_theme_constant_override("margin_bottom", 2)
	_durability_bg.visible = false

	_durability_bar = ProgressBar.new()
	_durability_bar.min_value = 0
	_durability_bar.max_value = 100
	_durability_bar.value = 100
	_durability_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_durability_bar.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_durability_bg.add_child(_durability_bar)


func _refresh_all() -> void:
	_refresh_quick_hotbar()
	_refresh_storage_panel()
	_update_durability_bar()


func _refresh_quick_hotbar() -> void:
	var inventory: Inventory = player.get_node("Inventory")
	_hotbar_awake = 4.0
	for i in Inventory.QUICK_SLOTS:
		var item := inventory.get_quick(i)
		_quick_labels[i].text = Items.display_name(item).to_upper() if not item.is_empty() else ""
		var selected := i == inventory.active_quick
		_quick_panels[i].visible = not item.is_empty() or storage_panel.visible
		if item.is_empty():
			_quick_labels[i].text = "—"
		_quick_labels[i].add_theme_color_override("font_color", HudStyle.BONE if selected else HudStyle.DIM)
		_quick_labels[i].add_theme_font_size_override("font_size", 22 if selected else 17)
		_quick_panels[i].modulate = Color.WHITE


func _refresh_storage_panel() -> void:
	var inventory: Inventory = player.get_node("Inventory")
	var grid: GridContainer = _storage_grid

	# Clear existing
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()

	for i in inventory.storage_count():
		var item := inventory.get_storage(i)
		var panel := PanelContainer.new()
		panel.custom_minimum_size = Vector2(120, 62)
		panel.add_theme_stylebox_override("panel", HudStyle.card(0.6))
		panel.add_theme_constant_override("margin_left", 4)
		panel.add_theme_constant_override("margin_right", 4)
		panel.add_theme_constant_override("margin_top", 4)
		panel.add_theme_constant_override("margin_bottom", 4)
		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 2)
		panel.add_child(vbox)

		var item_label := Label.new()
		item_label.text = Items.display_name(item) if not item.is_empty() else ""
		HudStyle.text(item_label, HudStyle.HEAD, 15)
		item_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		item_label.clip_text = true
		item_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vbox.add_child(item_label)

		# Store indices for click handling
		panel.set_meta("storage_idx", i)
		panel.set_meta("is_storage", true)
		panel.gui_input.connect(_on_storage_slot_gui_input.bind(i))

		grid.add_child(panel)


func open_storage_menu() -> void:
	storage_panel.visible = true
	_refresh_all()


func close_storage_menu() -> void:
	storage_panel.visible = false


func refresh_storage_menu() -> void:
	if storage_panel.visible:
		_refresh_storage_panel()


func _on_storage_slot_gui_input(event: InputEvent, storage_idx: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		# Clicked a storage item - now wait for quick slot click
		_pending_storage_swap = storage_idx
		# Highlight quick slots to indicate swap mode
		for p in _quick_panels:
			p.modulate = HudStyle.AMBER


func _gui_input(event: InputEvent) -> void:
	if _pending_storage_swap >= 0 and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		# Check if clicked on a quick slot
		for i in _quick_panels.size():
			var panel := _quick_panels[i]
			if _is_mouse_over(panel, event.position):
				# Swap!
				player.inventory.request_swap(i, _pending_storage_swap)
				_pending_storage_swap = -1
				for p in _quick_panels:
					p.modulate = Color.WHITE
				return
		# Clicked elsewhere - cancel
		_pending_storage_swap = -1
		for p in _quick_panels:
			p.modulate = Color.WHITE


func _is_mouse_over(control: Control, mouse_pos: Vector2) -> bool:
	var rect := Rect2(control.global_position, control.size)
	return rect.has_point(mouse_pos)


var _pending_storage_swap := -1


func _update_durability_bar() -> void:
	var inventory: Inventory = player.get_node("Inventory")
	var item := inventory.get_active_quick()
	if item.is_empty() or not item.has("weapon") or not Items.is_melee(item):
		if _durability_bg:
			_durability_bg.visible = false
		return

	var max_dur := float(item.get("max_durability", 100))
	var cur_dur := float(item.get("durability", max_dur))

	# Find the active quick panel and show durability under it
	var active_panel := _quick_panels[inventory.active_quick]
	if not _durability_bg.get_parent():
		active_panel.add_child(_durability_bg)

	_durability_bg.visible = true
	_durability_bar.max_value = max_dur
	_durability_bar.value = cur_dur

	var ratio := cur_dur / maxf(max_dur, 1.0)
	if ratio > 0.5:
		_durability_bar.modulate = Color(0.2, 0.8, 0.2)
	elif ratio > 0.25:
		_durability_bar.modulate = Color(0.9, 0.8, 0.1)
	else:
		_durability_bar.modulate = Color(0.9, 0.2, 0.2)


func show_subtitle_near(where: Vector3, hearing_range: float, speaker: String, text: String,
		seconds: float) -> void:
	if player.global_position.distance_to(where) > hearing_range or not Settings.subtitles:
		return
	subtitle_label.text = ("%s: \"%s\"" % [speaker, text]) if not speaker.is_empty() else text
	_subtitle_left = seconds


func show_message(text: String) -> void:
	if text.begins_with("1 NEW MESSAGE"):
		SoundPack.play(self, SoundPack.pick(["phone_long"]), -2.0)
	message_label.text = text
	if _message_tween:
		_message_tween.kill()
	message_label.modulate.a = 1.0
	_message_tween = create_tween()
	_message_tween.tween_interval(2.5)
	_message_tween.tween_property(message_label, "modulate:a", 0.0, 1.0)


func flash_screen() -> void:
	flash_overlay.modulate.a = 0.8
	create_tween().tween_property(flash_overlay, "modulate:a", 0.0, 0.4)


func _on_stamina_changed(current: float, maximum: float) -> void:
	stamina_bar.max_value = maximum
	stamina_bar.value = current
	stamina_bar.visible = current < maximum