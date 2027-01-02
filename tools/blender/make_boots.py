"""The military boots (the user's Military-boots.obj): a worn pair, painted as old black leather.
Their own pictures never came, so the wear is painted from the shape.  <file.obj> <out.glb>"""
import sys
import bpy
import math
from mathutils import Vector, noise

LOOK = {  # colour, worn colour, roughness
    "boot": ((0.030, 0.024, 0.019), (0.13, 0.095, 0.065), 0.5), "tongue": ((0.026, 0.021, 0.017), (0.09, 0.07, 0.05), 0.65),
    "sole": ((0.016, 0.015, 0.014), (0.11, 0.09, 0.065), 0.9), "laces": ((0.05, 0.044, 0.034), (0.10, 0.085, 0.06), 0.95),
    "lace_loops": ((0.10, 0.09, 0.07), (0.16, 0.08, 0.035), 0.45)}
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.wm.obj_import(filepath=sys.argv[1])
parts = [o for o in bpy.data.objects if o.type == "MESH"]
for o in parts:
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
low = min(v.co.z for o in parts for v in o.data.vertices)
for o in parts:
    me = o.data
    kind = me.materials[0].name.split(".")[0]
    base, worn, rough = LOOK[kind]
    m = bpy.data.materials.new("Boots_" + kind)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = 0.8 if kind == "lace_loops" else 0.0
    col = m.node_tree.nodes.new("ShaderNodeVertexColor")
    col.layer_name = "Col"
    m.node_tree.links.new(col.outputs["Color"], b.inputs["Base Color"])
    me.materials.clear()
    me.materials.append(m)
    around = [[] for _ in me.vertices]
    for e in me.edges:
        a, c = e.vertices
        around[a].append(c)
        around[c].append(a)
    layer = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    for v in me.vertices:
        p = v.co
        mid = sum((me.vertices[i].co for i in around[v.index]), Vector()) / max(1, len(around[v.index]))
        edge = max(0.0, min(1.0, (p - mid).dot(v.normal) * 900))  # raised edges rub bare first
        n = noise.fractal(p * 28, 1.0, 2.0, 4) * 0.5 + 0.5
        dust = max(0.0, 1.0 - (p.z - low) / 0.09) * (0.35 + 0.5 * n)
        k = max(0.0, min(1.0, edge * 0.7 * n + dust * 0.8 + max(0.0, n - 0.68) * 1.2))
        layer.data[v.index].color = [base[i] * (0.8 + 0.4 * n) * (1 - k) + worn[i] * k for i in range(3)] + [1]
    if kind == "tongue":  # Godot leaves the painted colours off the first material: give that one a plain colour
        m.node_tree.links.remove(b.inputs["Base Color"].links[0])
        b.inputs["Base Color"].default_value = (*base, 1)
        for v in me.vertices:
            layer.data[v.index].color = (1, 1, 1, 1)
    me.color_attributes.render_color_index = 0
    for uv in list(me.uv_layers):
        me.uv_layers.remove(uv)
bpy.ops.object.join()
one = bpy.context.view_layer.objects.active
xs = [v.co.x for v in one.data.vertices]
ys = [v.co.y for v in one.data.vertices]
one.data.transform(__import__("mathutils").Matrix.Translation((-(min(xs) + max(xs)) / 2, -(min(ys) + max(ys)) / 2, -low)))
one.name = "BootR"
two = one.copy()  # the other foot is the mirror; it has tipped over
two.data = one.data.copy()
two.data.transform(__import__("mathutils").Matrix.Scale(-1, 4, (1, 0, 0)))
two.data.flip_normals()
two.name = "BootL"
bpy.context.scene.collection.objects.link(two)
one.location.x = 0.08
two.rotation_euler = (0, math.radians(-90), math.radians(24))
two.location = (-0.12, -0.03, 0.061)
bpy.ops.export_scene.gltf(filepath=sys.argv[2], export_format="GLB", export_vertex_color="ACTIVE", export_all_vertex_colors=False)
print("DONE", len(one.data.polygons) * 2)
