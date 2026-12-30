#!/usr/bin/env python3
"""Paints the downloaded broken desk (it comes without pictures) and saves it for the game.

    BLENDER_PYTHON tools/convert_desk.py Old_Desk.fbx [PREVIEW.png]

The shapes stay the same, only a little bigger, so things on top still sit at 0.9 m. Dark
veneer with chipped edges, cup rings, dirt in the corners and rusty handles. Writes
desk.glb and desk_mirrored.glb to assets/models/desk/ (private: we don't know the license)."""
import os, sys
import bpy
from mathutils import Matrix, Vector

OUT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "assets", "models", "desk")); os.makedirs(OUT, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.samples = 10; sc.render.bake.margin = 8
bpy.ops.import_scene.fbx(filepath=sys.argv[1]); bpy.context.view_layer.update()
groups = {"wood": [], "metal": [], "glass": []}
for o in [o for o in bpy.data.objects if o.type == "MESH"]:
    M = o.matrix_world.copy(); o.parent = None; o.data = o.data.copy(); o.data.transform(M); o.matrix_world = Matrix()
    if M.determinant() < 0: o.data.flip_normals()
    glassy = len(o.data.materials) == 1 and "Glass" in o.data.materials[0].name
    groups["glass" if glassy or o.name == "glass_001_mesh" else "metal" if o.name.startswith(("handle", "latch")) else "wood"].append(o)
P = [v.co for g in groups.values() for o in g for v in o.data.vertices]
lo = Vector([min(p[i] for p in P) for i in range(3)]); hi = Vector([max(p[i] for p in P) for i in range(3)])
fit = Matrix.Diagonal((1.6 / (hi.x - lo.x), .8 / (hi.y - lo.y), .9 / hi.z, 1)) @ Matrix.Translation((-(lo.x + hi.x) / 2, -(lo.y + hi.y) / 2, 0))
ob = {}
for k, g in groups.items():
    bpy.ops.object.select_all(action="DESELECT")
    for o in g: o.select_set(True)
    bpy.context.view_layer.objects.active = g[0]; bpy.ops.object.join(); o = bpy.context.view_layer.objects.active; o.name = k; o.data.transform(fit); o.data.materials.clear(); ob[k] = o; print(k, len(o.data.vertices))
w = ob["wood"]; bpy.ops.object.select_all(action="DESELECT"); w.select_set(True); bpy.context.view_layer.objects.active = w
bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=.004); bpy.ops.object.mode_set(mode="OBJECT")

m = bpy.data.materials.new("Veneer"); m.use_nodes = True; t = m.node_tree; N, L = t.nodes, t.links; N.clear(); w.data.materials.append(m)
def new(kind, **v):
    n = N.new(kind)
    for k, x in v.items(): setattr(n, k, x)
    return n
def mix(a, b, f):
    n = new("ShaderNodeMix", data_type="RGBA")
    if isinstance(f, float): n.inputs[0].default_value = f
    else: L.new(f, n.inputs[0])
    for s, x in ((6, a), (7, b)):
        if isinstance(x, tuple): n.inputs[s].default_value = (*x, 1)
        else: L.new(x, n.inputs[s])
    return n.outputs[2]
def ramp(x, a, b):
    n = new("ShaderNodeMapRange", interpolation_type="SMOOTHSTEP"); L.new(x, n.inputs[0]); n.inputs[1].default_value = a; n.inputs[2].default_value = b; return n.outputs[0]
def math(op, a, b=0.0):
    n = new("ShaderNodeMath", operation=op)
    for s, x in enumerate((a, b)):
        if isinstance(x, (int, float)): n.inputs[s].default_value = x
        else: L.new(x, n.inputs[s])
    return n.outputs[0]
where = new("ShaderNodeTexCoord")
def noise(scale, stretch=(1, 1, 1), detail=8):
    g = new("ShaderNodeMapping"); L.new(where.outputs["Object"], g.inputs[0]); g.inputs[3].default_value = stretch
    n = new("ShaderNodeTexNoise"); n.inputs["Scale"].default_value = scale; n.inputs["Detail"].default_value = detail; n.inputs["Distortion"].default_value = .35; L.new(g.outputs[0], n.inputs["Vector"]); return n.outputs[0]
def pick(a, b, f):  # one grain or the other, by which way the board faces
    return math("ADD", math("MULTIPLY", a, math("SUBTRACT", 1.0, f)), math("MULTIPLY", b, f))
geo = new("ShaderNodeNewGeometry"); bev = new("ShaderNodeBevel", samples=8); bev.inputs[0].default_value = .010
dot = new("ShaderNodeVectorMath", operation="DOT_PRODUCT"); L.new(geo.outputs["Normal"], dot.inputs[0]); L.new(bev.outputs[0], dot.inputs[1])
edge = ramp(dot.outputs["Value"], .995, .78)
nx = new("ShaderNodeSeparateXYZ"); L.new(geo.outputs["Normal"], nx.inputs[0]); side = ramp(math("ABSOLUTE", nx.outputs[0]), .4, .6); up = ramp(nx.outputs[2], .8, .95)
xyz = new("ShaderNodeSeparateXYZ"); L.new(where.outputs["Object"], xyz.inputs[0]); top = math("MULTIPLY", up, ramp(xyz.outputs[2], .86, .885))
grain = pick(noise(26, (.045, 1, 1)), noise(26, (1, 1, .045)), side); fibre = pick(noise(150, (.02, 1, 1), 3), noise(150, (1, 1, .02), 3), side)
big, fine = noise(4.5), noise(42); ao = new("ShaderNodeAmbientOcclusion", samples=8); ao.inputs["Distance"].default_value = .07
base = mix((.036, .017, .0085), (.115, .058, .027), ramp(grain, .33, .68)); base = mix(base, (.022, .011, .006), math("MULTIPLY", ramp(fibre, .55, .72), .55))
base = mix(base, (.20, .125, .068), math("MULTIPLY", math("MULTIPLY", top, ramp(big, .42, .70)), .38))      # the top has faded where people worked
for x, y, r in ((-.42, .12, .044), (-.33, .05, .044), (.30, -.12, .05), (.12, .2, .041), (.52, .18, .06)):   # cup rings
    dx, dy = math("SUBTRACT", xyz.outputs[0], x), math("SUBTRACT", xyz.outputs[1], y); d = math("SQRT", math("ADD", math("MULTIPLY", dx, dx), math("MULTIPLY", dy, dy)))
    ring = ramp(math("ABSOLUTE", math("SUBTRACT", d, r)), .0045, .0015); base = mix(base, (.012, .006, .004), math("MULTIPLY", math("MULTIPLY", ring, top), math("MULTIPLY", ramp(fine, .3, .55), .8)))
chip = ramp(math("ADD", math("MULTIPLY", edge, .36), fine), .70, .76); base = mix(base, mix((.24, .165, .095), (.15, .10, .058), ramp(fibre, .4, .6)), chip)  # pale chipboard under the veneer
low = ramp(xyz.outputs[2], .22, .0); base = mix(base, (.018, .015, .011), math("MULTIPLY", math("ADD", low, ramp(big, .60, .75)), .55))
base = mix((.007, .0055, .004), base, ramp(ao.outputs["AO"], .30, .95))
rough = math("ADD", math("ADD", .40, math("MULTIPLY", chip, .45)), math("ADD", math("MULTIPLY", big, .28), math("MULTIPLY", low, .2)))
e = new("ShaderNodeEmission"); out = new("ShaderNodeOutputMaterial"); L.new(e.outputs[0], out.inputs[0]); pic = new("ShaderNodeTexImage"); N.active = pic; got = {}
for what, sock, space in (("colour", base, "sRGB"), ("rough", rough, "Non-Color")):
    im = bpy.data.images.new(f"desk_{what}", 2048 if what == "colour" else 1024, 2048 if what == "colour" else 1024); im.colorspace_settings.name = space
    pic.image = im; L.new(sock, e.inputs[0]); bpy.ops.object.bake(type="EMIT"); im.pack(); got[what] = im
f = bpy.data.materials.new("desk_veneer"); f.use_nodes = True; t = f.node_tree; b = t.nodes["Principled BSDF"]
c = t.nodes.new("ShaderNodeTexImage"); c.image = got["colour"]; t.links.new(c.outputs[0], b.inputs["Base Color"])
r = t.nodes.new("ShaderNodeTexImage"); r.image = got["rough"]; s = t.nodes.new("ShaderNodeSeparateColor"); t.links.new(r.outputs[0], s.inputs[0]); t.links.new(s.outputs[1], b.inputs["Roughness"]); w.data.materials[0] = f
for k, col, ro, me, al in (("metal", (.17, .13, .09), .5, .8, 1), ("glass", (.10, .13, .10), .22, 0, .45)):
    q = bpy.data.materials.new("desk_" + k); q.use_nodes = True; b = q.node_tree.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value = (*col, 1); b.inputs["Roughness"].default_value = ro; b.inputs["Metallic"].default_value = me; b.inputs["Alpha"].default_value = al; ob[k].data.materials.append(q)
def save(name):
    bpy.ops.object.select_all(action="SELECT"); bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), use_selection=True, export_format="GLB", export_image_format="JPEG", export_image_quality=88, export_animations=False)
save("desk")
if len(sys.argv) > 2:
    wd = bpy.data.worlds.new("w"); wd.use_nodes = True; wd.node_tree.nodes["Background"].inputs[0].default_value = (.45, .46, .5, 1); sc.world = wd
    l = bpy.data.lights.new("s", "SUN"); l.energy = 3; lo_ = bpy.data.objects.new("s", l); lo_.rotation_euler = (.8, .3, .5); sc.collection.objects.link(lo_)
    ca = bpy.data.cameras.new("c"); co = bpy.data.objects.new("c", ca); sc.collection.objects.link(co); sc.camera = co; ca.lens = 50; sc.cycles.samples = 24
    co.location = (1.5, -2.5, 1.7); co.rotation_euler = (Vector((0, 0, .45)) - co.location).to_track_quat("-Z", "Y").to_euler()
    sc.render.resolution_x = 1000; sc.render.resolution_y = 700; sc.render.filepath = sys.argv[2]; bpy.ops.render.render(write_still=True); bpy.data.objects.remove(co); bpy.data.objects.remove(lo_)
for o in ob.values(): o.data.transform(Matrix.Diagonal((-1, 1, 1, 1))); o.data.flip_normals()
save("desk_mirrored")
