"""The knives and tools the team sent, made ready for the game: turned the right way, sized, and painted.
Only the big knife's blade came with colour pictures; everything else gets our own worn steel, old wood and chipped paint.
Run: python make_melee_pack.py <folder with the sent models> <folder with knife_*.img> <out folder>
Blades point to -Z in Godot, the sharp side is down, and (0, 0, 0) is where the hand holds it."""
import bpy, glob, os, sys
import numpy as np
from mathutils import Matrix, Vector
from PIL import Image
from scipy.ndimage import gaussian_filter
SRC, TEX, OUT = sys.argv[1:4]
os.makedirs(OUT, exist_ok=True)
N = 512
rng = np.random.default_rng(11)


def noise(sy, sx):
    a = gaussian_filter(rng.standard_normal((N, N)).astype(np.float32), (sy, sx), mode="wrap")
    return a / a.std()


def tile(kind):
    """(colour, roughness, metal) of a surface that repeats."""
    g, f, big = noise(1, 1), noise(3, 3), noise(40, 40)
    def col(c, v): return np.clip(np.array(c, np.float32) * v[..., None], 0, 1)
    def paint(c):
        chips = (0.7 * f + 0.9 * big + 0.3 * g) > 1.75
        rust = gaussian_filter(chips.astype(np.float32), 3, mode="wrap") > 0.12
        out = col(c, 1 + 0.09 * big + 0.05 * f)
        out[rust] = col((0.17, 0.085, 0.045), 1 + 0.25 * f)[rust]
        out[chips] = col((0.30, 0.29, 0.28), 1 + 0.15 * g)[chips]
        return out, np.where(rust, 0.85, 0.52 + 0.05 * f), np.where(chips, 0.8, 0.0)
    if kind == "steel":
        lines = noise(30, 0.8)
        rust = np.clip((0.8 * big + 0.6 * f + 0.25 * g - 1.15) * 1.6, 0, 1)
        c = col((0.34, 0.34, 0.35), 1 + 0.10 * lines + 0.10 * big)
        return c * (1 - rust[..., None]) + col((0.20, 0.10, 0.05), 1 + 0.25 * f) * rust[..., None], np.clip(0.40 + 0.06 * big + 0.4 * rust, 0, 1), 0.92 * (1 - rust)
    if kind == "wood":
        v = np.clip(1 + 0.16 * noise(45, 1.6) + 0.10 * noise(20, 0.8) + 0.14 * big, 0.35, 1.7)
        return np.stack([0.34 * v, 0.215 * v ** 1.1, 0.125 * v ** 1.2], -1), np.clip(0.62 - 0.06 * noise(30, 1.5), 0, 1), np.zeros((N, N))
    if kind == "grip":
        return col((0.066, 0.064, 0.055), 1 + 0.22 * g + 0.10 * big), 0.82 + 0.05 * g, np.zeros((N, N))
    return paint({"olive": (0.155, 0.16, 0.085), "red": (0.33, 0.055, 0.035)}[kind])


def picture(a, path, data=False):
    Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).save(path, quality=90)
    im = bpy.data.images.load(path)
    im.colorspace_settings.name = "Non-Color" if data else "sRGB"
    return im


def surface(name, color, rough, metal, normal=None):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    t = mat.node_tree
    b = next(n for n in t.nodes if n.type == "BSDF_PRINCIPLED")
    def img(a, tag, data):
        n = t.nodes.new("ShaderNodeTexImage")
        n.image = picture(a, f"{OUT}/{name}_{tag}.jpg", data)
        return n.outputs[0]
    t.links.new(img(color, "colour", False), b.inputs["Base Color"])
    sep = t.nodes.new("ShaderNodeSeparateColor")
    t.links.new(img(np.stack([np.ones_like(rough), rough, metal], -1), "orm", True), sep.inputs[0])
    t.links.new(sep.outputs[1], b.inputs["Roughness"])
    t.links.new(sep.outputs[2], b.inputs["Metallic"])
    if normal is not None:
        nm = t.nodes.new("ShaderNodeNormalMap")
        t.links.new(img(normal, "normal", True), nm.inputs["Color"])
        t.links.new(nm.outputs[0], b.inputs["Normal"])
    return mat


def wrap(mesh, long, size):
    """New picture coordinates: along the tool is up in the picture, `size` metres is one picture."""
    uv = mesh.uv_layers[0].data
    other = [a for a in range(3) if a != long]
    for p in mesh.polygons:
        n = p.normal
        across = other[1] if abs(n[other[0]]) >= abs(n[other[1]]) else other[0]
        up = long
        if abs(n[long]) > 0.8: across, up = other
        for l in p.loop_indices:
            co = mesh.vertices[mesh.loops[l].vertex_index].co
            uv[l].uv = (co[across] / size, co[up] / size)


def read(name, rgb=False):
    return np.asarray(Image.open(f"{TEX}/{name}.img").convert("RGB" if rgb else "L").resize((1024, 1024), Image.LANCZOS), np.float32) / 255


X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1)
neg = lambda v: tuple(-a for a in v)
SIDE = (neg(Y), X, Z)       # the file lies along X
TALL = (Y, Z, X)            # the file stands up, its width along X
EDGE = (neg(X), Z, Y)       # the file stands up, its width along Y
STAND = (X, Y, Z)
# name: (file, how to turn it, length in metres, where the hand is (0 = the end of the grip, 1 = the tip), surfaces in order of the pieces' names)
TOOLS = {
    "knife": ("*-knife1.obj", SIDE, 0.31, 0.30, ["blade", "grip", "grip"]),
    "bayonet": ("*-KNIFE_VAR2.fbx", SIDE, 0.33, 0.26, ["grip", "steel", "steel"]),
    "dagger": ("*-SM_ORPH_Knife.fbx", TALL, 0.33, 0.24, ["steel", "steel", "wood"]),
    "shovel": ("*-SM_ORPH_Shovel.fbx", TALL, 0.64, 0.40, ["steel", "wood", "wood", "steel", "olive", "olive", "steel"]),
    "hatchet": ("*-SM_ORPH_Axe.fbx", EDGE, 0.62, 0.40, ["steel", "wood", "steel"]),
    "crowbar": ("*-SM_ORPH_Crowbar.fbx", (Y, neg(X), Z), 0.623, 0.5, ["red"]),
    "grenade": ("*-SM_ORPH_Granade.fbx", STAND, 0.37, 0.5, ["wood", "steel", "olive"]),
    "torch": ("*-SM_ORPH_Flashlight.fbx", STAND, 0.205, 0.5, ["glass", "steel", "olive", "olive", "steel", "olive", "steel"]),
}
for name, (pattern, turn, length, hand, looks) in TOOLS.items():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    path = glob.glob(f"{SRC}/{pattern}")[0]
    (bpy.ops.wm.obj_import if path.endswith("obj") else bpy.ops.import_scene.fbx)(filepath=path)
    parts = sorted((o for o in bpy.data.objects if o.type == "MESH"), key=lambda o: o.name)
    bpy.context.view_layer.update()
    print(name, [(o.name, l) for o, l in zip(parts, looks)])
    assert len(parts) == len(looks), (name, len(parts))
    for o in parts:
        o.data.transform(Matrix([list(r) for r in turn]).to_4x4() @ o.matrix_world)
    for o in parts: o.parent = None; o.matrix_world = Matrix()
    pts = np.array([v.co for o in parts for v in o.data.vertices]); lo, hi = pts.min(0), pts.max(0)
    long = int((hi - lo).argmax()); s = length / (hi - lo)[long]
    at = (lo + hi) / 2; at[long] = lo[long] + hand * (hi - lo)[long]
    if name == "hatchet": at[2] = pts[pts[:, 1] < lo[1] + 0.3 * (hi - lo)[1]][:, 2].mean()   # (the hand is on the handle)
    made = {}
    for o, look in zip(parts, looks):
        o.data.transform(Matrix.Scale(s, 4) @ Matrix.Translation(-Vector(at)))
        if look == "blade":
            c = read("knife_color", True); m = read("knife_metal")
            mat = surface("knife_blade", np.clip(c * 2.3 + 0.05, 0, 1), np.clip(read("knife_rough") * 1.2, 0, 1), m * 0.9, read("knife_normal", True))
        elif look in made: mat = made[look]
        elif look == "glass":
            mat = bpy.data.materials.new("glass"); mat.use_nodes = True
            b = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
            b.inputs["Base Color"].default_value = (0.25, 0.27, 0.27, 1); b.inputs["Roughness"].default_value = 0.12
        else: mat = surface(f"{name}_{look}", *tile(look))
        made[look] = mat
        if look not in ("blade", "glass"): wrap(o.data, long, 0.22)
        o.data.materials.clear(); o.data.materials.append(mat)
        o.data.shade_smooth() if hasattr(o.data, "shade_smooth") else None
    bpy.ops.object.select_all(action="DESELECT")
    for o in parts: o.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    bpy.ops.object.shade_smooth_by_angle(angle=0.6)
    bpy.context.view_layer.objects.active.name = name
    bpy.ops.export_scene.gltf(filepath=f"{OUT}/pack_{name}.glb", export_format="GLB", use_selection=True, export_image_format="JPEG", export_jpeg_quality=88)
    d = bpy.context.view_layer.objects.active.dimensions
    print("SIZE", name, [round(v, 3) for v in (d.x, d.z, d.y)])
