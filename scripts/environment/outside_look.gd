class_name OutsideLook
extends Node
## The night outside: cold, gray and misty, so the old hospital comes out of the fog as you get closer. Indoors and underground the level keeps its own darker air; walking through the front
## door slides from one to the other.

const FOG := {"volumetric_fog_density": 0.024, "volumetric_fog_length": 55.0, "volumetric_fog_albedo": Color(0.72, 0.75, 0.76),
	"volumetric_fog_ambient_inject": 0.06, "volumetric_fog_sky_affect": 0.8,
	"ambient_light_color": Color(0.20, 0.23, 0.26), "ambient_light_energy": 0.46}
## (Low graphics have no fog you can shine a light through: this simple kind stands in.)
const SIMPLE_FOG := Color(0.125, 0.167, 0.198)
const SIMPLE_THICK := 0.028

var _env: Environment
var _inside := {}
var _mix := -1.0  # 0 inside, 1 outside


func _ready() -> void:
	var world := get_node_or_null("../WorldEnvironment") as WorldEnvironment
	if world == null:
		set_process(false)
		return
	_env = world.environment
	for what: String in FOG:
		_inside[what] = _env.get(what)
	_env.fog_light_energy = 1.0
	_env.fog_sky_affect = 0.85


## The station, the infirmary, the stair house, and everything below ground.
static func is_outside(at: Vector3) -> bool:
	if at.y < -0.6:
		return false
	if at.y > 3.6:
		return true
	return not ((absf(at.x) < 10.2 and at.z > -16.2 and at.z < 0.2) or (at.x > -18.3 and at.x < -9.8 and at.z > -12.3 and at.z < -1.7)
			or (at.x > 7.7 and at.x < 10.3 and at.z > -22.7 and at.z < -15.8))


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var goal := 1.0 if is_outside(camera.global_position) else 0.0
	var next := goal if _mix < 0.0 or absf(camera.global_position.y - _last_y) > 3.0 else move_toward(_mix, goal, delta * 0.9)
	_last_y = camera.global_position.y
	_env.fog_enabled = next > 0.01 and not _env.volumetric_fog_enabled
	_env.fog_light_color = SIMPLE_FOG  # (here, because the settings put their own back)
	_env.fog_density = SIMPLE_THICK * next
	if is_equal_approx(next, _mix):
		return
	_mix = next
	for what: String in FOG:
		_env.set(what, lerp(_inside[what], FOG[what], _mix))


var _last_y := 0.0
