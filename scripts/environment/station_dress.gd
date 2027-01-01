class_name StationDress
extends Node3D
## Makes the station look as old and rotten as Ward Zero: the same peeling walls, worn floor
## and hanging ceiling, plus hospital furniture and mess in its rooms and in the tunnels.
## All of it comes from the private hospital pack (see hospital_pack.gd); without the pack
## the rooms keep the look they had.

const HIGH := 3.17  # the hanging ceiling
## Rooms with a hanging ceiling: x1, x2, z1, z2, tiles across, tiles along.
const CEILINGS: Array = [[-9.85, -1.15, -15.85, -0.15, 12, 22], [-0.85, 1.85, -15.85, -0.15, 4, 22],
	[2.15, 9.85, -5.95, -0.15, 11, 8], [2.15, 9.85, -15.85, -6.3, 11, 13], [-17.85, -10.15, -11.85, -2.15, 11, 14]]
## The same for the hospital rooms underground, and how high they are: the lab and its hall, the morgue
## and the cold room, the dorm, the showers, the observation wing.
const BELOW: Array = [[47.0, 64.0, -67.0, -65.0, 24, 3, -6.3], [64.0, 80.0, -74.0, -58.0, 22, 22, -5.0], [45.9, 52.0, -73.4, -71.6, 9, 3, -6.3],
	[50.2, 52.0, -80.0, -73.4, 3, 9, -6.3], [49.0, 61.0, -88.0, -80.1, 17, 11, -6.3], [53.5, 60.5, -95.0, -89.0, 10, 9, -6.3],
	[13.5, 22.5, -56.0, -48.0, 13, 11, -6.3], [22.5, 23.0, -53.0, -51.0, 1, 3, -6.3], [23.0, 29.0, -56.0, -48.0, 9, 11, -6.3], [19.6, 23.2, -58.6, -56.7, 5, 3, -6.3],
	# the old hospital (the chapel and the theatre are too tall for it)
	[79.5, 91.0, -56.8, -48.0, 19, 15, -5.95], [84.0, 87.0, -48.0, -20.0, 5, 46, -5.95], [87.6, 93.4, -46.5, -41.5, 9, 8, -6.3], [87.6, 93.4, -39.5, -34.5, 9, 8, -6.3],
	[77.6, 83.4, -35.0, -30.0, 9, 8, -6.3], [87.6, 93.4, -32.0, -27.0, 9, 8, -6.3], [51.2, 90.0, -19.0, -16.0, 64, 5, -5.95], [51.2, 54.0, -35.0, -19.0, 5, 26, -6.3],
	[75.5, 82.5, -28.2, -20.0, 11, 13, -6.3], [79.5, 88.0, -15.0, -8.0, 14, 11, -6.3],
	[43.1, 44.9, -58.8, -49.8, 3, 13, -6.3], [43.1, 54.0, -49.8, -48.0, 15, 3, -6.3], [52.2, 54.0, -48.0, -41.0, 3, 10, -6.3], [46.0, 50.0, -55.0, -51.0, 6, 6, -6.3]]
const HOLE := Rect2(-6.2, -9.2, 3.9, 3.4)  # where the roof fell in: no tiles
## model, place, turn, size of what you bump into (zero: you can walk over it).
const THINGS: Array = [
	# the hall
	["Chair_Stacking_Grey_Steel", Vector3(1.50, 0.02, -12.3), -88.0, Vector3(0.45, 0.8, 0.5)],
	["Chair_Stacking_Grey_Steel", Vector3(1.50, 0.02, -12.95), -94.0, Vector3(0.45, 0.8, 0.5)],
	["Chair_Stacking_Grey_Steel_Toppled", Vector3(1.35, 0.02, -13.9), 30.0, Vector3.ZERO],
	["Box_Medical_Supply_Stack_Open", Vector3(1.50, 0.02, -11.5), -82.0, Vector3(0.5, 0.6, 0.5)],
	["Papers_Scattered_Floor", Vector3(0.5, 0.03, -6.4), 30.0, Vector3.ZERO], ["Papers_Scattered_Floor", Vector3(0.3, 0.03, -13.2), 200.0, Vector3.ZERO],
	["Paper_Document_Curled_A", Vector3(1.2, 0.03, -4.4), 70.0, Vector3.ZERO], ["Paper_Document_Curled_C", Vector3(-0.4, 0.03, -9.3), 10.0, Vector3.ZERO],
	# the office, under the hole
	["Box_Medical_Supply_Tipped_Spilled", Vector3(-3.1, 0.02, -12.4), 20.0, Vector3.ZERO],
	["Weeds_Clump_Pavement_Crack_A", Vector3(-4.3, 0.02, -6.1), 0.0, Vector3.ZERO], ["Weeds_Clump_Pavement_Crack_A", Vector3(-3.0, 0.02, -8.8), 80.0, Vector3.ZERO],
	["Weeds_Clump_Pavement_Crack_A", Vector3(-5.9, 0.02, -8.6), 190.0, Vector3.ZERO], ["Weeds_Clump_Pavement_Crack_A", Vector3(-2.6, 0.02, -6.9), 250.0, Vector3.ZERO],
	["Papers_Scattered_Floor", Vector3(-6.9, 0.03, -10.9), 120.0, Vector3.ZERO], ["Patient_Chart_Clipboard", Vector3(-2.3, 0.03, -10.2), 40.0, Vector3.ZERO],
	# the break room
	["Bin_Pedal_Clinical", Vector3(8.9, 0.02, -0.55), 180.0, Vector3(0.4, 0.7, 0.4)], ["Bag_Waste_Yellow_Tied", Vector3(8.2, 0.02, -0.5), 60.0, Vector3.ZERO],
	["Paper_Document_Curled_B", Vector3(4.1, 0.03, -1.6), 100.0, Vector3.ZERO],
	# the director's office
	["Papers_Scattered_Floor", Vector3(4.6, 0.03, -12.6), 80.0, Vector3.ZERO], ["Patient_Chart_Clipboard", Vector3(7.6, 0.03, -13.2), 15.0, Vector3.ZERO],
	# the infirmary
	["Cart_Linen_Hamper", Vector3(-16.9, 0.02, -9.6), 15.0, Vector3(0.45, 0.8, 0.45)], ["Bin_Pedal_Clinical", Vector3(-17.0, 0.02, -6.6), 90.0, Vector3(0.4, 0.7, 0.4)],
	["Trolley_Instrument_Stainless_Empty", Vector3(-13.3, 0.02, -9.7), 80.0, Vector3(0.45, 0.9, 0.75)], ["Bag_Waste_Yellow_Tied", Vector3(-16.9, 0.02, -10.8), 200.0, Vector3.ZERO],
	["Wheelchair_Steel_Navy_Sling_Broken", Vector3(-14.3, 0.02, -4.6), 140.0, Vector3(0.6, 0.8, 0.8)], ["Wheel_Wheelchair_Detached", Vector3(-14.2, 0.03, -6.3), 0.0, Vector3.ZERO],
	["Papers_Scattered_Floor", Vector3(-14.8, 0.03, -8.1), 0.0, Vector3.ZERO], ["Pillow_Ticking_Stained", Vector3(-14.2, 0.03, -10.8), 30.0, Vector3.ZERO],
	# underground: the junction, the dorm, the elevator room, the lab, the morgue
	["Chair_Stacking_Grey_Steel", Vector3(4.75, -9.0, -42.2), 88.0, Vector3(0.45, 0.8, 0.5)], ["Chair_Stacking_Grey_Steel_Toppled", Vector3(5.2, -9.0, -41.0), 200.0, Vector3.ZERO],
	["Box_Medical_Supply_Tipped_Spilled", Vector3(6.4, -9.0, -39.8), 60.0, Vector3.ZERO], ["Papers_Scattered_Floor", Vector3(10.2, -8.985, -40.6), 45.0, Vector3.ZERO],
	["Pillow_Ticking_Stained", Vector3(18.7, -8.985, -52.3), 70.0, Vector3.ZERO], ["Papers_Scattered_Floor", Vector3(24.4, -8.985, -51.9), 160.0, Vector3.ZERO],
	["Bag_Waste_Yellow_Tied", Vector3(19.4, -9.0, -55.3), 10.0, Vector3.ZERO], ["Patient_Chart_Clipboard", Vector3(26.9, -8.985, -52.6), 80.0, Vector3.ZERO],
	["Papers_Scattered_Floor", Vector3(36.5, -8.985, -70.8), 10.0, Vector3.ZERO], ["Papers_Scattered_Floor", Vector3(41.4, -8.985, -65.4), 220.0, Vector3.ZERO],
	["Trolley_Stretcher_Toppled", Vector3(43.6, -9.0, -71.9), 65.0, Vector3(1.9, 0.7, 1.2)], ["Box_Medical_Supply_Stack_Open", Vector3(37.2, -9.0, -76.3), 5.0, Vector3(0.5, 0.6, 0.5)],
	["Trolley_Instrument_Stainless_Empty", Vector3(72.2, -9.0, -64.6), 20.0, Vector3(0.8, 0.9, 0.5)], ["Box_Medical_Supply_Tipped_Spilled", Vector3(70.4, -9.0, -68.9), 130.0, Vector3.ZERO],
	["Papers_Scattered_Floor", Vector3(75.0, -8.985, -67.8), 300.0, Vector3.ZERO],
	["Trolley_Instrument_Stainless_Empty", Vector3(57.4, -9.0, -93.3), 90.0, Vector3(0.5, 0.9, 0.8)], ["Cart_Linen_Hamper", Vector3(50.6, -9.0, -80.9), 40.0, Vector3(0.45, 0.8, 0.45)],
	["Bag_Waste_Yellow_Tied", Vector3(60.8, -9.0, -82.2), 0.0, Vector3.ZERO], ["Bag_Waste_Yellow_Tied", Vector3(60.5, -9.0, -82.9), 140.0, Vector3.ZERO],
	["Papers_Scattered_Floor", Vector3(56.3, -8.985, -86.9), 90.0, Vector3.ZERO], ["Papers_Scattered_Floor", Vector3(70.2, -8.985, -90.7), 15.0, Vector3.ZERO]]
## Damp and mold: picture, place on the wall, into the room, size.
const STAINS: Array = [["mold_b", Vector3(-0.85, 2.4, -8.1), Vector3.RIGHT, Vector2(1.9, 1.8)], ["leak_b", Vector3(1.85, 2.2, -4.9), Vector3.LEFT, Vector2(1.9, 1.9)],
	["leak_a", Vector3(-0.85, 2.2, -13.0), Vector3.RIGHT, Vector2(1.8, 1.8)], ["mold_a", Vector3(1.85, 1.2, -14.4), Vector3.LEFT, Vector2(1.7, 1.7)],
	["mold_b", Vector3(-9.85, 2.2, -10.4), Vector3.RIGHT, Vector2(2.2, 2.0)], ["leak_b", Vector3(-4.6, 2.2, -15.85), Vector3.BACK, Vector2(1.9, 1.9)],
	["leak_b", Vector3(9.85, 2.2, -2.2), Vector3.LEFT, Vector2(1.9, 1.9)], ["mold_a", Vector3(9.85, 2.1, -9.6), Vector3.LEFT, Vector2(1.9, 1.9)],
	["mold_b", Vector3(-14.4, 2.2, -11.85), Vector3.BACK, Vector2(2.1, 2.0)], ["leak_a", Vector3(-17.85, 2.2, -8.0), Vector3.RIGHT, Vector2(1.9, 1.9)]]


func _ready() -> void:
	var wall := HospitalPack.walls(0.0, 1.1)
	if wall == null:
		return
	var floor_ := HospitalPack.floor_look()
	var old_wall := load("res://assets/materials/painted_wall.tres")
	var old_floor := load("res://assets/materials/lino_floor.tres")
	for root in [get_parent(), get_parent().get_parent().get_node_or_null("Puzzles")]:
		if root == null:
			continue
		for box: CSGBox3D in root.find_children("*", "CSGBox3D", true, false):
			if box.material == old_wall:
				box.material = wall
			elif box.material == old_floor:
				box.material = floor_
	HospitalPack.dress(load("res://assets/materials/clinic_wall.tres"), HospitalPack.walls(-9.0, 0.95))
	for area: Array in BELOW:
		var tiles := MeshInstance3D.new()
		var flat := PlaneMesh.new()
		flat.size = Vector2(area[1] - area[0], area[3] - area[2])
		tiles.mesh = flat
		tiles.material_override = floor_
		tiles.position = Vector3((area[0] + area[1]) / 2.0, -8.992, (area[2] + area[3]) / 2.0)
		tiles.visibility_range_end = 45.0
		add_child(tiles)
	_ceilings()
	var kit := ShapeKit.new()
	for thing: Array in THINGS:
		if HospitalPack.prop(self, thing[0], thing[1], thing[2]) and thing[3] != Vector3.ZERO:
			kit.at(thing[1].x, thing[1].y, thing[1].z, thing[2])
			kit.solid(self, Vector3(0, thing[3].y / 2.0, 0), thing[3])
	for s: Array in STAINS:
		HospitalPack.stain(self, s[0], s[1], s[2], s[3])


## Tiles in a thin metal grid. Some are gone, and a few hang down.
func _ceilings() -> void:
	for strip in get_parent().get_children():
		if str(strip.name).begins_with("CeilStrip"):
			(strip as Node3D).hide()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1999
	var kit := ShapeKit.new()
	var metal := ShapeKit.paint(Color(0.30, 0.31, 0.30), 0.45, 0.7)
	for area: Array in CEILINGS + BELOW:
		var high: float = HIGH if area.size() < 7 else area[6] - 0.05
		var wide: float = (area[1] - area[0]) / area[4]
		var deep: float = (area[3] - area[2]) / area[5]
		var tiles := HospitalPack.look("hospital_ceiling", {"tiles": "ceiling", "tiles_n": "ceiling_n"})
		if tiles == null:
			return
		tiles.set_shader_parameter("corner", Vector2(area[0], area[2]))
		tiles.set_shader_parameter("tile", Vector2(wide, deep))
		for i: int in area[4]:
			for j: int in area[5]:
				var at := Vector3(area[0] + (i + 0.5) * wide, high, area[2] + (j + 0.5) * deep)
				var luck := rng.randf()
				if luck < 0.09 or HOLE.has_point(Vector2(at.x, at.z)):
					continue
				var tilt := Vector3.ZERO
				if luck < 0.12:
					tilt = Vector3(rng.randf_range(0.2, 0.45), 0, rng.randf_range(-0.2, 0.2))
					at.y -= 0.12
				kit.box(at, Vector3(wide - 0.02, 0.012, deep - 0.02), tiles, tilt)
		for i: int in area[4] + 1:
			_strip(kit, metal, Vector3(area[0] + i * wide, high - 0.012, area[2]), Vector3(area[0] + i * wide, high - 0.012, area[3]))
		for j: int in area[5] + 1:
			_strip(kit, metal, Vector3(area[0], high - 0.012, area[2] + j * deep), Vector3(area[1], high - 0.012, area[2] + j * deep))
	kit.finish(self)


## One bar of the grid; it stops where the roof fell in.
func _strip(kit: ShapeKit, metal: Material, from: Vector3, to: Vector3) -> void:
	var steps := 12
	for k in steps:
		var a := from.lerp(to, float(k) / steps)
		var b := from.lerp(to, float(k + 1) / steps)
		var middle := (a + b) / 2.0
		if not HOLE.has_point(Vector2(middle.x, middle.z)):
			kit.box(middle, Vector3(maxf(0.022, absf(b.x - a.x)), 0.010, maxf(0.022, absf(b.z - a.z))), metal)
