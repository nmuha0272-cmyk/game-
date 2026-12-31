"""Builds our own models for the things you find in Chapter 1 (crowbar, med kit, reel tape, fuel
can, gas mask, flare, pouch, backpack) and puts them in assets/models/item_pack.
Needs Blender's Python module:  pip install bpy numpy scipy  then  python tools/make_items.py"""
import math, os, sys
import bpy
import bmesh
import numpy as np
from scipy.ndimage import gaussian_filter
from mathutils import Vector

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "models", "item_pack")
rng = np.random.default_rng(7)
V = Vector


def noise(size, *blurs):
    total = np.zeros((size, size))
    for blur, much in blurs:
        layer = gaussian_filter(rng.standard_normal((size, size)), blur, mode="wrap")
        total += much * layer / layer.std()
    return total / total.std()


_mats = {}


def mat(name, color, wear=None, much=0.2, rough=0.6, metal=0.0, weave=False, grime=0.35, alpha=1.0, glow=0.0):
    """A worn material: its color, darker dirt, and patches where `wear` shows through."""
    if name in _mats:
        return _mats[name]
    n = 256
    base = np.ones((n, n, 3)) * np.array(color)
    base *= (1.0 + 0.07 * noise(n, (1, 1), (14, 1)))[..., None]
    dirt = np.clip(noise(n, (20, 1), (6, 0.6)) * 0.5 + 0.35, 0, 1)
    base *= (1.0 - grime * dirt)[..., None]
    if weave:
        y, x = np.mgrid[0:n, 0:n]
        base *= (0.86 + 0.14 * np.sin(x * math.pi / 2) * np.sin(y * math.pi / 2))[..., None]
    if wear is not None:
        chips = noise(n, (2, 0.8), (7, 1), (1, 0.3))
        cut = np.quantile(chips, 1.0 - much)
        mask = np.clip((chips - cut) * 5, 0, 1)[..., None]
        w = np.array(wear) * (1 + 0.25 * noise(n, (1.5, 1), (5, 1)))[..., None]
        base = base * (1 - mask) + w * mask
    img = bpy.data.images.new(name, n, n)
    px = np.ones((n, n, 4), np.float32)
    px[..., :3] = np.clip(base, 0, 1)
    img.pixels.foreach_set(px.ravel())
    img.pack()
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    t = m.node_tree.nodes.new("ShaderNodeTexImage")
    t.image = img
    m.node_tree.links.new(t.outputs[0], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if glow:
        b.inputs["Emission Color"].default_value = (*color, 1)
        b.inputs["Emission Strength"].default_value = glow
    _mats[name] = m
    return m


def add(bm, m, smooth=True, bevel=0.0, seg=2):
    me = bpy.data.meshes.new("part")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if bevel:
        sharp = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle() > 0.7]
        bmesh.ops.bevel(bm, geom=sharp, offset=bevel, segments=seg, affect="EDGES", profile=0.5)
    uv = bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:  # flat projection from the side each face looks at, 1 picture = 16 cm
        a = max(range(3), key=lambda i: abs(f.normal[i]))
        u, v = [i for i in range(3) if i != a]
        for loop in f.loops:
            loop[uv].uv = (loop.vert.co[u] / 0.16, loop.vert.co[v] / 0.16)
        f.smooth = smooth
    bm.to_mesh(me)
    bm.free()
    me.materials.append(m)
    ob = bpy.data.objects.new("part", me)
    bpy.context.collection.objects.link(ob)
    if smooth:
        bpy.context.view_layer.objects.active = ob
        ob.select_set(True)
        bpy.ops.object.shade_smooth_by_angle(angle=math.radians(38))
        ob.select_set(False)
    return ob


def box(size, at, m, bevel=0.004, turn=(0, 0, 0), seg=2, puff=0.0):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = V((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
    if puff:  # soft, stuffed cloth: more points, pushed out in the middle
        bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=6, use_grid_fill=True)
        for v in bm.verts:
            q = [abs(v.co[i]) / (size[i] / 2) for i in range(3)]
            for i in range(3):
                j, k = [w for w in range(3) if w != i]
                if q[i] > 0.99:
                    v.co[i] *= 1 + puff * (1 - q[j] ** 2) * (1 - q[k] ** 2)
            v.co *= 1 + 0.012 * math.sin(v.co.x * 90 + v.co.z * 70) * puff * 5
    ob = add(bm, m, True, bevel, seg)
    ob.location = at
    ob.rotation_euler = [math.radians(t) for t in turn]
    return ob


def rod(r, length, at, m, turn=(0, 0, 0), r2=None, sides=28, bevel=0.0):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=sides, radius1=r, radius2=r if r2 is None else r2, depth=length)
    ob = add(bm, m, True, bevel)
    ob.location = at
    ob.rotation_euler = [math.radians(t) for t in turn]
    return ob


def ring(r, thick, at, m, turn=(0, 0, 0), flat=1.0):
    pts = [(V((math.cos(a) * r, math.sin(a) * r, 0)), thick, thick * flat) for a in np.linspace(0, 2 * math.pi, 33)[:-1]]
    ob = sweep(pts, m, up=V((0, 0, 1)), sides=10, closed=True)
    ob.location = at
    ob.rotation_euler = [math.radians(t) for t in turn]
    return ob


def sweep(points, m, up=V((0, 1, 0)), sides=8, closed=False):
    """A bar along `points` [(place, half width along up, half thickness)]."""
    bm = bmesh.new()
    rows = []
    n = len(points)
    for i, (p, w, h) in enumerate(points):
        a = points[(i - 1) % n][0] if closed or i else p
        b = points[(i + 1) % n][0] if closed or i < n - 1 else p
        way = (b - a).normalized()
        side = way.cross(up).normalized()
        rows.append([bm.verts.new(p + up * math.cos(t) * w + side * math.sin(t) * h)
                     for t in [2 * math.pi * (k + 0.5) / sides for k in range(sides)]])
    for i in range(n if closed else n - 1):
        r, s = rows[i], rows[(i + 1) % n]
        for k in range(sides):
            bm.faces.new((r[k], r[(k + 1) % sides], s[(k + 1) % sides], s[k]))
    if not closed:
        bm.faces.new(rows[0])
        bm.faces.new(rows[-1])
    return add(bm, m)


def save(name):
    objs = [o for o in bpy.data.objects if o.type == "MESH"]
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    ob.name = name
    tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    path = os.path.join(OUT, name + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_image_format="JPEG", export_jpeg_quality=88)
    print(f"{name}: {tris} triangles, {os.path.getsize(path) // 1024} KB")
    bpy.ops.object.delete()


# Blender: x = across, -y = toward you (the front), z = up.
def crowbar():
    m = mat("crowbar_paint", (0.30, 0.035, 0.025), (0.17, 0.13, 0.11), 0.38, 0.5, 0.55)
    bare = mat("crowbar_steel", (0.30, 0.29, 0.28), (0.16, 0.09, 0.05), 0.3, 0.38, 0.9)
    r = 0.0105
    pts = [(V((0, 0, z)), r, r) for z in np.linspace(-0.25, 0.22, 8)]
    for a in np.linspace(12, 150, 12):  # the hook
        a = math.radians(a)
        pts.append((V((0.045 - 0.045 * math.cos(a), 0, 0.22 + 0.062 * math.sin(a))), r * (1 + 0.35 * a / 2.6), r * (1 - 0.28 * a / 2.6)))
    sweep(pts, m)
    end = pts[-1][0]
    way = (pts[-1][0] - pts[-2][0]).normalized()
    for s in (-1, 1):  # two claws with a gap for nails
        sweep([(end - way * 0.004 + V((0, s * 0.006, 0)), 0.0075, r * 0.72),
               (end + way * 0.022 + V((0.002, s * 0.0095, 0)), 0.0062, r * 0.5),
               (end + way * 0.048 + V((0.006, s * 0.0125, 0)), 0.0042, r * 0.14)], bare)
    low = V((0, 0, -0.25))  # the flat chisel end, bent a little
    sweep([(low + V((0, 0, 0.004)), r, r), (low + V((-0.004, 0, -0.022)), r * 1.25, r * 0.8),
           (low + V((-0.013, 0, -0.045)), r * 1.55, r * 0.45), (low + V((-0.024, 0, -0.066)), r * 1.7, r * 0.12)], bare)
    save("crowbar")


def medkit():
    # White cross on green: the first aid sign. (A red cross belongs to the Red Cross by law.)
    green = mat("medkit_green", (0.05, 0.24, 0.12), (0.5, 0.5, 0.45), 0.1, 0.45)
    white = mat("medkit_white", (0.78, 0.76, 0.7), (0.12, 0.26, 0.16), 0.08, 0.6)
    metal = mat("steel", (0.5, 0.5, 0.48), (0.24, 0.13, 0.07), 0.25, 0.4, 0.85)
    black = mat("rubber", (0.045, 0.045, 0.05), None, rough=0.75)
    box((0.2, 0.034, 0.122), (0, 0.0185, 0), green, 0.008, seg=3)
    box((0.2, 0.034, 0.122), (0, -0.0185, 0), green, 0.008, seg=3)
    box((0.203, 0.005, 0.125), (0, 0, 0), black, 0.002)
    box((0.074, 0.003, 0.024), (0, -0.0362, 0), white, 0.001)
    box((0.024, 0.0032, 0.074), (0, -0.0362, 0), white, 0.001)
    for x in (-0.062, 0.062):
        box((0.02, 0.012, 0.02), (x, -0.003, 0.063), metal, 0.002)
        box((0.02, 0.012, 0.006), (x, 0.003, -0.063), metal, 0.002)
    sweep([(V((x, 0, z)), 0.007, 0.0045) for x, z in ((-0.038, 0.058), (-0.036, 0.079), (-0.026, 0.087), (0.026, 0.087), (0.036, 0.079), (0.038, 0.058))], black)
    save("medkit")


def reel_tape():
    tin = mat("reel_tin", (0.52, 0.51, 0.47), (0.3, 0.2, 0.12), 0.16, 0.35, 0.8)
    brown = mat("reel_brown", (0.085, 0.042, 0.022), None, rough=0.32)
    label = mat("reel_label", (0.72, 0.66, 0.5), (0.4, 0.3, 0.18), 0.15, 0.85)
    dark = mat("rubber", (0.045, 0.045, 0.05))
    rod(0.058, 0.013, (0, 0, 0), brown, sides=48)
    for s in (-1, 1):  # each flange: a rim, a hub and three wide spokes, so the tape shows
        z = s * 0.0085
        ring(0.066, 0.0014, (0, 0, z), tin, flat=3.2)
        rod(0.024, 0.0026, (0, 0, z), tin, sides=32)
        for k in range(3):
            a = math.radians(120 * k + 30)
            box((0.044, 0.024, 0.0022), (math.cos(a) * 0.043, math.sin(a) * 0.043, z), tin, 0.0006, (0, 0, 120 * k + 30))
        rod(0.007, 0.0036, (0, 0, z), dark, sides=6)
    a = math.radians(30)
    box((0.03, 0.017, 0.001), (math.cos(a) * 0.044, math.sin(a) * 0.044, 0.0101), label, 0, (0, 0, 30))
    save("reel_tape")


def fuel_can():
    red = mat("can_red", (0.36, 0.035, 0.022), (0.2, 0.09, 0.045), 0.24, 0.5, 0.25)
    metal = mat("steel", (0.5, 0.5, 0.48))
    dark = mat("rubber", (0.045, 0.045, 0.05))
    yellow = mat("can_yellow", (0.62, 0.45, 0.06), (0.25, 0.12, 0.05), 0.25, 0.65)
    box((0.27, 0.074, 0.31), (0, 0.0375, 0), red, 0.022, seg=4)
    box((0.27, 0.074, 0.31), (0, -0.0375, 0), red, 0.022, seg=4)
    box((0.276, 0.007, 0.316), (0, 0, 0), red, 0.002)  # the welded seam
    for y in (-0.0755, 0.0755):  # the pressed X on both sides
        for t in (-47, 47):
            box((0.26, 0.007, 0.017), (0, y, -0.005), red, 0.003, (0, t, 0))
    box((0.105, 0.004, 0.056), (0, -0.0795, -0.005), yellow, 0.001)
    for y in (-0.045, 0, 0.045):  # three handles
        sweep([(V((x, y, z)), 0.0085, 0.0065) for x, z in ((-0.085, 0.148), (-0.076, 0.176), (-0.062, 0.184), (0.022, 0.184), (0.036, 0.176), (0.044, 0.148))], red)
    rod(0.022, 0.05, (0.1, 0, 0.168), red, (0, 28, 0), 0.02)
    rod(0.025, 0.018, (0.112, 0, 0.192), metal, (0, 28, 0), bevel=0.002)
    box((0.05, 0.014, 0.008), (0.098, 0, 0.206), metal, 0.002, (0, 28, 0))
    save("fuel_can")


def gas_mask():
    rubber = mat("mask_rubber", (0.075, 0.085, 0.07), (0.17, 0.16, 0.13), 0.12, 0.62)
    metal = mat("steel", (0.5, 0.5, 0.48))
    glass = mat("mask_glass", (0.05, 0.075, 0.07), (0.16, 0.18, 0.16), 0.1, 0.08, 0.3)
    can = mat("mask_can", (0.17, 0.2, 0.13), (0.3, 0.22, 0.13), 0.18, 0.5, 0.4)
    strap = mat("strap", (0.2, 0.17, 0.11), None, rough=0.95, weave=True)
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=36, v_segments=24, radius=1.0)
    for v in bm.verts:
        x, y, z = v.co
        narrow = 1.0 - 0.26 * max(-z, 0) ** 1.3
        front = -y
        nose = math.exp(-((x / 0.42) ** 2 + ((z + 0.35) / 0.5) ** 2)) if front > 0 else 0
        v.co = V((x * 0.078 * narrow, y * (0.062 if front > 0 else 0.03) - 0.024 * nose, z * 0.098))
    add(bm, rubber)
    for s in (-1, 1):
        rod(0.031, 0.02, (s * 0.034, -0.05, 0.026), rubber, (90, 0, s * 22), 0.028)
        ring(0.0265, 0.0035, (s * 0.0375, -0.0585, 0.026), metal, (90, 0, s * 22))
        rod(0.0255, 0.004, (s * 0.0372, -0.0578, 0.026), glass, (90, 0, s * 22))
        for z, back in ((0.055, 0.03), (0.0, 0.03)):
            sweep([(V((s * 0.066, -0.012, z)), 0.009, 0.0022), (V((s * 0.085, 0.012, z + 0.006)), 0.009, 0.0022), (V((s * 0.075, 0.045, z + 0.012)), 0.009, 0.0022), (V((s * 0.02, 0.066, z + 0.016)), 0.009, 0.0022), (V((0, 0.068, z + 0.017)), 0.009, 0.0022)], strap, up=V((0, 0, 1)))
            box((0.006, 0.016, 0.024), (s * 0.074, -0.004, z + 0.002), metal, 0.001, (0, 0, s * 40))
    rod(0.024, 0.026, (0, -0.088, -0.038), rubber, (78, 0, 0), 0.027)
    rod(0.036, 0.034, (0, -0.112, -0.043), can, (78, 0, 0), sides=36, bevel=0.003)
    for d in (0.102, 0.112, 0.122):
        ring(0.0362, 0.0014, (0, -d, -0.0415 - (d - 0.102) * 0.21), can, (78, 0, 0))
    rod(0.022, 0.003, (0, -0.1295, -0.0466), metal, (78, 0, 0))
    save("gas_mask")


def flare():
    red = mat("flare_red", (0.5, 0.045, 0.03), (0.62, 0.55, 0.45), 0.14, 0.8)
    cap = mat("flare_cap", (0.62, 0.5, 0.3), (0.3, 0.2, 0.12), 0.2, 0.85)
    white = mat("flare_print", (0.72, 0.68, 0.6), (0.45, 0.06, 0.04), 0.2, 0.85)
    rod(0.0165, 0.17, (0, 0, -0.02), red, bevel=0.0015)
    rod(0.0185, 0.052, (0, 0, 0.084), cap, bevel=0.002)
    rod(0.0168, 0.03, (0, 0, -0.03), white)
    for z in (-0.056, -0.006):
        ring(0.0167, 0.0009, (0, 0, z), white)
    rod(0.012, 0.006, (0, 0, 0.112), red)
    save("flare")


def cloth_bag(name, size, color, big):
    cloth = mat(name + "_cloth", color, None, rough=0.96, weave=True, grime=0.5)
    dark = mat(name + "_dark", tuple(c * 0.62 for c in color), None, rough=0.96, weave=True, grime=0.4)
    leather = mat("leather", (0.17, 0.085, 0.04), (0.3, 0.19, 0.11), 0.16, 0.6)
    brass = mat("brass", (0.55, 0.42, 0.17), (0.2, 0.13, 0.06), 0.3, 0.35, 0.9)
    w, d, h = size
    box((w, d, h), (0, 0, 0), cloth, 0.006, seg=2, puff=0.16)
    box((w * 1.03, d * 1.1, h * 0.12), (0, -d * 0.02, h * 0.5), dark, 0.008, seg=3, puff=0.1)  # flap over the top
    box((w * 1.0, d * 0.1, h * 0.42), (0, -d * 0.6, h * 0.31), dark, 0.004, (-4, 0, 0), puff=0.3)
    if big:
        box((w * 0.72, d * 0.34, h * 0.36), (0, -d * 0.68, -h * 0.24), cloth, 0.005, puff=0.2)
        box((w * 0.74, d * 0.38, h * 0.09), (0, -d * 0.69, -h * 0.07), dark, 0.005, puff=0.1)
        for s in (-1, 1):
            box((w * 0.16, d * 0.62, h * 0.4), (s * w * 0.56, 0, -h * 0.2), cloth, 0.005, puff=0.2)
            sweep([(V((s * w * 0.24, y * d, z * h)), 0.017, 0.004) for y, z in ((0.5, 0.42), (0.78, 0.34), (0.92, 0.05), (0.82, -0.25), (0.5, -0.42))], dark, up=V((1, 0, 0)))
        rod(d * 0.3, w * 1.08, (0, -d * 0.02, h * 0.66), mat("bedroll", (0.24, 0.2, 0.13), None, rough=0.98, weave=True, grime=0.5), (0, 90, 0), bevel=0.008)
        for s in (-1, 1):
            ring(d * 0.315, 0.003, (s * w * 0.26, -d * 0.02, h * 0.66), leather, (0, 90, 0), flat=2.6)
    else:
        for s in (-1, 1):
            sweep([(V((s * w * 0.28, d * y, h * z)), 0.013, 0.003) for y, z in ((0.55, 0.4), (0.75, 0.3), (0.75, -0.25), (0.55, -0.35))], leather, up=V((1, 0, 0)))
    for x in ((-0.24, 0.24) if big else (0,)):
        box((0.02 if big else 0.024, 0.005, h * 0.44), (x * w, -d * 0.7 if not big else -d * 0.71, h * 0.16), leather, 0.0015)
        box((0.03, 0.006, 0.024), (x * w, -d * (0.76 if not big else 0.75), h * 0.1), brass, 0.0015)
    save(name)


os.makedirs(OUT, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
crowbar(); medkit(); reel_tape(); fuel_can(); gas_mask(); flare()
cloth_bag("pouch", (0.165, 0.07, 0.12), (0.27, 0.21, 0.12), False)
cloth_bag("backpack", (0.25, 0.13, 0.3), (0.15, 0.18, 0.11), True)
