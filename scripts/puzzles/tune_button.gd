extends Interactable
## The - or + button on a radio.

@export var direction := 1

const REPEAT_AFTER := 0.4  # hold E this long and it keeps turning
const REPEAT_EVERY := 0.13

var _held := 0.0


## On the computer of the player holding E.
func _process(delta: float) -> void:
	var me := Player.find(get_tree(), multiplayer.get_unique_id()) if multiplayer.has_multiplayer_peer() else null
	if me == null or not Input.is_action_pressed("interact") or GameState.menu_open \
			or me.get_node("Head/Camera3D/InteractRay").current_target != self:
		_held = 0.0
		return
	_held += delta
	if _held > REPEAT_AFTER and not owner.is_active:
		_held -= REPEAT_EVERY
		interact(me)


func get_prompt(_by: Player) -> String:
	return "[E] Tune %s   (hold to keep turning)" % ("up (+)" if direction > 0 else "down (-)")


func _on_interact(_by: Player) -> void:
	owner.server_tune(direction)
