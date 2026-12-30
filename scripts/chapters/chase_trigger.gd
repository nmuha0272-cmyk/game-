extends "res://scripts/chapters/stinger_trigger.gd"
## Wakes a sleeping monster and sends it after whoever walked in.
## With a cutscene: everyone watches it rise and stare first, then it charges.

@export var monster: Monster
@export var cutscene: Cutscene
## The cutscene shows it busy this long (eating) before it notices anybody.
@export var rise_after := 0.0
## Optional: the monster jumps to this spot first (somewhere behind the
## players) and gets a moment to roar before it runs at them.
@export var burst_point: Marker3D
@export var burst_roar := 1.2


func _triggered(by: Player) -> void:
	if burst_point:
		monster.global_position = burst_point.global_position
		monster.velocity = Vector3.ZERO
		monster.wake(by, burst_roar)
	elif cutscene and not cutscene._played:
		cutscene.server_play()
		var waited := 0.0
		while waited < rise_after and cutscene.playing:  # (skipped: it notices you right away)
			await get_tree().process_frame
			waited += get_process_delta_time()
		if is_instance_valid(monster):
			monster.wake(by, maxf(cutscene.total_time() - waited, 0.8) + 0.4)
	else:
		monster.wake(by)
