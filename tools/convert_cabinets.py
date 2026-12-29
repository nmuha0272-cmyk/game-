#!/usr/bin/env python3
"""Paints the three downloaded filing cabinets (they come plain white) and saves them for the game.

    BLENDER_PYTHON tools/convert_cabinets.py FilingCabinet_1.fbx FilingCabinet_2.fbx FilingCabinet_3.fbx [PREVIEW.png]

The shapes stay the same, only smaller (the tall one was 2 meters). Old chipped paint and
rust are baked onto each. Writes assets/models/cabinets/ (private: we don't know the license)."""
import os, sys
import bpy
from mathutils import Matrix, Vector

OUT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "assets", "models", "cabinets"))
os.makedirs(OUT, exist_ok=True)
PAINT = {2: (.075, .066, .043), 3: (.032, .048, .031), 4: (.045, .048, .046)}  # tan, green, grey
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.samples = 12; sc.render.bake.margin = 6
made = {}


def painted(paint, seed):
    m = bpy.data.materials.new("Paint"); m.use_nodes = True; t = m.node_tree; N, L = t.nodes, t.links; N.clear()
    def new(kind, **v):
        n = N.new(kind)
        for k, x in v.items(): setattr(n, k, x)
        return n
    def mix(a, b, f):
        n = new("ShaderNodeMix", data_type="RGBA"); L.new(f, n.inputs[0])
        for s, x in ((6, a), (7, b)):
            if isinstance(x, tuple): n.inputs[s].default_value = (*x, 1)
            else: L.new(x, n.inputs[s])
        return n.outputs[2]
    def ramp(x, lo, hi):
        n = new("ShaderNodeMapRange", interpolation_type="SMOOTHSTEP"); L.new(x, n.inputs[0]); n.inputs[1].default_value = lo; n.inputs[2].default_value = hi; return n.outputs[0]
    def noise(scale, stretch=(1, 1, 1)):
        g = new("ShaderNodeMapping"); L.new(where.outputs["Object"], g.inputs[0]); g.inputs[1].default_value = (seed, seed * 2, 0); g.inputs[3].default_value = stretch
        n = new("ShaderNodeTexNoise"); n.inputs["Scale"].default_value = scale; n.inputs["Detail"].default_value = 8; L.new(g.outputs[0], n.inputs["Vector"]); return n.outputs[0]
    def math(op, a, b):
        n = new("ShaderNodeMath", operation=op)
        for s, x in enumerate((a, b)):
            if isinstance(x, (int, float)): n.inputs[s].default_value = x
            else: L.new(x, n.inputs[s])
        return n.outputs[0]
    where = new("ShaderNodeTexCoord")
    geo = new("ShaderNodeNewGeometry"); bev = new("ShaderNodeBevel", samples=8); bev.inputs[0].default_value = .012
    dot = new("ShaderNodeVectorMath", operation="DOT_PRODUCT"); L.new(geo.outputs["Normal"], dot.inputs[0]); L.new(bev.outputs[0], dot.inputs[1])
    edge = ramp(dot.outputs["Value"], .995, .80)
    ao = new("ShaderNodeAmbientOcclusion", samples=8); ao.inputs["Distance"].default_value = .05
    xyz = new("ShaderNodeSeparateXYZ"); L.new(where.outputs["Object"], xyz.inputs[0])
    low = ramp(xyz.outputs[2], .35, .0)
    big, fine, runs = noise(5), noise(38), noise(9, (1, 1, .12))
    chips = ramp(math("ADD", math("MULTIPLY", edge, .33), fine), .66, .74)
    rust = ramp(math("ADD", math("ADD", big, math("MULTIPLY", low, .17)), math("MULTIPLY", fine, .12)), .69, .79)
    base = mix(tuple(c * .72 for c in paint), tuple(c * 1.25 for c in paint), ramp(big, .3, .7))
    base = mix(base, tuple(c * .45 for c in paint), math("MULTIPLY", ramp(runs, .52, .75), .6))
    base = mix(base, (.05, .045, .04), chips)
    base = mix(base, mix((.05, .02, .01), (.105, .044, .018), ramp(fine, .35, .65)), rust)
    dirt = ramp(ao.outputs["AO"], .35, .95)
    base = mix((.012, .011, .009), base, dirt)
    rough = math("ADD", .42, math("ADD", math("MULTIPLY", rust, .45), math("MULTIPLY", big, .15)))
    e = new("ShaderNodeEmission"); o = new("ShaderNodeOutputMaterial"); L.new(e.outputs[0], o.inputs[0])
    pic = new("ShaderNodeTexImage"); N.active = pic
    return m, e, pic, base, rough


for path in sys.argv[1:4]:
    bpy.ops.object.select_all(action="DESELECT")
    bpy.ops.import_scene.fbx(filepath=path); ob = bpy.context.selected_objects[0]; bpy.context.view_layer.objects.active = ob
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    n = round((ob.dimensions.z - .15) / .46)
    ob.data.transform(Matrix.Diagonal((.9, .9, .72, 1))); ob.name = f"cabinet_{n}"
    m, emit, pic, base, rough = painted(PAINT[n], n * 3.7); ob.data.materials[0] = m; links = m.node_tree.links; got = {}
    for what, sock, space in (("colour", base, "sRGB"), ("rough", rough, "Non-Color")):
        im = bpy.data.images.new(f"cabinet_{n}_{what}", 1024, 1024); im.colorspace_settings.name = space
        pic.image = im; links.new(sock, emit.inputs[0]); bpy.ops.object.bake(type="EMIT"); im.pack(); got[what] = im
    f = bpy.data.materials.new(f"cabinet_{n}"); f.use_nodes = True; t = f.node_tree; b = t.nodes["Principled BSDF"]; b.inputs["Metallic"].default_value = .25
    c = t.nodes.new("ShaderNodeTexImage"); c.image = got["colour"]; t.links.new(c.outputs[0], b.inputs["Base Color"])
    r = t.nodes.new("ShaderNodeTexImage"); r.image = got["rough"]; s = t.nodes.new("ShaderNodeSeparateColor"); t.links.new(r.outputs[0], s.inputs[0]); t.links.new(s.outputs[1], b.inputs["Roughness"])
    ob.data.materials[0] = f; made[n] = ob; ob.hide_render = True; print("cabinet", n, [round(v, 3) for v in ob.dimensions])


def save(name, obs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs: o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), use_selection=True, export_format="GLB", export_image_format="JPEG", export_image_quality=88, export_animations=False)


for n, ob in made.items(): save(f"cabinet_{n}", [ob])
# the heavy one the Guard pushes: two tall ones side by side
two = [made[4].copy(), made[4].copy()]
for k, o in enumerate(two): sc.collection.objects.link(o); o.location.x = (k - .5) * .464; o.scale.y = .86
save("cabinet_pair", two)
for o in list(made.values()) + two: o.hide_render = False
if len(sys.argv) > 4:
    for k, n in enumerate(made): made[n].location.x = 1.0 + k * .7
    w = bpy.data.worlds.new("w"); w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.6, .6, .65, 1); sc.world = w
    l = bpy.data.lights.new("s", "SUN"); l.energy = 3; lo = bpy.data.objects.new("s", l); lo.rotation_euler = (.8, .3, .6); sc.collection.objects.link(lo)
    c = bpy.data.cameras.new("c"); co = bpy.data.objects.new("c", c); sc.collection.objects.link(co); sc.camera = co; c.lens = 45
    co.location = (2.4, -4, 1.5); co.rotation_euler = (Vector((1.2, 0, .68)) - co.location).to_track_quat("-Z", "Y").to_euler()
    sc.render.resolution_x = 1100; sc.render.resolution_y = 640; sc.render.filepath = sys.argv[4]; bpy.ops.render.render(write_still=True)
