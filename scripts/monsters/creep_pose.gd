@tool
class_name CreepPose
extends SkeletonModifier3D
## Turns the Creep's head on top of whatever animation is playing. The model file
## is never changed. Every number is in degrees; 0 = as the animation has it.
##
## Try it: open scenes/monsters/creep_poser.tscn, click "CreepPoser" and move
## the sliders in the Inspector.

@export_range(-90, 90) var head_tilt := 0.0   ## Ear to shoulder.
@export_range(-90, 90) var head_turn := 0.0   ## Look left / right.
@export_range(-60, 60) var head_nod := 0.0    ## Look down / up.
## The node that says which way is forward (+Z) and up: the CreepRig.
var facing: Node3D


func _process_modification() -> void:
	var skeleton := get_skeleton()
	if skeleton == null or facing == null:
		return
	_bend(skeleton, "Head", Vector3.UP, head_turn)
	_bend(skeleton, "Head", Vector3.RIGHT, -head_nod)
	_bend(skeleton, "Head", Vector3.BACK, head_tilt)


func _bend(skeleton: Skeleton3D, bone_name: String, axis: Vector3, degrees: float) -> void:
	var bone := skeleton.find_bone(bone_name)
	if bone < 0:
		bone = skeleton.find_bone(bone_name.replace(".", "_"))
	if bone < 0 or is_zero_approx(degrees):
		return
	var way := (skeleton.global_basis.inverse() * (facing.global_basis * axis)).normalized()
	var pose := skeleton.get_bone_global_pose(bone)
	pose.basis = Basis(way, deg_to_rad(degrees)) * pose.basis
	skeleton.set_bone_global_pose(bone, pose)
