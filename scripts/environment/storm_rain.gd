class_name StormRain
extends Node3D
## A heavy storm around a car: long streaks that blow back when it drives, and
## splashes bursting on the road. Made after the Blender rain (rain.blend): its color,
## see-through look and thickness, and its splash shape when that file is there.

const STREAK := preload("res://assets/shaders/rain_streak.gdshader")
const SPLASH_MODEL := "res://assets/models/rain/splash.glb"
## How fast drops fall (meters a second).
const FALL := 15.0

var _near: GPUParticles3D
var _far: GPUParticles3D
var _splashes: GPUParticles3D
var _wind := -1.0


func _ready() -> void:
	_near = _streaks(2600, Vector3(7, 0.5, 9), Vector2(0.006, 0.42))
	_far = _streaks(3400, Vector3(16, 0.5, 20), Vector2(0.012, 0.75))
	_far.position.z = -12.0
	_splashes = _make_splashes()
	set_wind(0.0)


## No rain in here (the inside of the car).
static func keep_dry(parent: Node3D, size: Vector3, at: Vector3) -> void:
	var box := GPUParticlesCollisionBox3D.new()
	box.size = size
	box.position = at
	parent.add_child(box)


func set_raining(on: bool) -> void:
	for part: GPUParticles3D in [_near, _far, _splashes]:
		part.emitting = on
		part.visible = on


## speed: how fast the car drives (m/s). The rain and splashes stream back past it.
func set_wind(speed: float) -> void:
	if absf(speed - _wind) < 0.4:
		return
	_wind = speed
	for part: GPUParticles3D in [_near, _far]:
		var move := part.process_material as ParticleProcessMaterial
		var way := Vector3(-0.7, -FALL, speed)
		move.direction = way.normalized()
		move.initial_velocity_min = way.length() * 0.93
		move.initial_velocity_max = way.length() * 1.08
		# Start further ahead, so they reach the car on their way down.
		part.position.y = 8.0
		part.position.z = (0.0 if part == _near else -12.0) - speed * 0.45
	var splash := _splashes.process_material as ParticleProcessMaterial
	splash.direction = Vector3(0, 0, 1)
	splash.initial_velocity_min = speed
	splash.initial_velocity_max = speed


func _streaks(amount: int, room: Vector3, size: Vector2) -> GPUParticles3D:
	var rain := GPUParticles3D.new()
	rain.amount = amount
	rain.lifetime = 0.75
	rain.preprocess = 0.75
	rain.randomness = 0.6
	rain.visibility_aabb = AABB(Vector3(-24, -12, -34), Vector3(48, 24, 68))
	rain.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	rain.collision_base_size = 0.05
	var move := ParticleProcessMaterial.new()
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	move.emission_box_extents = Vector3(room.x, 2.0, room.z)
	move.spread = 1.2
	move.gravity = Vector3.ZERO
	move.scale_min = 0.6
	move.scale_max = 1.3
	move.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	rain.process_material = move
	var drop := QuadMesh.new()
	drop.size = size
	var look := ShaderMaterial.new()
	look.shader = STREAK
	drop.material = look
	rain.draw_pass_1 = drop
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain)
	return rain


## Drops bursting on the road, each for a moment, sliding back with the road.
func _make_splashes() -> GPUParticles3D:
	var many := GPUParticles3D.new()
	many.amount = 1500
	many.lifetime = 0.22
	many.visibility_aabb = AABB(Vector3(-14, -1, -32), Vector3(28, 3, 48))
	many.position = Vector3(0.9, 0.02, -9)
	var move := ParticleProcessMaterial.new()
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	move.emission_box_extents = Vector3(5.5, 0.0, 15)
	move.gravity = Vector3.ZERO
	move.spread = 0.0
	move.angle_max = 360.0
	move.scale_min = 0.012
	move.scale_max = 0.045
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.2))
	grow.add_point(Vector2(0.45, 1.0))
	grow.add_point(Vector2(1, 0.7))
	var sizes := CurveTexture.new()
	sizes.curve = grow
	move.scale_curve = sizes
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(1, 1, 1, 0.9), Color(1, 1, 1, 0)])
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	move.color_ramp = ramp
	many.process_material = move
	var look := StandardMaterial3D.new()
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.vertex_color_use_as_albedo = true
	look.albedo_color = Color(0.761, 0.8, 0.788, 0.28)
	look.roughness = 0.1
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	many.draw_pass_1 = _splash_shape()
	many.material_override = look
	many.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(many)
	return many


func _splash_shape() -> Mesh:
	if ResourceLoader.exists(SPLASH_MODEL):
		var model := (load(SPLASH_MODEL) as PackedScene).instantiate()
		var found := model.find_children("*", "MeshInstance3D", true, false)
		if model is MeshInstance3D:
			found.append(model)
		var shape: Mesh = (found[0] as MeshInstance3D).mesh if not found.is_empty() else null
		model.free()
		if shape:
			return shape
	var ring := CylinderMesh.new()  # a little open crown
	ring.top_radius = 0.45
	ring.bottom_radius = 0.25
	ring.height = 0.2
	ring.cap_top = false
	ring.cap_bottom = false
	ring.radial_segments = 9
	return ring
