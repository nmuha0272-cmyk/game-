extends CanvasLayer
## The camera "look" over the 3D view: dark corners, film grain, a little
## color fringing. When you're hurt the edges beat red with your heart, when you're downed they go dark.
## It sits below the HUD and menus, so text stays sharp.

@onready var _material: ShaderMaterial = $Effect.material

var _hurt := 0.0
var _beat := 0.0


func _ready() -> void:
	layer = -1


func _process(delta: float) -> void:
	var me := Player.find(get_tree(), multiplayer.get_unique_id()) if multiplayer.has_multiplayer_peer() else null
	var target := 1.0 if (me and me.is_downed) else 0.0
	if me and me.downed.is_hurt and not me.is_downed:
		# Your heartbeat, at the edges of what you see.
		_beat = fmod(_beat + delta * 1.15, 1.0)
		target = 0.62 + 0.3 * exp(-_beat * 7.0) + 0.2 * exp(-absf(_beat - 0.22) * 18.0)
	_hurt = move_toward(_hurt, target, delta * (4.0 if me and me.downed.is_hurt else 1.5))
	_material.set_shader_parameter("hurt", _hurt)
	# Only during the game (no grain over the menus).
	visible = me != null
