extends RigidBody3D
## A grenade (the stick one, or the small round one) that was thrown. It goes off after a few seconds: it hurts monsters AND
## players who are near with nothing in between, and everything in the station hears it.

@export var fuse := 3.0
@export var damage := 130.0
## Monsters this close get hurt (the closer, the more).
@export var radius := 6.5
## Players this close get hurt.
@export var player_radius := 4.5
@export var noise := 60.0

## Which one: "grenade" or "frag".
var id := "grenade"

const SMOKE_TIME := 3.5

var _went_off := false


func _ready() -> void:
	freeze = not multiplayer.is_server()
	add_child(Items.make_mesh(id))
	if multiplayer.is_server():
		angular_velocity = Vector3(randf_range(-9, 9), randf_range(-3, 3), randf_range(-9, 9))


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server() or _went_off:
		return
	fuse -= delta
	if fuse <= 0.0:
		_server_go_off()


func _server_go_off() -> void:
	_went_off = true
	var at := global_position + Vector3.UP * 0.25
	for monster: Node3D in get_tree().get_nodes_in_group("monsters"):
		var far := monster.global_position.distance_to(global_position)
		if far <= radius and monster is Monster and _is_open(at, monster.global_position + Vector3.UP * 0.9, monster):
			monster.take_damage(damage * lerpf(1.0, 0.35, far / radius))
			if monster is WardEnemy:
				monster.server_knock_back(at)
	for player: Player in get_tree().get_nodes_in_group("players"):
		if player.global_position.distance_to(global_position) <= player_radius \
				and _is_open(at, player.global_position + Vector3.UP * 0.9, player):
			player.downed.server_hit()
	get_tree().call_group("monsters", "hear_noise", global_position, noise)
	_bang.rpc(global_position)
	get_tree().create_timer(SMOKE_TIME + 1.0).timeout.connect(queue_free)


## Nothing solid between the grenade and them?
func _is_open(from: Vector3, to: Vector3, them: CollisionObject3D) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(from, to, 1, [get_rid(), them.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


## Everybody sees and hears it.
@rpc("authority", "call_local", "reliable")
func _bang(at: Vector3) -> void:
	freeze = true
	for child in get_children():
		if child is Node3D and not child is CollisionShape3D:
			child.visible = false
	var sound := AudioStreamPlayer3D.new()
	sound.stream = load("res://assets/audio/grenade_boom.wav")
	sound.volume_db = 8.0
	sound.unit_size = 22.0
	sound.max_distance = 160.0
	_put(sound, at)
	sound.play()

	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.62, 0.28)
	light.light_energy = 14.0
	light.omni_range = 17.0
	light.shadow_enabled = true
	_put(light, at + Vector3.UP * 0.6)
	create_tween().tween_property(light, "light_energy", 0.0, 0.45).set_ease(Tween.EASE_OUT)

	var burst := _puff(1, 0.12, 0.0, Color(1.0, 0.74, 0.45), 4.2, true)  # the first white flash
	_put(burst, at + Vector3.UP * 0.5)
	_put(_puff(22, 0.42, 6.5, Color(1.0, 0.21, 0.03, 0.55), 1.5, true), at + Vector3.UP * 0.4)  # fire
	_put(_puff(24, SMOKE_TIME, 3.4, Color(0.2, 0.185, 0.17, 0.42), 1.7, false), at + Vector3.UP * 0.7)  # smoke
	var bits := _puff(60, 0.9, 13.0, Color(1.0, 0.5, 0.15), 0.07, true)  # sparks
	bits.gravity = Vector3(0, -9.8, 0)
	_put(bits, at + Vector3.UP * 0.2)


func _put(node: Node3D, at: Vector3) -> void:
	node.top_level = true
	node.position = at  # (before it starts, or the first smoke comes out in the wrong place)
	add_child(node)


func _puff(count: int, seconds: float, speed: float, color: Color, size: float, glows: bool) -> CPUParticles3D:
	var puff := CPUParticles3D.new()
	puff.one_shot = true
	puff.explosiveness = 0.95
	puff.amount = count
	puff.lifetime = seconds
	puff.direction = Vector3.UP
	puff.spread = 85.0
	puff.initial_velocity_min = speed * 0.3
	puff.initial_velocity_max = speed
	puff.damping_min = 1.5
	puff.damping_max = 3.0
	puff.gravity = Vector3(0, 0.3, 0)
	puff.angle_max = 360.0
	puff.scale_amount_min = 0.6
	puff.scale_amount_max = 1.3
	var fade := Gradient.new()
	fade.set_color(0, color)
	fade.set_color(1, Color(color, 0.0))
	puff.color_ramp = fade
	var look := StandardMaterial3D.new()
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if glows else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	look.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if glows else BaseMaterial3D.BLEND_MODE_MIX
	look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	look.vertex_color_use_as_albedo = true
	if glows:
		look.albedo_color = Color(1.7, 1.7, 1.7)
	look.render_priority = 1 if glows else 0  # the fire shines through the smoke
	look.albedo_texture = load("res://assets/textures/smoke_puff.png")
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	quad.material = look
	puff.mesh = quad
	puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	puff.emitting = true
	return puff
