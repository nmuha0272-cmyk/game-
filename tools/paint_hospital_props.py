"""Paints our own worn look on the hospital pack's furniture when its pictures are missing.
    python tools/paint_hospital_props.py folder-with-fbx name,name,...      (needs bpy, numpy, scipy, pillow)
Each model is split into its loose parts, every part gets a paint (steel, rubber, canvas ...), then
baked shadows, dirt, rust and dust go on top. Writes assets/models/hospital/<Name>.glb (private)
with <Name>_base.jpg and <Name>_orm.jpg next to it. The name autopsy_table is the morgue's
table with the body bag (Surgical_medical_table.fbx): it goes to assets/models/morgue in one file."""
import bpy, sys, os, glob, zlib
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import distance_transform_edt, map_coordinates
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
SRC = sys.argv[1]; HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(HERE, "..", "assets", "models", "hospital"); os.makedirs(OUT, exist_ok=True)
#            colour              metal rough rust
PAINT = {"steel": ((.50, .50, .48), .75, .42, .55), "rubber": ((.055, .053, .05), 0, .85, 0), "cream": ((.66, .62, .50), .1, .55, .8), "blue": ((.20, .29, .36), .1, .5, .8),
         "green": ((.30, .38, .32), .1, .55, .6), "grey": ((.30, .32, .31), 0, .6, 0), "navy": ((.075, .09, .15), 0, .8, 0), "canvas": ((.62, .57, .45), 0, .95, 0), "yellow": ((.68, .50, .10), 0, .38, 0),
         "card": ((.46, .33, .20), 0, .95, 0), "white": ((.74, .71, .62), 0, .8, 0), "paper": ((.76, .71, .58), 0, .95, 0), "wood": ((.30, .19, .11), 0, .6, 0), "vinyl": ((.13, .19, .16), 0, .45, 0),
         "foam": ((.62, .50, .24), 0, 1, 0), "tape": ((.52, .42, .22), 0, .35, 0), "weed": ((.20, .24, .09), 0, .9, 0), "sign": ((.8, .8, .8), .1, .5, .35), "ticking": ((.66, .62, .52), 0, .95, 0), "glass": ((.4, .5, .46), 0, .1, 0), "bag": ((.052, .056, .062), 0, .34, 0)}


def choose(name, k, area, lo, hi, tall):
    """Which paint for part number k (0 = the biggest)."""
    size = hi - lo; thin = size.min(); mid = (lo + hi) / 2; a, b, c = np.sort(size)
    round_ = c > 0 and abs(c - b) < .14 * c and a < .45 * c                        # a wheel or a tyre lying in one plane
    castor = hi[2] < .16 and round_ and c < .15
    if "autopsy" in name: return "bag" if k == 0 else "steel"
    if "Bag_" in name: return "yellow"
    if "Bin_" in name: return ["cream", "yellow"][k] if k < 2 else "grey"
    if "Stack_Open" in name: return {6: "tape", 7: "white", 8: "white"}.get(k, "card")
    if "Spilled" in name: return "card" if area > .03 else ("white" if k % 4 else "blue")
    if "Cabinet_I" in name: return "glass" if thin < .02 and size[2] > .12 and mid[2] > .85 and area > .02 and k > 1 and size[2] < 1 and c > 2 * thin and size[0] * size[2] > .01 and a < .012 else ("cream" if area > .05 else "steel")
    if "Door_L" in name: return "glass" if a < .012 and mid[2] > 1.3 and area > .04 else ("green" if k == 0 else "steel")
    if "Hamper" in name: return "canvas" if k == 0 else ("rubber" if castor else "steel")
    if "Cart_" in name: return "rubber" if castor else ("blue" if area > .03 else "steel")
    if "Chair_S" in name: return "grey" if k < 2 else ("rubber" if c < .05 else "steel")
    if "Locker" in name: return "rubber" if castor else ("wood" if mid[2] > .8 * tall and size[0] > .3 and size[1] > .3 else ("cream" if area > .02 else "steel"))
    if "Paper" in name: return "paper"
    if "Clipboard" in name: return ["wood", "paper"][k] if k < 2 else "steel"
    if "Pillow" in name: return "ticking"
    if "Placard" in name: return "sign" if k < 2 else "steel"
    if "Stretcher" in name: return "vinyl" if k == 0 else ("rubber" if round_ and .06 < c < .22 and a > .015 else ("foam" if a > .004 and b < .32 and c < .4 and .008 < area < .1 and a < .04 and b > .06 else "steel"))
    if "Weeds" in name: return "weed"
    if "Wheel_" in name: return "rubber" if k == 0 else "steel"
    if "Wheelchair" in name: return "rubber" if round_ and (area > .12 or c < .22) and c > .05 else ("navy" if area > .09 and b > .15 and not round_ else ("rubber" if a > .02 and c < .4 and b < .09 and area > .02 and mid[2] > .5 else "steel"))
    return "rubber" if castor else "steel"


def picture(name, wide, high):
    """The two wall signs."""
    w, h = 1024, int(1024 * high / wide); im = Image.new("RGB", (w, h), (226, 222, 206)); d = ImageDraw.Draw(im)
    font = lambda s: ImageFont.truetype(next(iter(glob.glob("/usr/share/fonts/truetype/*/*Sans*Bold.ttf")), "DejaVuSans-Bold.ttf"), s)
    def words(t, y, s, c): d.text((w / 2, y), t, font=font(s), fill=c, anchor="mm")
    if "No_Entry" in name:
        d.rectangle((0, 0, w, h * .62), fill=(150, 24, 20)); words("NO ENTRY", h * .31, 170, (235, 230, 215)); words("AUTHORISED STAFF ONLY", h * .81, 62, (40, 34, 30))
    else:
        d.rectangle((0, 0, w, h * .26), fill=(28, 66, 104)); words("CLEAN YOUR HANDS", h * .13, 88, (235, 230, 215)); x, y = w / 2, h * .54
        d.polygon([(x, y - 250), (x - 130, y + 20), (x + 130, y + 20)], fill=(28, 66, 104)); d.ellipse((x - 150, y - 70, x + 150, y + 210), fill=(28, 66, 104)); words("BEFORE AND AFTER", h * .85, 62, (40, 34, 30)); words("EVERY PATIENT", h * .92, 62, (40, 34, 30))
    return np.asarray(im, np.float32) / 255


def make(name):
    table_ = name == "autopsy_table"; N = 2048 if table_ else 512 if any(q in name for q in ("Paper_", "Weeds", "Clipboard", "Wheel_")) else 1024
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.fbx(filepath=glob.glob(f"{SRC}/*Surgical_medical_table.fbx" if table_ else f"{SRC}/*SM_F07_{name}.[fF]bx")[0]); bpy.context.view_layer.update(); sc = bpy.context.scene
    if table_:                                                                # three pictures' worth of pieces share one: each gets a corner
        for k, q in enumerate([q for q in bpy.data.objects if q.type == "MESH"]):
            q.select_set(True); bpy.context.view_layer.objects.active = q; q.name = "LOD"; uv = q.data.uv_layers[0]; uv.name = "UVMap"
            for u in uv.data: u.uv = ((u.uv[0] % 1.00001) * .49 + .005 + .5 * (k % 2), (u.uv[1] % 1.00001) * .49 + .005 + .5 * (k // 2))
        bpy.ops.object.join()
    lods = sorted((o for o in bpy.data.objects if o.type == "MESH" and "LOD" in o.name), key=lambda o: o.name); o = next((q for q in lods if len(q.data.polygons) < 9100), lods[-1])
    M = o.matrix_world.copy(); o.parent = None; o.data.transform(M); o.matrix_world.identity()
    for q in list(bpy.data.objects):
        if q != o: bpy.data.objects.remove(q, do_unlink=True)
    me = o.data
    while len(me.uv_layers) > 1: me.uv_layers.remove(me.uv_layers[-1])
    me.calc_loop_triangles(); V = np.array([v.co[:] for v in me.vertices], np.float32); T = np.array([t.vertices[:] for t in me.loop_triangles]); UV = np.array([u.uv[:] for u in me.uv_layers[0].data], np.float32)[np.array([t.loops[:] for t in me.loop_triangles])]
    poly = np.array([t.polygon_index for t in me.loop_triangles]); same = np.unique(np.round(V, 4), axis=0, return_inverse=True)[1].ravel()[T]; n = same.max() + 1
    part = connected_components(coo_matrix((np.ones(2 * len(T)), (np.r_[same[:, 0], same[:, 1]], np.r_[same[:, 1], same[:, 2]])), shape=(n, n)), directed=False)[1][same[:, 0]]
    flat = np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]]); areas = np.linalg.norm(flat, axis=1) / 2; ids = np.unique(part); order = ids[np.argsort([-areas[part == i].sum() for i in ids])]
    lo, hi = V.min(0), V.max(0); names = list(PAINT); kind = np.zeros(len(T), int); shade = np.zeros(len(T), np.float32); told = []
    for k, i in enumerate(order):
        me_ = part == i; p = V[T[me_]].reshape(-1, 3); what = choose(name, k, areas[me_].sum(), p.min(0), p.max(0), hi[2]); kind[me_] = names.index(what); shade[me_] = .88 + .24 * ((zlib.crc32(f"{name}{k}".encode()) % 100) / 100)
        if k < 9: told.append(what)
    print("R", name, len(T), told, flush=True)
    # broken panes become a second surface, which the game shows as glass
    m0, m1 = bpy.data.materials.new("paint"), bpy.data.materials.new("glass"); me.materials.clear(); me.materials.append(m0); is_glass = kind == names.index("glass"); me.polygons.foreach_set("material_index", np.zeros(len(me.polygons), np.int32))
    m0.use_nodes = True; im = bpy.data.images.new("ao", N, N); node = m0.node_tree.nodes.new("ShaderNodeTexImage"); node.image = im; m0.node_tree.nodes.active = node
    sc.render.engine = "CYCLES"; sc.cycles.samples = 12; w = bpy.data.worlds.new("w"); sc.world = w; w.light_settings.distance = .25; sc.render.bake.margin = 6; o.select_set(True); bpy.context.view_layer.objects.active = o; bpy.ops.object.bake(type="AO")
    ao = np.array(im.pixels[:], np.float32).reshape(N, N, 4)[::-1, :, 0]
    where = np.zeros((N, N, 3), np.float32); up = np.zeros((N, N), np.float32); sort = np.zeros((N, N), int); lit = np.ones((N, N), np.float32); got = np.zeros((N, N), bool); flat /= np.linalg.norm(flat, axis=1, keepdims=True) + 1e-12
    for t, uv, s, sh, f in zip(T, UV, kind, shade, flat):
        p = (uv % 1.00001) * [N, -N] + [0, N]; x0, y0 = np.maximum(np.floor(p.min(0)).astype(int), 0); x1, y1 = np.minimum(np.ceil(p.max(0)).astype(int), N - 1)
        X, Y = np.meshgrid(np.arange(x0, x1 + 1) + .5, np.arange(y0, y1 + 1) + .5); a, b, c = p; d = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if abs(d) < 1e-9: continue
        u = ((b[1] - c[1]) * (X - c[0]) + (c[0] - b[0]) * (Y - c[1])) / d; v = ((c[1] - a[1]) * (X - c[0]) + (a[0] - c[0]) * (Y - c[1])) / d; ok = (u > -.03) & (v > -.03) & (u + v < 1.03); q = (Y[ok].astype(int), X[ok].astype(int))
        where[q] = np.stack([u, v, 1 - u - v], -1)[ok].astype(np.float32) @ V[t]; up[q] = f[2]; sort[q] = s; lit[q] = sh; got[q] = True
    near = tuple(distance_transform_edt(~got, return_distances=False, return_indices=True)); where, up, sort, lit, ao = where[near], up[near], sort[near], lit[near], ao[near]; x, y, z = (where - lo).transpose(2, 0, 1)
    rng = np.random.default_rng(zlib.crc32(name.encode()))
    def cloud(size, way=(1, 1, 1)):
        box = rng.random((32, 32, 32)).astype(np.float32); at = [where[..., k] / (size * way[k]) + 50.3 * k for k in range(3)]; at = [np.floor(q) + (lambda f: f * f * (3 - 2 * f))(q - np.floor(q)) for q in at]; return map_coordinates(box, at, order=1, mode="grid-wrap")
    lumps = lambda s, way=(1, 1, 1): cloud(s, way) * .5 + cloud(s * .47, way) * .3 + cloud(s * .21, way) * .2
    step = lambda a, b, v: (lambda t: t * t * (3 - 2 * t))(np.clip((v - a) / (b - a), 0, 1)); mix = lambda a, b, t: a * (1 - t[..., None]) + np.asarray(b, np.float32) * t[..., None]
    table = lambda k: np.array([PAINT[q][k] for q in names], np.float32)[sort]; col = table(0) * lit[..., None]; metal, rough, rusty = table(1), table(2), table(3); on = lambda *q: np.isin(sort, [names.index(s) for s in q]).astype(np.float32)
    big, mid, fine = lumps(.30), lumps(.075), lumps(.018); v_, u_ = np.meshgrid(np.arange(N) / N, np.arange(N) / N, indexing="ij")
    if "Paper" in name or "Clipboard" in name:                                  # typed lines, by where they are on the sheet
        rows = (v_ * N / 7) % 1; ink = (rows < .36) * (cloud(.006) > .32) * (lumps(.05) > .33) * on("paper"); col = mix(col, (.13, .12, .14), ink * .62)
    if "Pillow" in name: col = mix(col, (.22, .27, .36), step(.62, .80, np.abs(np.sin(where[..., 0] * 105))) * .7)
    if "Weeds" in name: col = mix(col, (.38, .32, .15), step(.25, .75, z / z.max() + (mid - .5) * .8))
    if "Placard" in name:
        art = picture(name, hi[0] - lo[0], hi[2] - lo[2]); px = np.clip(x / (hi[0] - lo[0]) * art.shape[1], 0, art.shape[1] - 1).astype(int); py = np.clip((1 - z / (hi[2] - lo[2])) * art.shape[0], 0, art.shape[0] - 1).astype(int); col = mix(col, art[py, px], on("sign"))
    if "Box_" in name: ink = (((where[..., 2] * 90) % 1) < .4) * (cloud(.012) > .4) * on("white"); col = mix(col, (.15, .14, .16), ink * .6)
    cloth = on("canvas", "ticking", "foam", "navy", "vinyl", "card", "white", "paper")
    col = col * (.80 + .22 * mid + .20 * fine)[..., None]
    stain = step(.52, .64, big + (fine - .5) * .25) * cloth; edge = stain * (1 - step(.60, .70, big + (fine - .5) * .25)); col = mix(col, (.26, .17, .08), stain * .38 + edge * .30)
    if table_: wet = np.maximum(step(.56, .62, lumps(.22)) * on("bag"), step(.60, .66, big) * (z > .62)); col = mix(col, (.17, .012, .01), wet * .8); rough = rough * (1 - wet * .6)
    if "Pillow" in name or "Hamper" in name or "Stretcher" in name: col = mix(col, (.16, .03, .02), step(.60, .68, lumps(.16)) * cloth * .85)      # old blood
    low = step(.35, 0, z); rust = step(.56, .66, mid * .62 + big * .38 + .10 * step(.75, .35, ao) + .07 * low + (fine - .5) * .22) * rusty; col = mix(col, np.stack([.30 + .16 * fine, .13 + .08 * fine, .05 + .03 * fine], -1), np.clip(rust * 1.5, 0, 1) * .9)
    runs = step(.60, .74, cloud(.03, (1, 1, 9))) * step(.45, .65, big) * rusty; col = mix(col, (.24, .14, .07), runs * .5)
    dust = step(.55, .95, up) * (.25 + .5 * mid) * (1 - on("glass")); col = mix(col, (.42, .39, .33), dust * .5); col = mix(col, (.14, .12, .09), low * step(.35, .7, mid) * .45)
    col *= (.32 + .68 * ao)[..., None]; metal = metal * (1 - np.clip(rust * 1.5, 0, 1)) * (1 - dust * .6); rough = np.clip(rough + .4 * rust + .3 * dust + .25 * (fine - .5), .12, 1)
    save = lambda a, q: Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).save(f"{OUT}/{name}{q}", quality=90); save(col, "_base.jpg"); save(np.stack([ao, rough, metal], -1), "_orm.jpg")
    if table_:
        nt = m0.node_tree; b = nt.nodes["Principled BSDF"]; pic = lambda q: bpy.data.images.load(os.path.abspath(f"{OUT}/{name}{q}")); node.image = pic("_base.jpg"); nt.links.new(node.outputs[0], b.inputs["Base Color"])
        more = nt.nodes.new("ShaderNodeTexImage"); more.image = pic("_orm.jpg"); more.image.colorspace_settings.name = "Non-Color"; cut = nt.nodes.new("ShaderNodeSeparateColor"); nt.links.new(more.outputs[0], cut.inputs[0]); nt.links.new(cut.outputs[1], b.inputs["Roughness"]); nt.links.new(cut.outputs[2], b.inputs["Metallic"])
        bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "..", "morgue", name + ".glb"), export_format="GLB", export_animations=False)
    if is_glass.any():
        g = set(poly[is_glass]); me.materials.append(m1)
        for i in g: me.polygons[i].material_index = 1
    bpy.ops.export_scene.gltf(filepath=f"{OUT}/{name}.glb", export_format="GLB", export_image_format="NONE", export_animations=False)
    if table_: [os.remove(f"{OUT}/{name}{q}") for q in (".glb", "_orm.jpg")]
    # a picture to check
    if len(sys.argv) > 3:
        from mathutils import Vector
        nt = m0.node_tree; node.image = bpy.data.images.load(os.path.abspath(f"{OUT}/{name}_base.jpg")); nt.links.new(node.outputs[0], nt.nodes["Principled BSDF"].inputs[0]); nt.nodes["Principled BSDF"].inputs["Roughness"].default_value = .6
        c = Vector((lo + hi) / 2); d = float(np.linalg.norm(hi - lo)); cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam; cam.data.lens = 60; cam.location = c + Vector((.6, -1, .5)).normalized() * d * 2.1; cam.rotation_euler = (c - cam.location).to_track_quat("-Z", "Y").to_euler(); cam.data.clip_start = .005
        s = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN")); sc.collection.objects.link(s); s.rotation_euler = (.8, .2, -.5); s.data.energy = 3; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[1].default_value = .8; m1.diffuse_color = (.4, .5, .5, .3); sc.view_settings.view_transform = "Standard"
        sc.render.resolution_x = sc.render.resolution_y = 280; sc.cycles.samples = 12; sc.render.filepath = f"{sys.argv[3]}/{name}.png"; bpy.ops.render.render(write_still=True)


for q in sys.argv[2].split(","): make(q)
