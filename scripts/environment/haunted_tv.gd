extends Node3D
## The director's desk ("Old Study Table Setup" by Maiesha Rahman). The dead TV on
## top switches itself on the first time someone comes close: snow, a hiss, and for
## a moment something tall is standing in it. Then it's off again. Later on it may
## do it again. Every computer does this by itself; it's only for looks.

const SNOW := preload("res://assets/shaders/tv_static.gdshader")
const HISS := preload("res://assets/audio/radio_static.wav")
const NEAR := 3.6

var _screen := ShaderMaterial.new()
var _glow: OmniLight3D
var _hiss: AudioStreamPlayer3D
var _wait := 0.0
var _time := -1.0


func _ready() -> void:
	_screen.shader = SNOW
	var tv := find_child("tv", true, false) as MeshInstance3D
	if tv == null:
		return
	for i in tv.mesh.get_surface_count():
		var material := tv.mesh.surface_get_material(i)
		if material and material.resource_name == "study_tv_screen":
			tv.set_surface_override_material(i, _screen)
	var middle := tv.global_transform * tv.get_aabb().get_center()
	_glow = OmniLight3D.new()
	_glow.light_color = Color(0.7, 0.82, 1.0)
	_glow.omni_range = 3.5
	_glow.light_energy = 0.0
	add_child(_glow)
	_glow.global_position = middle + global_basis.x.normalized() * 0.65
	_hiss = AudioStreamPlayer3D.new()
	_hiss.stream = HISS
	_hiss.unit_size = 3.0
	_hiss.volume_db = -8.0
	add_child(_hiss)
	_hiss.global_position = middle


func _process(delta: float) -> void:
	if _hiss == null:
		return
	if _time < 0.0:
		_wait -= delta
		if _wait > 0.0:
			return
		_wait = 0.25
		for player: Node3D in get_tree().get_nodes_in_group("players"):
			if player.global_position.distance_to(global_position) < NEAR:
				_time = 0.0
				_hiss.play()
				return
		return
	_time += delta
	show_moment(_time)
	if _time > 6.0:
		_time = -1.0
		_wait = randf_range(50.0, 110.0)
		_hiss.stop()


## 0 - 6 seconds: on, snow, the shape, off.
func show_moment(t: float) -> void:
	var on := 1.0 if t < 6.0 else 0.0
	if t < 0.5:
		on = 1.0 if int(t * 14.0) % 3 != 1 else 0.1  # stutters to life
	_screen.set_shader_parameter("on", on)
	_screen.set_shader_parameter("shape", smoothstep(2.2, 2.9, t) * (1.0 - smoothstep(4.6, 4.7, t)))
	_glow.light_energy = on * (0.55 + 0.25 * sin(t * 37.0) * sin(t * 23.0))
