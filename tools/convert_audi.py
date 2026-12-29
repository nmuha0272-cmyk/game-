"""Makes the driving car out of "Audi A7 2017 - 3DS.3DS": assets/models/cars/car.glb.

    BLENDER_PYTHON tools/convert_audi.py "Audi A7 2017 - 3DS.3DS" assets/models/cars/car.glb [PREVIEW.png]

About 5 times lighter, dark maroon, the maker's logos and name taken off, a made-up plate.
The wheels, trunk lid, steering wheel and wipers are separate so the game can move them.
NOT for sale: this model is probably "Editorial" only. The files stay out of the repo.
"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, numpy as np
from mathutils import Matrix, Vector
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from read_3ds import parts

SOURCE, OUT = sys.argv[1], sys.argv[2]; PREVIEW = sys.argv[3] if len(sys.argv) > 3 else ""
SKIP = {"Audi Logos", "A7 Text", "Licanse Pl", "Rims011"}   # brand names, the old plate, loose hub caps
MIDDLE, SIDE, K, TALL = -169.0, -160.8, 5.3 / 604.0, 1.17   # car's middle, meters per unit, room for heads
HUB = np.array([-226.0, -205.3, 113.5])                     # the steering wheel
BUDGET = {"Tire005": 5000, "Rims010": 6000, "Seat": 18000, "In Door": 16000, "Grids": 12000, "Disc Brake": 1500, "Rear Seats": 8000, "Wheel Stee": 9000}
LOOKS = {"paint": ((.13, .012, .016), .35, .28, None, 1), "black": ((.014, .014, .015), 0, .55, None, 1), "chrome": ((.5, .5, .52), .95, .25, None, 1),
         "leather": ((.055, .036, .026), 0, .6, None, 1), "glass": ((.03, .035, .04), 0, .05, None, .24), "lens": ((.6, .62, .65), 0, .05, None, .16),
         "tail": ((.35, .008, .006), 0, .2, ((1, .03, .02), 1.2), 1), "light": ((1, 1, 1), 0, .3, ((1, .93, .8), 4), 1),
         "tire": ((.014, .014, .014), 0, .9, None, 1), "rim": ((.3, .3, .31), .9, .35, None, 1), "brake": ((.2, .19, .18), .7, .5, None, 1), "plate": ((.55, .55, .5), 0, .5, None, 1)}


def look(part, m):
    m = m.lower()
    if m == "car paint": return "paint"
    if m == "interior": return "leather" if part in ("Seat", "Rear Seats", "Arm Rest") else "black"
    if m == "glass": return "glass" if part == "Glasses" else "lens"
    if m == "stops": return "tail"
    if m == "lights" or (m == "white" and part == "Lights 0"): return "light"
    if m in ("alluminium", "carpaint", "white"): return "chrome"
    if m == "rims paint": return "rim"
    if m == "tire": return "tire"
    if m == "disc brake": return "brake"
    return "black"


bpy.ops.wm.read_factory_settings(use_empty=True)
mats = {}
for n, (c, metal, rough, glow, clear) in LOOKS.items():
    m = mats[n] = bpy.data.materials.new("car_" + n); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*c, 1); b.inputs["Metallic"].default_value = metal; b.inputs["Roughness"].default_value = rough; b.inputs["Alpha"].default_value = clear
    if glow: b.inputs["Emission Color"].default_value = (*glow[0], 1); b.inputs["Emission Strength"].default_value = glow[1]
    if clear < 1: m.blend_method = "BLEND"


def place(v, tall=True):
    """The file (front at -x, z up) -> Blender (front at -y): meters, standing on the ground."""
    return np.stack([-(v[:, 1] - SIDE) * K, (v[:, 0] - MIDDLE) * K, (v[:, 2] + .4) * K * (TALL if tall else 1)], 1)


def make(name, part, pts, tris, groups, budget=None):
    need, tris = np.unique(tris, return_inverse=True); tris = tris.reshape(-1, 3); pts = pts[need]   # only the points in use
    me = bpy.data.meshes.new(name); same, inv = np.unique(pts.round(4), axis=0, return_inverse=True); f = inv.ravel()[tris]
    which = np.zeros(len(f), int); used = []
    for m, ids in groups:
        l = look(part, m)
        if l not in used: used.append(l)
        which[ids[ids < len(f)]] = used.index(l)
    good = (f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 0] != f[:, 2]); f, which = f[good], which[good]
    me.from_pydata(same.tolist(), [], f.tolist()); [me.materials.append(mats[u]) for u in (used or ["black"])]
    if len(me.polygons) == len(which): me.polygons.foreach_set("material_index", which)
    ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob)
    n = budget or 4500
    if len(f) > n:
        d = ob.modifiers.new("less", "DECIMATE"); d.ratio = n / len(f)
    for p in me.polygons: p.use_smooth = True
    bpy.context.view_layer.objects.active = ob; bpy.ops.object.select_all(action="DESELECT"); ob.select_set(True)
    if ob.modifiers: bpy.ops.object.modifier_apply(modifier="less")
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(38)) if hasattr(bpy.ops.object, "shade_smooth_by_angle") else None
    return ob


def join(name, obs, pivot=None):
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs: o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    for o in obs: bpy.context.view_layer.objects.active = o; [bpy.ops.object.modifier_apply(modifier=m.name) for m in list(o.modifiers)]
    bpy.context.view_layer.objects.active = obs[0]
    if len(obs) > 1: bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active; o.name = name
    if pivot is not None: p = Vector(pivot); o.data.transform(Matrix.Translation(-p)); o.location = p
    return o


body, lid, steer, wheels, tyres = [], [], [], {}, []
everything = [p for p in parts(SOURCE) if p[0] not in SKIP]
for n, v, f, g in everything:
    if n == "Tire005": tyres.append((v.min(0) + v.max(0)) / 2)
def corner(v):
    c = (v.min(0) + v.max(0)) / 2; return int(np.argmin([abs(c[0] - t[0]) + 3 * abs(c[1] - t[1]) for t in tyres]))
seen = set()
for k, (n, v, f, g) in enumerate(everything):
    if n in ("Tire005", "Rims010", "Disc Brake"):
        c = corner(v)
        if (n, c) in seen: continue
        seen.add((n, c))
        if n == "Disc Brake": v = v + np.array([*(tyres[c] - (v.min(0) + v.max(0)) / 2)]) * [1, 0, 1]   # it floats above the car in the file
        wheels.setdefault(c, []).append(make("w%d" % k, n, place(v, False), f, g, BUDGET[n]))
    elif n == "Wheel Stee":
        _, inv = np.unique(v.round(2), axis=0, return_inverse=True); t = inv.ravel()[f]
        q, lab = connected_components(coo_matrix((np.ones(len(t) * 2), (np.r_[t[:, 0], t[:, 1]], np.r_[t[:, 1], t[:, 2]])), (t.max() + 1,) * 2), False); lab = lab[t[:, 0]]
        turning = np.zeros(len(f), bool)
        for j in range(q):
            p = v[f[lab == j]].reshape(-1, 3)
            if len(p) == 0: continue
            off = p - HUB; deep = np.abs(off @ np.array([.908, 0, .419])).max(); wide = np.linalg.norm(off, axis=1).max()
            turning |= (lab == j) & (deep < 16) & (wide < 33)
        hub_at = place(HUB[None])[0]
        rigid = place(v, False); rigid += hub_at - place(HUB[None], False)[0]      # stays round, sits where the taller car has it
        steer.append(make("s", n, rigid, f[turning], [("interior", np.arange(turning.sum()))], BUDGET[n]))
        # a plain smooth cover over the maker's rings in the middle
        face = np.array([.908, 0, .419]); up = np.array([-.419, 0, .908]); mid = HUB - up * 4.6; near = v[np.unique(f[turning])]; near = near[np.linalg.norm(near - mid - np.outer((near - mid) @ face, face), axis=1) < 7.5]
        front = float(((near - mid) @ face).max()); c_ = place((mid + face * (front - .5))[None], False)[0] + hub_at - place(HUB[None], False)[0]
        bpy.ops.mesh.primitive_uv_sphere_add(segments=40, ring_count=20, radius=1); cap = bpy.context.object; N = Vector((0, .908, .419))
        cap.data.transform(Matrix.Translation(Vector(c_)) @ Vector((0, 0, 1)).rotation_difference(N).to_matrix().to_4x4() @ Matrix.Diagonal((.082, .076, .016, 1)))
        [setattr(q_, "use_smooth", True) for q_ in cap.data.polygons]; cap.data.materials.append(mats["black"]); steer.append(cap)
        body.append(make("column", n, place(v), f[~turning], [("interior", np.arange((~turning).sum()))], 3000))
    else:
        (lid if n == "Luggage Co" else body).append(make("p%d" % k, n, place(v), f, g, BUDGET.get(n)))
P1 = lambda x, y, z: place(np.array([[x, y, z]], float))[0]


def block(name, a, b, wide, thick, m):
    a, b = Vector(a), Vector(b); d = b - a; bpy.ops.mesh.primitive_cube_add(size=1); o = bpy.context.object; o.name = name
    o.data.transform(Matrix.Diagonal((wide, d.length, thick, 1))); o.data.transform(Matrix.Translation((0, d.length / 2, 0)))
    q = Vector((0, 1, 0)).rotation_difference(d).to_matrix().to_4x4(); o.data.transform(Matrix.Translation(a) @ q); o.data.materials.append(mats[m]); return o


# wipers lying at the bottom of the windshield (the file has none)
nose = Vector(P1(-315, SIDE, 113)); top = Vector(P1(-208, SIDE, 164)); slope = (top - nose).normalized(); lift = slope.cross(Vector((-1, 0, 0))).normalized()
if lift.z < 0: lift = -lift
wipers = []
for name, x0, long in (("Wiper_A", .60, .66), ("Wiper_B", -.02, .62)):
    at = nose + slope * .09 + lift * .035 + Vector((x0, 0, 0)); tip = at + Vector((-long, 0, 0)) + slope * .05
    arm = block("arm", at, at.lerp(tip, .55), .016, .012, "black"); blade = block("blade", at.lerp(tip, .12) - lift * .012, tip - lift * .012, .010, .016, "black")
    wipers.append(join(name, [arm, blade], at)); print("WIPER", name, [round(q, 3) for q in at], "slope", [round(q, 3) for q in slope], "lift", [round(q, 3) for q in lift])
# a made-up plate, front (an American car often has none) no, back yes
body.append(block("plate", P1(132, SIDE - 17, 66), P1(132, SIDE + 17, 66), .012, .15, "plate"))

names = {}
for c, obs in wheels.items():
    t = place(tyres[c][None], False)[0]; names[c] = ("Wheel_%s_%s" % ("Ft" if t[1] < 0 else "Bk", "L" if t[0] > 0 else "R")); join(names[c], obs, t)
join("Body", body)
join("TrunkLid", lid, P1(80, SIDE, 131))
join("SteeringWheel", steer, hub_at)
for o in bpy.data.objects:
    lo = np.array([o.matrix_world @ Vector(q) for q in o.bound_box]); print(o.name, len(o.data.polygons), lo.min(0).round(2), lo.max(0).round(2))
bpy.ops.export_scene.gltf(filepath=OUT)
if PREVIEW:
    s = bpy.context.scene; s.render.engine = "CYCLES"; s.cycles.samples = 12; s.render.resolution_x, s.render.resolution_y = 900, 560
    w = bpy.data.worlds.new("w"); s.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.7, .75, .8, 1)
    l = bpy.data.lights.new("s", "SUN"); l.energy = 3; o = bpy.data.objects.new("s", l); o.rotation_euler = (.6, .3, .4); s.collection.objects.link(o)
    for k, (at, to, lens) in enumerate((((4.2, -5.2, 2.0), (0, 0, .75), 45), ((-4.2, 5.2, 2.2), (0, 0, .8), 45), ((.36, .12, 1.5), (.37, -.6, 1.17), 30))):
        cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); cam.data.lens = lens; cam.data.clip_start = .02; s.collection.objects.link(cam); cam.location = at
        cam.rotation_euler = (Vector(to) - Vector(at)).to_track_quat("-Z", "Y").to_euler(); s.camera = cam; s.render.filepath = PREVIEW.replace(".png", "%d.png" % k); bpy.ops.render.render(write_still=True)
