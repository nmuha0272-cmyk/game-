extends Node
## Global script (autoload) for player settings: volume, mouse sensitivity,
## brightness and graphics quality. Saved to the player's computer so they stay the same
## next time the game starts.

signal changed

const SAVE_PATH := "user://settings.cfg"

## 0 = silent, 1 = full volume.
var volume := 0.8
var mouse_sensitivity := 0.002
## 1 = normal. Higher is brighter.
var brightness := 1.0
## How bright your flashlight is. 1 = normal.
var flashlight_brightness := 1.0
## 0 = Low (fast), 1 = Medium, 2 = High (bounced light, reflections, smooth edges).
var graphics := 2
const GRAPHICS_NAMES := ["Low", "Medium", "High"]
## Has the game already looked at this computer's graphics card and picked a quality?
var graphics_picked := false
## In the finished game this file only stays behind when the game crashed.
const RUNNING_PATH := "user://still_running"

## Voice chat
## 0 = Push-to-talk (V), 1 = Open mic
var voice_chat_mode := 0
## Mic sensitivity multiplier (0.1 - 10.0)
var mic_sensitivity := 1.0
## Noise gate threshold (0.0 - 0.5)
var noise_gate_threshold := 0.01

## Camera perspective: 0 = First person, 1 = Third person
var camera_perspective := 0
## Subtitles for what people say (cutscenes, the car talk, voice lines).
var subtitles := true
## Full screen or a window.
var fullscreen := false

## The controls the player is allowed to change, and the name shown in the menu.
const REMAP_ACTIONS := [
	["move_forward", "Move forward"],
	["move_back", "Move backward"],
	["move_left", "Move left"],
	["move_right", "Move right"],
	["jump", "Jump"],
	["sprint", "Sprint"],
	["crouch", "Crouch"],
	["interact", "Interact / use"],
	["flashlight", "Flashlight"],
	["ability", "Character ability"],
	["drop_item", "Drop item"],
	["open_storage", "Your things (bag)"],
	["journal", "Journal"],
	["map", "Map"],
	["ping", "Ping (mark a spot)"],
	["quick_chat", "Quick chat (hold)"],
	["weapon_toggle", "Draw / holster weapon"],
	["reload", "Reload weapon"],
	["drop_weapon", "Drop weapon"],
	["quick_save", "Quick save"],
	["quick_load", "Quick load"],
]
## Changes the player has made: action name -> key code. Key codes are positive,
## mouse buttons are stored as the negative button number. Empty = the defaults.
var _controls: Dictionary = {}


func _ready() -> void:
	_load()
	_pick_graphics()
	_apply()
	# Apply brightness to every level's environment when it loads.
	get_tree().node_added.connect(_on_node_added)


func set_volume(value: float) -> void:
	volume = clampf(value, 0.0, 1.0)
	_apply()
	_save()


func set_mouse_sensitivity(value: float) -> void:
	mouse_sensitivity = clampf(value, 0.0005, 0.006)
	_save()
	changed.emit()


func set_brightness(value: float) -> void:
	brightness = clampf(value, 0.5, 1.8)
	_apply()
	_save()


func set_flashlight_brightness(value: float) -> void:
	flashlight_brightness = clampf(value, 0.4, 2.0)
	_save()
	changed.emit()


func set_voice_chat_mode(value: int) -> void:
	voice_chat_mode = clampi(value, 0, 1)
	VoiceChat.set_push_to_talk(value == 0)
	_save()
	changed.emit()


func set_mic_sensitivity(value: float) -> void:
	mic_sensitivity = clampf(value, 0.1, 10.0)
	VoiceChat.set_mic_sensitivity(value)
	_save()
	changed.emit()


func set_noise_gate_threshold(value: float) -> void:
	noise_gate_threshold = clampf(value, 0.0, 0.5)
	VoiceChat.set_noise_gate(value)
	_save()
	changed.emit()


func set_fullscreen(value: bool) -> void:
	fullscreen = value
	_apply_fullscreen()
	_save()
	changed.emit()


func _apply_fullscreen() -> void:
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)


func set_subtitles(value: bool) -> void:
	subtitles = value
	_save()
	changed.emit()


func set_camera_perspective(value: int) -> void:
	camera_perspective = clampi(value, 0, 1)
	_save()
	changed.emit()


## The first time, graphics quality follows the graphics card, so a small laptop doesn't start
## on High (that can make the graphics driver give up and close the game). And if the finished
## game crashed last time, it starts one step lower. Players can always change it in Settings.
func _pick_graphics() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var before := graphics
	var kind := RenderingServer.get_video_adapter_type()
	if not graphics_picked and kind != RenderingDevice.DEVICE_TYPE_CPU:
		graphics = mini(graphics, best_quality(kind, RenderingServer.get_video_adapter_name()))
		graphics_picked = true
	if not OS.has_feature("editor"):  # (the editor's Stop button looks just like a crash)
		if FileAccess.file_exists(RUNNING_PATH):
			graphics = maxi(graphics - 1, 0)
		var note := FileAccess.open(RUNNING_PATH, FileAccess.WRITE)
		if note:
			note.store_string("deleted when the game closes normally")
	if graphics_picked:
		_save()
	print("Graphics card: %s. Quality: %s%s" % [RenderingServer.get_video_adapter_name(), GRAPHICS_NAMES[graphics],
			"" if graphics == before else " (picked for this computer)"])


static func best_quality(kind: int, card: String) -> int:
	if kind != RenderingDevice.DEVICE_TYPE_DISCRETE_GPU:
		return 0  # built into the processor (most laptops)
	var strong := RegEx.create_from_string("RTX ?[2-9]\\d[6-9]0|RTX ?[2-9]0[6-9]0|RX ?[679]\\d[5-9]0|RX ?[679][6-9]\\d\\d")
	return 2 if strong.search(card) else 1


func _exit_tree() -> void:
	if FileAccess.file_exists(RUNNING_PATH):
		DirAccess.remove_absolute(RUNNING_PATH)


func set_graphics(value: int) -> void:
	graphics = clampi(value, 0, 2)
	_apply()
	_save()


func _apply() -> void:
	var bus := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(volume, 0.0001)))
	AudioServer.set_bus_mute(bus, volume <= 0.001)
	for world_env in get_tree().root.find_children("*", "WorldEnvironment", true, false):
		_apply_brightness(world_env)
	_apply_graphics_to_viewport()
	changed.emit()


func _on_node_added(node: Node) -> void:
	if node is WorldEnvironment:
		_apply_brightness.call_deferred(node)


func _apply_brightness(world_env: WorldEnvironment) -> void:
	var env := world_env.environment
	if env == null:
		return
	env.adjustment_enabled = true
	env.adjustment_brightness = brightness
	# Graphics quality. High: light bounces off walls (SDFGI), soft bounce
	# shadows (SSIL) and shiny floors reflect (SSR). Low turns the heavy stuff off.
	env.sdfgi_enabled = graphics >= 2
	env.sdfgi_use_occlusion = true
	env.sdfgi_energy = 0.7
	env.sdfgi_cascades = 4
	env.sdfgi_min_cell_size = 0.2
	env.ssil_enabled = graphics >= 1
	env.ssil_intensity = 0.8
	env.ssr_enabled = graphics >= 2
	env.ssr_max_steps = 48
	env.ssao_enabled = graphics >= 1
	env.volumetric_fog_enabled = graphics >= 1
	env.fog_enabled = graphics == 0  # cheap fog instead of volumetric fog
	env.fog_density = 0.03
	env.fog_light_color = Color(0.05, 0.06, 0.08)
	# A more film-like look: AgX keeps bright lights from blowing out to flat
	# white, and a soft bloom makes lamps, signs and the flashlight glow.
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	if not env.has_meta("scene_exposure"):
		env.set_meta("scene_exposure", env.tonemap_exposure)
	env.tonemap_exposure = float(env.get_meta("scene_exposure")) * 1.4  # (AgX is a little darker)
	env.glow_enabled = graphics >= 1
	env.glow_intensity = 0.8
	env.glow_bloom = 0.06
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.ssao_radius = 1.2
	env.ssao_intensity = 2.2
	env.ssil_radius = 4.0


func _apply_graphics_to_viewport() -> void:
	var viewport := get_tree().root
	# Smooth edges: 4x MSAA plus FXAA on High (catches fences, wires and grass), FXAA on Medium.
	# Low draws the 3D picture smaller and sharpens it back up: much less work for the card.
	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if graphics == 0 else Viewport.SCALING_3D_MODE_BILINEAR
	viewport.scaling_3d_scale = 0.67 if graphics == 0 else 1.0
	viewport.msaa_3d = Viewport.MSAA_4X if graphics >= 2 else Viewport.MSAA_DISABLED
	viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if graphics >= 1 else Viewport.SCREEN_SPACE_AA_DISABLED
	# Faraway models keep their detail longer on High.
	viewport.mesh_lod_threshold = 0.6 if graphics >= 2 else 1.0 if graphics == 1 else 2.0
	# Sharp, soft-edged shadows.
	RenderingServer.directional_shadow_atlas_set_size(4096 if graphics >= 2 else 2048, true)
	viewport.positional_shadow_atlas_size = 8192 if graphics >= 2 else 4096 if graphics == 1 else 2048
	var soft := RenderingServer.SHADOW_QUALITY_SOFT_HIGH if graphics >= 2 else \
			RenderingServer.SHADOW_QUALITY_SOFT_LOW if graphics == 1 else RenderingServer.SHADOW_QUALITY_HARD
	RenderingServer.directional_soft_shadow_filter_set_quality(soft)
	RenderingServer.positional_soft_shadow_filter_set_quality(soft)
	# Finer shading in corners (ambient occlusion and bounce light), and smoother fog.
	RenderingServer.environment_set_ssao_quality(
			RenderingServer.ENV_SSAO_QUALITY_HIGH if graphics >= 2 else RenderingServer.ENV_SSAO_QUALITY_MEDIUM, true, 0.5, 2, 50.0, 300.0)
	RenderingServer.environment_set_ssil_quality(
			RenderingServer.ENV_SSIL_QUALITY_HIGH if graphics >= 2 else RenderingServer.ENV_SSIL_QUALITY_MEDIUM, true, 0.5, 4, 50.0, 300.0)
	RenderingServer.environment_set_volumetric_fog_volume_size(128 if graphics >= 2 else 64, 128 if graphics >= 2 else 64)


func _load() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	volume = config.get_value("settings", "volume", volume)
	mouse_sensitivity = config.get_value("settings", "mouse_sensitivity", mouse_sensitivity)
	brightness = config.get_value("settings", "brightness", brightness)
	flashlight_brightness = config.get_value("settings", "flashlight_brightness", flashlight_brightness)
	graphics = config.get_value("settings", "graphics", graphics)
	graphics_picked = config.get_value("settings", "graphics_picked", false)
	voice_chat_mode = config.get_value("settings", "voice_chat_mode", voice_chat_mode)
	mic_sensitivity = config.get_value("settings", "mic_sensitivity", mic_sensitivity)
	noise_gate_threshold = config.get_value("settings", "noise_gate_threshold", noise_gate_threshold)
	camera_perspective = config.get_value("settings", "camera_perspective", camera_perspective)
	subtitles = config.get_value("settings", "subtitles", subtitles)
	fullscreen = config.get_value("settings", "fullscreen", fullscreen)
	if fullscreen:
		_apply_fullscreen.call_deferred()
	_controls.clear()
	for pair in REMAP_ACTIONS:
		var action: String = pair[0]
		if config.has_section_key("input", action):
			_controls[action] = int(config.get_value("input", action))
	_apply_controls()
	
	# Apply voice chat settings after VoiceChat is ready
	call_deferred("_apply_voice_settings")


func _save() -> void:
	var config := ConfigFile.new()
	config.set_value("settings", "volume", volume)
	config.set_value("settings", "mouse_sensitivity", mouse_sensitivity)
	config.set_value("settings", "brightness", brightness)
	config.set_value("settings", "flashlight_brightness", flashlight_brightness)
	config.set_value("settings", "graphics", graphics)
	config.set_value("settings", "graphics_picked", graphics_picked)
	config.set_value("settings", "voice_chat_mode", voice_chat_mode)
	config.set_value("settings", "mic_sensitivity", mic_sensitivity)
	config.set_value("settings", "noise_gate_threshold", noise_gate_threshold)
	config.set_value("settings", "camera_perspective", camera_perspective)
	config.set_value("settings", "subtitles", subtitles)
	config.set_value("settings", "fullscreen", fullscreen)
	for action in _controls:
		config.set_value("input", action, _controls[action])
	config.save(SAVE_PATH)


func _apply_voice_settings() -> void:
	if VoiceChat:
		VoiceChat.set_push_to_talk(voice_chat_mode == 0)
		VoiceChat.set_mic_sensitivity(mic_sensitivity)
		VoiceChat.set_noise_gate(noise_gate_threshold)


## The key or mouse button currently bound to an action, as display text.
func action_key_text(action: String) -> String:
	var events := InputMap.action_get_events(action)
	if events.is_empty():
		return "Unbound"
	return _event_text(events[0])


## Binds one action to a key or mouse button and remembers it for next time.
func set_action_key(action: String, event: InputEvent) -> void:
	if not InputMap.has_action(action):
		return
	var cleaned := _clean_event(event)
	if cleaned == null:
		return
	InputMap.action_erase_events(action)
	InputMap.action_add_event(action, cleaned)
	_controls[action] = _event_code(cleaned)
	_save()


## Puts every control back to the keys the game ships with.
func reset_controls() -> void:
	_controls.clear()
	InputMap.load_from_project_settings()
	_save()


func _apply_controls() -> void:
	for action in _controls:
		if not InputMap.has_action(action):
			continue
		InputMap.action_erase_events(action)
		var event := _make_event(_controls[action])
		if event != null:
			InputMap.action_add_event(action, event)


func _event_text(event: InputEvent) -> String:
	if event is InputEventKey:
		var key := event as InputEventKey
		var code := key.physical_keycode if key.physical_keycode != 0 else key.keycode
		return OS.get_keycode_string(code)
	if event is InputEventMouseButton:
		var names := ["", "Left click", "Right click", "Middle click"]
		if event.button_index <= 3:
			return names[event.button_index]
		return "Mouse %d" % event.button_index
	return "?"


func _clean_event(event: InputEvent) -> InputEvent:
	var code := _event_code(event)
	if code == 0:
		return null
	return _make_event(code)


func _event_code(event: InputEvent) -> int:
	if event is InputEventKey:
		var key := event as InputEventKey
		var code := key.physical_keycode if key.physical_keycode != 0 else key.keycode
		return int(code)
	if event is InputEventMouseButton:
		return -int(event.button_index)
	return 0


func _make_event(code: int) -> InputEvent:
	if code == 0:
		return null
	if code < 0:
		var mouse := InputEventMouseButton.new()
		mouse.button_index = -code
		return mouse
	var key := InputEventKey.new()
	key.physical_keycode = code
	return key
