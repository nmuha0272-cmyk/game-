"""Turns the weapon pack and the ammo models the team was sent into game models.

    python make_weapon_pack.py <guns|ammo|ak|m16|pm|rgd> <folder with the sent files> <folder with the pictures> <out>

Guns: one .glb each, muzzle forward, top up, the trigger where the hand expects it.
Ammo: box_*.glb (open boxes with a printed label), round_*.glb and case_*.glb (empty casings).
The results are private (see .gitignore): we may use them, not hand them out.
"""
import bpy, glob, math, os, sys
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import gaussian_filter, zoom

what, SRC, TEX, OUT = sys.argv[1:5]
os.makedirs(OUT, exist_ok=True)
N = 1024
rng = np.random.default_rng(7)


def read(name, rgb=False):
    im = Image.open(f"{TEX}/{name}.img").convert("RGB" if rgb else "L").resize((N, N), Image.LANCZOS)
    return np.asarray(im, np.float32) / 255


def noise(sy, sx):
    a = gaussian_filter(rng.standard_normal((N, N)).astype(np.float32), (sy, sx), mode="wrap")
    return a / a.std()


SMALLER = {"ak_mag": 512, "ak_aim": 256}   # (small parts get small pictures)


def picture(a, path, data=False):
    im = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))
    size = next((v for k, v in SMALLER.items() if os.path.basename(path).startswith(k)), N)
    if size != N: im = im.resize((size, size), Image.LANCZOS)
    im.save(path, quality=91)
    im = bpy.data.images.load(path)
    im.colorspace_settings.name = "Non-Color" if data else "sRGB"
    return im


def surface(mat, name, color, rough, metal, ao, normal=None):
    color = color * (0.55 + 0.45 * ao[..., None])
    rm = np.stack([ao, np.clip(rough, 0.05, 1), metal], -1)
    mat.use_nodes = True
    t = mat.node_tree
    t.nodes.clear()
    out, b = t.nodes.new("ShaderNodeOutputMaterial"), t.nodes.new("ShaderNodeBsdfPrincipled")
    t.links.new(b.outputs[0], out.inputs[0])
    def img(a, tag, data):
        n = t.nodes.new("ShaderNodeTexImage")
        n.image = picture(a, f"{OUT}/{name}_{tag}.jpg", data)
        return n
    t.links.new(img(color, "colour", False).outputs[0], b.inputs["Base Color"])
    sep = t.nodes.new("ShaderNodeSeparateColor")
    t.links.new(img(rm, "orm", True).outputs[0], sep.inputs[0])
    t.links.new(sep.outputs[1], b.inputs["Roughness"])
    t.links.new(sep.outputs[2], b.inputs["Metallic"])
    if normal is not None:
        nm = t.nodes.new("ShaderNodeNormalMap")
        t.links.new(img(normal, "normal", True).outputs[0], nm.inputs["Color"])
        t.links.new(nm.outputs[0], b.inputs["Normal"])


def plain(name, color, rough, metal=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*color, 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    return m


def save(objs, name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1:
        bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    o.name = name
    bpy.ops.export_scene.gltf(filepath=f"{OUT}/{name}.glb", export_format="GLB", use_selection=True,
                              export_image_format="JPEG", export_jpeg_quality=90, export_yup=True, export_animations=False)
    print("DONE", name, len(o.data.polygons))
    return o


def islands(mesh):
    """Loose pieces: a list of lists of face numbers."""
    parent = list(range(len(mesh.vertices)))
    def root(a):
        while parent[a] != a:
            parent[a] = parent[parent[a]]
            a = parent[a]
        return a
    for e in mesh.edges:
        parent[root(e.vertices[0])] = root(e.vertices[1])
    groups = {}
    for p in mesh.polygons:
        groups.setdefault(root(p.vertices[0]), []).append(p.index)
    return list(groups.values())


def paint_guns():
    """{material name in the file: the painted surface}"""
    flat = np.array([0.5, 0.5, 1.0], np.float32)
    def blank(a, boxes, value):  # (the real makers' names and logos come off our copies)
        for x0, y0, x1, y1 in boxes:
            a[int(y0 * N / 1932):int(y1 * N / 1932), int(x0 * N / 1932):int(x1 * N / 1932)] = value
        return a
    # the pistol
    marks = [(825, 196, 1258, 240), (1390, 315, 1812, 355)]
    n = blank(read("m9_normal", True), marks + [(926, 1505, 1018, 1600)], flat)
    yield "Beretta_M9", "pistol", read("m9_color", True), read("m9_rough"), read("m9_metal"), blank(read("m9_ao"), marks, 1.0), n
    # the submachine gun (its far too dark colour picture gets a little lighter, so the shape shows)
    n = read("mp5_normal", True)
    n[n[..., 2] < 0.52] = flat
    n = blank(n, [(862, 1850, 920, 1918), (1010, 1850, 1092, 1925)], flat)
    c = read("mp5_color", True)
    yield "HK_m5", "smg", np.clip(c * 1.7 + 0.02, 0, 1), read("mp5_rough") * 0.8, read("mp5_metal") * 0.6, np.ones((N, N), np.float32), n
    # the carbine (its colour picture is very dark too; the small gaps come from the cavity picture)
    r, m, ao, c = read("m4_rough"), read("m4_metal"), read("m4_ao"), read("m4_color", True)
    steel = m > 0.3
    yield "M-4", "carbine", np.clip(c * 0.95, 0, 1), np.where(steel, r * 0.95, 0.68), steel * 0.85, np.clip(ao * 0.8 + 0.3, 0, 1) * read("m4_cavity"), None
    # the shotgun: blued steel and old walnut (its colour pictures were not sent: painted from the other maps)
    for mat, part, grain in (("Remington_870_02", "F", (34, 1.4)), ("Remington_870", "B", (1.4, 34))):
        r, m, ao = read(f"rem{part}_rough"), read(f"rem{part}_metal"), read(f"rem{part}_ao")
        wood, bolt = read(f"rem{part}_metalness") < 0.1, m > 0.42
        if part == "F": wood |= m < 0.21   # (the pump)
        n = blank(read(f"rem{part}_normal", True), {"F": [(165, 98, 245, 182), (78, 205, 158, 282)], "B": [(1050, 515, 1150, 602), (1810, 625, 1868, 732)]}[part], flat)
        d = (r - gaussian_filter(r, 30)) * 2.2
        lines = 0.5 * noise(*grain) + 0.3 * noise(grain[0] * 0.4 + 0.4, grain[1] * 0.4 + 0.4) + 0.3 * noise(grain[0] * 2, grain[1] * 2)
        w = np.clip(1 + 0.20 * lines + d, 0.35, 1.8)
        walnut = np.stack([0.285 * w, 0.175 * w ** 1.1, 0.108 * w ** 1.2], -1)
        s = 0.20 * (1 + 0.08 * noise(8, 8)) + np.clip(d, 0, 1) * 0.5
        s = np.where(bolt, 0.55 + 0.05 * noise(4, 4), s)
        steel = np.stack([s, s * 1.01, s * 1.05], -1)
        c = np.where(wood[..., None], walnut, steel)
        yield mat, "shotgun" + part, c, np.where(wood, 0.52 - 0.05 * lines, np.where(bolt, 0.3, 0.42) + d * 0.3), np.where(wood, 0.0, 0.9), ao, n


def guns():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.wm.obj_import(filepath=glob.glob(SRC + "/*pack_001.obj")[0])
    o = bpy.context.selected_objects[0]
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.separate(type="MATERIAL"); bpy.ops.object.mode_set(mode="OBJECT")
    by = {ob.data.materials[0].name: ob for ob in bpy.data.objects if ob.type == "MESH"}
    for mat, name, *maps in paint_guns():
        surface(by[mat].data.materials[0], name, *maps)
    back = by["Remington_870"].data   # the rubber pad at the end of the stock
    back.materials.append(plain("rubber", (0.012, 0.012, 0.012), 0.85))
    for p in back.polygons:
        if p.center.x > 0.4365: p.material_index = 1
    # The pistol came with a spare magazine lying beside it: that becomes its own thing.
    m9 = by["Beretta_M9"]
    bpy.ops.object.select_all(action="DESELECT"); m9.select_set(True); bpy.context.view_layer.objects.active = m9
    spare = {i for g in islands(m9.data) for i in g
             if sum(m9.data.polygons[j].center.x for j in g) / len(g) > 0.055 and max(m9.data.polygons[j].center.y for j in g) < -0.38}
    for p in m9.data.polygons:
        p.select = p.index in spare
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.separate(type="SELECTED"); bpy.ops.object.mode_set(mode="OBJECT")
    mag = [ob for ob in bpy.context.selected_objects if ob != m9][0]
    turn = Matrix(((0, 0, -1), (-1, 0, 0), (0, 1, 0))).to_4x4()
    # (where the trigger is in the file) -> (where it should be: forward, up)
    for name, objs, at, want in (("pistol", [m9], (-0.0125, -0.3476), (-0.02, -0.03)), ("smg", [by["HK_m5"]], (0.007, -0.075), (-0.03, -0.045)),
                                 ("carbine", [by["M-4"]], (0.025, 0.266), (-0.06, -0.05)), ("shotgun", [by["Remington_870_02"], by["Remington_870"]], (0.1295, 0.61), (-0.085, -0.045))):
        mid = sum((min(v.co.z for v in ob.data.vertices) + max(v.co.z for v in ob.data.vertices)) / 2 for ob in objs) / len(objs)
        for ob in objs:
            ob.data.transform(Matrix.Translation((0, want[0], want[1])) @ turn @ Matrix.Translation((-at[0], -at[1], -mid)))
        save(objs, "pack_" + name)
    c = sum((v.co for v in mag.data.vertices), Vector()) / len(mag.data.vertices)
    mag.data.transform(Matrix.Translation(-c))   # (not used yet)


def ak():
    """The assault rifle. Left off: the light on its side (no flashlight on show), the silencer and the double magazine."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=glob.glob(SRC + "/*AK47.fbx")[0])
    keep = ("Grip", "Chevie", "Trigger", "Gate", "S.korobka", "Aim", "Priclad", "Magazine_7.62x39_Plane")
    objs = [o for o in bpy.data.objects if o.type == "MESH" and o.name.startswith(keep)]
    for o in objs:
        o.data.transform(o.matrix_world); o.matrix_world = Matrix()
        for p in o.data.polygons: p.use_smooth = True
    mats = {o.data.materials[0].name: o.data.materials[0] for o in objs}
    ones = np.ones((N, N), np.float32)
    def sent(name):   # Unity's picture: how metal it is, and (see-through part) how shiny
        im = Image.open(f"{TEX}/{name}_metal.img").convert("RGBA").resize((N, N), Image.LANCZOS)
        a = np.asarray(im, np.float32) / 255
        return a[..., 0], 1 - a[..., 3]
    m, r = sent("body")
    surface(mats["Material"], "ak_body", np.clip(read("body_color", True) * 0.95 + 0.03, 0, 1), np.clip(r + 0.2, 0, 1), m * 0.9, ones, read("body_normal", True))
    m, r = sent("mag")
    surface(mats["Material.003"], "ak_mag", np.clip(read("mag_color", True) * 0.9 + 0.05, 0, 1), np.clip(r * 0.9 + 0.22, 0, 1), m * 0.9, ones, read("mag_normal", True))
    m, r = sent("aim")
    surface(mats["Material.005"], "ak_aim", read("aim_color", True) * 0.8, np.clip(r + 0.1, 0, 1), m * 0.9, ones, read("aim_normal", True))
    m, r = sent("wood")
    surface(mats["Material.002"], "ak_wood", np.clip(read("wood_color", True) * 1.15, 0, 1), np.clip(r * 0.8, 0, 1), m * 0.9, ones, read("wood_normal", True))
    for o in objs:
        o.data.transform(Matrix.Translation((0, -0.06 + 0.272, -0.05 - 0.169)))
    save(objs, "pack_assault")


def smooth_over(a, boxes):
    """Writing comes off: each row of the box fades from what is left of it to what is right of it."""
    a = a.copy()
    for x0, y0, x1, y1 in boxes:
        x0, y0, x1, y1 = (int(v * N / 1932) for v in (x0, y0, x1, y1))
        t = np.linspace(0, 1, x1 - x0)[None, :, None]
        a[y0:y1, x0:x1] = a[y0:y1, x0 - 2:x0 - 1] * (1 - t) + a[y0:y1, x1 + 1:x1 + 2] * t
    return a


def one_picture_gun(file, key, leave_off, marks, at, want, turn, rough=(1.0, 0.2), bright=0.03):
    """A gun whose parts all share one set of pictures (colour, metal + shine, bumps)."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=glob.glob(SRC + "/*" + file)[0])
    objs = [o for o in bpy.data.objects if o.type == "MESH" and not o.name.startswith(leave_off)]
    mat = bpy.data.materials.new(key)
    im = np.asarray(Image.open(f"{TEX}/{key}_metal.img").convert("RGBA").resize((N, N), Image.LANCZOS), np.float32) / 255
    shine = 1 - im[..., 3]
    if shine.max() == 0: shine = 0.55 - 0.3 * im[..., 0]   # (no shine was sent: bare metal shines, grips do not)
    bumps = smooth_over(read(key + "_normal", True), marks) if os.path.exists(f"{TEX}/{key}_normal.img") else None
    surface(mat, key, np.clip(smooth_over(read(key + "_color", True), marks) * 0.95 + bright, 0, 1), np.clip(shine * rough[0] + rough[1], 0, 1),
            im[..., 0] * 0.9, np.ones((N, N), np.float32), bumps)
    for o in objs:
        o.data.transform(Matrix.Translation((0, want[0], want[1])) @ Matrix.Rotation(math.radians(turn), 4, "Z") @ Matrix.Translation((0, -at[0], -at[1])) @ o.matrix_world)
        o.matrix_world = Matrix()
        o.data.materials.clear(); o.data.materials.append(mat)
        for p in o.data.polygons: p.use_smooth, p.material_index = True, 0
    save(objs, "pack_" + key)


def m16():  # (left off: the bayonet, it would cover the muzzle)
    one_picture_gun("M16A1.fbx", "m16", ("knife",), [(688, 708, 792, 762), (1342, 764, 1366, 832)], (0.212, 0.112), (-0.06, -0.05), 180)


def pm():  # (left off: the silencer)
    one_picture_gun("PM.fbx", "pm", ("Silence",), [(900, 1205, 934, 1338), (1372, 1795, 1396, 1862)], (0.052, 0.078), (-0.02, -0.03), 0, rough=(1.0, 0.1), bright=0.0)


def rgd():  # the round hand grenade: standing up, its middle at the hand
    SMALLER["rgd"] = 512
    one_picture_gun("RGD-5.fbx", "rgd", ("-",), [], (0.0, 0.04), (0, 0), 0, rough=(0.9, 0.12))


# calibre: (words on the box, case length / round length, box colour, ink, bullet)
AMMO = {"9MM": ("9 MM", "50 PISTOL CARTRIDGES", 0.66, (0.62, 0.55, 0.40), (0.10, 0.16, 0.32), "copper"),
        "12x70": ("12 GA", "SHOTGUN SHELLS - BUCKSHOT", 0.25, (0.50, 0.09, 0.06), (0.93, 0.86, 0.66), "plastic"),
        "308WIN": (".308", "RIFLE CARTRIDGES", 0.72, (0.20, 0.25, 0.14), (0.88, 0.80, 0.50), "copper"),
        "357MAG": (".38 / .357", "REVOLVER CARTRIDGES", 0.82, (0.14, 0.20, 0.33), (0.90, 0.86, 0.74), "lead"),
        "5.56x45": ("5.56 MM", "BALL AMMUNITION", 0.77, (0.27, 0.26, 0.15), (0.06, 0.06, 0.05), "copper"),
        "45ACP": (".45", "PISTOL CARTRIDGES", 0.72, (0.58, 0.50, 0.34), (0.42, 0.08, 0.05), "copper"),
        "40SW": (".40", "PISTOL CARTRIDGES", 0.76, (0.55, 0.53, 0.47), (0.08, 0.08, 0.09), "copper"),
        "22LR": (".22", "50 RIMFIRE CARTRIDGES", 0.62, (0.60, 0.42, 0.10), (0.10, 0.10, 0.10), "lead"),
        "338LM": (".338", "LONG RANGE CARTRIDGES", 0.74, (0.16, 0.17, 0.18), (0.80, 0.76, 0.66), "copper"),
        "7.62NATO": ("7.62 MM", "BALL AMMUNITION", 0.72, (0.24, 0.27, 0.17), (0.90, 0.84, 0.60), "copper"),
        "7.62x39": ("7.62 x 39", "RIFLE CARTRIDGES", 0.69, (0.46, 0.37, 0.25), (0.40, 0.07, 0.05), "copper")}


def label(key, path):
    big, small, _, paper, ink, _ = AMMO[key]
    srgb = lambda c: tuple(int(255 * max(0, min(1, v)) ** (1 / 1.5)) for v in c)
    im = Image.new("RGB", (512, 256), srgb(paper)); d = ImageDraw.Draw(im)
    f = lambda s: ImageFont.truetype("/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf", s)
    d.rectangle((10, 10, 501, 245), outline=srgb(ink), width=6)
    d.rectangle((10, 186, 501, 245), fill=srgb(ink))
    size = 120
    while d.textlength(big, font=f(size)) > 450: size -= 4
    d.text((256, 102), big, font=f(size), fill=srgb(ink), anchor="mm")
    s = 32
    while d.textlength(small, font=f(s)) > 460: s -= 1
    d.text((256, 216), small, font=f(s), fill=srgb(paper), anchor="mm")
    a = np.asarray(im, np.float32) / 255
    nz = gaussian_filter(rng.standard_normal((256, 512)), 1.2); nz /= nz.std()
    st = gaussian_filter(rng.standard_normal((256, 512)), 22); st /= st.std()
    a = a * (1 + 0.05 * nz + 0.07 * st)[..., None]
    Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).save(path, quality=90)


def ammo():
    def bring(f):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.fbx(filepath=f)
        o = [x for x in bpy.data.objects if x.type == "MESH"][0]
        o.data.transform(o.matrix_world); o.matrix_world = Matrix()
        if o.parent: o.parent = None; o.matrix_world = Matrix()
        o.data.materials.clear()
        return o
    def metals():
        return {"brass": plain("brass", (0.62, 0.41, 0.13), 0.32, 0.9), "copper": plain("copper", (0.50, 0.22, 0.10), 0.34, 0.9),
                "lead": plain("lead", (0.20, 0.20, 0.21), 0.5, 0.7), "plastic": plain("plastic", (0.45, 0.035, 0.02), 0.42)}
    for key, (_, _, split, paper, ink, tip) in AMMO.items():
        full = [f for f in glob.glob(f"{SRC}/*-{key}.fbx")]
        shot = [f for f in glob.glob(f"{SRC}/*-{key}s.fbx")]
        boxes = [f for f in glob.glob(f"{SRC}/*_Ammo.fbx") if os.path.basename(f).split("-", 1)[1].lower() == f"{key}_ammo.fbx".lower()]
        safe = key.replace(".", "").lower()
        length = 0
        for kind, files in (("round", full), ("case", shot)):
            if not files: print("MISSING", kind, key); continue
            o = bring(files[0]); mt = metals()
            o.data.materials.append(mt["brass"]); o.data.materials.append(mt[tip])
            zs = [v.co.z for v in o.data.vertices]; lo, L = min(zs), max(zs) - min(zs)
            if kind == "round": length = L
            cut = split if kind == "round" else (0.25 if tip == "plastic" else 2)
            for p in o.data.polygons:
                p.material_index = int((p.center.z - lo) / L > cut); p.use_smooth = True
            c = Vector([(max(v.co[i] for v in o.data.vertices) + min(v.co[i] for v in o.data.vertices)) / 2 for i in range(3)])
            o.data.transform(Matrix.Translation(-c)); save([o], f"{kind}_{safe}")
        if not boxes: print("MISSING box", key); continue
        o = bring(boxes[0]); mt = metals(); me = o.data
        card = plain("card", tuple(v ** 1.25 for v in paper), 0.85)
        for m in (card, mt["brass"], mt[tip]): me.materials.append(m)
        co = np.array([v.co for v in me.vertices]); isl = islands(me)
        def verts(g): return np.array(sorted({i for p in g for i in me.polygons[p].vertices}))
        sizes = [len(verts(g)) for g in isl]; usual = max(set(sizes), key=sizes.count)
        bullets = [g for g, n in zip(isl, sizes) if n == usual]   # (the same piece again and again)
        paper_faces = [p for g, n in zip(isl, sizes) if n != usual for p in g]
        for p in paper_faces: me.polygons[p].material_index = 0
        for g in bullets:
            pts = co[verts(g)]; c = pts.mean(0); ax = np.linalg.svd(pts - c, full_matrices=False)[2][0]
            t = (pts - c) @ ax; r = np.linalg.norm((pts - c) - np.outer(t, ax), axis=1); q = np.ptp(t) * 0.1
            if tip != "plastic" and r[t > t.max() - q].max() > r[t < t.min() + q].max(): ax = -ax; t = -t   # the wide end is the base
            for p in g:
                me.polygons[p].material_index = 1 + int(((np.array(me.polygons[p].center) - c) @ ax - t.min()) / max(length, np.ptp(t)) > split)
                me.polygons[p].use_smooth = True
        # the printed label: on the lid of the sleeves, on the front of the open boxes
        pts = co[verts(paper_faces)]; lo, hi = pts.min(0), pts.max(0)
        bvh = BVHTree.FromPolygons([tuple(c) for c in co], [tuple(me.polygons[p].vertices) for p in paper_faces])
        sleeve = hi[2] - lo[2] < 0.06
        mid = (lo + hi) / 2
        if sleeve:   # look down on it; the words run along the longer side
            hit = lambda a, b: bvh.ray_cast(Vector((a, b, hi[2] + 0.1)), Vector((0, 0, -1)))
            top = [v for v in np.linspace(lo[1], hi[1], 60) if (h := hit(mid[0], v))[0] and h[0].z > hi[2] - 0.006]
            side = [v for v in np.linspace(lo[0], hi[0], 60) if (h := hit(v, (min(top) + max(top)) / 2))[0] and h[0].z > hi[2] - 0.006]
            y0, y1, x0, x1 = min(top), max(top), min(side), max(side); cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
            if y1 - y0 > x1 - x0: hw = min((y1 - y0) * 0.42, (x1 - x0) * 0.84); hh = hw / 2; corner = lambda u, v: (cx - v * hh, cy + u * hw)
            else: hw = min((x1 - x0) * 0.42, (y1 - y0) * 0.84); hh = hw / 2; corner = lambda u, v: (cx + u * hw, cy + v * hh)
        else:
            hit = lambda a, b: bvh.ray_cast(Vector((a, lo[1] - 0.1, b)), Vector((0, 1, 0)))
            front = [v for v in np.linspace(lo[2], hi[2], 80) if (h := hit(mid[0], v))[0] and h[0].y < lo[1] + 0.02]
            z0, z1 = min(front), max(front); w = [v for v in np.linspace(lo[0], hi[0], 80) if (h := hit(v, z0 + (z1 - z0) * 0.3))[0] and h[0].y < lo[1] + 0.02]
            hw = min((max(w) - min(w)) * 0.43, (z1 - z0) * 0.80); hh = hw / 2; cx, cz = (min(w) + max(w)) / 2, z0 + (z1 - z0) * 0.45
            corner = lambda u, v: (cx + u * hw, cz + v * hh)
        V = []; F = []; UV = []; K = 6
        for j in range(K + 1):
            for i in range(K + 1):
                u, v = i / K, j / K; h = hit(*corner(u * 2 - 1, v * 2 - 1))
                V.append(h[0] + h[1] * (0.0004 if (h[1].z if sleeve else -h[1].y) > 0 else -0.0004)); UV.append((u, v))
        for j in range(K):
            for i in range(K):
                a = j * (K + 1) + i; F.append((a, a + 1, a + K + 2, a + K + 1))
        lm = bpy.data.meshes.new("label"); lm.from_pydata(V, [], F); uvl = lm.uv_layers.new(name=me.uv_layers[0].name)
        for l in lm.loops: uvl.data[l.index].uv = UV[l.vertex_index]
        m = plain("label", (1, 1, 1), 0.7); label(key, f"{OUT}/label_{safe}.jpg")
        tx = m.node_tree.nodes.new("ShaderNodeTexImage"); tx.image = bpy.data.images.load(f"{OUT}/label_{safe}.jpg")
        m.node_tree.links.new(tx.outputs[0], m.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
        lm.materials.append(m); lo_ = bpy.data.objects.new("label", lm); bpy.context.collection.objects.link(lo_)
        shift = Matrix.Translation(Vector((-mid[0], -mid[1], -lo[2] - (hi[2] - lo[2]) / 2)))
        me.transform(shift); lm.transform(shift)
        print("SIZE", safe, [round(float(x), 3) for x in hi - lo]); save([o, lo_], f"box_{safe}")


{"guns": guns, "ammo": ammo, "ak": ak, "m16": m16, "pm": pm, "rgd": rgd}[what]()
