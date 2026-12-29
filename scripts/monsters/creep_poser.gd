@tool
extends Node3D
## A place to try out poses for the Creep (right here in the editor, no need to
## play). It never changes the model file.
##
##   1. Click "CreepPoser" in the Scene list.
##   2. In the Inspector: pick an Animation, slide Moment to the part you like,
##      then move the head sliders.
##   3. Press "Copy this pose" and paste it over FREEZE_POSE in
##      scripts/monsters/creep_rig.gd.

@export_enum("Crouch", "Walk1", "Walk2", "Idle1", "Idle2", "Sniff", "Roar", "Bite", "Eating", "Punch", "Damage", "Sleep_loop") var animation := "Crouch":
	set(value):
		animation = value
		_show()
@export_range(0.0, 1.0, 0.005) var moment := 0.1:  ## Start to end of the animation.
	set(value):
		moment = value
		_show()
@export_group("Head")
@export_range(-90, 90) var head_tilt := 52.0:  ## Ear to shoulder.
	set(value):
		head_tilt = value
		_show()
@export_range(-90, 90) var head_turn := 0.0:  ## Left / right.
	set(value):
		head_turn = value
		_show()
@export_range(-60, 60) var head_nod := 8.0:  ## Down / up.
	set(value):
		head_nod = value
		_show()
@export_group("")
@export_tool_button("Copy this pose", "ActionCopy") var copy_button := _copy

var _rig: CreepRig


func _ready() -> void:
	if not CreepRig.is_available():
		push_warning("The Creep's model isn't in assets/models/creep/ (it's private): unzip Private_models_for_Godot.zip into the project.")
		return
	_rig = CreepRig.new()
	add_child(_rig)  # (no owner: it's never saved into the scene)
	_show()


func _show() -> void:
	if _rig == null or _rig._player == null:
		return
	var clip := _rig._name_of(animation)
	if not _rig._player.has_animation(clip):
		return
	_rig._player.play(clip, 0.0)
	_rig._player.speed_scale = 0.0
	_rig._player.seek(moment * _rig._player.current_animation_length, true)
	_rig.pose.head_tilt = head_tilt
	_rig.pose.head_turn = head_turn
	_rig.pose.head_nod = head_nod


func _copy() -> void:
	var line := 'const FREEZE_POSE := {"head_tilt": %.1f, "head_turn": %.1f, "head_nod": %.1f}' % [head_tilt, head_turn, head_nod]
	DisplayServer.clipboard_set(line)
	print("Copied! Paste it over FREEZE_POSE in scripts/monsters/creep_rig.gd:\n", line)
