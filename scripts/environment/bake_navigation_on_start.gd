extends NavigationRegion3D
## Builds the map of walkable floor that monsters use to find their way,
## when the level starts (host only, since only the host moves monsters).
## Anything in the "navigation_geometry" group counts as floor or walls.
## Doors and movable furniture are left out on purpose: monsters deal with
## those themselves.

## The level's floors need a moment to load. Until they have, the map comes out empty (or only
## has the tops of the crates) and monsters can't walk. So it keeps trying until the map
## reaches the places the monsters want to go.
const TRIES := 90

signal map_ready

var is_ready := false


func _ready() -> void:
	if not multiplayer.is_server():
		_done()
		return
	# It's made on the side and handed over in one go: changing the live one again and again
	# while the level loads leaves the game with an empty map (it did after the team died).
	var made := navigation_mesh.duplicate() as NavigationMesh
	made.clear()
	navigation_mesh = null
	for i in TRIES:
		await get_tree().physics_frame
		await get_tree().process_frame
		if not is_inside_tree():
			return
		var source := NavigationMeshSourceGeometryData3D.new()
		NavigationServer3D.parse_source_geometry_data(made, source, self)
		NavigationServer3D.bake_from_source_geometry_data(made, source)
		if _reaches_everything(made):
			break
	if not _reaches_everything(made):
		push_warning("The monsters' floor map has holes: they may not find their way everywhere.")
	# (No background work: the game sometimes never finished it, and then the monsters had no map at
	# all. project.godot switches it off for the whole game; this is only to be sure.)
	NavigationServer3D.map_set_use_async_iterations(get_world_3d().navigation_map, false)
	NavigationServer3D.region_set_use_async_iterations(get_rid(), false)
	for i in 5:
		navigation_mesh = made
		for k in 10:
			await get_tree().physics_frame
			if not is_inside_tree():
				return
		if _in_use():
			break
		navigation_mesh = null
		await get_tree().physics_frame
	if not _in_use():
		navigation_mesh = made  # (better late than never)
		push_warning("The game did not take the monsters' floor map.")
	_done()


## Did the game really take the map? (Ask it for a spot that is on it.)
func _in_use() -> bool:
	if navigation_mesh == null or navigation_mesh.get_polygon_count() == 0:
		return false
	var spot := to_global(navigation_mesh.get_vertices()[navigation_mesh.get_polygon(0)[0]])
	return NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, spot).distance_to(spot) < 0.5


## Is there floor on the map at every patrol point?
func _reaches_everything(made: NavigationMesh) -> bool:
	var floors: Array[AABB] = []
	var points := made.get_vertices()
	for i in made.get_polygon_count():
		var box := AABB(points[made.get_polygon(i)[0]], Vector3.ZERO)
		for k in made.get_polygon(i):
			box = box.expand(points[k])
		floors.append(box.grow(0.8))
	var found := 0
	for monster in get_tree().get_nodes_in_group("monsters"):
		if not owner.is_ancestor_of(monster) or not monster.patrol_points:
			continue
		for point: Node3D in monster.patrol_points.get_children():
			var at := to_local(point.global_position)
			if not floors.any(func(box: AABB) -> bool: return box.has_point(at)):
				return false
			found += 1
	return found > 0 or floors.size() >= 20  # (no monsters here: any decent map will do)


func _done() -> void:
	is_ready = true
	# Blocks that were only there to keep monsters out of a room (see SafeRoom).
	get_tree().call_group("nav_only", "queue_free")
	map_ready.emit()
