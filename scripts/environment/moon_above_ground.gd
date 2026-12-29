extends DirectionalLight3D
## The moon only shines outside and in the station. Its light used to leak
## through the ground into the tunnels, so it fades out as you go down the
## stairs. (Each computer does this for its own camera.)

## Full moon above this height (meters)...
@export var fade_from := -0.5
## ...and none at all below this one.
@export var fade_to := -3.0

var _full := 0.0


func _ready() -> void:
	_full = light_energy


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var above := clampf(inverse_lerp(fade_to, fade_from, camera.global_position.y), 0.0, 1.0)
	light_energy = _full * above
	visible = above > 0.0
