"""Saves the old writing desk for the game, with its own pictures on it.
    BLENDER_PYTHON tools/convert_writing_desk.py desk.json pictures-folder
desk.json comes from tools/read_max.py. The folder has desk_colour.jpg, desk_normal.jpg and
desk_orm.png (green = roughness, blue = metal). Writes assets/models/desk/writing_desk.glb
(private: we don't know the license). The drawers face +Z in the game."""
import bpy, json, math, os, sys
from mathutils import Matrix, Vector
OUT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "assets", "models", "desk")); os.makedirs(OUT, exist_ok=True); D = os.path.abspath(sys.argv[2]) + "/"
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
m = bpy.data.materials.new("writing_desk"); m.use_nodes = True; t = m.node_tree; b = t.nodes["Principled BSDF"]
def pic(name, data):
    x = t.nodes.new("ShaderNodeTexImage"); x.image = bpy.data.images.load(D + name)
    if data: x.image.colorspace_settings.name = "Non-Color"
    return x.outputs[0]
t.links.new(pic("desk_colour.jpg", False), b.inputs["Base Color"])
s = t.nodes.new("ShaderNodeSeparateColor"); t.links.new(pic("desk_orm.png", True), s.inputs[0]); t.links.new(s.outputs[1], b.inputs["Roughness"]); t.links.new(s.outputs[2], b.inputs["Metallic"])
n = t.nodes.new("ShaderNodeNormalMap"); n.inputs[0].default_value = .45; t.links.new(pic("desk_normal.jpg", True), n.inputs["Color"]); t.links.new(n.outputs[0], b.inputs["Normal"])
pieces = json.load(open(sys.argv[1])); P = [v for d in pieces for v in d["v"]]; lo = [min(p[i] for p in P) for i in range(3)]; hi = [max(p[i] for p in P) for i in range(3)]
place = Matrix.Rotation(math.radians(-90), 4, "Z") @ Matrix.Scale(.01, 4) @ Matrix.Translation((-(lo[0] + hi[0]) / 2, -(lo[1] + hi[1]) / 2, -lo[2]))
for d in pieces:
    me = bpy.data.meshes.new(d["name"]); keep = [k for k, f in enumerate(d["f"]) if len(set(f)) > 2]
    me.from_pydata([place @ Vector(v) for v in d["v"]], [], [d["f"][k] for k in keep]); uv = me.uv_layers.new(name="UVMap")
    for p, k in zip(me.polygons, keep):
        for l, q in zip(p.loop_indices, d["uf"][k]): uv.data[l].uv = d["uv"][q]
    me.materials.append(m); o = bpy.data.objects.new(d["name"], me); sc.collection.objects.link(o); o.select_set(True); bpy.context.view_layer.objects.active = o
bpy.ops.object.join(); bpy.ops.object.shade_smooth_by_angle(angle=math.radians(35)); print("size", bpy.context.object.dimensions)
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "writing_desk.glb"), use_selection=True, export_format="GLB", export_image_format="AUTO", export_animations=False, export_apply=True)
