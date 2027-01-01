extends AudioStreamPlayer3D
## Plays a footstep sound whenever the head bob says a foot landed.
## Crouching is quiet, sprinting is loud.

@export var player: Player
@export var head_bob: HeadBob
@export var walk_volume_db := -8.0
@export var sprint_volume_db := 0.0
@export var crouch_volume_db := -20.0


## One real footstep each, cut from a running recording.
const STEPS := ["step_1", "step_2", "step_3", "step_4", "step_5", "step_6", "step_7"]


func _ready() -> void:
	head_bob.stepped.connect(_on_stepped)
	stream = SoundPack.pick(STEPS, stream)


func _on_stepped() -> void:
	if player.is_crouching:
		volume_db = crouch_volume_db
	elif player.is_sprinting:
		volume_db = sprint_volume_db + (Upgrades.QUIET_DB if Upgrades.has("shoes") else 0.0)
	else:
		volume_db = walk_volume_db
	# Some characters (the Guard) are louder.
	volume_db += Characters.get_value(player.character, "footstep_volume_db", 0.0)
	stream = SoundPack.pick(STEPS, stream)  # a different one every step
	# Small random pitch change so steps don't sound identical.
	pitch_scale = randf_range(0.9, 1.1)
	play()
