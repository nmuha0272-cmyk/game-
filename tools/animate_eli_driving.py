#!/usr/bin/env python3
"""Gives a COPY of Eli a skeleton and animates him driving (Blender; eli.glb isn't changed).

    BLENDER_PYTHON tools/animate_eli_driving.py [PREVIEW_FOLDER]

Writes assets/models/characters/eli_drive.glb: a 12 second loop called "drive", a "talk"
shape for his mouth, and a bone called "Wheel" that says how far the steering wheel is
turned (the game turns the car's real wheel by it). The model's own spot (0, 0, 0) is the
seat; he faces +Z, sizes are in meters.
"""
import math, os, sys
import bpy, numpy as np
from mathutils import Matrix, Quaternion, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
FOLDER = os.path.join(HERE, "..", "assets", "models", "characters")
PREVIEW = sys.argv[1] if len(sys.argv) > 1 else ""
FPS, SECONDS = 24, 12
N = FPS * SECONDS
SIZE = 1.78 / 0.98 * 0.94       # the same size as everyone else in the car
HIP = 0.40                       # his hips, in the model's own units...
SEAT = 0.92                      # ...rest this high above the seat's spot
# the steering wheel, measured from the seat's spot (y up, he faces +z)
WHEEL = Vector((0.0105, float(os.environ.get("WHEEL_Y", 1.369)), float(os.environ.get("WHEEL_Z", 0.37))))
WHEEL_UP = Vector((0, 0.91, 0.42)).normalized()
RIM = 0.232


def G(x, y, z):
    """The model's units, y up -> Blender meters, z up, hips on the seat."""
    return Vector((x * SIZE, -z * SIZE, (y - HIP) * SIZE + SEAT))
def M(v):
    return Vector((v.x, -v.z, v.y))


# ------------------------------------------------------------------ a lighter copy
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.join(FOLDER, "eli.glb"))
eli = next(o for o in bpy.data.objects if o.type == "MESH")
bpy.context.view_layer.objects.active = eli; eli.select_set(True)
eli.parent = None; bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
m = eli.modifiers.new("less", "DECIMATE"); m.ratio = 90000 / max(len(eli.data.polygons), 1)
bpy.ops.object.modifier_apply(modifier="less")
bpy.ops.object.shade_smooth()
for img in bpy.data.images:
    if img.size[0] > 2048: img.scale(2048, 2048); img.pack()
mesh = eli.data; mesh.materials[0].name = "eli_drive"
co = np.empty(len(mesh.vertices) * 3); mesh.vertices.foreach_get("co", co); co = co.reshape(-1, 3)
own = np.stack([co[:, 0], co[:, 2], -co[:, 1]], 1)   # back to the model's units, y up
world = np.stack([own[:, 0] * SIZE, -own[:, 2] * SIZE, (own[:, 1] - HIP) * SIZE + SEAT], 1)

# ------------------------------------------------------------------ the mouth (same jaw as the game's shader)
mouth, chin, width = 0.8432, 0.82, 0.018
x, y, z = own.T
step = lambda a, b, v: (lambda t: t * t * (3 - 2 * t))(np.clip((v - a) / (b - a), 0, 1))
face = (np.abs(x) < 0.1) & (y > chin - 0.03) & (z > 0.03)
down = np.clip((mouth - y) / (mouth - chin), 0, 1)
across = 1 - step(0, 1, np.abs(x) / (width * (1 + 1.4 * down)))
below = 1 - step(mouth - 0.0007, mouth + 0.0007, y)
above = (1 - below) * (1 - step(mouth, mouth + 0.007, y))
drop = np.where(face, across * (above * 0.0014 - below * step(chin - 0.022, chin - 0.004, y) * 0.0085), 0)
mesh.vertices.foreach_set("co", world.ravel())
eli.shape_key_add(name="Basis"); key = eli.shape_key_add(name="talk")
open_ = world.copy(); open_[:, 2] += drop * SIZE
key.data.foreach_set("co", open_.ravel()); key.value = 0
eli.active_shape_key_index = 0

# ------------------------------------------------------------------ the bones
BONES = {"Hips": (None, (0, .40, .01), (0, .47, .01)), "Spine": ("Hips", (0, .47, .01), (0, .59, .012)),
         "Chest": ("Spine", (0, .59, .012), (0, .745, 0)), "Neck": ("Chest", (0, .755, -.005), (0, .815, .0)),
         "Head": ("Neck", (0, .815, .0), (0, .975, .015))}
for s, k in ((1, "L"), (-1, "R")):
    BONES.update({"UpArm" + k: ("Chest", (s * .125, .735, -.02), (s * .235, .672, -.026)),
                  "Fore" + k: ("UpArm" + k, (s * .235, .672, -.026), (s * .335, .632, -.014)),
                  "Hand" + k: ("Fore" + k, (s * .335, .632, -.014), (s * .372, .612, .0)),
                  "Fingers" + k: ("Hand" + k, (s * .372, .612, .0), (s * .408, .592, .006)),
                  "Thigh" + k: ("Hips", (s * .06, .405, .01), (s * .073, .225, .03)),
                  "Shin" + k: ("Thigh" + k, (s * .073, .225, .03), (s * .082, .055, .0)),
                  "Foot" + k: ("Shin" + k, (s * .082, .055, .0), (s * .098, .015, .085))})
arm = bpy.data.armatures.new("EliBones"); rig = bpy.data.objects.new("EliRig", arm); bpy.context.scene.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig; bpy.ops.object.mode_set(mode="EDIT")
for n, (parent, a, b) in BONES.items():
    e = arm.edit_bones.new(n); e.head, e.tail = G(*a), G(*b)
    if parent: e.parent = arm.edit_bones[parent]
w = arm.edit_bones.new("Wheel"); w.head = M(WHEEL); w.tail = M(WHEEL + WHEEL_UP * .1); w.use_deform = False
bpy.ops.object.mode_set(mode="OBJECT")

# ------------------------------------------------------------------ which bone moves what
# Every point follows the bones it is close to; arms and legs never pull on the other side.
names = [n for n in BONES]
D = np.zeros((len(world), len(names)))
for i, n in enumerate(names):
    a, b = np.array(G(*BONES[n][1])), np.array(G(*BONES[n][2])); d = b - a
    t = np.clip(((world - a) @ d) / (d @ d), 0, 1); D[:, i] = np.linalg.norm(world - (a + t[:, None] * d), axis=1)
W = 1 / (D + 0.012) ** 5
side = np.where(x > 0, "L", "R")
arm_part = step(0.105, 0.15, np.abs(x)) * (y > 0.555)
leg_part = 1 - step(0.385, 0.43, y)
inner = np.clip(np.abs(x) / 0.02, 0, 1)
for i, n in enumerate(names):
    if n[-1] in "LR" and n[:-1] in ("UpArm", "Fore", "Hand", "Fingers", "Thigh", "Shin", "Foot"):
        W[side != n[-1], i] = 0
        W[:, i] *= arm_part if n[:-1] in ("UpArm", "Fore", "Hand", "Fingers") else leg_part
    elif n in ("Hips", "Spine", "Chest", "Neck", "Head"):
        W[:, i] *= np.maximum(1 - arm_part, 1e-6)
        if n != "Hips": W[:, i] *= np.maximum(1 - leg_part, 1e-6)
# the head is stiff: only the neck bends
h = step(0.80, 0.835, y); hi = names.index("Head"); W *= (1 - h)[:, None]; W[:, hi] += h * 1e9
W /= W.sum(1, keepdims=True)
top = np.argsort(-W, 1)[:, :4]
groups = [eli.vertex_groups.new(name=n) for n in names]
for i in range(len(names)):
    has = np.where((top == i).any(1) & (W[:, i] > 0.004))[0]; w_ = np.round(W[has, i], 2)
    for v in np.unique(w_):
        if v > 0: groups[i].add(has[w_ == v].tolist(), float(v), "REPLACE")
mod = eli.modifiers.new("bones", "ARMATURE"); mod.object = rig; eli.parent = rig

# ------------------------------------------------------------------ driving
sc = bpy.context.scene; sc.render.fps = FPS; sc.frame_start, sc.frame_end = 0, N
act = bpy.data.actions.new("drive"); rig.animation_data_create().action = act
P = rig.pose.bones
for b in P: b.rotation_mode = "QUATERNION"
bump = lambda t, a, b, c, d: float(step(a, b, np.float64(t)) * (1 - step(c, d, np.float64(t))))
wave = lambda t, n, ph=0.0: math.sin(2 * math.pi * n * t / SECONDS + ph)   # n whole waves per loop: it repeats perfectly


def world_turn(bone, axis, degrees):
    """Turn a bone about an axis of the world, where it is right now."""
    b = P[bone]; m = b.matrix.copy(); at = m.translation.copy()
    r = Matrix.Rotation(math.radians(degrees), 4, axis)
    b.matrix = Matrix.Translation(at) @ r @ Matrix.Translation(-at) @ m
    bpy.context.view_layer.update()
def aim(bone, target, roll_to=None):
    """Point a bone (its length) at a spot, by the shortest turn."""
    b = P[bone]; m = b.matrix.copy(); at = m.translation.copy()
    q = (m.to_3x3() @ Vector((0, 1, 0))).rotation_difference(target - at).to_matrix().to_4x4()
    b.matrix = Matrix.Translation(at) @ q @ Matrix.Translation(-at) @ m
    bpy.context.view_layer.update()
def grip_hand(bone, k, fingers, palm, half=False):
    """Turn a hand so its fingers point along `fingers` and its palm faces `palm`. In the
    model's own pose the fingers point sideways, the palms face forward, thumbs up."""
    b = P[bone]; rest = b.bone.matrix_local; at = b.matrix.translation.copy()
    d0 = (rest.to_3x3() @ Vector((0, 1, 0))).normalized(); n0 = Vector((0, -1, 0)); n0 = (n0 - d0 * n0.dot(d0)).normalized()
    d = fingers.normalized(); n = (palm - d * palm.dot(d)).normalized()
    frame = lambda a, c: Matrix((a, c, a.cross(c))).transposed()
    turned = (frame(d, n) @ frame(d0, n0).transposed() @ rest.to_3x3()).to_4x4()
    if half:  # only roll part of the way (the forearm shares the twist with the wrist)
        now = b.matrix.to_quaternion(); turned = now.slerp(turned.to_quaternion(), .55).to_matrix().to_4x4()
    b.matrix = Matrix.Translation(at) @ turned; bpy.context.view_layer.update()
def reach(k, target, elbow):
    """Two-bone arm: the wrist lands on `target`, the elbow leans toward `elbow`."""
    a = P["UpArm" + k].matrix.translation.copy()
    l1, l2 = P["UpArm" + k].length, P["Fore" + k].length
    d = target - a; dist = min(d.length, (l1 + l2) * .995); n = d.normalized()
    c = (l1 * l1 + dist * dist - l2 * l2) / (2 * l1 * dist); side_ = (elbow - n * elbow.dot(n)).normalized()
    knee = a + n * l1 * c + side_ * l1 * math.sqrt(max(1 - c * c, 0))
    aim("UpArm" + k, knee); aim("Fore" + k, a + n * dist)
    return (d.length - dist)


X, UP, FWD = Vector((-1, 0, 0)), Vector((0, 0, 1)), Vector((0, -1, 0))
worst = 0
for f in range(N + 1):
    t = f / FPS
    for b in P: b.matrix_basis = Matrix()
    bpy.context.view_layer.update()
    # What he's doing: little corrections, one real bend, a look in the mirror, and he
    # leans in to see through the rain.
    bend = bump(t, 1.6, 3.0, 3.6, 5.0) - .55 * bump(t, 8.8, 9.8, 10.2, 11.4)
    turn = 5 * wave(t, 5) + 3 * wave(t, 9, 1.0) + 1.6 * wave(t, 17, .4) + 34 * bend
    mirror = bump(t, 5.5, 5.8, 6.4, 6.75); squint = bump(t, 7.0, 7.9, 9.2, 10.4)
    road = .5 * wave(t, 31) + .35 * wave(t, 47, 2) + .5 * wave(t, 7, 1)
    breath = wave(t, 4)
    lean = 9 + 7 * squint + .5 * breath + .25 * road
    P["Hips"].location = Vector((0, 0, 0))
    world_turn("Hips", X, 6)                                  # (+ = leaning back on the seat)
    world_turn("Spine", X, -(lean + 6) * .55); world_turn("Chest", X, -(lean + 6) * .45 - .8 * breath)
    world_turn("Spine", FWD, -2.2 * bend + .3 * road); world_turn("Chest", UP, 3.0 * bend)
    for k, s in (("L", 1), ("R", -1)):
        world_turn("Thigh" + k, X, 90 - 6); world_turn("Thigh" + k, UP, s * 5)
        gas = 3 * wave(t, 3) if k == "R" else 0
        world_turn("Shin" + k, X, -62 - gas); world_turn("Foot" + k, X, 14 + gas)
    # the wheel turns about the line that points at his chest
    axis = M(WHEEL_UP).cross(X).normalized()
    if axis.dot(FWD) > 0: axis = -axis                         # from the wheel toward him
    spin = Matrix.Rotation(math.radians(turn), 4, axis)
    hub = M(WHEEL); wm = P["Wheel"].matrix
    P["Wheel"].matrix = Matrix.Translation(hub) @ spin @ Matrix.Translation(-hub) @ wm
    for k, s in (("L", 1), ("R", -1)):
        ang = math.radians(14)                                 # hands at ten and two
        rim = spin @ (Vector((s * math.cos(ang), 0, 0)) * RIM + M(WHEEL_UP) * math.sin(ang) * RIM)
        grip = hub + rim
        out = rim.normalized(); along = (Vector((-s * math.sin(ang), 0, 0)) + M(WHEEL_UP) * math.cos(ang)); along = spin.to_3x3() @ along
        into = -axis                                            # from him toward the dashboard
        # (his right hand is modelled flatter than the left: it has to reach round further)
        fingers = into * .93 + along * .22 - out * (.12 if k == "L" else .42)
        wrist = grip - fingers.normalized() * .075 + out * (.010 if k == "L" else .004)
        worst = max(worst, reach(k, wrist, Vector((s * .55, .1, -1))))
        fore = (P["Fore" + k].matrix.to_3x3() @ Vector((0, 1, 0))).normalized()
        grip_hand("Fore" + k, k, fore, -out, half=True)
        grip_hand("Hand" + k, k, fingers, -out)
        # the fingers close around the rim
        curl = into * .35 - out * .93 + along * .05 if k == "L" else -out * .9 - into * .35
        grip_hand("Fingers" + k, k, curl, -into - out * .3)
    # eyes on the road whatever the body does; he looks into the bend before he's in it
    ahead = bump(t, 1.2, 2.4, 3.2, 4.6) - .55 * bump(t, 8.4, 9.4, 9.9, 11.0)
    yaw = 9 * ahead + 3 * wave(t, 3, .7) + 1.5 * wave(t, 8) - 30 * mirror
    pitch = (lean * .9) - 3 * squint + 9 * mirror + 1.2 * wave(t, 5, 2) + .5 * road
    for b_, part in (("Neck", .4), ("Head", .6)):
        world_turn(b_, X, pitch * part); world_turn(b_, UP, yaw * part)
    world_turn("Head", FWD, 2.5 * ahead + 1.2 * wave(t, 2))
    for b in P:
        b.keyframe_insert("rotation_quaternion", frame=f)
    P["Hips"].location = Vector((0, .003 * road, 0)); P["Hips"].keyframe_insert("location", frame=f)
print("ARMS SHORT BY %.3f m" % worst, "faces", len(mesh.polygons))
# no quaternion flips between frames
for fc in getattr(act, "fcurves", []) or []: pass
sc.frame_set(0)

for o in bpy.data.objects: o.select_set(o in (rig, eli))
bpy.ops.export_scene.gltf(filepath=os.path.join(FOLDER, "eli_drive.glb"), use_selection=True, export_image_format="JPEG", export_jpeg_quality=88,
                          export_animations=True, export_morph=True, export_morph_normal=False, export_force_sampling=True, export_optimize_animation_size=True)
print("WROTE", os.path.getsize(os.path.join(FOLDER, "eli_drive.glb")) // 1000, "KB")

if PREVIEW:
    os.makedirs(PREVIEW, exist_ok=True)
    bpy.ops.mesh.primitive_torus_add(major_radius=RIM, minor_radius=.013); ring = bpy.context.object
    ring.rotation_mode = "QUATERNION"; ring.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(axis); ring.location = hub
    sc.render.engine = "CYCLES"; sc.cycles.samples = 10; sc.render.resolution_x, sc.render.resolution_y = 640, 560
    wd = bpy.data.worlds.new("w"); sc.world = wd; wd.use_nodes = True; wd.node_tree.nodes["Background"].inputs[0].default_value = (.75, .8, .9, 1)
    for n, at, to in (("side", (1.7, -.9, 1.5), (0, -.2, 1.25)), ("front", (-.45, -1.5, 1.55), (0, -.1, 1.35))):
        cam = bpy.data.objects.new(n, bpy.data.cameras.new(n)); cam.data.lens = 48; sc.collection.objects.link(cam); cam.location = at
        cam.rotation_euler = (Vector(to) - Vector(at)).to_track_quat("-Z", "Y").to_euler(); sc.camera = cam
        for f in ((20, 80, 145, 200) if n == "side" else (20, 80, 145)):
            sc.frame_set(f); sc.render.filepath = os.path.join(PREVIEW, "%s_%03d.png" % (n, f)); bpy.ops.render.render(write_still=True)
