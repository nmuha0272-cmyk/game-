class_name EnemyModel
extends Node3D
## What a ward enemy looks like, and how it moves.
##
## YOUR OWN MODELS: put them in assets/models/enemies/ as enemy_1.glb, enemy_2.glb and so on
## (.fbx works too). Each enemy that gets up picks one of them. The size is set by itself. If the
## model has animations, they're found by their names: something with "walk" or "run", "idle",
## "attack" (or punch, swipe, bite), "hit" and "death" (or dying). What's missing is done by code.
## With no models there, it's the old Long Man, smaller and bent over.

const FOLDER := "res://assets/models/enemies/enemy_%d.%s"
const STAND_IN := preload("res://assets/models/light/long_man.glb")
const RIG := preload("res://scripts/monsters/long_man_rig.gd")
const TALL := 1.9
const WORDS := {
	"walk": ["walk", "run", "crawl", "move"], "idle": ["idle", "stand", "breath"],
	"attack": ["attack", "punch", "swipe", "slash", "bite", "hit_player", "claw"],
	"hurt": ["hurt", "gethit", "get_hit", "hit", "damage", "react"], "die": ["death", "die", "dying", "dead", "fall"]}
const WALK_PACE := 2.5  ## m/s the feet of most walk animations move at

var _looks: Array[Node3D] = []
var _clips: Array[Dictionary] = []
var _now := 0
var _rig: LongManRig
var _step := 0.0
var _clock := 0.0
var _raise := 0.0
var _slash := 0.0
var _flinch := 0.0
var _down := false
var _playing := ""
var _busy := 0.0
var _tween: Tween
var _pool: MeshInstance3D


func _ready() -> void:
	for i in range(1, 10):
		for kind: String in ["glb", "gltf", "fbx"]:
			if ResourceLoader.exists(FOLDER % [i, kind]):
				_add((load(FOLDER % [i, kind]) as PackedScene).instantiate())
				break
	if _looks.is_empty():
		_add_stand_in()
	_pool = MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.62
	disc.bottom_radius = 0.62
	disc.height = 0.004
	disc.radial_segments = 20
	_pool.mesh = disc
	_pool.material_override = ShapeKit.paint(Color(0.07, 0.003, 0.003), 0.18)
	_pool.position.y = 0.006
	_pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pool.top_level = true
	_pool.hide()
	add_child(_pool)
	_pick(0)


func _add_stand_in() -> void:
	var model := STAND_IN.instantiate() as Node3D
	model.set_script(RIG)
	_rig = model as LongManRig
	model.scale = Vector3.ONE * 2.05
	model.rotation.y = PI
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.extra_cull_margin = 2.0
	var turned := Node3D.new()
	turned.add_child(model)
	add_child(turned)
	_looks.append(turned)
	_clips.append({})


func _add(model: Node3D) -> void:
	var holder := Node3D.new()
	holder.add_child(model)
	add_child(holder)
	var box := AABB()
	var first := true
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.extra_cull_margin = 2.0
		var at := Transform3D.IDENTITY
		var node: Node = mesh
		while node != holder:
			if node is Node3D:
				at = (node as Node3D).transform * at
			node = node.get_parent()
		var part := at * mesh.get_aabb()
		box = part if first else box.merge(part)
		first = false
	if box.size.y > 0.001:
		var size := TALL / box.size.y
		model.scale *= size
		model.position = Vector3(-box.get_center().x, -box.position.y, -box.get_center().z) * size
	holder.rotation.y = PI  # (models face +Z, monsters walk to -Z)
	_looks.append(holder)
	var clips := {}
	var found := model.find_children("*", "AnimationPlayer", true, false)
	if not found.is_empty():
		var player := found[0] as AnimationPlayer
		clips["player"] = player
		for what: String in WORDS:
			clips[what] = _find_clip(player, WORDS[what])
		for what: String in ["walk", "idle"]:
			if clips[what] != "":
				player.get_animation(clips[what]).loop_mode = Animation.LOOP_LINEAR
	_clips.append(clips)


func _find_clip(player: AnimationPlayer, words: Array) -> String:
	for word: String in words:
		for clip in player.get_animation_list():
			if clip.to_lower().contains(word):
				return clip
	return ""


func _pick(which: int) -> void:
	_now = which % _looks.size()
	for i in _looks.size():
		_looks[i].visible = i == _now


func _play(what: String, pace := 1.0) -> float:
	var player := _clips[_now].get("player") as AnimationPlayer
	if player == null or _clips[_now].get(what, "") == "":
		return 0.0
	var clip: String = _clips[_now][what]
	player.speed_scale = pace
	if _playing != what or what not in ["walk", "idle"]:
		player.stop(true)
		player.play(clip, 0.15)
	_playing = what
	return player.get_animation(clip).length / maxf(pace, 0.01)


func _fresh() -> Tween:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	return _tween


## It gets up off the floor.
func rise(dice: int) -> void:
	_pick(dice)
	_down = false
	_raise = 0.0
	_slash = 0.0
	_busy = 0.0
	_playing = ""
	_pool.hide()
	rotation.x = -1.35
	position = Vector3(0, 0.1, 0.5)
	var tween := _fresh()
	tween.tween_property(self, "rotation:x", -1.1, 0.35)
	tween.tween_property(self, "rotation:x", 0.0, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(self, "position", Vector3.ZERO, 0.8)


func swing(seconds: float) -> void:
	var long := _play("attack")
	if long > 0.0:
		_busy = minf(long, seconds + 0.6)
		return
	var tween := _fresh()
	rotation.x = 0.0
	position = Vector3.ZERO
	_slash = 0.0
	tween.tween_property(self, "_raise", 1.0, seconds * 0.85).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "_slash", 1.0, 0.13)
	tween.parallel().tween_property(self, "position:z", -0.35, 0.13)
	tween.tween_property(self, "_raise", 0.0, 0.5)
	tween.parallel().tween_property(self, "position:z", 0.0, 0.5)


func hurt() -> void:
	_flinch = 1.0
	_splash()
	_raise = 0.0
	if _tween:
		_tween.kill()
	rotation.x = 0.0
	position = Vector3.ZERO
	_busy = minf(_play("hurt"), 0.45)


func die() -> void:
	_down = true
	_splash()
	_pool.global_position = global_position + Vector3.UP * 0.02
	_pool.scale = Vector3(0.1, 1, 0.1)
	_pool.show()
	var tween := _fresh()
	tween.tween_property(_pool, "scale", Vector3.ONE, 3.0).set_ease(Tween.EASE_OUT)
	if _play("die") <= 0.0:
		_raise = 0.0
		tween.parallel().tween_property(self, "rotation:x", 1.5, 0.75).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(self, "position", Vector3(0, 0.16, 0.7), 0.75)


func sink() -> void:
	_down = true
	_fresh().tween_property(self, "position:y", -2.4, 1.5).set_ease(Tween.EASE_IN)


## A burst of blood where it got hit.
func _splash() -> void:
	var drops := CPUParticles3D.new()
	drops.one_shot = true
	drops.explosiveness = 0.95
	drops.amount = 60
	drops.lifetime = 0.6
	drops.direction = Vector3(0, 0.5, -1)
	drops.spread = 50.0
	drops.initial_velocity_min = 1.5
	drops.initial_velocity_max = 4.0
	var drop := SphereMesh.new()
	drop.radius = 0.009
	drop.height = 0.018
	drop.radial_segments = 6
	drop.rings = 3
	drop.material = ShapeKit.paint(Color(0.2, 0.006, 0.006), 0.2)
	drops.mesh = drop
	drops.position = Vector3(0, 1.3, -0.1)
	get_parent().add_child(drops)
	drops.emitting = true
	get_tree().create_timer(1.2).timeout.connect(drops.queue_free)


func move(delta: float, speed: float, _state: int) -> void:
	_clock += delta
	_busy -= delta
	_flinch = move_toward(_flinch, 0.0, delta * 3.0)
	if _down:
		if _rig:
			_rig.set_pose(0.0, 0.0, 0.0, 30.0, 0.0)
		return
	if _rig and _now == 0:
		_step += speed * delta * 2.6
		if _raise > 0.02:
			_rig.set_grab_pose(_raise, _slash, 18.0 + sin(_clock * 9.0) * 6.0, _clock)
		else:
			var limp := 0.75 + 0.25 * sin(_step)
			_rig.set_pose(_step, clampf(speed / 3.0, 0.0, 1.0) * limp, 0.20, 24.0 + sin(_clock * 2.1) * 9.0 + _flinch * 40.0,
					sin(_clock * 1.7), 12.0, sin(_clock * 0.8) * 20.0, _clock)
		if not (_tween and _tween.is_running()):
			rotation.z = sin(_step) * 0.06
			rotation.x = -_flinch * 0.35
	elif _busy <= 0.0:
		if speed > 0.4:
			if _play("walk", clampf(speed / WALK_PACE, 0.6, 2.4)) <= 0.0:
				# No animations at all: a stiff, rocking walk.
				_step += speed * delta * 2.6
				rotation.z = sin(_step) * 0.09
		else:
			_play("idle")
