class_name Casing
extends Node3D
## An empty casing that flew out of a gun. It bounces, rings, lies still, and goes away
## after a while. Only for the looks: every computer has its own.

const STAYS := 40.0
const MOST := 40  # the oldest one goes when there are more than this

var speed := Vector3.ZERO
var big := false
var _spin := Vector3(randf_range(-25, 25), randf_range(-12, 12), randf_range(-25, 25))
var _bounces := 0


func _ready() -> void:
	add_to_group("casings")
	var all := get_tree().get_nodes_in_group("casings")
	if all.size() > MOST:
		all[0].queue_free()
	get_tree().create_timer(STAYS).timeout.connect(queue_free)
	for part: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _physics_process(delta: float) -> void:
	speed.y -= 9.8 * delta
	var next := global_position + speed * delta
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position, next, 1))
	if hit.is_empty():
		global_position = next
		rotation += _spin * delta
		if _bounces == 0 and speed.y < -30.0:
			queue_free()  # (fell out of the world)
		return
	_bounces += 1
	if _bounces == 1:
		_ring()
	var half := 0.012 if big else 0.005
	global_position = hit.position + hit.normal * half
	speed = speed.bounce(hit.normal) * 0.38
	_spin *= 0.5
	if hit.normal.y > 0.7 and (speed.length() < 0.5 or _bounces > 5):
		rotation = Vector3(PI / 2, randf() * TAU, 0)  # it lies on its side
		set_physics_process(false)


func _ring() -> void:
	var sound := AudioStreamPlayer3D.new()
	sound.stream = load("res://assets/audio/gun_casing.wav")
	sound.volume_db = -14.0
	sound.pitch_scale = randf_range(0.5, 0.58) if big else randf_range(0.9, 1.15)
	add_child(sound)
	sound.play()
	sound.finished.connect(sound.queue_free)
