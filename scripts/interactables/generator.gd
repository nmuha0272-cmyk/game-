extends Repairable
## A broken generator. Once the Engineer repairs it, its lamp turns on,
## the warning light goes from red to green, and it starts humming.

## How far away monsters hear it start.
const START_NOISE := 70.0

@export var lamp: Light3D
@export var indicator_material: StandardMaterial3D

var _restoring := false  # put back after a wipe: no roar then

@onready var _hum: AudioStreamPlayer3D = $Hum


func _ready() -> void:
	if lamp:
		lamp.visible = false


func _on_repaired() -> void:
	if lamp:
		lamp.visible = true
	if indicator_material:
		indicator_material.emission = Color(0.1, 1.0, 0.2)
		indicator_material.albedo_color = Color(0.1, 0.6, 0.15)
	_hum.play()
	if multiplayer.is_server() and not _restoring:
		get_tree().call_group("monsters", "hear_noise", global_position, START_NOISE)
		GameState.server_announce("The generator ROARS. Everything down here heard that. Hide!")


func server_restore() -> void:
	_restoring = true
	super()
	_restoring = false
