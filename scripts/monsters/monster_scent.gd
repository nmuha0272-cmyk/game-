class_name MonsterScent
extends RefCounted
## The smell players leave behind. The Creep has no eyes worth speaking of: when it loses you it
## puts its face to the floor and follows where you walked. (Only the host uses this.)
##
## Tips for players (this is what the numbers below mean):
## - Running leaves the strongest trail, sneaking hardly any.
## - A trail fades. Get far enough ahead and there is nothing left to follow.
## - The metal of a locker hides your smell: the trail stops before the locker.

const EVERY := 0.4        # seconds between two marks on the floor
const LASTS_RUN := 22.0   # how long a mark can be followed
const LASTS_WALK := 14.0
const LASTS_SNEAK := 4.0

static var _trails := {}  # player id -> Array of {at, until, when}
static var _next := 0.0


## Called every physics frame by any monster that smells; it only does work when it's time.
static func update(tree: SceneTree) -> void:
	var now := _clock()
	if now < _next and _next - now < 2.0:
		return
	_next = now + EVERY
	var here := {}
	for player: Player in tree.get_nodes_in_group("players"):
		var id := player.name.to_int()
		here[id] = true
		var trail: Array = _trails.get(id, [])
		if HidingSpot.is_hidden(player):
			# It can't smell which locker: the last steps before it are gone too.
			trail = trail.filter(func(mark: Dictionary) -> bool: return mark.at.distance_to(player.global_position) > 4.0)
		elif player.is_grounded and (trail.is_empty() or trail[-1].at.distance_to(player.global_position) > 0.8):
			var lasts := LASTS_SNEAK if player.is_crouching else (LASTS_RUN if player.is_sprinting else LASTS_WALK)
			trail.append({"at": player.global_position, "until": now + lasts, "when": now})
		_trails[id] = trail.filter(func(mark: Dictionary) -> bool: return mark.until > now and mark.when <= now)
	for id in _trails.keys():
		if not here.has(id):
			_trails.erase(id)


static func _clock() -> float:
	return Engine.get_physics_frames() / float(Engine.physics_ticks_per_second)


## The next mark to walk to: the freshest one within reach that is newer than `after`.
## Empty if there is nothing to smell here.
static func follow(from: Vector3, after: float, reach := 4.5) -> Dictionary:
	var best := {}
	for trail: Array in _trails.values():
		for mark: Dictionary in trail:
			if mark.when > after and mark.at.distance_to(from) <= reach and (best.is_empty() or mark.when > best.when):
				best = mark
	return best


static func clear() -> void:
	_trails.clear()
