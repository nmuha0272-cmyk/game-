class_name OutsideLook
extends Node
## The night outside looks like it does in the trailer: thick blue fog with the moon behind the
## station. Indoors and underground the level keeps its own darker air; walking through the front
## door slides from one to the other.

const FOG := {"volumetric_fog_density": 0.042, "volumetric_fog_length": 60.0, "volumetric_fog_albedo": Color(0.55, 0.68, 0.85),
	"volumetric_fog_ambient_inject": 0.12, "volumetric_fog_sky_affect": 0.6,
	"ambient_light_color": Color(0.12, 0.20, 0.34), "ambient_light_energy": 0.40}
## (Low graphics have no fog you can shine a light through: this simple kind stands in.)
const SIMPLE_FOG := Color(0.012, 0.030, 0.072)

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
	_env.fog_light_color = SIMPLE_FOG
	_env.fog_light_energy = 1.0
	_env.fog_density = 0.022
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
	if is_equal_approx(next, _mix):
		return
	_mix = next
	_env.fog_density = 0.022 * _mix
	for what: String in FOG:
		_env.set(what, lerp(_inside[what], FOG[what], _mix))


var _last_y := 0.0
