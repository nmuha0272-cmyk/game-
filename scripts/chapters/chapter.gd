extends Node3D
## Put on the root of a chapter level. Shows the chapter title when it
## starts and sets chapter rules (like when flashlights start draining).

@export var title := "CHAPTER 1\nTHE SURFACE"
## Flashlights don't drain at the start of the chapter...
@export var flashlight_drain_at_start := false
## ...unless the team restarted from this checkpoint (order) or later.
@export var drain_from_checkpoint := 2

@onready var narrative_manager = preload("res://scripts/chapters/chapter1_narrative.gd").new()
const CHAPTER2_STORY := preload("res://scripts/chapters/chapter2_narrative.gd")


func _ready() -> void:
	# Every player gets their own scares (heartbeat, knocks, shapes in the dark).
	var dread := DreadDirector.new()
	dread.name = "DreadDirector"
	add_child(dread)
	# Only the host knows which checkpoint we restarted from, so it decides.
	if not multiplayer.is_server():
		return
	GameState.server_set_flashlight_drain(flashlight_drain_at_start \
			or GameState.checkpoint_order >= drain_from_checkpoint)
	if GameState.checkpoint_order == 0 and not GameState.from_save:
		await get_tree().create_timer(1.5).timeout
		_show_title.rpc()
	
	# Initialize narrative triggers for Chapter 1
	if title.begins_with("CHAPTER 1"):
		add_child(narrative_manager)  # (add_child runs its _ready once)
	elif title.begins_with("CHAPTER 2"):
		add_child(CHAPTER2_STORY.new())


@rpc("authority", "call_local", "reliable")
func _show_title() -> void:
	# Big, in the middle of the screen, for a few seconds.
	var layer := CanvasLayer.new()
	layer.layer = 60
	add_child(layer)
	# Small red "CHAPTER 1", a thin line that grows, and the name in big letters
	# that slowly drift apart: like the start of a film.
	var words := title.split("\n")
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 10)
	box.modulate.a = 0.0
	layer.add_child(box)
	var small := Label.new()
	small.text = words[0]
	small.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	HudStyle.text(small, HudStyle.spaced(HudStyle.HEAD, 9), 22, HudStyle.RED)
	box.add_child(small)
	var line := ColorRect.new()
	line.color = Color(HudStyle.BONE, 0.5)
	line.custom_minimum_size = Vector2(0, 1)
	line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(line)
	var name_font := HudStyle.spaced(HudStyle.TITLE, 8)
	var big := Label.new()
	big.text = words[words.size() - 1]
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	HudStyle.text(big, name_font, 76)
	box.add_child(big)
	var tween := create_tween()
	tween.tween_property(box, "modulate:a", 1.0, 1.4)
	tween.parallel().tween_property(line, "custom_minimum_size:x", 420.0, 2.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(name_font, "spacing_glyph", 16, 5.2)
	tween.tween_property(box, "modulate:a", 0.0, 1.4)
	tween.tween_callback(layer.queue_free)
