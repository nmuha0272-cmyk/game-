"""Takes the big "car animation.blend" (a whole city, 1.2 GB) and makes the
small driving car the game uses: assets/models/cars/car.glb.

It keeps only the main car, makes it about 15 times lighter, repaints it (Eli's
family car is dark maroon), leaves out the real brand's logos, and splits off
the four wheels (the game spins them) and the trunk lid (it opens).

Needs Blender's Python module (pip install bpy):
    python tools/convert_car.py "car animation.blend" assets/models/cars/car.glb
"""
import math
import sys

import bpy
import bmesh  # (after bpy)
from mathutils import Matrix, Vector

SOURCE, OUT = sys.argv[-2], sys.argv[-1]

# Real brand logos and the number plate's logo: not ours to use.
SKIP = {"Logos", "Logos.001", "Logo glass"}
# Triangles for each part (everything else: OTHER).
BUDGET = {"Body": 50000, "Body 2": 9000, "Cabin": 60000, "Seats": 20000, "Back Seats": 8000,
          "Door FL": 16000, "Door FR": 16000, "Door BL": 10000, "Door BR": 10000,
          "Headlights": 24000, "Back Lights": 9000, "Wipers": 1500}
OTHER, WHEEL, BRAKE = 4000, 9000, 1500
# The game's people sit taller than a real low sedan allows: 5.3 meters long,
# and the body (not the round wheels) stretched up to 1.8 meters.
LENGTH, HEIGHT = 5.3, 1.8

# name: color, metallic, roughness, (glow color, strength), see-through
PAINT = ((0.15, 0.014, 0.018), 0.3, 0.3, None, 1.0)
BLACK = ((0.012, 0.012, 0.013), 0.0, 0.5, None, 1.0)
CHROME = ((0.55, 0.55, 0.57), 0.95, 0.22, None, 1.0)
LEATHER = ((0.075, 0.05, 0.036), 0.0, 0.6, None, 1.0)
GLASS = ((0.03, 0.035, 0.04), 0.0, 0.05, None, 0.28)
LENS = ((0.6, 0.62, 0.65), 0.0, 0.05, None, 0.18)
RED = ((0.35, 0.008, 0.006), 0.0, 0.2, ((1.0, 0.03, 0.02), 1.2), 1.0)
LOOKS = {
    "paint": PAINT, "black": BLACK, "chrome": CHROME, "leather": LEATHER, "glass": GLASS,
    "lens": LENS, "tail": RED,
    "light": ((1, 1, 1), 0.0, 0.3, ((1.0, 0.93, 0.8), 4.0), 1.0),
    "tire": ((0.014, 0.014, 0.014), 0.0, 0.9, None, 1.0),
    "rim": ((0.3, 0.3, 0.31), 0.9, 0.35, None, 1.0),
    "brake": ((0.2, 0.19, 0.18), 0.7, 0.5, None, 1.0),
    "stitch": ((0.3, 0.2, 0.13), 0.0, 0.8, None, 1.0),
}


def look_for(name):
    """Which of our simple materials stands in for one of the file's."""
    n = name.lower()
    if n.startswith("c-white"): return "paint"
    if n.startswith(("front glass",)): return "lens"
    if n in ("back lights", "red chrome", "red chrome.001", "red"): return "tail"
    if "glass" in n or n in ("material.001", "material.002"): return "glass"
    if "leather" in n: return "leather"
    if n.startswith("stitch"): return "stitch"
    if n.startswith("tires"): return "tire"
    if n == "rims": return "rim"
    if n in ("brake", "material.049", "silver"): return "brake"
    if n == "light": return "light"
    if n.startswith("chrome"): return "chrome"
    return "black"


def make_material(name):
    color, metal, rough, glow, alpha = LOOKS[name]
    m = bpy.data.materials.new("car_" + name)
    m.use_nodes = True
    p = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    p.inputs["Base Color"].default_value = (*color, 1)
    p.inputs["Metallic"].default_value = metal
    p.inputs["Roughness"].default_value = rough
    p.inputs["Alpha"].default_value = alpha
    if glow:
        p.inputs["Emission Color"].default_value = (*glow[0], 1)
        p.inputs["Emission Strength"].default_value = glow[1]
    if alpha < 1:
        m.surface_render_method = "BLENDED"
    m.use_backface_culling = False
    return m


# Badges that are loose pieces inside other parts (the star on the steering
# wheel, on the grille and on the hood): part, middle in about meters.
BADGES = {"Cabin": [(0.357, -1.713, 0.864)], "front3": [(0.0, -3.826, 0.625), (0.0, -3.748, 0.769)]}


def remove_badges(mesh, middles):
    k = 5.0 / 16.8109
    bm = bmesh.new()
    bm.from_mesh(mesh)
    seen, drop = set(), []
    for start in bm.verts:
        if start in seen:
            continue
        piece, todo = [], [start]
        seen.add(start)
        while todo:
            v = todo.pop()
            piece.append(v)
            for e in v.link_edges:
                o = e.other_vert(v)
                if o not in seen:
                    seen.add(o)
                    todo.append(o)
        middle = [(min(v.co[i] for v in piece) + max(v.co[i] for v in piece)) / 2 * k for i in range(3)]
        if any(max(abs(middle[i] - m[i]) for i in range(3)) < 0.004 for m in middles):
            drop += piece
    print("BADGE", len(drop), "points removed")
    bmesh.ops.delete(bm, geom=drop, context="VERTS")
    bm.to_mesh(mesh)
    bm.free()


def split_lid(mesh):
    """The trunk lid is made of loose pieces of the body: everything that lies
    completely in the box behind the back window. Returns it as its own mesh."""
    k = 5.0 / 16.8109  # the file's units -> about meters
    lid = mesh.copy()
    for target, keep_lid in ((mesh, False), (lid, True)):
        bm = bmesh.new()
        bm.from_mesh(target)
        seen, drop = set(), []
        for start in bm.verts:
            if start in seen:
                continue
            piece, todo = [], [start]
            seen.add(start)
            while todo:
                v = todo.pop()
                piece.append(v)
                for e in v.link_edges:
                    o = e.other_vert(v)
                    if o not in seen:
                        seen.add(o)
                        todo.append(o)
            is_lid = min(v.co.y for v in piece) * k > 0.4 and min(v.co.z for v in piece) * k > 0.5
            if is_lid != keep_lid:
                drop += piece
        bmesh.ops.delete(bm, geom=drop, context="VERTS")
        bm.to_mesh(target)
        bm.free()
    return lid


bpy.ops.wm.open_mainfile(filepath=SOURCE, load_ui=False, use_scripts=False)
rig = bpy.data.objects["Car Rig"]
rig.data.pose_position = "REST"
bpy.context.view_layer.update()
materials = {name: make_material(name) for name in LOOKS}

groups = {"Body": []}
for ob in list(rig.children_recursive):
    if ob.type != "MESH" or ob.name in SKIP:
        continue
    mesh = ob.data.copy()
    mesh.transform(ob.matrix_world)
    if ob.matrix_world.determinant() < 0:
        mesh.flip_normals()
    if ob.name in BADGES:
        remove_badges(mesh, BADGES[ob.name])
    slots = [look_for(s.material.name) if s.material else "black" for s in ob.material_slots] or ["black"]
    if ob.name == "Headlights":  # the reflectors: the lamps are on
        slots = ["light" if s == "chrome" else s for s in slots]
    order = sorted(set(slots))
    index = [order.index(s) for s in slots]
    # (materials.clear() forgets which face has which material: remember them)
    faces = [index[min(face.material_index, len(index) - 1)] for face in mesh.polygons]
    mesh.materials.clear()
    for name in order:
        mesh.materials.append(materials[name])
    mesh.polygons.foreach_set("material_index", faces)
    while mesh.uv_layers:
        mesh.uv_layers.remove(mesh.uv_layers[0])
    while mesh.color_attributes:
        mesh.color_attributes.remove(mesh.color_attributes[0])

    wheel = ob.name.startswith("Wheel.")
    goal = WHEEL if wheel else BRAKE if ob.name.startswith("Brake.") else BUDGET.get(ob.name, OTHER)
    pieces = [(mesh, goal, ob.name.replace(".", "_") if wheel else "Body")]
    if ob.name == "Body":
        pieces.append((split_lid(mesh), 5000, "TrunkLid"))
    elif ob.name == "Licence Board":  # the back plate is on the lid
        pieces.append((split_lid(mesh), 800, "TrunkLid"))
    for mesh, goal, group in pieces:
        new = bpy.data.objects.new("part_" + ob.name, mesh)
        bpy.context.scene.collection.objects.link(new)
        tris = sum(len(p.vertices) - 2 for p in mesh.polygons)
        weld = new.modifiers.new("weld", "WELD")
        weld.merge_threshold = 0.0005
        if tris > goal:
            thin = new.modifiers.new("thin", "DECIMATE")
            thin.ratio = goal / tris
        bpy.context.view_layer.update()
        done = bpy.data.meshes.new_from_object(new.evaluated_get(bpy.context.evaluated_depsgraph_get()))
        new.modifiers.clear()
        new.data = done
        done.shade_smooth()
        done.set_sharp_from_angle(angle=math.radians(38))
        print("PART", ob.name, group, tris, "->", sum(len(p.vertices) - 2 for p in done.polygons), order)
        groups.setdefault(group, []).append(new)

finished = []
for name, parts in groups.items():
    if len(parts) > 1:
      with bpy.context.temp_override(active_object=parts[0], object=parts[0], selected_objects=parts, selected_editable_objects=parts):
          bpy.ops.object.join()
    ob = parts[0]
    finished.append(ob)
    ob["final"] = name

corners = [Vector(v.co) for ob in finished for v in ob.data.vertices]
low = Vector([min(c[i] for c in corners) for i in range(3)])
high = Vector([max(c[i] for c in corners) for i in range(3)])
print("SIZE", high - low)
scale = LENGTH / (high.y - low.y)
tall = HEIGHT / ((high.z - low.z) * scale)
middle = Vector(((low.x + high.x) / 2, (low.y + high.y) / 2, low.z))
for ob in list(bpy.data.objects):
    if ob not in finished:
        bpy.data.objects.remove(ob)
for ob in finished:
    ob.data.transform(Matrix.Scale(scale, 4) @ Matrix.Translation(-middle))
    ob.name = ob["final"]
    vs = [v.co for v in ob.data.vertices]
    if ob.name.startswith("Wheel"):  # a wheel turns around its own middle
        hub = Vector([(min(v[i] for v in vs) + max(v[i] for v in vs)) / 2 for i in range(3)])
        ob.data.transform(Matrix.Scale(1.08, 4) @ Matrix.Translation(-hub))
        hub.z = max(v.co.z for v in ob.data.vertices)  # standing on the road
    else:
        ob.data.transform(Matrix.Scale(tall, 4, (0, 0, 1)))
        hub = Vector((0, 0, 0))
        if ob.name == "TrunkLid":  # hinged at its front edge
            front = min(vs, key=lambda v: v.y)
            hub = Vector((0, front.y, front.z))
            ob.data.transform(Matrix.Translation(-hub))
    ob.matrix_world = Matrix.Translation(hub)
    print("PLACED", ob.name, hub)
    del ob["final"]
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_animations=False, export_yup=True,
                          export_apply=False, export_texcoords=False, export_cameras=False, export_lights=False)
print("saved", OUT)
