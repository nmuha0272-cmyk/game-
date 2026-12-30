extends Node3D
## Owen Pratt, 27, the trucker from the missing poster. The Creep crouches over him and eats
## until somebody comes too close (chase_trigger.gd); you can hear it from down the tunnel.
## The body is put together here from the old sculpted Guard, in Owen's clothes. It lies on
## its back along X, head toward -X, the open belly at this node's place.

const PARTS := "res://assets/models/guard_%s.obj"
const CLOTHES := preload("res://assets/shaders/bloody_clothes.gdshader")
const GRIME := preload("res://assets/textures/grime_noise.png")
const WET := preload("res://assets/audio/neck_crack.wav")
## The belly is this high up on the standing body.
const BELLY := 1.12

@export var monster: Monster

var _eating: AudioStreamPlayer3D
var _rig: CreepRig
var _wait := 1.0
var _clock := 0.0
var _torch: SpotLight3D
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 27
	_body()
	_gore()
	_flashlight()
	_lamp()
	_eating = AudioStreamPlayer3D.new()
	_eating.unit_size = 7.0
	_eating.max_distance = 46.0
	_eating.volume_db = 3.0
	_eating.position.y = 0.4
	add_child(_eating)


func is_eaten_now() -> bool:
	return monster != null and is_instance_valid(monster) and monster.state == Monster.State.DORMANT


func _process(delta: float) -> void:
	# The dying flashlight.
	_clock += delta
	var t := _clock
	_torch.light_energy = 3.4 * (1.0 if sin(t * 1.3) + sin(t * 17.0) * 0.25 > -0.92 else 0.25)
	if _rig == null and monster != null:
		var found := monster.find_children("*", "CreepRig", true, false)
		if not found.is_empty():
			_rig = found[0]
	var now := is_eaten_now()
	if _rig:
		_rig.eating = now
	if not now:
		if _eating.playing:
			_eating.stop()  # it heard you
		return
	_wait -= delta
	if _wait <= 0.0:
		_eating.stream = SoundPack.pick(["eating_1", "eating_2", "rip_2", "wet_2", "wet_3"], WET)
		_eating.pitch_scale = _rng.randf_range(0.82, 1.0)
		_eating.play()
		_wait = _eating.stream.get_length() / _eating.pitch_scale + _rng.randf_range(0.1, 0.9)


func _look(color: Color, flannel := false, reach := 0.55) -> ShaderMaterial:
	var look := ShaderMaterial.new()
	look.shader = CLOTHES
	look.set_shader_parameter("color", color)
	look.set_shader_parameter("stripe", Color(0.018, 0.016, 0.018))
	look.set_shader_parameter("flannel", flannel)
	look.set_shader_parameter("grime", GRIME)
	look.set_shader_parameter("reach", reach)
	look.set_shader_parameter("wound", global_position + Vector3(0, 0.25, 0))
	return look


func _body() -> void:
	var shirt := _look(Color(0.34, 0.045, 0.035), true)
	var skin := _look(Color(0.42, 0.37, 0.33), false, 0.62)
	var jeans := _look(Color(0.07, 0.095, 0.15))
	var dark := _look(Color(0.035, 0.03, 0.026))
	var looks := {"top": shirt, "sleeve": shirt, "under": _look(Color(0.4, 0.4, 0.38)), "skin": skin, "scar": skin, "pants": jeans}
	# Standing up becomes lying on the back: up -> -X, front (-Z) -> up.
	var lying := Node3D.new()
	lying.transform = Transform3D(Basis(Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, -1, 0)), Vector3(BELLY, 0.155, 0))
	add_child(lying)
	_part(lying, "body", Vector3.ZERO, Vector3.ZERO, looks, dark)
	_part(lying, "arm_l", Vector3(-0.23, 1.488, 0.03), Vector3(6, 0, -118), looks, dark)
	_part(lying, "arm_r", Vector3(0.23, 1.488, 0.03), Vector3(4, 0, 74), looks, dark)
	_part(lying, "leg_l", Vector3(-0.109, 0.982, 0.0), Vector3(-3, 0, -17), looks, dark)
	# The other leg isn't on him anymore.
	var leg := Node3D.new()
	leg.transform = Transform3D(Basis(Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, -1, 0)).rotated(Vector3.UP, 2.2), Vector3(2.35, 0.13, 1.5))
	add_child(leg)
	var own := looks.duplicate()
	own.pants = _look(Color(0.07, 0.095, 0.15))
	(own.pants as ShaderMaterial).set_shader_parameter("wound", leg.global_position)
	(own.pants as ShaderMaterial).set_shader_parameter("reach", 0.3)
	_part(leg, "leg_r", Vector3.ZERO, Vector3.ZERO, own, dark)


func _part(parent: Node3D, which: String, joint: Vector3, turn: Vector3, looks: Dictionary, rest: Material) -> void:
	var path := PARTS % which
	if not ResourceLoader.exists(path):
		return
	var node := MeshInstance3D.new()
	node.mesh = load(path)
	node.position = joint
	node.rotation_degrees = turn
	for i in node.mesh.get_surface_count():
		var old := node.mesh.surface_get_material(i)
		node.set_surface_override_material(i, looks.get(old.resource_name if old else "", rest))
	parent.add_child(node)


func _gore() -> void:
	var kit := ShapeKit.new()
	var meat := ShapeKit.paint(Color(0.20, 0.012, 0.010), 0.12)
	var dark := ShapeKit.paint(Color(0.055, 0.004, 0.004), 0.08)
	var gut := ShapeKit.paint(Color(0.30, 0.085, 0.075), 0.15)
	var bone := ShapeKit.paint(Color(0.46, 0.40, 0.31), 0.45)
	for soft: StandardMaterial3D in [meat, gut, dark]:
		soft.clearcoat_enabled = true
		soft.clearcoat_roughness = 0.08
	kit.ball(Vector3(0, 0.25, 0), 0.17, dark, Vector3(1.45, 0.38, 0.85))  # the hole
	for i in 26:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(0.10, 0.22)
		kit.ball(Vector3(cos(a) * r * 1.35, 0.27 + _rng.randf_range(-0.03, 0.05), sin(a) * r * 0.8), _rng.randf_range(0.02, 0.055), meat, Vector3(_rng.randf_range(0.7, 1.5), 0.6, _rng.randf_range(0.7, 1.4)))
	for side: float in [-1.0, 1.0]:  # ribs, bent open
		for i in 5:
			var x := -0.17 - i * 0.062
			var last := Vector3(x, 0.20, side * 0.13)
			for q in range(1, 7):
				var k := q / 6.0
				var next := Vector3(x + 0.02 * k, 0.20 + sin(k * 1.9) * 0.20, side * (0.13 + 0.05 * k - 0.10 * k * k * float(i > 1)))
				kit.bar(last, next, 0.011 - 0.004 * k, bone if q > 2 else meat, 7)
				last = next
	for g in 3:  # what he has pulled out so far
		var p := Vector3(_rng.randf_range(-0.08, 0.1), 0.29, _rng.randf_range(-0.05, 0.05))
		var way := Vector3(_rng.randf_range(-0.3, 0.6), 0, 1.0 if g != 1 else -1.0)
		for q in 30:
			way = way.rotated(Vector3.UP, _rng.randf_range(-0.75, 0.75))
			var out := Vector2(p.x, p.z).length()
			var next := p + way.normalized() * 0.045
			next.y = lerpf(p.y, 0.035 if out > 0.24 else 0.30, 0.22)
			kit.bar(p, next, 0.021, gut, 8)
			kit.ball(next, 0.0225, gut)
			p = next
	kit.at(2.35, 0.13, 1.5)  # the end of the leg
	kit.ball(Vector3(0, 0, 0), 0.085, meat, Vector3(1, 0.9, 1))
	kit.bar(Vector3.ZERO, Vector3(-0.09, 0.03, 0.07), 0.02, bone)
	kit.at(0, 0, 0)
	for i in 34:  # drips to where the leg went
		var k := i / 33.0
		kit.ball(Vector3(0.5 + 1.85 * k + _rng.randf_range(-0.14, 0.14), 0.004, 0.3 + 1.2 * k + _rng.randf_range(-0.14, 0.14)), _rng.randf_range(0.008, 0.045), dark, Vector3(_rng.randf_range(0.8, 1.8), 0.08, _rng.randf_range(0.7, 1.4)))
	_pool(Vector3(-0.1, 0.008, 0.1), 3.0, 0.13)
	_pool(Vector3(2.35, 0.009, 1.5), 1.1, 0.57)
	_pool(Vector3(-0.75, 0.010, 0.85), 1.3, 0.81)
	# his cap
	var red := ShapeKit.paint(Color(0.20, 0.03, 0.025), 0.95)
	kit.at(-0.95, 0.0, 0.75, 35)
	kit.ball(Vector3(0, 0.0, 0), 0.10, red, Vector3(0.92, 1.05, 1.1))
	kit.ball(Vector3(0, 0.106, 0), 0.009, red)
	kit.tube(Vector3(0, 0.014, 0.105), 0.082, 0.008, ShapeKit.paint(Color(0.03, 0.03, 0.035), 0.9), Vector3(0.10, 0, 0), -1.0, 24)
	kit.finish(self)


func _pool(at: Vector3, wide: float, shift: float) -> void:
	var pool := MeshInstance3D.new()
	pool.mesh = PlaneMesh.new()
	(pool.mesh as PlaneMesh).size = Vector2(wide, wide)
	var look := ShaderMaterial.new()
	look.shader = preload("res://assets/shaders/blood_pool.gdshader")
	look.set_shader_parameter("grime", GRIME)
	look.set_shader_parameter("size", wide)
	look.set_shader_parameter("shift", shift)
	pool.material_override = look
	pool.position = at
	add_child(pool)


## It rolled away and still shines at him.
func _flashlight() -> void:
	var kit := ShapeKit.new()
	var from := Vector3(-0.75, 0.05, 2.1)
	var to := Vector3(0.05, 0.42, -0.3)
	var way := (to - from) * Vector3(1, 0, 1)
	kit.bar(from - way.normalized() * 0.2, from, 0.022, ShapeKit.paint(Color(0.05, 0.05, 0.05), 0.4, 0.6), 12)
	kit.bar(from, from + way.normalized() * 0.05, 0.034, ShapeKit.paint(Color(0.05, 0.05, 0.05), 0.4, 0.6), 14)
	kit.bar(from + way.normalized() * 0.05, from + way.normalized() * 0.053, 0.03, ShapeKit.paint(Color(1.0, 0.85, 0.6), 0.3, 0.0, 6.0), 14)
	kit.finish(self)
	_torch = SpotLight3D.new()
	_torch.light_color = Color(1.0, 0.83, 0.58)
	_torch.spot_range = 9.0
	_torch.spot_angle = 27.0
	_torch.shadow_enabled = true
	_torch.light_volumetric_fog_energy = 1.6
	add_child(_torch)
	_torch.look_at_from_position(global_transform * (from + way.normalized() * 0.07 + Vector3(0, 0.02, 0)), global_transform * to)


## The emergency lamp on the back wall, so you see the shape of him before you see him.
func _lamp() -> void:
	var kit := ShapeKit.new()
	kit.box(Vector3(1.3, 2.75, -5.30), Vector3(0.24, 0.16, 0.10), ShapeKit.paint(Color(0.06, 0.06, 0.06), 0.6, 0.5))
	kit.ball(Vector3(1.3, 2.75, -5.24), 0.07, ShapeKit.paint(Color(1.0, 0.10, 0.05), 0.4, 0.0, 5.0))
	kit.finish(self)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(0.95, 0.16, 0.08)
	lamp.light_energy = 2.0
	lamp.omni_range = 8.0
	lamp.position = Vector3(1.3, 2.6, -4.4)
	add_child(lamp)
