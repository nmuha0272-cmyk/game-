#!/usr/bin/env python3
"""Turns "Old Study Table Setup" by MAIESHA RAHMAN (CC-BY-4.0) into the game's desk.

    BLENDER_PYTHON tools/convert_desk.py FOLDER OUT_PREVIEW.png

FOLDER holds scene.gltf, scene.bin and in/<part><B|M|N|E>.webp (colour, metal/rough,
normal, glow). Changes from the original: smaller pictures, real book covers swapped
for plain cloth ones, the drink logo taken off the cans. Writes assets/models/study/.
"""
import json, math, os, sys
import bpy, numpy as np
from mathutils import Matrix, Vector

SRC, PREVIEW = sys.argv[1], (sys.argv[2] if len(sys.argv) > 2 else "")
OUT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "assets", "models", "study"))
os.makedirs(OUT, exist_ok=True)
# material number in the gltf: (our name, pictures, size, plain colour when there's no picture)
PARTS = {0: ("table", "tab", 1024, None), 1: ("lamp", "lamp", 1024, None), 2: ("clock", "clk", 1024, None),
         3: ("tv_front", "tva", 1024, None), 4: ("tv_trim", "tvt", 512, (0.05, 0.045, 0.04)),
         5: ("tv_back", "tvb", 1024, None), 6: ("tv_sides", "tvc", 1024, None), 7: ("tv_screen", "scr", 512, None),
         8: ("can", "can", 512, None), 9: ("clipboard", "clip", 512, None), 10: ("books", "book", 1024, None),
         11: ("chair", "chr", 1024, None)}


def pixels(img):
    a = np.empty(img.size[0] * img.size[1] * 4, np.float32); img.pixels.foreach_get(a)
    return a.reshape(img.size[1], img.size[0], 4)


def plain_books(a):
    """Every cover (a block between the grey gaps) becomes one faded cloth colour with worn edges."""
    h, w = a.shape[:2]
    cols = [(0.0, 0.2075), (0.2075, 0.4135), (0.4135, 0.62), (0.62, 0.8265)]
    cloth = [(.16, .05, .04), (.05, .09, .07), (.07, .08, .13), (.15, .10, .05), (.09, .06, .05), (.13, .12, .10), (.04, .05, .06)]
    rng = np.random.default_rng(3); n = 0
    pages = a[int(h * .005):int(h * .045), int(w * .23):int(w * .93)].copy()
    out = a.copy(); out[:] = (.12, .10, .08, 1)
    noise = rng.random((h, w)); fine = (noise + np.roll(noise, 1, 0) + np.roll(noise, 1, 1)) / 3
    big = np.kron(rng.random((h // 32 + 1, w // 32 + 1)), np.ones((32, 32)))[:h, :w]
    for _ in range(40): big = (big + np.roll(big, 1, 0) + np.roll(big, -1, 0) + np.roll(big, 1, 1) + np.roll(big, -1, 1)) / 5
    for x0, x1 in cols:
        for k in range(7):
            y0, y1 = 1 - (k + 1) / 7.0, 1 - k / 7.0
            sl = (slice(int(y0 * h), int(y1 * h)), slice(int(x0 * w), int(x1 * w)))
            c = np.array(cloth[(n * 3 + k) % len(cloth)]) * rng.uniform(.8, 1.3); n += 1
            shade = (.75 + .35 * fine[sl] + .9 * (big[sl] - .5))[..., None]
            out[sl][..., :3] = np.clip(c * shade * 1.6, 0, 1)
            ww = sl[1].stop - sl[1].start; mid = sl[1].start + ww // 2
            for s in (-1, 1):  # two gold lines on the spine
                for at in (.2, .8):
                    y = sl[0].start + int((sl[0].stop - sl[0].start) * at)
                    out[y:y + max(h // 340, 2), mid - ww // 22:mid + ww // 22, :3] = (.42, .33, .16)
    out[int(h * .005):int(h * .045), int(w * .23):int(w * .93)] = pages * (.8, .72, .58, 1)
    return out


def no_logo(a):
    red = a[..., 0] > a[..., 1] + .06
    for _ in range(3): red = red | np.roll(red, 1, 0) | np.roll(red, -1, 0) | np.roll(red, 1, 1) | np.roll(red, -1, 1)
    a[red, :3] = np.median(a[~red][:, :3], 0)
    return a


def picture(key, kind, size, colour_data):
    path = os.path.join(SRC, "in", key + kind + ".webp")
    if not os.path.exists(path): return None
    img = bpy.data.images.load(path)
    a = pixels(img)
    if key + kind == "bookB": a = plain_books(a)
    if key + kind == "canB": a = no_logo(a)
    if key != "clk" or kind != "B": a[..., 3] = 1
    new = bpy.data.images.new(key + kind, img.size[0], img.size[1], alpha=False)
    new.colorspace_settings.name = "sRGB" if colour_data else "Non-Color"
    new.pixels.foreach_set(a.ravel()); new.scale(size, size); new.pack()
    return new


bpy.ops.wm.read_factory_settings(use_empty=True)
g = json.load(open(os.path.join(SRC, "scene.gltf")))
for key in ("images", "textures", "samplers"): g.pop(key, None)
g["materials"] = [{"name": "m%d" % k} for k in range(12)]
g.pop("extensionsUsed", None)
tmp = os.path.join(SRC, "bare.gltf"); json.dump(g, open(tmp, "w"))
bpy.ops.import_scene.gltf(filepath=tmp)
for k, (name, key, size, colour) in PARTS.items():
    mat = next(m for m in bpy.data.materials if m.name == "m%d" % k); mat.name = "study_" + name
    mat.use_nodes = True; nt = mat.node_tree; b = nt.nodes["Principled BSDF"]

    def tex(kind, srgb):
        img = picture(key, kind, size, srgb)
        if img is None: return None
        t = nt.nodes.new("ShaderNodeTexImage"); t.image = img; return t
    t = tex("B", True)
    if t: nt.links.new(t.outputs[0], b.inputs["Base Color"])
    else: b.inputs["Base Color"].default_value = (*colour, 1)
    t = tex("M", False)
    if t:
        sep = nt.nodes.new("ShaderNodeSeparateColor"); nt.links.new(t.outputs[0], sep.inputs[0])
        nt.links.new(sep.outputs[1], b.inputs["Roughness"]); nt.links.new(sep.outputs[2], b.inputs["Metallic"])
    else: b.inputs["Roughness"].default_value = .55
    t = tex("N", False)
    if t:
        nm = nt.nodes.new("ShaderNodeNormalMap"); nt.links.new(t.outputs[0], nm.inputs["Color"]); nt.links.new(nm.outputs[0], b.inputs["Normal"])
# the clock's glass would hide its face (its see-through part is lost in a small JPEG): take it off
import bmesh
for o in bpy.data.objects:
    if o.type == "MESH" and o.data.materials[0].name == "study_clock":
        bm = bmesh.new(); bm.from_mesh(o.data); uv = bm.loops.layers.uv[0]
        glass = [f for f in bm.faces if (sum((l[uv].uv for l in f.loops), Vector((0, 0))) / len(f.loops) - Vector((.156, .158))).length < .155]
        print("GLASS", len(glass)); bmesh.ops.delete(bm, geom=glass, context="FACES"); bm.to_mesh(o.data)
# flatten: one object per thing, real world size (the seat of the chair at 45 cm)
things = {}
for o in [o for o in bpy.data.objects if o.type == "MESH"]:
    n = o.data.materials[0].name.replace("study_", ""); n = "tv" if n.startswith("tv_") else n
    things.setdefault(n, []).append(o)
for n, obs in things.items():
    for o in obs:
        m = o.matrix_world.copy(); o.parent = None; o.matrix_world = Matrix.Scale(0.01, 4) @ m  # centimetres to meters
for o in [o for o in bpy.data.objects if o.type != "MESH"]: bpy.data.objects.remove(o)
def box(obs):
    p = [o.matrix_world @ Vector(c) for o in obs for c in o.bound_box]
    return Vector([min(q[i] for q in p) for i in range(3)]), Vector([max(q[i] for q in p) for i in range(3)])
for n, obs in things.items(): a, b_ = box(obs); print("SIZE", n, len(obs), [round(v, 3) for v in a], [round(v, 3) for v in b_])
for n, obs in things.items():
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs: o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    if len(obs) > 1: bpy.ops.object.join()
    bpy.context.view_layer.objects.active.name = n
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "study_desk.glb"), export_image_format="JPEG", export_jpeg_quality=88)
if PREVIEW:
    a, b_ = box([o for o in bpy.data.objects if o.type == "MESH"]); mid = (a + b_) / 2; size = (b_ - a).length
    s = bpy.context.scene; s.render.engine = "CYCLES"; s.cycles.samples = 16; s.render.resolution_x = 1400; s.render.resolution_y = 900
    w = bpy.data.worlds.new("w"); s.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.7, .7, .75, 1)
    l = bpy.data.lights.new("s", "SUN"); l.energy = 3; o = bpy.data.objects.new("s", l); o.rotation_euler = (.6, .2, .4); s.collection.objects.link(o)
    c = bpy.data.cameras.new("c"); c.lens = 45; o = bpy.data.objects.new("c", c); s.collection.objects.link(o); s.camera = o
    for k, d in enumerate([Vector((.5, -1, .55)), Vector((-.5, 1, .55))]):
        o.location = mid + d.normalized() * size * 1.35; o.rotation_euler = (mid - o.location).to_track_quat("-Z", "Y").to_euler()
        s.render.filepath = PREVIEW.replace(".png", "%d.png" % k); bpy.ops.render.render(write_still=True)
