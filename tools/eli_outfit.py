"""Eli's outfit: jacket, T-shirt, cargo pants, belt and leg holster. The cloth comes from eli_cloth_sim.py;
this adds the collar, zipper, pockets, seams, straps, dirt and paint. Everything is in centimetres, arms at his sides.
dress(...) gives back a list of (object, weights) ready for the bones."""
import bpy, math, numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from PIL import Image

J0, J1 = np.array([18.5, 6, 147]), np.array([65.5, 6.2, 122.7]); AD = (J1 - J0) / np.linalg.norm(J1 - J0)
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
al = lambda c: (abs(c[:, 0]) - J0[0]) * AD[0] + (c[:, 1] - J0[1]) * AD[1] + (c[:, 2] - J0[2]) * AD[2]
gap = lambda z: 4.6 + 2.2 * ss(142, 118, z) + .4 * ss(112, 96, z)


def noise(P, size, seed=0):
    """Soft 3D blotches, 0..1"""
    r = np.random.default_rng(seed); o = np.zeros(len(P))
    for k in range(9):
        d = r.normal(size=3); d /= np.linalg.norm(d); o += np.sin(P @ d * 6.283 / size * r.uniform(.6, 1.7) + r.uniform(0, 6.28))
    return np.clip(.5 + o / 9, 0, 1)


def paint(pics, out):
    """Small repeating pictures made from the cloth close-ups."""
    def tile(a):                                        # no visible edge where it repeats
        n = a.shape[0]; w = np.abs(np.linspace(-1, 1, n)) ** 6; w = np.maximum(w[:, None], w[None])[..., None]; return a * (1 - w) + np.roll(a, (n // 2, n // 2), (0, 1)) * w
    def go(src, dst, box, col=None, s=512, k=1.):
        im = Image.open(f"{pics}/{src}").convert("RGB"); q = min(im.size) * box; a = np.asarray(im.crop((0, 0, int(q), int(q))).resize((s, s), Image.LANCZOS), np.float32) / 255
        if col is not None: g = a.mean(2, keepdims=True); a = np.array(col) * np.clip(1 + (g / g.mean() - 1) * k, .3, 1.8)
        Image.fromarray((tile(a).clip(0, 1) * 255).astype(np.uint8)).save(f"{out}/{dst}", quality=90)
    go("140.webp", "twill.jpg", .55, (.285, .285, .21), k=.45); go("133.webp", "twill_n.jpg", .55)
    go("128.jpg", "jacket.jpg", 1, (.118, .118, .125), k=1.5); go("130.jpg", "jacket_n.jpg", 1)
    go("155.jpg", "rib.jpg", .5, (.095, .095, .10), k=1.2); go("156.jpg", "rib_n.jpg", .5)
    go("151.jpg", "shirt.jpg", .6, (.68, .665, .63)); go("152.jpg", "shirt_n.jpg", .6)
    go("131.jpg", "web.jpg", .5, (.125, .12, .105), k=1.3)


class Kit:
    def __init__(s): s.parts = []
    def mesh(s, name, v, f, uv=None, col=None, mats=None, mi=None, smooth=True):
        m = bpy.data.meshes.new(name); m.from_pydata(np.asarray(v, float).tolist(), [], [tuple(int(i) for i in q) for q in f]); o = bpy.data.objects.new(name, m); bpy.context.scene.collection.objects.link(o)
        L = np.empty(len(m.loops), np.int32); m.loops.foreach_get("vertex_index", L)
        if uv is not None: m.uv_layers.new(name="UVMap").data.foreach_set("uv", (uv if len(uv) == len(L) and len(uv) != len(v) else np.asarray(uv)[L]).astype(np.float32).ravel())
        if col is not None: c = m.color_attributes.new("Col", "BYTE_COLOR", "CORNER"); q = np.ones((len(L), 4), np.float32); q[:, :3] = np.clip(col, 0, 1)[L]; c.data.foreach_set("color", q.ravel())
        for k in mats or []: m.materials.append(k)
        if mi is not None: m.polygons.foreach_set("material_index", np.asarray(mi, np.int32))
        if smooth: m.shade_smooth()
        return o


def weld_decimate(v, t, ratio):
    m = bpy.data.meshes.new("tmp"); m.from_pydata(v.tolist(), [], t.tolist()); o = bpy.data.objects.new("tmp", m); bpy.context.scene.collection.objects.link(o)
    if ratio < 1:
        bpy.context.view_layer.objects.active = o; o.select_set(True); d = o.modifiers.new("D", "DECIMATE"); d.ratio = ratio; bpy.ops.object.modifier_apply(modifier="D")
    m = o.data; m.calc_loop_triangles(); a = np.array([x.co for x in m.vertices]); f = np.array([x.vertices for x in m.loop_triangles]); n = np.array([x.normal for x in m.vertices]); bpy.data.objects.remove(o); return a, f, n


def edges(t):
    d = np.r_[t[:, :2], t[:, 1:], t[:, [2, 0]]]; s = np.sort(d, 1); u, i, c = np.unique(s, axis=0, return_index=True, return_counts=True); return u, d[i[c == 1]]


def rim(v, t, n, deep=.45):
    """Turns the open edges inwards so the cloth looks thick."""
    _, b = edges(t); u = np.unique(b); mp = np.full(len(v), -1); mp[u] = len(v) + np.arange(len(u))
    return np.r_[v, v[u] - n[u] * deep], np.r_[t, np.c_[b[:, 1], b[:, 0], mp[b[:, 0]]], np.c_[b[:, 1], mp[b[:, 0]], mp[b[:, 1]]]], np.r_[n, n[u]], u


def hollow(v, t, n, times=3):
    """Dark in the folds, lighter on the ridges."""
    e, _ = edges(t); q = v.copy()
    for _ in range(times):
        s = q.copy(); d = np.ones(len(v)); np.add.at(s, e[:, 0], q[e[:, 1]]); np.add.at(s, e[:, 1], q[e[:, 0]]); np.add.at(d, e.ravel(), 1); q = s / d[:, None]
    r = np.clip(1 + ((v - q) * n).sum(1) * 1.5, .5, 1.22); r[np.unique(edges(t)[1])] = .9; return r


def wrap_uv(v, t, tile):
    """Cloth runs around each arm, leg and the chest."""
    P = v[t]; c = P.mean(1); arm = (abs(c[:, 0]) > 21) & (al(c) > 1) & (c[:, 2] > 104); leg = ~arm & (c[:, 2] < 84); uv = np.empty((len(t), 3, 2)); sg = np.sign(c[:, 0])[:, None]
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    U = np.where(leg[:, None], np.arctan2(x - 8.7 * sg, -(y - 2)), np.arctan2(x, -(y - 3))); R = np.where(leg, 9., 17.); W = z.copy()
    ax = np.array([AD[0], AD[1], AD[2]]); rel = np.stack([abs(x) - J0[0], y - J0[1], z - J0[2]], -1); a = rel @ ax; up = np.array([-AD[2], 0, AD[0]]); up /= np.linalg.norm(up)
    U = np.where(arm[:, None], np.arctan2(rel[..., 1], rel @ up), U); R = np.where(arm, 6.5, R); W = np.where(arm[:, None], a, W)
    U = np.where(U - U[:, :1] > math.pi, U - 2 * math.pi, np.where(U - U[:, :1] < -math.pi, U + 2 * math.pi, U))
    uv[..., 0] = U * R[:, None] / tile; uv[..., 1] = W / tile; return uv.reshape(-1, 2)


def dress(cloth, pics, out, mat, weights, even_w, rig=None):
    """cloth: folder with pants.npz shirt.npz jacket.npz; mat: the material maker; weights: bone weights for points"""
    paint(pics, out); K = Kit(); res = []
    def M(n, *a, **k):
        m = bpy.data.materials.new("Outfit_" + n); mat(m, *a, **k); nt = m.node_tree; b = next(x for x in nt.nodes if x.type == "BSDF_PRINCIPLED"); l = b.inputs["Base Color"].links
        vc = nt.nodes.new("ShaderNodeVertexColor"); vc.layer_name = "Col"
        if l:
            mx = nt.nodes.new("ShaderNodeMix"); mx.data_type = "RGBA"; mx.blend_type = "MULTIPLY"; mx.inputs[0].default_value = 1; src = l[0].from_socket; nt.links.new(src, mx.inputs[6]); nt.links.new(vc.outputs[0], mx.inputs[7]); nt.links.new(mx.outputs[2], b.inputs["Base Color"])
        else: nt.links.new(vc.outputs[0], b.inputs["Base Color"])
        return m
    TW = M("Pants", "twill.jpg", .88, normal="twill_n.jpg", two=True, strength=.5); JK = M("Jacket", "jacket.jpg", .6, normal="jacket_n.jpg", two=True, strength=1.2); RB = M("Rib", "rib.jpg", .92, normal="rib_n.jpg", two=True)
    SH = M("Shirt", "shirt.jpg", .93, normal="shirt_n.jpg", two=True, strength=.6); WB = M("Web", "web.jpg", .8, two=True); MT = M("Metal", None, .38, two=True)
    next(x for x in MT.node_tree.nodes if x.type == "BSDF_PRINCIPLED").inputs["Metallic"].default_value = .9
    LT = M("Holster", "jacket.jpg", .55, normal="jacket_n.jpg", two=True)
    load = lambda n: (lambda d: (d["v"].astype(float), d["t"]))(np.load(f"{cloth}/{n}.npz"))
    tree = lambda v, t: BVHTree.FromPolygons(v.tolist(), t.tolist())
    def line(v, at, goal, where, move):                     # a clean line where the ribbed cloth starts
        k = where & (abs(at - goal) < .5); v[k] += move[k] * (goal - at[k])[:, None]
    def knit():
        a, t = load("jacket"); s = np.sign(a[:, :1]); mv = np.c_[s * AD[0], np.full((len(a), 2), AD[1:])]; arm = (abs(a[:, 0]) > 24) & (al(a) > 4); line(a, a[:, 2], 96., ~arm, np.tile((0, 0, 1.), (len(a), 1))); line(a, al(a), 47.5, arm, mv); return a, t
    pv, pt, pn = weld_decimate(*load("pants"), .62); jv, jt, jn = weld_decimate(*knit(), .8); sv, st, sn = weld_decimate(*load("shirt"), .7)
    u = np.unique(edges(jt)[1]); q = jv[u]; a = al(q); sg = np.sign(q[:, :1]); mv = np.c_[sg * AD[0], np.full((len(q), 2), AD[1:])]; k = (abs(q[:, 0]) > 40); q[k] += (mv * (54.3 - a)[:, None])[k]; k = ~k & (q[:, 2] < 92.3); q[k, 2] = 90.5; jv[u] = q
    n = jn[u]; n[k, 2] = 0; k = abs(q[:, 0]) > 40; n[k] -= (n * mv).sum(1)[k, None] * mv[k]; jn[u] = n / np.linalg.norm(n, axis=1)[:, None]
    PT, JT = tree(pv, pt), tree(jv, jt)
    # the shirt stays under the jacket and over the pants; what nobody can see goes
    for _ in range(2):
        for i in range(len(sv)):
            p, n, _, d = JT.find_nearest(Vector(sv[i]))
            if d < 6 and (abs(sv[i, 0]) > gap(sv[i, 2]) + .2 or sv[i, 1] > 3):
                h = (Vector(sv[i]) - p).dot(n)
                if h > -.55: sv[i] -= np.array(n) * (h + .55)
            if sv[i, 2] < 104:
                p, n, _, d = PT.find_nearest(Vector(sv[i])); h = (Vector(sv[i]) - p).dot(n)
                if h < .45: sv[i] += np.array(n) * (.45 - h)
    c = sv[st].mean(1); st = st[((abs(c[:, 0]) < gap(c[:, 2]) + 4.5) & (c[:, 1] < 3)) | (c[:, 2] > 141)]

    def body(name, v, t, n, tile, mats, which, shade, soft, W=None):
        e = edges(t)[0]; v2, t2, n2, u = rim(v, t, n); cav = np.r_[hollow(v, t, n), np.full(len(u), .45)]
        o = K.mesh(name, v2, t2, wrap_uv(v2, t2, tile), cav[:, None] * shade(v2), mats, which(v2[t2].mean(1))); w = even_w(o, weights(v2), soft); res.append((o, w)); return w[:len(v)]
    dirt = np.array([.62, .5, .36])
    def s_pants(v):
        g = ss(.5, .85, noise(v, 17, 1)) * .55 + ss(50, 26, v[:, 2]) * (.35 + .5 * noise(v, 7, 2)) + np.exp(-((v[:, 2] - 51) / 5) ** 2) * ss(0, -5, v[:, 1]) * .55; g = np.clip(g, 0, .85)[:, None]
        side = np.exp(-((v[:, 1] - 2.5) / .7) ** 2)[:, None] * 0; return (1 - g) + dirt * g - side
    def s_jacket(v): g = np.clip(ss(.55, .9, noise(v, 15, 3)) * .5 + ss(.6, .9, noise(v, 5, 4)) * .25, 0, .6)[:, None]; return (1 - g) * 1. + np.array([1.5, 1.35, 1.12]) * g
    def s_shirt(v):
        g = np.clip(ss(.52, .85, noise(v, 11, 5)) * .5 + ss(112, 92, v[:, 2]) * .35 * noise(v, 6, 6) + np.exp(-((v[:, 0] - 1) / 4) ** 2 - ((v[:, 2] - 140) / 6) ** 2) * .3, 0, .7)[:, None]; return (1 - g) * .8 + np.array([.5, .42, .31]) * g
    zero = lambda c: np.zeros(len(c))
    pw = body("Pants", pv, pt, pn, 8, [TW], zero, s_pants, 3)
    jr = lambda c: (((c[:, 2] < 96) & ~((abs(c[:, 0]) > 24) & (al(c) > 4))) | ((al(c) > 47.5) & (abs(c[:, 0]) > 24))).astype(int)
    jw = body("Jacket", jv, jt, jn, 24, [JK, RB], jr, s_jacket, 4); body("Shirt", sv, st, sn, 14, [SH], zero, s_shirt, 4)
    from scipy.spatial import cKDTree
    PK, JKD = cKDTree(pv), cKDTree(jv); near = lambda kd, w, v: (lambda d, i: (w[i] * (1 / (d + .2))[..., None]).sum(1) / (1 / (d + .2)).sum(1)[:, None])(*kd.query(v, k=4))

    def grid(name, G, m, W, tile=10., shade=1., close=False, rigid=False, uvs=None):
        """A sheet of points (rows, columns, 3)."""
        a, b = G.shape[:2]; i = np.arange(a * b).reshape(a, b); j = np.c_[i, i[:, :1]] if close else i
        f = np.stack([j[:-1, :-1], j[:-1, 1:], j[1:, 1:], j[1:, :-1]], -1).reshape(-1, 4); v = G.reshape(-1, 3)
        if uvs is None:
            du = np.r_[0, np.cumsum(np.linalg.norm(np.diff(G[a // 2], axis=0), axis=1))]; dv = np.r_[0, np.cumsum(np.linalg.norm(np.diff(G[:, b // 2], axis=0), axis=1))]; uvs = np.stack(np.meshgrid(du, dv), -1).reshape(-1, 2) / tile
        q = (shade if np.ndim(shade) else np.full(len(v), shade)); col = q[:, None] * (.8 + .35 * noise(v, 6, 9)[:, None]) * np.array([1, .97, .92])
        o = K.mesh(name, v, f, uvs, col, [m]); w = near(*W, v)
        if rigid: w = np.repeat(w.mean(0, keepdims=True), len(v), 0)
        res.append((o, w)); return o
    def cast(T, p, d, far=14):
        h = T.ray_cast(Vector(p), Vector(d).normalized(), far * 2)[0]; return np.array(h) if h else None
    def patch(name, T, W, mid, d, w, h, puff, m, tile, lift=.12, nu=9, nv=10, flap=False, tilt=0., shade=1., taper=1.):
        """A pocket: pressed onto the cloth from direction d, puffed up, its sides going down into the cloth."""
        d = np.array(d, float); d /= np.linalg.norm(d); r = np.cross(d, (0, 0, 1)); r /= np.linalg.norm(r); u = np.cross(r, d)*1.; r, u = r * math.cos(tilt) + u * math.sin(tilt), u * math.cos(tilt) - r * math.sin(tilt)
        H = np.zeros((nv, nu)); a, b = np.linspace(-1, 1, nu), np.linspace(-1, 1, nv); base = np.zeros((nv, nu, 3))
        for i in range(nv):
            for j in range(nu):
                p = np.array(mid) + r * a[j] * w / 2 * (1 - (1 - taper) * (1 + b[i]) / 2) - u * b[i] * h / 2; base[i, j] = p; q = cast(T, p - d * 14, d); H[i, j] = ((q - p) @ d) if q is not None else np.nan
        H = np.where(np.isnan(H), np.nanmedian(H), H)
        for _ in range(3): q = np.pad(H, 1, mode="edge"); H = np.minimum(H, (q[:-2, 1:-1] + q[2:, 1:-1] + q[1:-1, :-2] + q[1:-1, 2:] + 2 * H) / 6) if not flap else (q[:-2, 1:-1] + q[2:, 1:-1] + q[1:-1, :-2] + q[1:-1, 2:] + 2 * H) / 6
        A, B_ = np.meshgrid(a, b); pf = (1 - abs(A) ** 4) * ((1 - np.maximum(-B_, 0) ** 6 * .6) if not flap else ss(-1, -.2, B_)) * (1 if flap else (1 - np.maximum(B_, 0) ** 5))
        G = base + d * (H - lift - puff * pf)[..., None]; down = d * (lift + .5)
        rw = lambda q: np.concatenate([q[:1] + down, q, q[-1:] + d * (.1 if flap else lift + .5)]); G = rw(G); G = np.concatenate([G[:, :1] + down, G, G[:, -1:] + down], 1)
        edge = np.ones(G.shape[:2]); edge[[0, -1]] = .35; edge[:, [0, -1]] = .35; edge[1] *= .72; edge[-2] *= .72; edge[:, 1] *= .72; edge[:, -2] *= .72
        return grid(name, G[:, ::-1], m, W, tile, edge[:, ::-1].ravel() * shade), (np.array(mid), r, u, d, H)
    def dot(name, T, W, p, d, rad, m=MT, shade=.3, high=.35):
        d = np.array(d, float); d /= np.linalg.norm(d); q = cast(T, np.array(p) - d * 14, d)
        if q is None: return
        r = np.cross(d, (0, 0, 1)); r /= np.linalg.norm(r); u = np.cross(r, d); a = np.linspace(0, 2 * math.pi, 9)[:-1]
        G = np.stack([q - d * k + (np.cos(a)[:, None] * r + np.sin(a)[:, None] * u) * s for k, s in ((0, rad), (high, rad), (high + .1, rad * .6), (high, .001))]); grid(name, G, m, W, 5, shade, close=True)
    def strip(name, path, out_, wide, m, W, thick=.28, tile=4., shade=1., loop=False, across=None):
        """A strap along a path, standing a little off the cloth."""
        path, out_ = np.asarray(path), np.asarray(out_); tg = np.roll(path, -1, 0) - np.roll(path, 1, 0) if loop else np.gradient(path, axis=0); tg /= np.linalg.norm(tg, axis=1)[:, None]; x = np.cross(tg, out_); x /= np.linalg.norm(x, axis=1)[:, None]
        G = np.stack([path + x * wide * a + out_ * b for a, b in ((-.5, -.25), (-.5, thick), (-.44, thick + .05), (.44, thick + .05), (.5, thick), (.5, -.25))]); e = np.repeat(np.array([.4, .7, 1, 1, .7, .4]), len(path))
        grid(name, G, m, W, tile, e * shade, close=loop)
    P_, J_ = (PK, pw), (JKD, jw)

    # ---- pants: pockets and seams (the belt would be hidden)
    for s in (1, -1):
        d = (-s, .12, 0)
        spots = ((74.5, 12.5, 13, 0), (54, 12.5, 15, 0)) if s > 0 else ((50.5, 12, 13.5, 0),)
        for k, (z, w, h, _) in enumerate(spots):
            o, (mid, r, u, dd, H) = patch(f"Pocket{s}{k}", PT, P_, (8.7 * s, 2.5, z), d, w, h, 1.5, TW, 13)
            tr = [cast(PT, mid + r * a * w / 2 + u * b * h / 2 - dd * 14, dd) for a, b in ((0, 0), (.5, 0), (-.5, .5))]
            v = np.array([x.co for x in o.data.vertices]); f = np.array([p.vertices[:3] for p in o.data.polygons]).tolist() + [[p.vertices[0], p.vertices[2], p.vertices[3]] for p in o.data.polygons]
            T2 = tree(np.r_[v, pv], np.r_[np.array(f), pt + len(v)]); WP = (cKDTree(v), np.repeat(near(*P_, v).mean(0, keepdims=True), len(v), 0) * .5 + near(*P_, v) * .5)
            patch(f"Pleat{s}{k}", T2, WP, mid - u * 1.2, dd, 3.2, h - 4, .25, TW, 13, nu=5, nv=7, shade=.93)
            patch(f"Flap{s}{k}", T2, WP, mid + u * (h / 2 - 1.9), dd, w + 1.1, 5.2, .22, TW, 13, lift=.3, flap=True, nv=5, shade=1.06)
            v2 = res[-1][0]; v = np.array([x.co for x in v2.data.vertices]); f = [[p.vertices[i] for i in q] for p in v2.data.polygons for q in ((0, 1, 2), (0, 2, 3))]; T3 = tree(np.r_[v, pv], np.r_[np.array(f), pt + len(v)])
            for a in (-1, 1): dot(f"Snap{s}{k}{a}", T3, WP, mid + u * (h / 2 - 3.2) + r * a * (w / 2 - 1.6), dd, .55)
        # side seams and inner seams: two thin lines of raised stitching
        for y, dr in ((.2, (-s, .0, 0)),):
            pts = [cast(PT, np.array((8.7 * s, y, z)) - np.array(dr, float) * 18, dr) for z in np.linspace(91, 29, 44)]; pts = [p for p in pts if p is not None]; strip(f"Seam{s}", pts, np.tile((s, 0, 0.), (len(pts), 1)), .8, TW, P_, .0, 13, .62)
    def ring(T, z, cx, cy, tilt, push, n=56, R=24):
        a = np.linspace(0, 2 * math.pi, n + 1)[:-1]; r = []; 
        for q in a:
            dv = np.array((math.cos(q), math.sin(q), 0)); p = np.array((cx, cy, z + tilt * math.cos(q))); h = None
            o = Vector(p + dv * .5)
            for _ in range(6):
                hh = T.ray_cast(o, Vector(dv), R)[0]
                if hh is None: break
                h = (np.array(hh) - p) @ dv; break
            r.append(h if h else np.nan)
        r = np.array(r); r = np.interp(a, a[~np.isnan(r)], r[~np.isnan(r)], period=2 * math.pi)
        sm = lambda r, k: np.convolve(np.r_[r[-k:], r, r[:k]], np.ones(2 * k + 1) / (2 * k + 1), "valid"); r = sm(np.maximum.reduce([np.roll(r, k) for k in (-2, -1, 0, 1, 2)]), 2) + push
        o = np.stack([np.cos(a), np.sin(a), 0 * a], 1); return np.c_[cx + r * np.cos(a), cy + r * np.sin(a), z + tilt * np.cos(a)], o

    # ---- the leg holster, on his right thigh. Empty: he has no gun until he finds one.
    def real_holster():
        """The leg holster from the Holster Pack, without its pistol, pulled snug around his own leg. The file is only read."""
        from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
        before = set(bpy.data.objects); bpy.ops.wm.obj_import(filepath=rig); new = [o for o in bpy.data.objects if o not in before]
        C, Z, spin = np.array((3., 1.5)), 48., math.radians(-14); ca, sa = math.cos(spin), math.sin(spin); cen = np.array((-8.9, 1.5)); got = []
        for key, m, ratio, shade in (("strap_001_mesh.001", WB, .45, 1.15), ("buckle_001_mesh.001", PL, .3, .03), ("holster_001_mesh.001", LT, .8, 1.), ("velcro_001_mesh.003", WB, 1, .7), ("pocket_mesh.001", LT, 1, .9)):
            o = next(q for q in new if q.name.startswith(key)); o.data.transform(o.matrix_world); o.matrix_world.identity(); me = o.data
            v = np.array([x.co for x in me.vertices]) * 100; e = np.array([x.vertices for x in me.edges]); _, lab = connected_components(coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), (len(v),) * 2)); kind = np.zeros(len(v), int)
            for i in range(lab.max() + 1):
                q = v[lab == i]; lo, hi = q.min(0), q.max(0)
                if hi[0] > 20: kind[lab == i] = 9                                        # the waist belt is hidden by the jacket
                elif hi[0] > 8: kind[lab == i] = 1 if hi[2] < 20 else 2                  # the two straps round the leg
                elif lo[2] > 36 and key[0] in "sb": kind[lab == i] = 3                   # the strap up to the belt
            r = v[:, :2] - C; v = np.c_[cen + np.c_[r[:, 0] * ca - r[:, 1] * sa, r[:, 0] * sa + r[:, 1] * ca], v[:, 2] + Z]; got.append([key, m, ratio, shade, o, v, kind])
        for o in new:
            if o not in [g[4] for g in got]: bpy.data.objects.remove(o)
        ang = lambda v: np.arctan2(v[:, 1] - cen[1], v[:, 0] - cen[0]); rad_ = lambda v: np.hypot(v[:, 0] - cen[0], v[:, 1] - cen[1]); N = 48; bins = np.linspace(-math.pi, math.pi, N + 1)[:-1] + math.pi / N
        sm = lambda a, k: np.convolve(np.r_[a[-k:], a, a[:k]], np.ones(2 * k + 1) / (2 * k + 1), "valid")
        def leg(z0, z1):                                                                  # how thick his leg is, all the way round
            R = np.full(N, 0.)
            for z in np.linspace(z0, z1, 5):
                for i, q in enumerate(bins):
                    h = PT.ray_cast(Vector((*cen, z)), Vector((math.cos(q), math.sin(q), 0)), 20)[0]
                    if h: R[i] = max(R[i], math.hypot(h[0] - cen[0], h[1] - cen[1]))
            return sm(np.maximum.reduce([np.roll(R, k) for k in (-1, 0, 1)]), 1)
        hv = next(g[5] for g in got if g[0].startswith("holster")); hq = hv.mean(0)[:2] - cen; ha = math.atan2(hq[1], hq[0]); hd = hq / np.linalg.norm(hq); sv_ = got[0][5]; near_h = abs((ang(sv_) - ha + math.pi) % (2 * math.pi) - math.pi) < .5
        back = np.percentile((sv_[(got[0][6] == 0) & near_h][:, :2] - cen) @ hd, 1); face = max((np.array(PT.ray_cast(Vector((*cen, z)), Vector((*hd, 0)), 20)[0])[:2] - cen) @ hd for z in np.linspace(61, 84, 10)); push = face + .25 - back; print("HOLSTER push", round(push, 2), "angle", round(math.degrees(ha)))
        fit = {}
        for k in (1, 2):
            q = sv_[got[0][6] == k]; a, r = ang(q), rad_(q); i = ((a + math.pi) / (2 * math.pi) * N).astype(int) % N; inn = np.array([r[i == j].min() if (i == j).any() else np.nan for j in range(N)]); ok = ~np.isnan(inn); inn = np.interp(bins, bins[ok], inn[ok], period=2 * math.pi)
            d = leg(q[:, 2].min(), q[:, 2].max()) + .55 - inn; off = abs((bins - ha + math.pi) % (2 * math.pi) - math.pi); w = ss(.75, .4, off); m_ = np.maximum(d, d * (1 - w) + push * w); fit[k] = np.maximum(sm(m_, 1), m_)
        for key, m, ratio, shade, o, v, kind in got:
            v[kind == 0, :2] += hd * push
            for k in (1, 2):
                i = kind == k; a = ang(v[i]); d = np.interp(a, bins, fit[k], period=2 * math.pi)
                if key[0] == "b": d[:] = np.median(d) + .1
                v[i, :2] += np.c_[np.cos(a), np.sin(a)] * d[:, None]
            i = kind == 3; v[i, :2] += hd * push
            if i.any():                                                                   # leans in so it goes up under the jacket
                if key[0] == "s": coat = min((np.array(JT.ray_cast(Vector((*(cen - hd * 2), z)), Vector((*hd, 0)), 30)[0])[:2] - cen) @ hd for z in (91.5, 93., 94.5))
                top = v[i]; top = top[(top[:, 2] > 88) & (top[:, 2] < 95)]; v[i, :2] -= hd * (max(((top[:, :2] - cen) @ hd).max() - coat + .35, 0) * ss(81, 90.5, v[i][:, 2]))[:, None]; kind[i & (v[:, 2] > 95)] = 9
            me = o.data; me.vertices.foreach_set("co", v.astype(np.float32).ravel()); me.update()
            import bmesh; bm = bmesh.new(); bm.from_mesh(me); bm.verts.ensure_lookup_table(); bmesh.ops.delete(bm, geom=[bm.verts[i] for i in np.nonzero(kind == 9)[0]], context="VERTS"); bm.to_mesh(me); bm.free()
            lay = me.uv_layers[0]; lay.name = "UVMap"; uv = np.empty(len(me.loops) * 2, np.float32); lay.data.foreach_get("uv", uv); L = np.empty(len(me.loops), np.int32); me.loops.foreach_get("vertex_index", L); uv = uv.reshape(-1, 2); V = np.array([x.co for x in me.vertices]); s, n_ = np.array([x.loop_start for x in me.polygons]), np.array([x.loop_total for x in me.polygons]); A3 = np.array([x.area for x in me.polygons]).sum(); x, y = uv[:, 0], uv[:, 1]
            A2 = sum(abs(np.dot(x[a:a + c], np.roll(y[a:a + c], -1)) - np.dot(y[a:a + c], np.roll(x[a:a + c], -1))) / 2 for a, c in zip(s, n_)); lay.data.foreach_set("uv", (uv * math.sqrt(A3 / max(A2, 1e-6)) / (10 if m is LT else 5)).astype(np.float32).ravel())
            bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o
            if ratio < 1: d = o.modifiers.new("D", "DECIMATE"); d.ratio = ratio; bpy.ops.object.modifier_apply(modifier="D")
            me = o.data; V = np.array([x.co for x in me.vertices]); n = np.array([x.normal for x in me.vertices]); me.calc_loop_triangles(); T_ = np.array([x.vertices for x in me.loop_triangles]); L = np.empty(len(me.loops), np.int32); me.loops.foreach_get("vertex_index", L)
            col = (hollow(V, T_, n) ** 2 * shade)[:, None] * (.75 + .5 * noise(V, 7, 9)[:, None]) * np.array([1, .97, .92]); q = np.ones((len(L), 4), np.float32); q[:, :3] = np.clip(col, 0, 1)[L]; me.color_attributes.new("Col", "BYTE_COLOR", "CORNER").data.foreach_set("color", q.ravel())
            me.materials.clear(); me.materials.append(m); me.polygons.foreach_set("material_index", np.zeros(len(me.polygons), np.int32)); me.shade_smooth(); w = near(*P_, V)
            a, b = (pw[(pv[:, 0] * s > 4) & (pv[:, 2] < 80)].mean(0) for s in (1, -1)); w[:, (a > .01) & (b < .01)] = 0; w /= w.sum(1)[:, None]      # only his right leg moves it
            if key[0] not in "sb": w[:] = w.mean(0)
            if key[0] == "b":                                                             # hard plastic does not bend
                _, lab = connected_components(coo_matrix((np.ones(len(me.edges)), np.array([x.vertices for x in me.edges]).T), (len(V),) * 2))
                for k in range(lab.max() + 1): w[lab == k] = w[lab == k].mean(0)
            res.append((o, w)); print("  ", key, len(T_), V.min(0).round(1), V.max(0).round(1))
    PL = M("Plastic", None, .45, two=True)
    if rig: real_holster()
    else:                                                                                 # the plain one, made here
        cx = -8.7
        for k, z in enumerate((77.5, 67.)):
            p, o = ring(PT, z, cx, 1.5, .6, .3); strip(f"LegStrap{k}", p, o, 3.3, WB, P_, loop=True, shade=.95)
        hd = np.array((1, .30, 0)); hd /= np.linalg.norm(hd); hp = np.array((cx, 1.5, 0)); r = np.array((-hd[1], hd[0], 0)); up = np.array((0, 0, 1.))
        sf = min(((cast(PT, hp + up * z + r * a - hd * 16, hd) - hp) @ hd) for z in (66, 70, 74, 78) for a in (-3, 0, 3)) - .35
        flat = lambda a, z, d: hp + hd * (sf - d) + r * a + up * z
        def shell(name, rows, m, n=20, tile=10, shade=1., inner=True):
            """rows of (height, half width, back, front, side slide): a rounded box"""
            a = np.linspace(0, 2 * math.pi, n + 1)[:-1]; c, s = np.cos(a), np.sin(a); q = lambda x: np.sign(x) * abs(x) ** .45; G = np.stack([np.stack([flat(sl + w * q(c[i]), z, (b + f) / 2 + (f - b) / 2 * q(s[i])) for i in range(n)]) for z, w, b, f, sl in rows]); grid(name, G, m, P_, tile, shade if np.ndim(shade) == 0 else np.repeat(shade, n), close=True, rigid=True)
        shell("Plate", [(61.9, 5.0, -.2, .3, 0), (62, 5.2, -.3, .45, 0), (63.5, 5.8, -.3, .55, 0), (72, 5.9, -.3, .55, 0), (80, 5.0, -.3, .55, 0), (82.5, 3.4, -.3, .5, 0), (82.6, .1, -.1, .3, 0)], LT, shade=.9)
        shell("HolsterCase", [(63.2, .1, .5, 2., 1.), (63.2, 1.9, .5, 2.4, 1.), (64.2, 2.3, .5, 2.9, .9), (70, 2.7, .5, 3.3, .5), (75, 3.5, .5, 3.6, .1), (79, 3.9, .5, 3.7, 0), (80.2, 3.9, .5, 3.7, 0), (80.2, 3.5, .8, 3.35, 0), (77, 3.3, .8, 3.2, 0), (72, 2.6, .9, 2.9, 0), (72, .1, 1.5, 2., 0)], LT, shade=np.array([.8, .9, 1, 1, 1, 1.05, 1.4, 1., .3, .12, .1]))
        shell("HolsterTrim", [(78.1, 4.0, .45, 3.8, 0), (78.1, 4.12, .4, 3.95, 0), (78.9, 4.12, .4, 3.95, 0), (78.9, 4.0, .45, 3.8, 0)], WB, shade=1.5)
        strip("RetainStrap", [flat(-4.1, 77.5, 1.2), flat(-3.9, 80.3, 1.6), flat(-2, 82.4, 2.1), flat(0, 82.9, 2.1), flat(2, 82.4, 2.1), flat(3.9, 80.3, 1.6), flat(4.1, 77.5, 1.2)], [-r, -r * .7 + up * .7, up, up, up, r * .7 + up * .7, r], 1.7, WB, P_, .15, shade=1.2)
        for a, z, dpt in ((-4.6, 64.6, .5), (4.8, 66, .5), (-4.6, 79, .5), (4.6, 79, .5), (0, 70, 3.35)):
            q = np.linspace(0, 2 * math.pi, 9)[:-1]; grid("Rivet", np.stack([np.stack([flat(a + math.cos(t) * s, z + math.sin(t) * s, dpt + h) for t in q]) for h, s in ((0, .45), (.22, .42), (.3, .2), (.3, .001))]), MT, P_, 5, .35, close=True, rigid=True)
        pts = [cast(PT, hp + up * z + r * 0 - hd * 18, hd) for z in np.linspace(97, 83, 10)] + [flat(0, 81.5, .6), flat(0, 80, .6)]; strip("Hanger", pts, np.tile(-hd, (len(pts), 1)), 3.4, WB, P_, .3)
        shell("Buckle", [(85.6, .1, .5, 1., 0), (85.6, 2.2, .3, 1.35, 0), (88.4, 2.2, .3, 1.35, 0), (88.4, .1, .5, 1., 0)], MT, n=12, shade=.12)

    # ---- jacket: collar, zipper, pockets
    _, b = edges(jt); u = np.unique(b); q = jv[u]; nk = q[(q[:, 2] > 138) & (abs(np.hypot(q[:, 0] / 9.3, (q[:, 1] - 3.5) / 9.9) - 1) < .2)]
    ang = np.arctan2(nk[:, 0], nk[:, 1] - 3.); so = np.argsort(ang); ang, nk = ang[so], nk[so]; lim = min(-ang[0], ang[-1]); A = np.linspace(-lim, lim, 41); L = np.stack([np.interp(A, ang, nk[:, k]) for k in range(3)], 1)
    for _ in range(4): L[1:-1] = (L[:-2] + L[2:] + 2 * L[1:-1]) / 4
    L = (L + L[::-1] * (-1, 1, 1)) / 2; low = L.copy(); k = int(L[:21, 2].argmax()); L[k:41 - k, 2] = np.maximum(L[k:41 - k, 2], L[k, 2] - 1.6 * np.sin(np.linspace(0, math.pi, 41 - 2 * k))); print('COLLAR', k, low[[0, k, 20], 2].round(1)); rad = L - (0, 3., 0); rad[:, 2] = 0; rad /= np.linalg.norm(rad, axis=1)[:, None]; e = ss(1, .82, abs(A) / lim)[:, None]
    prof = ((.35, -1.3), (.1, .2), (-.5, 1.8), (-.7, 3.6), (-.3, 4.7), (.5, 5.1), (1.3, 4.7), (1.9, 3.4), (2.3, 1.8), (2.55, .5)); G = np.stack([L + rad * (o_ * (.75 + .25 * e)) + np.array((0, .0, 1.)) * h * (.86 + .14 * e) for o_, h in prof])
    G[0] = low + rad * .5 - (0, 0, 1.)
    G[6:, [0, -1]] += np.array((0, -.9, -.9)); grid("Collar", G[:, ::-1], JK, J_, 24, np.repeat(np.array([.5, .6, .75, .9, 1.05, 1.15, 1.1, 1., .95, .7]), 41))
    for s in (1, -1):
        q = jv[u]; q = q[(q[:, 0] * s > 1) & (abs(q[:, 0]) < 11) & (q[:, 1] < 0) & (q[:, 2] < 137) & (q[:, 2] > 90.6)]; q = q[np.argsort(q[:, 2])]; z = np.linspace(91.2, q[:, 2].max() - .3, 46); ed = np.stack([np.interp(z, q[:, 2], q[:, k]) for k in (0, 1)] + [z], 1)
        for _ in range(3): ed[1:-1] = (ed[:-2] + ed[2:] + 2 * ed[1:-1]) / 4
        ed = np.r_[ed, np.linspace(ed[-1], low[-1 if low[-1, 0] * s > 0 else 0], 8)[1:]]; nz = len(ed)
        for _ in range(3): ed[1:-1] = (ed[:-2] + ed[2:] + 2 * ed[1:-1]) / 4
        fr = np.array((.25 * s, -1, 0.)); fr /= np.linalg.norm(fr)
        strip(f"ZipTape{s}", ed + (.55 * s, 0, 0), np.tile(fr, (nz, 1)), 1.7, RB, J_, .12, 6, .85); strip(f"ZipTeeth{s}", ed - (.35 * s, -.1, 0), np.tile(fr, (nz, 1)), .42, MT, J_, .22, 2, .5 * np.ones(1)[0])
        d = np.array((-.62 * s, 1, 0)); mid = np.array((11.9 * s, 0, 105.)); o, (mid, r_, u_, dd, H) = patch(f"JPocket{s}", JT, J_, mid, d, 8.8, 11.5, .7, JK, 24)
        v = np.array([x.co for x in o.data.vertices]); f = [[p.vertices[i] for i in k] for p in o.data.polygons for k in ((0, 1, 2), (0, 2, 3))]; WP = (cKDTree(v), near(*J_, v)); patch(f"JFlap{s}", tree(np.r_[v, jv], np.r_[np.array(f), jt + len(v)]), WP, mid + u_ * 4.2, dd, 9.3, 4.3, .2, JK, 24, lift=.3, flap=True, nv=5, shade=1.1)
    # the neck band of the T-shirt
    _, b = edges(st); u = np.unique(b); q = sv[u]; q = q[(q[:, 2] > 138) & (abs(np.hypot(q[:, 0] / 8.2, (q[:, 1] - 3.5) / 8.9) - 1) < .2)]; an = np.arctan2(q[:, 0], q[:, 1] - 3); so = np.argsort(an); A = np.linspace(-math.pi, math.pi, 41)[:-1]; L = np.stack([np.interp(A, an[so], q[so, k], period=2 * math.pi) for k in range(3)], 1)
    for _ in range(5): L = (np.roll(L, 1, 0) + np.roll(L, -1, 0) + 2 * L) / 4
    c_ = L - (0, 3, 0); c_[:, 2] = 0; c_ /= np.linalg.norm(c_, axis=1)[:, None]; SKD = (cKDTree(L), weights(L)); G = np.stack([L + c_ * a + np.array((0, 0, 1.)) * h for a, h in ((.1, -.9), (.35, -.7), (.2, .3), (-.35, 1.0), (-.6, .9), (-.5, 0))]); grid("NeckBand", G, SH, SKD, 7, np.repeat(np.array([.5, .7, .8, .78, .6, .4]), 40), close=True)

    # one object each, so the game draws fewer things
    return res
