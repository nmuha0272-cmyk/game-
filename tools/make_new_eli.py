"""New Eli: VTR3D's realistic man, the military boots, his clothes (eli_cloth_sim.py + eli_outfit.py) and a
skeleton the game can move. He has no hair yet. The original files are only read, never changed.

args: body.obj  boots.glb  skin_pictures_folder  out_folder  cloth_folder  cloth_pictures_folder  [holster_pack.obj]
(The folder needs head.jpg head_n.png head_r.jpg arm.jpg arm_n.png body.jpg leg.jpg nails.jpg eye.jpg lash.jpg)"""
import bpy, bmesh, sys, os, math
import numpy as np
from mathutils import Vector, Matrix
from PIL import Image, ImageFilter

OBJ, BOOTS, T, OUT, CLOTH, PICS, *RIG = sys.argv[1:8]
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from eli_outfit import dress
K = .98 / 184.2                             # body centimetres -> game model units (he is 0.98 high)
BOOT_TOP = 23.5                             # the skin below this is inside the boots

bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene


def arr(data, key, k, t=np.float32):
    a = np.empty(len(data) * k, t); data.foreach_get(key, a); return a.reshape(-1, k) if k > 1 else a


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


def keep(src, mask, name):
    """A copy of only the chosen faces."""
    o = src.copy(); o.data = src.data.copy(); o.name = name; sc.collection.objects.link(o)
    bm = bmesh.new(); bm.from_mesh(o.data); bm.faces.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[bm.faces[i] for i in np.nonzero(~mask)[0]], context="FACES")
    bm.to_mesh(o.data); bm.free(); return o


# ---------------------------------------------- the new man, in centimetres for now
bpy.ops.wm.obj_import(filepath=OBJ)
raw = [o for o in bpy.data.objects if o.type == "MESH"][0]
bpy.ops.object.select_all(action="DESELECT"); raw.select_set(True); bpy.context.view_layer.objects.active = raw
bpy.ops.object.transform_apply()
names = [m.name for m in raw.data.materials]
pc = arr(raw.data.polygons, "center", 3); pm = np.array([names[i] for i in arr(raw.data.polygons, "material_index", 1, np.int32)])
hd = keep(raw, ~np.isin(pm, ["Std_Eye_Occlusion_L", "Std_Eye_Occlusion_R", "Std_Tearline_L", "Std_Tearline_R"]) & (pc[:, 2] > BOOT_TOP), "Body")
bpy.data.objects.remove(raw)

# ---------------------------------------------- pictures
os.makedirs(OUT, exist_ok=True)
pic = lambda f: Image.open(f"{T}/{f}").convert("RGB")
h = np.asarray(pic("head.jpg").resize((2048, 2048)), np.float32) / 255
yy, xx = np.mgrid[0:2048, 0:2048] / 2048
# lips a natural colour; a light shadow of stubble
lip = np.exp(-(((xx - .5) / .05) ** 2 + ((yy - .513) / .024) ** 2) ** 2)[..., None]; g = h.mean(2, keepdims=True)
h = h * (1 - lip * .6) + (g * np.array([1.18, .93, .84])) * lip * .6
rng = np.random.default_rng(5); dots = (rng.random((2048, 2048)) > .8).astype(np.float32); dots = np.asarray(Image.fromarray((dots * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(.8)), np.float32)[..., None] / 255
jaw = (np.exp(-(((xx - .5) / .17) ** 2 + ((yy - .575) / .06) ** 2) ** 2) + np.exp(-(((xx - .5) / .07) ** 2 + ((yy - .478) / .016) ** 2) ** 2))[..., None].clip(0, 1) * (1 - lip)
h = h * (1 - jaw * (.10 + .34 * dots)) + np.array([.16, .15, .15]) * jaw * .05
h *= np.array([.97, .95, .94])
Image.fromarray((h.clip(0, 1) * 255).astype(np.uint8)).save(OUT + "/head.jpg", quality=90)
pic("head_n.png").resize((2048, 2048)).save(OUT + "/head_n.jpg", quality=90)
pic("head_r.jpg").resize((1024, 1024)).save(OUT + "/head_r.jpg", quality=88)
a = np.asarray(pic("arm.jpg").resize((1024, 1024)), np.float32) * np.array([.95, .97, .98])
Image.fromarray(a.clip(0, 255).astype(np.uint8)).save(OUT + "/arm.jpg", quality=90)
pic("arm_n.png").resize((1024, 1024)).save(OUT + "/arm_n.jpg", quality=90)
for n in ("body", "leg"): pic(n + ".jpg").resize((1024, 1024)).save(f"{OUT}/{n}.jpg", quality=88)
pic("nails.jpg").resize((256, 256)).save(OUT + "/nails.jpg", quality=88); pic("eye.jpg").save(OUT + "/eye.jpg", quality=92)
L = pic("lash.jpg").convert("L").resize((512, 512)); Image.merge("RGBA", [Image.new("L", L.size, 16)] * 3 + [L.point(lambda v: min(255, int(v * 1.5)))]).save(OUT + "/lash.png")


def mat(m, pic=None, rough=.6, normal=None, rmap=None, rm=None, alpha=False, colour=None, two=False, strength=1.0):
    m.use_nodes = True; nt = m.node_tree; nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial"); s = nt.nodes.new("ShaderNodeBsdfPrincipled"); nt.links.new(s.outputs[0], out.inputs[0])
    s.inputs["Roughness"].default_value = rough; s.inputs["Metallic"].default_value = 0
    def tex(f, data=False):
        n = nt.nodes.new("ShaderNodeTexImage"); n.image = bpy.data.images.load(f"{OUT}/{f}", check_existing=True)
        if data: n.image.colorspace_settings.name = "Non-Color"
        return n
    if colour: s.inputs["Base Color"].default_value = (*colour, 1)
    if pic:
        t = tex(pic); nt.links.new(t.outputs[0], s.inputs["Base Color"])
        if alpha:
            r = nt.nodes.new("ShaderNodeMath"); r.operation = "ROUND"; nt.links.new(t.outputs[1], r.inputs[0]); nt.links.new(r.outputs[0], s.inputs["Alpha"])
    if normal:
        n = nt.nodes.new("ShaderNodeNormalMap"); n.inputs[0].default_value = strength; nt.links.new(tex(normal, True).outputs[0], n.inputs["Color"]); nt.links.new(n.outputs[0], s.inputs["Normal"])
    if rmap or rm:
        q = nt.nodes.new("ShaderNodeSeparateColor"); nt.links.new(tex(rmap or rm, True).outputs[0], q.inputs[0]); nt.links.new(q.outputs[1], s.inputs["Roughness"])
        if rm: nt.links.new(q.outputs[2], s.inputs["Metallic"])
    m.use_backface_culling = not (alpha or two)


for m in bpy.data.materials:
    n = m.name
    if n.startswith("Boots_"): continue
    if "Head" in n: mat(m, "head.jpg", normal="head_n.jpg", rmap="head_r.jpg")
    elif "Skin_Body" in n: mat(m, "body.jpg", .6)
    elif "Skin_Leg" in n: mat(m, "leg.jpg", .6)
    elif "Skin_Arm" in n: mat(m, "arm.jpg", .58, normal="arm_n.jpg", strength=.8)
    elif "Nails" in n: mat(m, "nails.jpg", .4)
    elif n == "Ga_Eye": mat(m, "eye.jpg", .12)
    elif "Eyelash" in n: mat(m, "lash.png", .8, alpha=True)
    elif "Teeth" in n: mat(m, None, .3, colour=(.62, .56, .47))
    elif "Tongue" in n: mat(m, None, .4, colour=(.4, .12, .12))

# ---------------------------------------------- the boots, one for each foot
have = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=BOOTS); new = [o for o in bpy.data.objects if o not in have]
src = [o for o in new if o.type == "MESH" and "BootR" in o.name][0]; me = src.data.copy()
for o in new: bpy.data.objects.remove(o)
for m in me.materials:
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    if "tongue" not in m.name:
        k = m.node_tree.nodes.new("ShaderNodeVertexColor"); k.layer_name = me.color_attributes[0].name; m.node_tree.links.new(k.outputs[0], b.inputs["Base Color"])
me.transform(Matrix.Scale(100, 4)); bv = arr(me.vertices, "co", 3); shaft = bv[bv[:, 2] > 24]; sx, sy = (shaft[:, k].min() / 2 + shaft[:, k].max() / 2 for k in (0, 1))
print("BOOT shaft", sx, sy, np.ptp(shaft[:, 0]), np.ptp(shaft[:, 1]))
boots = []
for side, x in (("Left", 1), ("Right", -1)):
    o = bpy.data.objects.new("Boot" + side, me.copy()); sc.collection.objects.link(o)
    o.data.transform(Matrix.Translation((-9.0, 2.5, 0)) @ Matrix.Rotation(math.radians(-7), 4, "Z") @ Matrix.Translation((-sx, -sy, 0)))
    if x > 0: o.data.transform(Matrix.Scale(-1, 4, (1, 0, 0))); o.data.flip_normals()
    bpy.ops.object.select_all(action="DESELECT"); bpy.context.view_layer.objects.active = o; o.select_set(True)
    d = o.modifiers.new("D", "DECIMATE"); d.ratio = .35; bpy.ops.object.modifier_apply(modifier="D"); boots.append(o)

# ---------------------------------------------- bones
J = {"Hips": (0, 2, 96), "Spine": (0, 2.5, 104), "Spine1": (0, 3, 114), "Spine2": (0, 3.5, 126), "Neck": (0, 5, 148), "Head": (0, 2, 160), "HeadTop": (0, 0, 184)}
for s, x in (("Left", 1), ("Right", -1)):
    for b, p in (("Shoulder", (3.5, 5, 145)), ("Arm", (18.5, 6, 147)), ("ForeArm", (42.5, 6.3, 134.7)), ("Hand", (65.5, 6.2, 122.7)), ("HandEnd", (76, 5.5, 117)),
                 ("UpLeg", (8.8, 1.5, 91)), ("Leg", (8.7, .8, 49)), ("Foot", (8.4, 3, 10)), ("ToeBase", (9.8, -10, 3.5)), ("ToeEnd", (10.8, -20, 2.5))):
        J[s + b] = (p[0] * x, p[1], p[2])
CH = [("Hips", "Spine", None), ("Spine", "Spine1", "Hips"), ("Spine1", "Spine2", "Spine"), ("Spine2", "Neck", "Spine1"), ("Neck", "Head", "Spine2"), ("Head", "HeadTop", "Neck")]
for s in ("Left", "Right"):
    CH += [(s + a, s + b, p if p == "Spine2" or p == "Hips" else s + p) for a, b, p in (("Shoulder", "Arm", "Spine2"), ("Arm", "ForeArm", "Shoulder"), ("ForeArm", "Hand", "Arm"), ("Hand", "HandEnd", "ForeArm"), ("UpLeg", "Leg", "Hips"), ("Leg", "Foot", "UpLeg"), ("Foot", "ToeBase", "Leg"), ("ToeBase", "ToeEnd", "Foot"))]
ad = bpy.data.armatures.new("Eli"); arm = bpy.data.objects.new("Armature", ad); sc.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm; bpy.ops.object.mode_set(mode="EDIT")
for a, b, p in CH:
    e = ad.edit_bones.new("mixamorig_" + a); e.head, e.tail = Vector(J[a]), Vector(J[b])
    if p: e.parent = ad.edit_bones["mixamorig_" + p]
bpy.ops.object.mode_set(mode="OBJECT")
# ---------------------------------------------- which bone moves what
B = [a for a, _, _ in CH]; I = {b: i for i, b in enumerate(B)}
SIZE = {"Hips": 1.5, "Spine": 1.35, "Spine1": 1.35, "Spine2": 1.35, "Head": 1.3}


def weights(P):
    w = np.zeros((len(P), len(B)))
    for a, b, _ in CH:
        p, q = np.array(J[a], float), np.array(J[b], float); d = q - p
        t = np.clip(((P - p) @ d) / (d @ d), 0, 1); dist = np.linalg.norm(P - (p + t[:, None] * d), axis=1)
        v = (SIZE.get(a, 1) / (dist + 1)) ** 5
        x = P[:, 0] * (1 if a.startswith("Left") else -1); z = P[:, 2]
        if "Arm" in a or "Hand" in a: v *= smooth(13, 24, x)
        elif "Shoulder" in a: v *= smooth(3, 15, x) * smooth(130, 146, z) * (1 - smooth(21, 29, x))
        elif a.startswith(("Left", "Right")): v *= smooth(-1.5, 2.5, x) * (1 - smooth(82, 97, z))
        else: v *= (1 - smooth(18, 31, abs(P[:, 0])) * (z > 105)) * smooth(74, 90, z)
        if a == "Neck": v *= smooth(143, 153, z)
        if a == "Head": v *= 0
        w[:, I[a]] = v + 1e-12
    w /= w.sum(1, keepdims=True)
    h = smooth(155, 164, P[:, 2] - .4 * (P[:, 1] - 2))[:, None] * (abs(P[:, :1]) < 15)      # the head turns as one piece
    w *= 1 - h; w[:, I["Head"]] += h[:, 0]
    for s, x in (("Left", 1), ("Right", -1)):
        h = smooth(62.5, 68.5, P[:, 0] * x)[:, None]; w *= 1 - h; w[:, I[s + "Hand"]] += h[:, 0]
    return w


def even(o, w, times):
    """Blends each point with its neighbours so bends are soft."""
    e = arr(o.data.edges, "vertices", 2, np.int32); n = len(w); deg = np.bincount(e.ravel(), minlength=n)[:, None] + 1
    for _ in range(times):
        s = w.copy(); np.add.at(s, e[:, 0], w[e[:, 1]]); np.add.at(s, e[:, 1], w[e[:, 0]]); w = s / deg
    return w


def bind(o, w):
    k = np.argsort(-w, 1)[:, :4]
    v = np.take_along_axis(w, k, 1); v[v < .01] = 0; v /= v.sum(1, keepdims=True)
    gs = [o.vertex_groups.new(name="mixamorig_" + b) for b in B]
    for i in range(len(w)):
        for j in range(4):
            if v[i, j] > 0: gs[k[i, j]].add([i], float(v[i, j]), "REPLACE")
    o.parent = arm; o.modifiers.new("Armature", "ARMATURE").object = arm


v = arr(hd.data.vertices, "co", 3)           # the wrists are a touch slimmer inside the cuffs
for x in (1, -1):
    a = np.array([18.5 * x, 6, 147]); d = np.array([47. * x, .2, -24.3]); d /= np.linalg.norm(d); t = (v - a) @ d; c = a + t[:, None] * d; k = (v[:, 0] * x > 40) & (t < 58); v[k] = (c + (v - c) * (1 - .24 * smooth(57.5, 54, t))[:, None])[k]
hd.data.vertices.foreach_set("co", v.astype(np.float32).ravel()); w = even(hd, weights(v), 3)
inside = {i for p in hd.data.polygons if any(k in hd.data.materials[p.material_index].name for k in ("Eye", "Ga_", "Tongue", "lash")) for i in p.vertices}
w[list(inside)] = 0; w[list(inside), I["Head"]] = 1; bind(hd, w)
for o, s in zip(boots, ("Left", "Right")):
    v = arr(o.data.vertices, "co", 3); z = np.zeros((len(v), len(B))); up = smooth(9, 19, v[:, 2]); toe = 1 - smooth(-12, -6, v[:, 1])
    z[:, I[s + "Leg"]] = up; z[:, I[s + "Foot"]] = (1 - up) * (1 - toe); z[:, I[s + "ToeBase"]] = (1 - up) * toe; bind(o, z)
# ---------------------------------------------- his clothes; the skin under them is taken away
outfit = dress(CLOTH, PICS, OUT, mat, weights, even, *RIG)
for o, w in outfit: bind(o, w)
pc = arr(hd.data.polygons, "center", 3); mi = arr(hd.data.polygons, "material_index", 1, np.int32); skin = np.array([any(k in m.name for k in ("Skin_Body", "Skin_Arm", "Skin_Leg")) for m in hd.data.materials])[mi]
hide = skin & ~((pc[:, 2] > 140) & (np.hypot(pc[:, 0] / 9.2, (pc[:, 1] - 3.5) / 9.6) < 1)) & ~(abs(pc[:, 0]) > 64)
bm = bmesh.new(); bm.from_mesh(hd.data); bm.faces.ensure_lookup_table(); bmesh.ops.delete(bm, geom=[bm.faces[i] for i in np.nonzero(hide)[0]], context="FACES"); bm.to_mesh(hd.data); bm.free()
bpy.ops.object.select_all(action="DESELECT")
for o, _ in outfit: o.select_set(True)
bpy.context.view_layer.objects.active = outfit[0][0]; bpy.ops.object.join(); coat = outfit[0][0]; coat.name = "Outfit"
parts = [hd, coat, *boots]
for o in parts: o.data.shade_smooth()

# ---------------------------------------------- arms straight out: the game's walking starts from there
for s, x in (("Left", 1), ("Right", -1)):
    p = arm.pose.bones[f"mixamorig_{s}Arm"]; d = Vector(J[s + "Hand"]) - Vector(J[s + "Arm"])
    q = Vector((d.x, 0, d.z)).rotation_difference(Vector((x * .985, 0, -.17))); p.rotation_mode = "QUATERNION"
    r = p.bone.matrix_local.to_quaternion(); p.rotation_quaternion = r.inverted() @ q @ r; print("ARM UP", s, math.degrees(q.angle))
bpy.context.view_layer.update()
for o in parts:
    bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier="Armature")
bpy.context.view_layer.objects.active = arm; bpy.ops.object.mode_set(mode="POSE"); bpy.ops.pose.armature_apply(selected=False); bpy.ops.object.mode_set(mode="OBJECT")
for o in parts: o.modifiers.new("Armature", "ARMATURE").object = arm
small = Matrix.Scale(K, 4)                  # centimetres -> model units
for o in parts: o.data.transform(small)
ad.transform(small)
bpy.ops.wm.save_as_mainfile(filepath=T + "/../eli_new.blend")
bpy.ops.object.select_all(action="DESELECT")
for o in (*parts, arm): o.select_set(True)
bpy.ops.export_scene.gltf(filepath=OUT + "/eli_new.glb", export_format="GLB", use_selection=True, export_yup=True, export_animations=False, export_morph=False, export_image_format="AUTO", export_tangents=False)
print("DONE", sum(len(o.data.polygons) for o in parts), os.path.getsize(OUT + "/eli_new.glb"))
