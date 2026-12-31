extends SceneTree
## Exports Chapter 1 for the Unity version (unity/Deepwell/).
## Run from the project folder with Godot 4.7:
##     godot --headless -s tools/export_for_unity.gd
##
## Writes two files into unity/Deepwell/Assets/Resources/Levels/:
## - chapter1_level.glb   all the level's static geometry: the carved rock and
##   rooms (CSG, baked), walls, props, light fixtures, the forest. Meshes that
##   players should bump into are named "COL_..." so Unity gives them colliders.
## - chapter1.json        everything else Unity builds itself: lights, doors,
##   signs, spawn points, extra box colliders, the moon, fog and ambient light,
##   items, lore notes, checkpoints, story triggers and the Long Man's patrol.
##
## With the private packs in place (hospital, desks, computer room..., see .gitignore)
## the files are called chapter1_full.json and chapter1_full_level.glb instead: Unity
## prefers those, and git ignores them. Afterwards make the .glb smaller:
##     python3 tools/shrink_glb.py in.glb out.glb 1024
##
## Godot and glTF are right-handed; Unity is left-handed. Unity's glTF importer
## (glTFast) flips X, so this file does the same for the JSON data:
## position (x, y, z) -> (-x, y, z), rotation quaternion (x, y, z, w) -> (x, -y, -z, w).

const LEVEL := "res://scenes/chapters/chapter_1/chapter_1.tscn"
const OUT_DIR := "res://unity/Deepwell/Assets/Resources/Levels/"
const DOOR_SCENE := "res://scenes/interactables/door.tscn"
## Groups of nodes that aren't static level geometry (players, items, triggers...).
const SKIP_BRANCHES := ["Players", "Items", "ItemSpawnPoints", "Monsters", "Triggers",
	"Checkpoints", "Cutscenes", "Sound", "SpawnPoints", "Navigation", "OpeningDialogue", "SmallLife"]
const PRIVATE_SIGN := "res://assets/models/hospital/Papers_Scattered_Floor.glb"  # there: a private export
const STAINS_DIR := "res://unity/Deepwell/Assets/Resources/Textures/"

var data := {"lights": [], "doors": [], "labels": [], "spawns": [], "colliders": [],
	"items": [], "lore": [], "lore_book": [], "checkpoints": [], "triggers": [], "monster": {},
	"cutscenes": [], "dialogue": [], "team_car": {}, "puzzles": [], "lockers": [],
	"stains": [], "moon": {}, "environment": {}, "ward": {}, "outside": {}, "drips": [], "rats": [], "dust": []}
var _export_root: Node3D
var _mesh_count := 0
var _level: Node
## Puzzle pieces: node -> index in data.puzzles.
var _pz_index := {}
## While walking a puzzle mover (a gate, a shutter...), its index (-1 = none).
var _mover := -1
## While walking something a downloaded asset can replace in Unity (a desk, a
## computer, the team's car): "DESK_12" etc. Its meshes are named "SLOT_DESK_12_...".
var _slot_tag := ""
## Things Unity moves itself: "CHAIR_" (Ward Zero's wheelchair), "LAMP_12_" (hangs from light 12).
var _moving_tag := ""
var _ward_lamps := {}  # light -> how broken it is
var _slot_count := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	var level: Node3D = load(LEVEL).instantiate()
	level.set_script(null)  # don't run the chapter's game logic
	var team_car := level.get_node_or_null("Exterior/TeamCar")
	if team_car:
		team_car.set_script(null)  # the box car: the real model is private (.gitignore)
	root.add_child(level)
	for i in 6:
		await process_frame  # let the CSG shapes build their meshes
	# The computer room, awake.
	var computers := level.get_node_or_null("Underground/ComputerRoom")
	if computers:
		computers.set_process(false)
		computers.visible = true
		computers.show_moment(30.0)
	var ward := level.get_node_or_null("Underground/WardZero") as Node3D
	if ward:
		ward.set_process(false)
		data.ward = {"p": pos(ward.global_position), "r": rot(ward.global_basis)}
		for lamp: Array in ward.get("_lamps"):
			(lamp[0] as Light3D).light_energy = lamp[2]
			_ward_lamps[lamp[0]] = [0.0, 0.25, 0.8, 0.2][lamp[3]]
	var life := level.get_node_or_null("SmallLife")
	if life:
		life.set_process(false)
		for drip: Dictionary in life.get("_drips"):
			data.drips.append({"top": pos(drip.top), "ground": pos(drip.ground), "gap": drip.gap})
		for way: Array in life.RATS:
			data.rats.append({"a": pos(way[0]), "b": pos(way[1])})

	_export_root = Node3D.new()
	_export_root.name = "Chapter1Level"
	root.add_child(_export_root)
	_level = level
	_collect_puzzles(level)
	_walk(level, level)
	_add_lore_book()
	# The team's talk when they arrive (scripts/chapters/opening_dialogue.gd).
	var talk: Array = load("res://scripts/chapters/opening_dialogue.gd").get_script_constant_map().get("DIALOGUE", [])
	for line in talk:
		data.dialogue.append({"who": str(line["character"]), "text": str(line["text"]),
			"trunk": bool(line.get("trunk", false)), "pistols": bool(line.get("pistols", false)),
			"photo": bool(line.get("photo", false))})

	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var called := "chapter1_full" if ResourceLoader.exists(PRIVATE_SIGN) else "chapter1"
	var err := doc.append_from_scene(_export_root, state)
	if err == OK:
		err = doc.write_to_filesystem(state, ProjectSettings.globalize_path(OUT_DIR + called + "_level.glb"))
	var file := FileAccess.open(OUT_DIR + called + ".json", FileAccess.WRITE)
	file.store_string(JSON.stringify(data, " "))
	file.close()
	print("unity export: glb %s, %d meshes, %d lights, %d doors, %d labels, %d spawns, %d colliders" % [
		"ok" if err == OK else "FAILED (%d)" % err, _mesh_count, data.lights.size(), data.doors.size(),
		data.labels.size(), data.spawns.size(), data.colliders.size()])
	print("unity export: %s, %d stains, %d drips, %d rats, ward %s" % [called, data.stains.size(), data.drips.size(), data.rats.size(), not data.ward.is_empty()])
	print("unity export: %d puzzle pieces, %d lockers" % [data.puzzles.size(), data.lockers.size()])
	print("unity export: %d items, %d lore, %d checkpoints, %d triggers, monster %s (%d patrol points)" % [
		data.items.size(), data.lore.size(), data.checkpoints.size(), data.triggers.size(),
		"yes" if data.monster.has("p") else "no", data.monster.get("patrol", []).size()])
	quit()


# ---------------------------------------------------------------- conversions

func pos(p: Vector3) -> Array:
	return [snappedf(-p.x, 0.001), snappedf(p.y, 0.001), snappedf(p.z, 0.001)]


func rot(b: Basis) -> Array:
	var q := b.orthonormalized().get_rotation_quaternion()
	return [snappedf(q.x, 0.0001), snappedf(-q.y, 0.0001), snappedf(-q.z, 0.0001), snappedf(q.w, 0.0001)]


func color(c: Color) -> Array:
	return [snappedf(c.r, 0.001), snappedf(c.g, 0.001), snappedf(c.b, 0.001), snappedf(c.a, 0.001)]


# ---------------------------------------------------------------- walking the level

func _walk(node: Node, level: Node) -> void:
	for child in node.get_children():
		_walk_child(child, node, level)


func _walk_child(child: Node, node: Node, level: Node) -> void:
	if node == level and child.name in SKIP_BRANCHES:
		if child.name == "SpawnPoints":
			for s in child.get_children():
				if s is Node3D:
					data.spawns.append({"p": pos(s.global_position), "r": rot(s.global_basis)})
		elif child.name == "ItemSpawnPoints":
			for s in child.get_children():
				if s.get("item_id") != null:
					_add_item(s)
		elif child.name == "Checkpoints":
			for c in child.get_children():
				if c is Area3D:
					_add_checkpoint(c)
		elif child.name == "Triggers":
			for t in child.get_children():
				if t is Area3D and t.get("message") != null and str(t.get("message")) != "":
					data.triggers.append(_box_of(t).merged({"message": str(t.get("message")),
						"chase": t.get("monster") != null}))
		elif child.name == "Monsters":
			_add_monster(child)
			var victim := child.get_node_or_null("Victim")
			if victim:
				_walk(victim, level)  # the missing trucker, and his lamp
		elif child.name == "Cutscenes":
			for c in child.get_children():
				if c.get("shots") is Array:
					_add_cutscene(c)
		return
	# Interactive things (doors, puzzles, lore, items) are scenes of their own.
	# Doors become data; the rest come in later phases.
	if child.scene_file_path.ends_with(".glb"):
		_walk(child, level)  # just decoration: part of the level model
		return
	if child.scene_file_path != "":
		if child.get("entry") is LoreEntry:
			_add_lore(child)
		elif child.scene_file_path.ends_with("hiding_locker.tscn"):
			# A locker to hide in (Unity builds it; its door faces +Z).
			data.lockers.append({"p": pos(child.global_position), "r": rot(child.global_basis)})
		elif child.scene_file_path == DOOR_SCENE:
			var lock := child.get_node_or_null("Lock")
			var lock_kind := ""
			if lock:
				lock_kind = "jammed" if int(lock.get("kind")) == 1 else "keycard_" + str(lock.get("keycard_color"))
			data.doors.append({"name": str(child.name), "p": pos(child.global_position),
				"r": rot(child.global_basis), "puzzle": bool(child.get("puzzle_controlled")),
				"locked": lock != null, "lock": lock_kind, "id": _pz_index.get(child, -1)})
		return
	# The team's car: Unity animates its trunk lid and the pistols itself.
	if child.name == "TeamCar":
		data.team_car = {"p": pos(child.global_position), "r": rot(child.global_basis)}
	if child.name == "TrunkLid" or str(child.name).begins_with("TrunkPistol"):
		return
	if child.get_parent().name == "WardZero" and child == child.get_parent().get("_chair"):
		_moving_tag = "CHAIR_"
		_walk(child, level)
		_moving_tag = ""
		return
	# Puzzle movers (the fence gate, shutters, flood water...): Unity moves
	# everything inside them when their puzzle is solved.
	if child is AnimatableBody3D and _pz_index.has(child):
		var outer := _mover
		_mover = _pz_index[child]
		_walk(child, level)
		_mover = outer
		return
	# Desks, computers and the team's car: Unity can swap in a downloaded model.
	var tag := _slot_tag_for(str(child.name))
	if tag != "" and _slot_tag == "":
		_slot_count += 1
		_slot_tag = "%s_%d" % [tag, _slot_count]
		_walk_child(child, node, level)
		_slot_tag = ""
		return
	if child is CSGShape3D:
		# (Hidden building pieces, like Exterior/NewBuildingDraft, aren't in the game.)
		if child.is_root_shape() and child.is_visible_in_tree():
			_add_csg(child)
		return  # its children are part of the same baked mesh
	if child is MultiMeshInstance3D:
		_add_multimesh(child)
	elif child is MeshInstance3D and child.mesh and child.is_inside_tree() and child.is_visible_in_tree():
		_add_mesh(child.mesh, child.global_transform, _materials_of(child), str(child.name), false)
	elif child is OmniLight3D or child is SpotLight3D:
		if child.light_energy < 0.02 or not child.is_visible_in_tree():
			return
		_add_light(child)
		if child.has_node("Cable"):  # it swings (scripts/environment/small_life.gd)
			data.lights[-1]["swings"] = true
			_moving_tag = "LAMP_%d_" % (data.lights.size() - 1)
			_walk(child, level)
			_moving_tag = ""
			return
	elif child is Label3D and child.is_visible_in_tree():
		_add_label(child)
	elif child is Decal and child.is_visible_in_tree():
		# Blood, rust and grime. The picture shines along the decal's -Y.
		data.stains.append({"tex": _stain_picture(child.texture_albedo),
			"p": pos(child.global_position), "r": rot(child.global_basis),
			"size": [child.size.x, child.size.z], "color": color(child.modulate)})
	elif child is DirectionalLight3D:
		data.moon = {"r": rot(child.global_basis), "color": color(child.light_color), "energy": child.light_energy}
	elif child is WorldEnvironment and child.environment:
		var env: Environment = child.environment
		data.environment = {"ambient": color(env.ambient_light_color), "ambient_energy": env.ambient_light_energy,
			"fog": env.volumetric_fog_enabled or env.fog_enabled, "fog_density": env.volumetric_fog_density,
			"fog_color": color(env.volumetric_fog_albedo)}
		# How the night looks outside, in front of the station (scripts/environment/outside_look.gd).
		data.outside = {"ambient": color(OutsideLook.FOG.ambient_light_color), "ambient_energy": OutsideLook.FOG.ambient_light_energy,
			"fog": true, "fog_density": OutsideLook.FOG.volumetric_fog_density, "fog_color": color(Color(0.17, 0.21, 0.25))}
	elif child is CollisionShape3D and child.shape and child.get_parent() is StaticBody3D:
		_add_collider(child)
	_walk(child, level)


## Copies a stain's picture for Unity (which can't read .webp). Ones we may not share go in their own folder.
func _stain_picture(picture: Texture2D) -> String:
	var called := str(picture.resource_path.get_file().get_basename())
	if picture.resource_path.contains("_dl/"):
		var to := STAINS_DIR + "StainsPrivate/" + called + ".png"
		if not FileAccess.file_exists(to):
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(to.get_base_dir()))
			var image := picture.get_image()
			if image.is_compressed():
				image.decompress()
			var big := maxi(image.get_width(), image.get_height())
			if big > 1024:
				image.resize(image.get_width() * 1024 / big, image.get_height() * 1024 / big, Image.INTERPOLATE_LANCZOS)
			image.save_png(ProjectSettings.globalize_path(to))
	return called


func _materials_of(mi: MeshInstance3D) -> Array:
	var mats := []
	for s in mi.mesh.get_surface_count():
		var m: Material = mi.material_override
		if m == null:
			m = mi.get_surface_override_material(s)
		if m == null:
			m = mi.mesh.surface_get_material(s)
		mats.append(m)
	return mats


func _add_mesh(mesh: Mesh, xform: Transform3D, mats: Array, label: String, solid: bool) -> void:
	var fixed := _plain_materials(mesh, xform, mats)
	mesh = fixed[0]
	mats = fixed[1]
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.transform = xform
	_mesh_count += 1
	mi.name = ("COL_" if solid else "") + _moving_tag + ("MOVER_%d_" % _mover if _mover >= 0 else "") \
		+ ("SLOT_%s_" % _slot_tag if _slot_tag != "" else "") + "%s_%d" % [label.validate_node_name(), _mesh_count]
	for s in min(mats.size(), mesh.get_surface_count()):
		if mats[s]:
			mi.set_surface_override_material(s, mats[s])
	_export_root.add_child(mi)


func _add_csg(csg: CSGShape3D) -> void:
	var mesh: ArrayMesh = csg.bake_static_mesh()
	if mesh == null or mesh.get_surface_count() == 0:
		return
	_add_mesh(mesh, csg.global_transform, [], str(csg.name), csg.use_collision)


## The forest: one mesh per tree part, with every tree merged in.
func _add_multimesh(mmi: MultiMeshInstance3D) -> void:
	var mm := mmi.multimesh
	if mm == null or mm.mesh == null:
		return
	for s in mm.mesh.get_surface_count():
		var st := SurfaceTool.new()
		for i in mm.instance_count:
			st.append_from(mm.mesh, s, mm.get_instance_transform(i))
		var merged := st.commit()
		var mat: Material = mmi.material_override if mmi.material_override else mm.mesh.surface_get_material(s)
		_add_mesh(merged, mmi.global_transform, [mat], str(mmi.name), false)


func _add_light(light: Light3D) -> void:
	var entry := {"p": pos(light.global_position), "r": rot(light.global_basis),
		"color": color(light.light_color), "energy": light.light_energy,
		"shadow": light.shadow_enabled, "spot": light is SpotLight3D,
		"flicker": float(light.get("brokenness")) if light.get("brokenness") != null else float(_ward_lamps.get(light, -1.0)),
		"pulse": light.get_script() != null and str(light.get_script().resource_path).ends_with("pulsing_light.gd"),
		# lights inside a puzzle's light group start dark until the puzzle is solved
		"starts_off": light.get_parent() != null and light.get_parent().get_parent() != null \
			and light.get_parent().get_parent().name == "Puzzles",
		"group": _pz_index.get(light.get_parent(), -1)}
	if light is OmniLight3D:
		entry["range"] = light.omni_range
	else:
		entry["range"] = light.spot_range
		entry["angle"] = light.spot_angle
	data.lights.append(entry)


func _add_label(label: Label3D) -> void:
	var entry := {"p": pos(label.global_position), "r": rot(label.global_basis),
		"text": label.text, "size": label.pixel_size * label.font_size,
		"color": color(label.modulate), "billboard": label.billboard != BaseMaterial3D.BILLBOARD_DISABLED,
		"source": -1, "hidden_until": -1, "digit": -1,
		"lit": label.shaded}
	# A code display (scripts/puzzles/code_display.gd): shows a keypad's code,
	# a breaker pattern or a radio frequency, once `hidden_until` is solved.
	if _kind(label) == "code_display":
		var source = label.get("source")
		var hidden = label.get("hidden_until")
		entry["source"] = _pz_index.get(source, -1) if source else -1
		entry["hidden_until"] = _pz_index.get(hidden, -1) if hidden else -1
		entry["template"] = str(label.get("template"))
		entry["hidden_text"] = str(label.get("hidden_text"))
		entry["digit"] = int(label.get("digit"))
	data.labels.append(entry)


func _add_collider(cs: CollisionShape3D) -> void:
	var shape := cs.shape
	var entry := {"p": pos(cs.global_position), "r": rot(cs.global_basis), "mover": _mover}
	if shape is BoxShape3D:
		entry["box"] = [shape.size.x, shape.size.y, shape.size.z]
	elif shape is CylinderShape3D:
		entry["cylinder"] = [shape.radius, shape.height]
	elif shape is CapsuleShape3D:
		entry["cylinder"] = [shape.radius, shape.height]
	else:
		return
	data.colliders.append(entry)


# ---------------------------------------------------------------- gameplay data

func _add_item(point: Node3D) -> void:
	var id := str(point.get("item_id"))
	var info: Dictionary = Items.INFO.get(id, {})
	var c: Color = info.get("color", Color(0.8, 0.8, 0.8))
	data.items.append({"id": id, "name": str(info.get("name", id.capitalize())),
		"hint": str(info.get("hint", "")), "color": color(c), "p": pos(point.global_position),
		"lore": str(point.get("lore_id"))})


func _add_lore(node: Node3D) -> void:
	var entry: LoreEntry = node.get("entry")
	data.lore.append({"id": entry.id, "title": entry.title, "text": entry.text,
		"kind": str(node.scene_file_path.get_file().get_basename()),
		"p": pos(node.global_position), "r": rot(node.global_basis)})


func _add_checkpoint(area: Area3D) -> void:
	var cp := _box_of(area)
	cp["order"] = int(area.get("order"))
	cp["name"] = str(area.name)
	var spawns := []
	for s in area.get_children():
		if s is Marker3D:
			spawns.append({"p": pos(s.global_position)})
	cp["spawns"] = spawns
	data.checkpoints.append(cp)


## An Area3D's first box shape, as a position, rotation and size.
func _box_of(area: Area3D) -> Dictionary:
	for cs in area.get_children():
		if cs is CollisionShape3D and cs.shape is BoxShape3D:
			var size: Vector3 = cs.shape.size
			return {"p": pos(cs.global_position), "r": rot(cs.global_basis), "size": [size.x, size.y, size.z]}
	return {"p": pos(area.global_position), "r": rot(area.global_basis), "size": [2, 2, 2]}


func _add_monster(monsters: Node) -> void:
	var patrol := []
	var points := monsters.get_node_or_null("PatrolPoints")
	if points:
		for p in points.get_children():
			if p is Node3D:
				patrol.append({"p": pos(p.global_position)})
	var long_man := monsters.get_node_or_null("LongMan") as Node3D
	if long_man == null:
		return
	data.monster = {"p": pos(long_man.global_position), "r": rot(long_man.global_basis), "patrol": patrol,
		"patrol_speed": long_man.get("patrol_speed"), "investigate_speed": long_man.get("investigate_speed"),
		"chase_speed": long_man.get("chase_speed"), "catch_distance": long_man.get("catch_distance"),
		"catch_cooldown": long_man.get("catch_cooldown")}


## Every lore entry in res://lore/, so reel tapes can play theirs.
func _add_lore_book() -> void:
	for file in DirAccess.get_files_at("res://lore/"):
		if file.ends_with(".tres"):
			var entry := load("res://lore/" + file) as LoreEntry
			if entry:
				data.lore_book.append({"id": entry.id, "title": entry.title, "text": entry.text})


# ---------------------------------------------------------------- materials Unity can read

## glTF can't carry Godot's own shaders (the terrain and painted walls), so
## those surfaces come out with no settings, which Unity shows as shiny
## silver metal. Here they're rebuilt as plain textured materials: each
## triangle gets the texture the shader would pick (ground, floor, wall,
## ceiling) and UVs from its world position, so nothing stretches.
var _plain_cache := {}


func _plain_materials(mesh: Mesh, xform: Transform3D, mats: Array) -> Array:
	var needs := false
	for s in mesh.get_surface_count():
		var m := _material_of(mesh, s, mats)
		if m == null or m is ShaderMaterial:
			needs = true
	if not needs or not (mesh is ArrayMesh or mesh is PrimitiveMesh):
		return [mesh, mats]
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var m := _material_of(mesh, s, mats)
		var arrays := mesh.surface_get_arrays(s)
		for extra in range(Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM3 + 1):
			arrays[extra] = null
		var kind := Mesh.PRIMITIVE_TRIANGLES if mesh is PrimitiveMesh else (mesh as ArrayMesh).surface_get_primitive_type(s)
		var shader := str(m.shader.resource_path.get_file().get_basename()) if m is ShaderMaterial else ""
		if m is ShaderMaterial and kind == Mesh.PRIMITIVE_TRIANGLES:
			match shader:
				"hospital_wall", "hospital_floor", "hospital_ceiling":
					_tiled_surface(out, arrays, xform, m, shader)
				"brick":
					m.set_shader_parameter("albedo_tex", _brick_picture())
					m.set_shader_parameter("upper_color", Color(0.62, 0.62, 0.62))
					_split_shader_surface(out, arrays, xform, m)
				"bloody_clothes":
					_bloody_surface(out, arrays, xform, m)
				"terrain", "painted_wall", "old_concrete", "bark":
					_split_shader_surface(out, arrays, xform, m)
				_:
					out.add_surface_from_arrays(kind, arrays)
					out.surface_set_material(out.get_surface_count() - 1, _stand_in(m, shader))
		else:
			out.add_surface_from_arrays(kind, arrays)
			out.surface_set_material(out.get_surface_count() - 1, m if m else _plain("plain_grey", null, null, null, Color(0.5, 0.5, 0.5)))
	return [out, []]


## Something close, for shaders glTF can't carry.
func _stand_in(m: ShaderMaterial, shader: String) -> StandardMaterial3D:
	if _plain_cache.has(shader):
		return _plain_cache[shader]
	var look := _plain(shader, null, null, null, Color(0.02, 0.02, 0.022))
	match shader:
		"blood_drag", "blood_pool":
			look.albedo_color = Color(0.30, 0.02, 0.015)
			look.albedo_texture = _drawn(128, 128, func(x: float, y: float) -> Color:
				var wide := Vector2(x - 0.5, y - 0.5) * 2.0
				var edge := (absf(wide.x) if shader == "blood_drag" else wide.length()) + 0.16 * sin(y * 19.0) * sin(x * 13.0 + y * 7.0) + 0.06 * sin(y * 61.0)
				return Color(1, 1, 1, smoothstep(0.86, 0.68, edge) * (0.9 if shader == "blood_pool" else 0.6 + 0.35 * sin(x * 40.0 + 2.0 * sin(y * 9.0)))))
			look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			look.roughness = 0.2
		"rain_puddle":
			look.albedo_color = Color(0.012, 0.013, 0.014)
			look.albedo_texture = _drawn(128, 128, func(x: float, y: float) -> Color:
				var way := Vector2(x - 0.5, y - 0.5) * 2.0
				return Color(1, 1, 1, 0.9 * smoothstep(0.88, 0.70, way.length() + 0.12 * sin(way.angle() * 3.0) + 0.06 * sin(way.angle() * 7.0 + 1.0))))
			look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			look.roughness = 0.05
		"computer_lights":
			var luck := RandomNumberGenerator.new()
			luck.seed = 77
			var picks := []
			for i in 128:
				picks.append([Color(1.0, 0.10, 0.04), Color(1.0, 0.10, 0.04), Color(1.0, 0.55, 0.12), Color.BLACK, Color.BLACK][luck.randi() % 5])
			look.emission_texture = _drawn(256, 128, func(x: float, y: float) -> Color:
				var at := Vector2(x * 16.0, y * 8.0)
				var off := (at - at.floor() - Vector2(0.5, 0.5)).length()
				return (picks[int(at.y) * 16 + int(at.x)] as Color) * smoothstep(0.34, 0.16, off))
			look.emission_enabled = true
			look.emission = Color.WHITE
		"computer_screen", "tv_static":
			var words := m.get_shader_parameter("words") as Texture2D
			look.emission_enabled = true
			if shader == "computer_screen" and words:
				look.emission_texture = words
				look.emission = Color(1.0, 0.16, 0.08)
			else:
				look.emission_enabled = false  # (Unity turns the TV on itself)
		"leaves_wind", "road_edge":
			look.albedo_color = Color(0.8, 0.84, 0.68) if shader == "leaves_wind" else Color(0.24, 0.28, 0.18)
			for slot in ["leaf", "dirt"]:
				if m.get_shader_parameter(slot) is Texture2D:
					look.albedo_texture = m.get_shader_parameter(slot)
			look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR if shader == "leaves_wind" else BaseMaterial3D.TRANSPARENCY_ALPHA
			look.alpha_scissor_threshold = 0.4
			look.cull_mode = BaseMaterial3D.CULL_DISABLED
		"computer_eye":
			look.emission_enabled = true
			look.emission = Color(1.0, 0.05, 0.03)
	return look


## Dark old brick (assets/shaders/old_brick.gdshaderinc), 2.5 m to a picture.
var _bricks: ImageTexture


func _brick_picture() -> ImageTexture:
	if _bricks == null:
		_bricks = _drawn(512, 512, func(x: float, y: float) -> Color:
			var row := floorf(y * 32.0)
			var at := Vector2(x * 10.0 + 0.5 * fmod(row, 2.0), y * 32.0)
			var id := Vector2(fposmod(floorf(at.x), 10.0), row)
			var q := at - at.floor()
			var luck := fposmod(sin(id.dot(Vector2(127.1, 311.7))) * 43758.5, 1.0)
			var clay := Color(0.31, 0.15, 0.115).lerp(Color(0.19, 0.11, 0.095), luck)
			if luck > 0.88:
				clay = Color(0.11, 0.09, 0.085)
			var gap := minf(minf(q.x, 1.0 - q.x) * 0.25, minf(q.y, 1.0 - q.y) * 0.078)
			var soot := 0.72 + 0.28 * sin(x * TAU * 3.0 + 2.0 * sin(y * TAU))
			return (Color(0.23, 0.215, 0.20) if gap < 0.005 else clay) * soot)
	return _bricks


## A small picture, from a function of where you are in it (0 to 1).
func _drawn(wide: int, high: int, paint: Callable) -> ImageTexture:
	var image := Image.create(wide, high, false, Image.FORMAT_RGBA8)
	for y in high:
		for x in wide:
			image.set_pixel(x, y, paint.call((x + 0.5) / wide, (y + 0.5) / high))
	return ImageTexture.create_from_image(image)


## Every triangle of a surface as three [place in the level, normal], both in the level's space.
func _triangles(arrays: Array, xform: Transform3D) -> Array:
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	var turn := xform.basis.inverse().transposed()
	var out := []
	for t in range(0, (indices.size() if indices.size() > 0 else verts.size()) - 2, 3):
		var piece := []
		for k in 3:
			var id: int = indices[t + k] if indices.size() > 0 else t + k
			piece.append([xform * verts[id], (turn * normals[id]).normalized()])
		out.append(piece)
	return out


## Cuts flat pieces along `way` at each height in `cuts`.
func _cut(pieces: Array, way: Vector3, cuts: Array) -> Array:
	for cut: float in cuts:
		var next := []
		for piece: Array in pieces:
			var low := []
			var high := []
			for k in piece.size():
				var a: Array = piece[k]
				var b: Array = piece[(k + 1) % piece.size()]
				var da: float = (a[0] as Vector3).dot(way) - cut
				var db: float = (b[0] as Vector3).dot(way) - cut
				if da <= 0.0005: low.append(a)
				if da >= -0.0005: high.append(a)
				if (da < -0.0005 and db > 0.0005) or (da > 0.0005 and db < -0.0005):
					var f := da / (da - db)
					var middle := [(a[0] as Vector3).lerp(b[0], f), a[1]]
					low.append(middle)
					high.append(middle)
			for part: Array in [low, high]:
				if part.size() >= 3 and _wide(part, way, cut):
					next.append(part)
		pieces = next
	return pieces


func _wide(part: Array, way: Vector3, cut: float) -> bool:
	for v: Array in part:
		if absf((v[0] as Vector3).dot(way) - cut) > 0.0006:
			return true
	return false


func _every(from: float, to: float, step: float) -> Array:
	var out := []
	var at := ceilf(from / step + 0.001) * step
	while at < to - 0.001:
		out.append(at)
		at += step
	return out


func _reach(piece: Array, way: Vector3) -> Vector2:
	var out := Vector2(INF, -INF)
	for v: Array in piece:
		var d: float = (v[0] as Vector3).dot(way)
		out = Vector2(minf(out.x, d), maxf(out.y, d))
	return out


## The hospital pack's walls, floors and ceilings (assets/shaders/hospital_*.gdshader): cut into
## 2 m panels, each with one of the pack's pictures. Dirt low down and damp up high is in the colors.
func _tiled_surface(out: ArrayMesh, arrays: Array, xform: Transform3D, m: ShaderMaterial, shader: String) -> void:
	var back := xform.affine_inverse()
	var tools := {}
	for piece: Array in _triangles(arrays, xform):
		var n: Vector3 = ((piece[0][1] + piece[1][1] + piece[2][1]) as Vector3).normalized()
		var flat := absf(n.y) > 0.7
		var right := Vector3.RIGHT if flat else (Vector3(0, 0, -signf(n.x)) if absf(n.x) > absf(n.z) else Vector3(signf(n.z), 0, 0))
		var up := Vector3(0, 0, -1) if flat else Vector3.UP
		var ground := float(_param(m, "floor_y", -9.0))
		var split := float(_param(m, "split_height", 1.0))
		var corner: Vector2 = _param(m, "corner", Vector2.ZERO)
		var tile: Vector2 = _param(m, "tile", Vector2(0.7, 0.7))
		var pieces := [piece]
		if shader != "hospital_ceiling":
			var across := _reach(piece, right)
			var along := _reach(piece, up)
			pieces = _cut(pieces, right, _every(across.x, across.y, 2.0))
			if flat:
				pieces = _cut(pieces, up, _every(along.x, along.y, 2.0))
			else:
				pieces = _cut(pieces, up, [ground + 0.35, ground + split, ground + 2.2])
		for part: Array in pieces:
			var centre := Vector3.ZERO
			for v: Array in part:
				centre += v[0]
			centre /= part.size()
			var picture := ""
			var bump := ""
			var rough := ""
			var luck := fposmod(sin(floorf(centre.dot(right) * 0.5) * 91.7 + right.dot(Vector3(3.1, 0, 7.7)) + floorf(centre.dot(n) * 2.0 + 0.5) * 17.3 + (floorf(centre.z * 0.5) * 41.0 if flat else 0.0)) * 43758.5, 1.0)
			var low := false
			match shader:
				"hospital_ceiling":
					picture = "tiles"
					bump = "tiles_n"
				"hospital_floor":
					picture = "stained" if luck < 0.3 else ("worn" if luck < 0.55 else "broken")
					bump = picture + "_n"
					rough = "" if picture == "stained" else picture + "_orm"
				_:
					low = not flat and centre.y - ground < split
					picture = (["green_a", "green_b", "green_b", "green_c", "green_c"] if low else ["cream_a", "cream_b", "cream_c", "cream_c", "cream_d"])[int(luck * 4.99)]
					bump = picture + "_n" if picture[-1] in "bcd" and picture != "cream_b" else ""
			if not tools.has(picture):
				var fresh := SurfaceTool.new()
				fresh.begin(Mesh.PRIMITIVE_TRIANGLES)
				tools[picture] = [fresh, bump, rough]
			var st: SurfaceTool = tools[picture][0]
			for k in range(1, part.size() - 1):
				for v: Array in [part[0], part[k], part[k + 1]]:
					var w: Vector3 = v[0]
					var h := w.y - ground
					var uv := Vector2(w.dot(right) * 0.5, -w.dot(up) * 0.5)
					var shade := 0.74
					match shader:
						"hospital_ceiling":
							var id := ((Vector2(centre.x, centre.z) - corner) / tile).floor()
							var which := fposmod(sin(id.dot(Vector2(12.98, 78.23))) * 43758.5, 1.0)
							var at := ((Vector2(w.x, w.z) - corner) / tile - id).clamp(Vector2(0.01, 0.01), Vector2(0.99, 0.99))
							uv = (at + Vector2(1.0 if which > 0.62 else 0.0, 1.0 if fposmod(which * 9.0, 1.0) > 0.7 else 0.0)) * 0.5
							shade = 0.62
						"hospital_floor":
							uv = Vector2(w.x, w.z) * 0.5
							shade = 0.62
						_:
							if low:
								uv.y = 1.0 - h / split
							elif not flat:
								uv.y = 1.0 - (h - split) * 0.5
							if not flat:
								shade *= clampf(lerpf(0.30, 1.0, h / 0.35), 0.3, 1.0) * clampf(lerpf(1.0, 0.45, (h - 2.2) / 0.9), 0.45, 1.0)
					st.set_color(Color(shade, shade * 0.96, shade * 0.86))
					st.set_normal((back.basis * (v[1] as Vector3)).normalized())
					st.set_uv(uv)
					st.add_vertex(back * w)
	for picture: String in tools:
		var st: SurfaceTool = tools[picture][0]
		st.generate_tangents()
		st.commit(out)
		var look := _plain("hospital_" + picture, _param(m, picture, null), _param(m, tools[picture][1], null) if tools[picture][1] != "" else null, null)
		look.vertex_color_use_as_albedo = true
		if tools[picture][2] != "":
			look.roughness_texture = _param(m, tools[picture][2], null)
			look.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		else:
			look.roughness = 0.75
		out.surface_set_material(out.get_surface_count() - 1, look)


## The victim's clothes: soaked near the wound.
func _bloody_surface(out: ArrayMesh, arrays: Array, xform: Transform3D, m: ShaderMaterial) -> void:
	var back := xform.affine_inverse()
	var raw: Variant = _param(m, "color", Color(0.3, 0.3, 0.3))
	var cloth := Color(raw.x, raw.y, raw.z) if raw is Vector3 else raw as Color
	var wound: Vector3 = _param(m, "wound", Vector3.ZERO)
	var reach := float(_param(m, "reach", 0.55))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for piece: Array in _triangles(arrays, xform):
		for v: Array in piece:
			var w: Vector3 = v[0]
			var wet := smoothstep(reach * 1.25, reach * 0.55, w.distance_to(wound) + 0.07 * sin(w.x * 31.0) * sin(w.z * 27.0))
			st.set_color(cloth.lerp(Color(0.30, 0.012, 0.01), wet * 0.95))
			st.set_normal((back.basis * (v[1] as Vector3)).normalized())
			st.set_uv(Vector2(w.x, w.z))
			st.add_vertex(back * w)
	st.commit(out)
	var look := _plain("bloody_clothes", null, null, null)
	look.vertex_color_use_as_albedo = true
	look.roughness = 0.55
	out.surface_set_material(out.get_surface_count() - 1, look)


func _material_of(mesh: Mesh, s: int, mats: Array) -> Material:
	var m: Material = mats[s] if s < mats.size() else null
	return m if m else mesh.surface_get_material(s)


func _plain(key: String, albedo: Texture2D, normal: Texture2D, rough: Texture2D, tint := Color.WHITE) -> StandardMaterial3D:
	if _plain_cache.has(key):
		return _plain_cache[key]
	var m := StandardMaterial3D.new()
	m.resource_name = key
	m.albedo_color = tint
	m.albedo_texture = albedo
	if normal:
		m.normal_enabled = true
		m.normal_texture = normal
	if rough:
		m.roughness_texture = rough
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.roughness = 1.0
	m.metallic = 0.0
	_plain_cache[key] = m
	return m


func _param(m: ShaderMaterial, name: String, fallback: Variant) -> Variant:
	var v: Variant = m.get_shader_parameter(name)
	return fallback if v == null else v


func _split_shader_surface(out: ArrayMesh, arrays: Array, xform: Transform3D, m: ShaderMaterial) -> void:
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	var count := indices.size() if indices.size() > 0 else verts.size()
	var terrain := m.get_shader_parameter("ground_albedo") != null
	var tools := {}  # bucket -> SurfaceTool
	var scales := {}
	var nbasis := xform.basis.inverse().transposed()
	for t in range(0, count - 2, 3):
		var ids := [indices[t], indices[t + 1], indices[t + 2]] if indices.size() > 0 else [t, t + 1, t + 2]
		var world := [xform * verts[ids[0]], xform * verts[ids[1]], xform * verts[ids[2]]]
		var n: Vector3
		if normals.size() > 0:
			n = (nbasis * (normals[ids[0]] + normals[ids[1]] + normals[ids[2]])).normalized()
		else:
			n = (world[2] - world[0]).cross(world[1] - world[0]).normalized()
		var a := n.abs()
		var up := a.y >= a.x and a.y >= a.z
		var bucket := "plaster"
		var scale := float(_param(m, "scale", 0.4))
		if terrain:
			var centre_y: float = (world[0].y + world[1].y + world[2].y) / 3.0
			if up and n.y > 0.0:
				bucket = "ground" if centre_y > float(_param(m, "surface_height", -0.5)) else "floor"
			elif up:
				bucket = "ceiling"
			else:
				bucket = "wall"
			scale = float(_param(m, bucket + "_scale", 0.3))
		if not tools.has(bucket):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[bucket] = st
			scales[bucket] = scale
		var st: SurfaceTool = tools[bucket]
		for k in 3:
			var w: Vector3 = world[k]
			var uv: Vector2
			if up:
				uv = Vector2(w.x, w.z)
			elif a.x > a.z:
				uv = Vector2(w.z, w.y)
			else:
				uv = Vector2(w.x, w.y)
			st.set_normal(normals[ids[k]] if normals.size() > 0 else xform.basis.inverse() * n)
			st.set_uv(uv * scale)
			st.add_vertex(verts[ids[k]])
	var tint: Color = _param(m, "underground_tint", Color(0.85, 0.9, 0.85))
	for bucket in tools:
		var st: SurfaceTool = tools[bucket]
		st.generate_tangents()
		st.commit(out)
		var mat: StandardMaterial3D
		if terrain:
			mat = _plain("terrain_" + bucket, _param(m, bucket + "_albedo", null), _param(m, bucket + "_normal", null),
				_param(m, bucket + "_rough", null), Color.WHITE if bucket == "ground" else tint)
		else:
			mat = _plain("painted_wall" + ("" if m.resource_path.ends_with("painted_wall.tres") else "_" + str(absi(m.get_instance_id()))), _param(m, "albedo_tex", null), _param(m, "normal_tex", null),
				_param(m, "rough_tex", null), _wall_paint(m))
		out.surface_set_material(out.get_surface_count() - 1, mat)


## The painted wall shader is two-tone; Unity gets the upper (main) paint color.
func _wall_paint(m: ShaderMaterial) -> Color:
	var c: Variant = _param(m, "upper_color", Color(0.48, 0.45, 0.36))
	var col: Color = Color(c.x, c.y, c.z) if c is Vector3 else c
	return Color(minf(col.r * 1.6, 1.0), minf(col.g * 1.6, 1.0), minf(col.b * 1.6, 1.0))


## A camera move with captions: each shot glides from one spot to another.
func _add_cutscene(node: Node) -> void:
	var shots := []
	for shot in node.get("shots"):
		shots.append({"from": pos(shot["from"]), "from_look": pos(shot["from_look"]), "to": pos(shot["to"]),
			"to_look": pos(shot["to_look"]), "time": float(shot["time"]), "text": str(shot["text"])})
	data.cutscenes.append({"name": str(node.name), "play_on_start": bool(node.get("play_on_start")), "shots": shots})


# ---------------------------------------------------------------- puzzles

## Every puzzle piece in the level (levers, keypads, fuse boxes, gates, the
## things they open...), with its settings and which pieces it's wired to,
## so Unity can rebuild the same puzzles. A piece is anything with an
## active_changed signal or a puzzle_set method, plus breaker switches,
## radio buttons and airlocks.
const PUZZLE_EXTRAS := ["breaker_switch", "tune_button", "airlock", "signal_light"]


func _kind(n: Node) -> String:
	var script: Script = n.get_script()
	return script.resource_path.get_file().get_basename() if script else ""


func _collect_puzzles(level: Node) -> void:
	var found := []
	for n in level.find_children("*", "", true, false):
		var kind := _kind(n)
		if kind == "" or kind == "code_display":
			continue
		if n.has_signal("active_changed") or n.has_method("puzzle_set") or kind in PUZZLE_EXTRAS:
			found.append(n)
	for n in found:
		_pz_index[n] = _pz_index.size()
	for n in found:
		var entry := {"id": str(level.get_path_to(n)), "kind": _kind(n), "name": str(n.name),
			"parent": _pz_index.get(n.get_parent(), -1), "params": []}
		if n is Node3D:
			entry["p"] = pos(n.global_position)
			entry["r"] = rot(n.global_basis)
		if n is Area3D:
			entry.merge(_box_of(n))
		if n.has_method("get_display_code"):
			entry["has_code"] = true
		for prop in n.get_property_list():
			if not (prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE) or not (prop.usage & PROPERTY_USAGE_STORAGE):
				continue
			var param := _param_of(str(prop.name), n.get(prop.name))
			if not param.is_empty():
				entry.params.append(param)
		data.puzzles.append(entry)


## One setting as {"k": name, ...}: s = text, n = number, b = yes/no,
## refs = the puzzle pieces it points at, v = a vector or color.
func _param_of(key: String, value: Variant) -> Dictionary:
	match typeof(value):
		TYPE_STRING, TYPE_STRING_NAME:
			return {"k": key, "s": str(value)}
		TYPE_INT, TYPE_FLOAT:
			return {"k": key, "n": float(value)}
		TYPE_BOOL:
			return {"k": key, "b": value}
		TYPE_VECTOR3:
			return {"k": key, "v": [value.x, value.y, value.z]}
		TYPE_COLOR:
			return {"k": key, "v": [value.r, value.g, value.b, value.a]}
		TYPE_OBJECT:
			if value is Node:
				return {"k": key, "refs": [_pz_index.get(value, -1)], "s": str(value.name)}
		TYPE_ARRAY:
			var refs := []
			for item in value:
				if item is Node:
					refs.append(_pz_index.get(item, -1))
			if not refs.is_empty():
				return {"k": key, "refs": refs}
	return {}


# ---------------------------------------------------------------- replaceable things

func _slot_tag_for(node_name: String) -> String:
	if node_name == "ComputerRoom":
		return ""
	if node_name == "TeamCar":
		return "CAR"
	if node_name.contains("Desk") or node_name == "BreakTable":
		return "DESK"
	if node_name.contains("Monitor") or node_name.contains("Screen") or node_name.contains("Computer"):
		return "COMPUTER"
	# Blood and body parts: a downloaded asset in that slot (Unity: Deepwell > Asset Slots) replaces them.
	if node_name.begins_with("BloodPool") or node_name in ["ArmPool", "LegPool"] or node_name.begins_with("FloorSplat"):
		return "BLOODPOOL"
	if node_name.begins_with("WallSplat"):
		return "BLOODSPLAT"
	if node_name.begins_with("Handprint"):
		return "HANDPRINT"
	if node_name in ["SeveredArm", "SeveredHand", "ArmWound"]:
		return "SEVEREDARM"
	if node_name in ["SeveredLeg", "Boot", "LegWound"]:
		return "SEVEREDLEG"
	return ""
