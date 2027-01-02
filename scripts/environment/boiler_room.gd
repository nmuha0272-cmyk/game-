extends Node3D
## The boiler room comes alive: fire behind the furnace doors, sparks, steam from leaky valves,
## a heap of coal with a shovel in it, and real dials in the gauge room. Only for looks.

## Where the boilers stand (their fronts look along +X).
const BOILERS: Array[Vector3] = [Vector3(40.4, -9.0, -90.3), Vector3(40.4, -9.0, -94.6)]
const COAL := Vector3(47.75, -9.0, -93.3)
const GAUGES: Array[Vector3] = [Vector3(28.25, -7.2, -88.56), Vector3(29.25, -7.2, -88.56), Vector3(30.25, -7.2, -88.56)]
const FIRE := "shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform sampler2D noise : repeat_enable;
uniform float heat = 1.0;
void fragment() {
	float a = texture(noise, UV * vec2(0.5, 0.35) + vec2(0.03, 0.31) * TIME).r;
	float b = texture(noise, UV * vec2(0.9, 0.6) + vec2(-0.07, 0.52) * TIME).r;
	float f = clamp(a * b * 2.6 + (UV.y - 0.45) * 0.9, 0.0, 1.0);
	vec3 hot = mix(vec3(0.25, 0.015, 0.0), vec3(1.0, 0.22, 0.02), smoothstep(0.1, 0.5, f));
	hot = mix(hot, vec3(1.0, 0.72, 0.28), smoothstep(0.55, 0.95, f));
	ALBEDO = hot * (0.5 + 3.2 * f) * heat;
}"

var _lights: Array[OmniLight3D] = []
var _looks: Array[ShaderMaterial] = []
var _time := 0.0


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 1980
	var clouds := NoiseTexture2D.new()
	clouds.seamless = true
	clouds.width = 128
	clouds.height = 128
	var pattern := FastNoiseLite.new()
	pattern.frequency = 0.03
	clouds.noise = pattern
	for at in BOILERS:
		_fire(at, clouds)
		_steam(at + Vector3(0.24, 2.60, 1.46), Vector3(1.0, 0.25, 0.25), 0.9)
	_steam(Vector3(38.25, -6.6, -96.2), Vector3(0.6, -0.5, 0.5), 0.7)
	_coal(rng)
	_dials()


func _process(delta: float) -> void:
	_time += delta
	for i in _lights.size():
		var t := _time + i * 7.3
		var heat := 0.82 + 0.13 * sin(t * 3.1) * sin(t * 1.7 + 1.0) + 0.09 * sin(t * 11.0) * sin(t * 6.3)
		_lights[i].light_energy = 1.7 * heat
		_looks[i].set_shader_parameter("heat", heat)


func _fire(at: Vector3, clouds: Texture2D) -> void:
	var shader := Shader.new()
	shader.code = FIRE
	var look := ShaderMaterial.new()
	look.shader = shader
	look.set_shader_parameter("noise", clouds)
	# the flames you see through the slots in the door
	var glow := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.50, 0.34)
	glow.mesh = quad
	glow.material_override = look
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glow.transform = Transform3D(Basis(Vector3.UP, PI * 0.5), at + Vector3(1.312, 0.79, 0))
	add_child(glow)
	var light := OmniLight3D.new()
	light.position = at + Vector3(1.75, 0.75, 0)
	light.light_color = Color(1.0, 0.42, 0.12)
	light.omni_range = 5.5
	light.omni_attenuation = 1.3
	light.light_specular = 0.6
	light.light_volumetric_fog_energy = 1.5
	light.distance_fade_enabled = true
	light.distance_fade_begin = 22.0
	light.distance_fade_length = 6.0
	add_child(light)
	_lights.append(light)
	_looks.append(look)
	# a few sparks
	var way := ParticleProcessMaterial.new()
	way.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	way.emission_box_extents = Vector3(0.01, 0.12, 0.22)
	way.direction = Vector3(1, 0.7, 0)
	way.spread = 35.0
	way.initial_velocity_min = 0.25
	way.initial_velocity_max = 0.9
	way.gravity = Vector3(0, 0.25, 0)
	way.turbulence_enabled = true
	way.turbulence_noise_strength = 0.6
	way.scale_min = 0.4
	var dot := QuadMesh.new()
	dot.size = Vector2.ONE * 0.012
	var hot := StandardMaterial3D.new()
	hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hot.albedo_color = Color(4.0, 1.3, 0.25)
	hot.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	dot.material = hot
	_particles(at + Vector3(1.38, 0.8, 0), 9, 1.5, way, dot)


func _steam(at: Vector3, way_: Vector3, strong: float) -> void:
	if Settings.graphics == 0:
		return
	var way := ParticleProcessMaterial.new()
	way.direction = way_.normalized()
	way.spread = 9.0
	way.initial_velocity_min = 1.5 * strong
	way.initial_velocity_max = 2.2 * strong
	way.damping_min = 1.3
	way.damping_max = 1.8
	way.gravity = Vector3(0, 0.45, 0)
	way.angle_min = -180.0
	way.angle_max = 180.0
	way.angular_velocity_min = -25.0
	way.angular_velocity_max = 25.0
	way.scale_min = 0.7
	way.scale_max = 1.2
	var grow := CurveTexture.new()
	grow.curve = Curve.new()
	grow.curve.add_point(Vector2(0, 0.07))
	grow.curve.add_point(Vector2(1, 1))
	way.scale_curve = grow
	var fade := CurveTexture.new()
	fade.curve = Curve.new()
	fade.curve.add_point(Vector2(0, 0.0))
	fade.curve.add_point(Vector2(0.06, 1.0))
	fade.curve.add_point(Vector2(0.4, 0.45))
	fade.curve.add_point(Vector2(1, 0.0))
	way.alpha_curve = fade
	var puff := QuadMesh.new()
	puff.size = Vector2.ONE * 0.9
	var look := StandardMaterial3D.new()
	look.albedo_color = Color(0.75, 0.74, 0.72, 0.20)
	look.albedo_texture = SmallLife._soft_dot()
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.vertex_color_use_as_albedo = true
	look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	look.roughness = 1.0
	look.backlight_enabled = true
	look.backlight = Color(0.5, 0.48, 0.45)
	look.proximity_fade_enabled = true
	look.proximity_fade_distance = 0.4
	puff.material = look
	_particles(at, 34, 1.9, way, puff)


func _particles(at: Vector3, amount: int, life: float, way: ParticleProcessMaterial, shape: Mesh) -> void:
	var node := GPUParticles3D.new()
	node.amount = amount
	node.lifetime = life
	node.preprocess = life
	node.process_material = way
	node.draw_pass_1 = shape
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_aabb = AABB(Vector3.ONE * -2.5, Vector3.ONE * 5.0)
	node.visibility_range_end = 24.0
	add_child(node)


func _coal(rng: RandomNumberGenerator) -> void:
	# one rough lump, used many times
	var lump := SphereMesh.new()
	lump.radial_segments = 7
	lump.rings = 4
	lump.radius = 0.5
	lump.height = 1.0
	var parts := lump.get_mesh_arrays()
	var points: PackedVector3Array = parts[Mesh.ARRAY_VERTEX]
	for i in points.size():
		var p := points[i]
		points[i] = p * (0.85 + 0.35 * sin(p.x * 9.0 + 1.0) * sin(p.y * 7.0 + 2.0) * sin(p.z * 8.0 + 0.5) + 0.12 * sin(p.y * 15.0 + p.x * 6.0))
	parts[Mesh.ARRAY_VERTEX] = points
	var tool := SurfaceTool.new()
	tool.create_from_arrays(parts)
	tool.deindex()
	# hard edges: every little face gets its own direction
	var flat := tool.commit_to_arrays()
	var corners: PackedVector3Array = flat[Mesh.ARRAY_VERTEX]
	var ways := PackedVector3Array()
	for i in range(0, corners.size(), 3):
		var out := (corners[i + 2] - corners[i]).cross(corners[i + 1] - corners[i]).normalized()
		ways.append_array([out, out, out])
	var faces := []
	faces.resize(Mesh.ARRAY_MAX)
	faces[Mesh.ARRAY_VERTEX] = corners
	faces[Mesh.ARRAY_NORMAL] = ways
	var rough := ArrayMesh.new()
	rough.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, faces)
	var coal := ShapeKit.paint(Color(0.022, 0.021, 0.023), 0.5, 0.1)
	var heap := MultiMesh.new()
	heap.transform_format = MultiMesh.TRANSFORM_3D
	heap.mesh = rough
	heap.instance_count = 620
	for i in heap.instance_count:
		var far := i >= 560  # a few that rolled away
		var a := rng.randf_range(PI * 0.5, PI * 1.5)
		var r := sqrt(rng.randf()) if not far else rng.randf_range(1.0, 1.6)
		var size := rng.randf_range(0.07, 0.17) * (0.6 if far else 1.0)
		var high := 0.72 * pow(maxf(0.0, 1.0 - r), 0.85) if not far else 0.0
		var spot := COAL + Vector3(cos(a) * r * 1.05, high * rng.randf_range(0.8, 1.0) + size * 0.3, sin(a) * r * 1.0)
		heap.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)).scaled(Vector3.ONE * size), spot))
	var node := MultiMeshInstance3D.new()
	node.multimesh = heap
	node.material_override = coal
	add_child(node)
	# the shovel, stuck in the heap
	var kit := ShapeKit.new()
	var wood := ShapeKit.surface("wood", 2.0, Color(0.45, 0.36, 0.27), 0.8)
	var iron := ShapeKit.surface("rusty_metal", 2.0, Color(0.42, 0.40, 0.38), 0.6)
	var low := COAL + Vector3(-0.55, 0.42, 0.25)
	var top := low + Vector3(-0.38, 1.02, 0.16)
	kit.bar(low, top, 0.017, wood, 10)
	kit.bar(top + Vector3(0.02, 0, -0.07), top + Vector3(-0.02, 0, 0.07), 0.016, wood, 10)
	kit.bar(low - (top - low).normalized() * 0.1, low + (top - low).normalized() * 0.14, 0.022, iron, 10)
	kit.finish(self)


## Glass dials with numbers' marks and a needle far in the red.
func _dials() -> void:
	var kit := ShapeKit.new()
	var brass := ShapeKit.paint(Color(0.34, 0.23, 0.09), 0.35, 0.9)
	var black := ShapeKit.paint(Color(0.02, 0.02, 0.02), 0.6)
	var red := ShapeKit.paint(Color(0.45, 0.02, 0.01), 0.5)
	for g in GAUGES.size():
		var at := GAUGES[g] - Vector3(0, 0, 0.012)
		kit.ring(at, 0.145, 0.185, brass, Vector3(PI * 0.5, 0, 0))
		for i in 21:
			var a := lerpf(-0.7, PI + 0.7, i / 20.0)
			var d := Vector3(cos(a), sin(a), 0)
			kit.bar(at + d * (0.105 if i % 5 == 0 else 0.118), at + d * 0.135, 0.005 if i % 5 == 0 else 0.003, red if i > 15 else black, 5)
		var n := lerpf(-0.7, PI + 0.7, [0.93, 0.88, 0.97][g])
		var way := Vector3(cos(n), sin(n), 0)
		kit.bar(at - way * 0.03 - Vector3(0, 0, 0.008), at + way * 0.115 - Vector3(0, 0, 0.008), 0.006, red, 6)
		kit.ball(at - Vector3(0, 0, 0.008), 0.012, brass)
		kit.bar(at + Vector3(0, -0.17, 0.02), at + Vector3(0, -0.42, 0.02), 0.014, brass, 10)
	kit.finish(self)
