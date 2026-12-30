"""Makes the safe room for the game out of the room model somebody sent us (Stage_4.obj).
    BLENDER_PYTHON tools/convert_safe_room.py stage.obj pictures-folder
Its .mtl was missing, so which picture goes where was worked out by hand (LOOKS).
Writes assets/models/room/safe_room.glb and safe_door.glb (private: license not known).
The room's origin is on the floor in the doorway; the room goes to -Z, the tunnel is +Z.
The door's origin is its hinge; it goes to +X."""
import bpy, bmesh, os, sys
from mathutils import Matrix, Vector
OUT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "assets", "models", "room")); os.makedirs(OUT, exist_ok=True)
D = os.path.abspath(sys.argv[2]) + "/"; S = .055
#        material: (picture or color, roughness, metal)
LOOKS = {"blinn12SG": ("wall", .9, 0), "blinn19SG": ("shelf", .6, 0), "blinn10SG": ("table", .6, 0), "blinn7SG": ("crate", .8, 0), "blinn29SG": ("books", .7, 0), "blinn30SG": ("pages", .9, 0),
 "blinn14SG": ("door", .6, 0), "blinn17SG": ("door", .65, 0), "blinn18SG": ("metal", .3, 1), "blinn20SG": ("metal", .35, 1), "blinn22SG": ("scratched", .45, .7), "blinn21SG": ("blue", .5, 0),
 "blinn27SG": ("spray", .35, .2), "blinn28SG": ("metal", .35, .9), "blinn8SG": ("dirt", 1, 0), "blinn9SG": ("dirt", 1, 0), "pasted__pasted__lambert3SG": ("leaf1", .55, 0), "pasted__pasted__pasted__lambert3SG1": ("leaf2", .55, 0),
 "pasted__pasted__lambert4SG": ((.09, .13, .03), .7, 0), "pasted__pasted__pasted__lambert4SG1": ((.13, .11, .05), .8, 0), "pasted__pasted__lambert5SG1": ((.28, .10, .05), .85, 0), "pasted__pasted__pasted__lambert5SG1": ((.24, .10, .06), .85, 0),
 "blinn1SG": ((.72, .62, .42), .45, 0), "blinn3SG": ((.45, .07, .05), .45, 0), "blinn4SG": ((.72, .62, .42), .45, 0), "blinn2SG": ((.01, .01, .01), 1, 0), "blinn5SG": ((.01, .01, .01), 1, 0), "blinn6SG": ((.01, .01, .01), 1, 0),
 "blinn25SG": ((.03, .05, .06), .1, 0), "blinn26SG": ((.004, .004, .012), .05, 0)}
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.wm.obj_import(filepath=sys.argv[1], use_split_objects=False, use_split_groups=False, forward_axis="NEGATIVE_Z", up_axis="Y")
o = bpy.context.selected_objects[0]
o.data.transform(Matrix(((0, -S, 0, 50.27 * S), (S, 0, 0, 22.7 * S), (0, 0, S, -.07 * S), (0, 0, 0, 1))) @ o.matrix_world); o.matrix_world = Matrix.Identity(4)
def look(m, what, rough, metal):
    m.use_nodes = True; t = m.node_tree; b = t.nodes["Principled BSDF"]; b.inputs["Roughness"].default_value = rough; b.inputs["Metallic"].default_value = metal
    m.use_backface_culling = not (isinstance(what, str) and what.startswith("leaf"))
    if isinstance(what, str):
        x = t.nodes.new("ShaderNodeTexImage"); x.image = bpy.data.images.load(D + what + ".jpg", check_existing=True); t.links.new(x.outputs[0], b.inputs["Base Color"])
    else: b.inputs["Base Color"].default_value = (*what, 1)
    return m
for m in o.data.materials:
    if m.name in LOOKS: look(m, *LOOKS[m.name])
names = [m.name for m in o.data.materials]
def cut(keep):
    c = o.copy(); c.data = o.data.copy(); bpy.context.scene.collection.objects.link(c); bm = bmesh.new(); bm.from_mesh(c.data)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if not keep(names[f.material_index])], context="FACES"); bm.to_mesh(c.data); return c
DOOR = ("blinn14SG", "blinn18SG"); GONE = DOOR + ("blinn11SG", "blinn13SG", "initialShadingGroup")
door = cut(lambda n: n in DOOR); room = cut(lambda n: n not in GONE); bpy.data.objects.remove(o)
def wall(points, picture, tiles, rough):
    """points go around, seen from inside the room; the picture starts at the first one."""
    me = bpy.data.meshes.new("w"); me.from_pydata([(x, -z, y) for x, y, z in points], [], [(0, 1, 2, 3)]); uv = me.uv_layers.new(name=room.data.uv_layers[0].name)
    for l, q in enumerate([(0, 0), (tiles[0], 0), tiles, (0, tiles[1])]): uv.data[l].uv = q
    me.materials.append(look(bpy.data.materials.new("own_" + picture), picture, rough, 0)); w = bpy.data.objects.new("w", me); bpy.context.scene.collection.objects.link(w); return w
A, B, F, H = -1.638, 1.52, -3.247, 2.70
own = [wall([(A, .012, .03), (B, .012, .03), (B, .012, F), (A, .012, F)], "floor", (2, 2), .55), wall([(A, H, F), (B, H, F), (B, H, 0), (A, H, 0)], "ceiling", (1.5, 2), .8),
       wall([(B, 0, F), (B, 0, 0), (B, H, 0), (B, H, F)], "wall", (1, 1), .9), wall([(A, 0, F), (B, 0, F), (B, H, F), (A, H, F)], "wall", (1, 1), .9)]
own.append(wall([(B, 0, .002), (1.38, 0, .002), (1.38, H, .002), (B, H, .002)], "wall", (.05, 1), .9))  # (a gap in the corner)
# the knob on the tunnel side of the door, and the door's origin at its hinge
xs = [v.co.x for v in door.data.vertices]; ys = [v.co.y for p in door.data.polygons if names[p.material_index] == "blinn14SG" for v in [door.data.vertices[p.vertices[0]]]]; mid = (min(ys) + max(ys)) / 2
bm = bmesh.new(); bm.from_mesh(door.data); k = [f for f in bm.faces if names[f.material_index] == "blinn18SG"]; r = bmesh.ops.duplicate(bm, geom=k)["geom"]
for v in [g for g in r if isinstance(g, bmesh.types.BMVert)]: v.co.y = 2 * mid - v.co.y
bmesh.ops.reverse_faces(bm, faces=[g for g in r if isinstance(g, bmesh.types.BMFace)]); bm.to_mesh(door.data)
print("DOOR x", min(xs), max(xs), "y", min(ys), max(ys)); door.data.transform(Matrix.Rotation(3.14159265, 4, "Z") @ Matrix.Translation((-max(xs), -mid, 0)))
def save(objs, name):
    bpy.ops.object.select_all(action="DESELECT")
    for q in objs: q.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1: bpy.ops.object.join()
    bpy.ops.object.shade_smooth_by_angle(angle=.6); q = bpy.context.object; bpy.ops.object.material_slot_remove_unused(); q.name = name; print(name, len(q.data.polygons), [tuple(round(c, 2) for c in b) for b in (q.bound_box[0], q.bound_box[6])])
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), use_selection=True, export_format="GLB", export_image_format="AUTO", export_animations=False, export_apply=True)
save([room] + own, "safe_room"); save([door], "safe_door")
