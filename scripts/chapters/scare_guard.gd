class_name SZCutsceneGuard
extends RefCounted
## Is a cutscene playing? (No scares during those.)

static func busy(tree: SceneTree) -> bool:
	for node in tree.root.find_children("*", "Cutscene", true, false):
		if (node as Cutscene).playing:
			return true
	var dialogue := tree.root.find_child("OpeningDialogue", true, false)
	if dialogue != null and dialogue.get("_camera") != null:
		return true
	return false
