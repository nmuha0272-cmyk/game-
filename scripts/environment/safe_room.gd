class_name SafeRoom
extends Node3D
## A small room where nothing can hurt you: candles, a book to save in and a plant that
## calms you down. Monsters can't see, hear or reach anybody inside. This node sits on the
## floor in the doorway; the room goes to -Z. The look comes from a downloaded model that
## may not be in the public project (see .gitignore); then it's a plain room.

const ROOM := "res://assets/models/room/safe_room.glb"
const DOOR := "res://assets/models/room/safe_door.glb"
const SONG := preload("res://assets/audio/safe_room_song.ogg")
const LEFT := -1.64
const RIGHT := 1.52
const DEEP := -3.25
const HIGH := 2.7
## The middle of the workbench against the back wall (tools/make_chapter1.py puts it there).
const BENCH := Vector3(-0.17, 0.55, -2.97)
## What you bump into: middle, size.
const SOLID: Array = [
	[Vector3(0.98, 0.37, -1.56), Vector3(1.10, 0.74, 1.98)],  # table
	[Vector3(-1.37, 1.03, -0.68), Vector3(0.56, 2.05, 1.33)],  # shelf
	[Vector3(-1.09, 0.55, -1.75), Vector3(1.0, 1.10, 0.90)],  # crates
	[Vector3(-1.27, 0.24, -2.77), Vector3(0.58, 0.48, 0.92)],  # chest
]
## The ends of the wicks.
const CANDLES: Array[Vector3] = [Vector3(-1.140, 1.150, -1.351), Vector3(1.108, 0.895, -2.382), Vector3(1.247, 0.841, -0.921)]

@export var door: Door

var _lights: Array[OmniLight3D] = []
var _flames: Array[MeshInstance3D] = []
var _song := AudioStreamPlayer.new()
var _told := false


func _ready() -> void:
	add_to_group("safe_rooms")
	if ResourceLoader.exists(ROOM):
		add_child((load(ROOM) as PackedScene).instantiate())
	if door and ResourceLoader.exists(DOOR):
		door.get_node("Panel").visible = false
		door.add_child((load(DOOR) as PackedScene).instantiate())
	var body := StaticBody3D.new()
	for solid: Array in SOLID:
		_shape(body, solid[0], solid[1])
	add_child(body)
	_candles()
	_song.stream = SONG
	_song.volume_db = -60.0
	add_child(_song)
	_keep_monsters_out()


static func _shape(body: StaticBody3D, middle: Vector3, size: Vector3) -> void:
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = size
	shape.position = middle
	body.add_child(shape)


## A block fills the room while the monsters' map is made, so no path leads in here.
func _keep_monsters_out() -> void:
	var block := StaticBody3D.new()
	block.collision_layer = 1 << 19
	block.collision_mask = 0
	_shape(block, Vector3((LEFT + RIGHT) / 2.0, 1.35, DEEP / 2.0 + 0.15), Vector3(RIGHT - LEFT + 0.1, HIGH, -DEEP + 0.35))
	block.add_to_group("chapter1_nav")
	block.add_to_group("nav_only")  # (taken away again as soon as the map is made)
	add_child(block)


## Is this player inside?
func holds(who: Node3D) -> bool:
	var at := to_local(who.global_position)
	return at.x > LEFT and at.x < RIGHT and at.z < -0.1 and at.z > DEEP and at.y > -0.5 and at.y < HIGH


static func is_safe(who: Node3D) -> bool:
	for room: SafeRoom in who.get_tree().get_nodes_in_group("safe_rooms"):
		if room.holds(who):
			return true
	return false


func _candles() -> void:
	var fire := StandardMaterial3D.new()
	fire.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fire.albedo_color = Color(1.0, 0.72, 0.32)
	fire.emission_enabled = true
	fire.emission = Color(1.0, 0.55, 0.18)
	fire.emission_energy_multiplier = 3.0
	var drop := SphereMesh.new()
	drop.radius = 0.011
	drop.height = 0.052
	drop.radial_segments = 10
	drop.rings = 6
	drop.material = fire
	for place in CANDLES:
		var flame := MeshInstance3D.new()
		flame.mesh = drop
		flame.position = place + Vector3(0, 0.018, 0)
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(flame)
		_flames.append(flame)
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.68, 0.40)
		light.omni_range = 4.2
		light.shadow_enabled = place == CANDLES[0]
		light.position = place + Vector3(0, 0.16, 0)
		light.distance_fade_enabled = true
		light.distance_fade_begin = 14.0
		add_child(light)
		_lights.append(light)


func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for i in _lights.size():
		var f := 0.85 + 0.09 * sin(t * (7.0 + i) + i * 2.0) + 0.06 * sin(t * (17.3 - i) + i)
		_lights[i].light_energy = 0.62 * f
		_flames[i].scale = Vector3(1.0, 0.75 + 0.4 * f, 1.0)
		_flames[i].rotation.z = 0.12 * sin(t * 2.3 + i * 1.7)
	# Only the person inside hears the song.
	var me: Player = null
	for player: Player in get_tree().get_nodes_in_group("players"):
		if player.is_multiplayer_authority():
			me = player
	var inside := me != null and holds(me)
	if inside and not _song.playing:
		_song.play()
	_song.volume_db = move_toward(_song.volume_db, -11.0 if inside else -60.0, delta * (26.0 if inside else 18.0))
	if not inside and _song.volume_db <= -59.0 and _song.playing:
		_song.stop()
	if inside and not _told:
		_told = true
		get_tree().call_group("player_hud", "show_message", "It's warm in here. The candles hide your smell. You're safe.")
