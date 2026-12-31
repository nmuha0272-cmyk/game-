@tool
class_name CreepRig
extends Node3D
## The Creep (model by andriichykrii): Chapter 1's monster. Plays the model's
## own animations to match what the monster is doing.
##
## The model's files are NOT in the public GitHub repo (see .gitignore). When
## the folder res://assets/models/creep/ is missing, is_available() is false
## and the game shows the old Long Man instead.

signal head_snapped  ## Its head just tipped over while it stares at you.

const FOLDER := "res://assets/models/creep/"
const MODEL := FOLDER + "Creep.fbx"
## The model is 5 units tall; this makes it about 2.35 meters.
const SIZE := 0.47
## How fast (m/s) the feet move in each animation at normal speed.
const WALK_PACE := 2.8
const CRAWL_PACE := 2.6
## The pose it freezes in when you catch it sneaking up on you. Make your own in
## scenes/monsters/creep_poser.tscn, press "Copy this pose", and paste it here.
const FREEZE_POSE := {"head_tilt": 52.0, "head_turn": 0.0, "head_nod": 8.0}

var _player: AnimationPlayer
var _skeleton: Skeleton3D
var _state := -1
var _was_asleep := false
var _waking := 0.0
var eating := false  ## asleep = busy eating somebody (creep_victim.gd)
var _frozen := 0.0  # how long it has stood still while stalking
var pose: CreepPose  # bends it on top of the animations


static func is_available() -> bool:
	return ResourceLoader.exists(MODEL)


func _ready() -> void:
	if not is_available():
		return
	var model := (load(MODEL) as PackedScene).instantiate() as Node3D
	model.scale = Vector3.ONE * SIZE
	add_child(model)
	_player = model.find_children("*", "AnimationPlayer", true, false)[0]
	_skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	pose = CreepPose.new()
	pose.facing = self
	_skeleton.add_child(pose)
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = _skin()
		mesh.extra_cull_margin = 3.0  # it moves far outside its resting shape
	for clip in ["Walk1", "Walk2", "Crouch", "Idle1", "Idle2", "Sniff", "Sleep_loop", "Eating", "Punch"]:
		_player.get_animation(_name_of(clip)).loop_mode = Animation.LOOP_LINEAR
	play("Idle1")


func _skin() -> StandardMaterial3D:
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.92, 0.9, 0.88)
	skin.albedo_texture = load(FOLDER + ("creep_color.webp" if ResourceLoader.exists(FOLDER + "creep_color.webp") else "creep_albedo.webp"))
	skin.normal_enabled = true
	skin.normal_scale = 1.35
	skin.metallic_specular = 0.65
	skin.rim_enabled = true  # a cold wet edge when light comes from behind
	skin.rim = 0.22
	skin.rim_tint = 0.2
	skin.normal_texture = load(FOLDER + ("creep_skin_normal.webp" if ResourceLoader.exists(FOLDER + "creep_skin_normal.webp") else "creep_normal.webp"))
	skin.roughness_texture = load(FOLDER + ("creep_wet.webp" if ResourceLoader.exists(FOLDER + "creep_wet.webp") else "creep_rough.webp"))
	skin.ao_enabled = true
	skin.ao_texture = load(FOLDER + "creep_ao.webp")
	skin.emission_enabled = true  # only where the picture says (he has no eyes, so ours is black)
	skin.emission_texture = load(FOLDER + "creep_eyes.webp")
	skin.emission = Color(1.0, 0.1, 0.04)  # red
	skin.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	skin.emission_energy_multiplier = 3.0
	return skin


func _name_of(clip: String) -> String:
	return "Creep|%s_Action" % clip


func play(clip: String, speed := 1.0, blend := 0.25, from := -1.0) -> void:
	if _player == null:
		return
	if _player.assigned_animation != _name_of(clip):
		_player.play(_name_of(clip), blend)
		if from >= 0.0:
			_player.seek(from)
	_player.speed_scale = speed


## True while it runs around on its hands and feet.
func on_all_fours() -> bool:
	return _state in [Monster.State.CHASE, Monster.State.SEARCH, Monster.State.STALK]


## Every frame: pick the animation for this state and moving speed (m/s).
func show_state(state: int, speed: float, delta: float) -> void:
	if _player == null:
		return
	if state != _state:
		if _state == Monster.State.DORMANT and _was_asleep:
			_waking = 1.5
		_state = state
		_was_asleep = state == Monster.State.DORMANT and not eating
	var moving := speed > 0.3
	# Caught stalking you: frozen on its hands and feet... then its head slowly
	# tips over sideways, still staring.
	var before := _frozen
	_frozen = _frozen + delta if state == Monster.State.STALK and not moving else 0.0
	if before < 0.38 and _frozen >= 0.38:
		head_snapped.emit()
	var amount := smoothstep(0.35, 0.5, _frozen)
	for part: String in FREEZE_POSE:
		pose.set(part, move_toward(pose.get(part), FREEZE_POSE[part] * amount, delta * (900.0 if amount > 0.0 else 200.0)))
	if _waking > 0.0:
		_waking -= delta
		play("Sleep_finish", 1.6, 0.1)
		return
	match state:
		Monster.State.DORMANT:
			if eating:
				_was_asleep = false
				play("Eating", 1.0, 0.6)
			else:
				play("Sleep_loop")
		Monster.State.PATROL, Monster.State.DISTRACTED:
			if moving:
				play("Walk1", clampf(speed / WALK_PACE, 0.4, 2.0))
			else:
				play("Idle1")
		Monster.State.INVESTIGATE:
			if moving:
				play("Walk2", clampf(speed / WALK_PACE, 0.4, 2.2))
			else:
				play("Sniff")
		Monster.State.SEARCH:
			if moving:
				play("Crouch", clampf(speed / CRAWL_PACE, 0.4, 2.0))
			else:
				play("Sniff")
		Monster.State.CHASE:
			play("Crouch", clampf(speed / CRAWL_PACE, 0.8, 3.2), 0.15)
		Monster.State.STALK:
			# On all fours, low and quiet. Looked at: it stops dead, mid-crawl.
			play("Crouch", clampf(speed / CRAWL_PACE, 0.4, 2.0) if moving else 0.0)
		Monster.State.STARE:
			play("Roar", 1.0, 0.2, 1.3)
		Monster.State.BLOCKED:
			play("Punch", 1.3)
		Monster.State.STUNNED:
			play("Damage")


## Where its head is, in this node's space.
func head_position() -> Vector3:
	if _skeleton == null:
		return Vector3(0, 2.3, 0.5)
	var head := _skeleton.get_bone_global_pose(_skeleton.find_bone("Head"))
	return (global_transform.affine_inverse() * _skeleton.global_transform * head).origin
