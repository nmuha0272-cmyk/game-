"""Cuts Eli's clothes to his body and lets them hang like real cloth, so the folds are real folds.
args: body.npz (v,t in centimetres)  out.npz  pants|shirt|jacket     Used by make_new_eli.py."""
import bpy, sys, numpy as np
from scipy import ndimage as nd
from skimage.measure import marching_cubes

BODY, OUT, WHAT = sys.argv[1:4]
H = 1.0                                                  # grid size, cm
b = np.load(BODY); V, T = b["v"].astype(float), b["t"]
LO = np.array([-82, -26, 14.]); N = (np.array([82, 30, 164.]) - LO) / H; N = N.astype(int) + 1
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))

# ---- fill the body with little cubes, then measure how far every point is from him
A, B, C = V[T[:, 0]], V[T[:, 1]], V[T[:, 2]]
sol = np.zeros(N, bool); k = 14
for i in range(k + 1):
    for j in range(k + 1 - i):
        P = A + (B - A) * i / k + (C - A) * j / k; q = np.round((P - LO) / H).astype(int); ok = ((q >= 0) & (q < N)).all(1); q = q[ok]; sol[q[:, 0], q[:, 1], q[:, 2]] = True
sol[:, :, 0] = nd.binary_fill_holes(sol[:, :, 0]); sol[:, :, -1] = nd.binary_fill_holes(sol[:, :, -1]); sol = nd.binary_fill_holes(nd.binary_closing(sol, iterations=1) | sol)
X, Y, Z = np.meshgrid(*[LO[i] + H * np.arange(N[i]) for i in range(3)], indexing="ij"); AX = abs(X)
dist = lambda s: (nd.distance_transform_edt(~s) - nd.distance_transform_edt(s)) * H + H * .5
blur = lambda f, s: nd.gaussian_filter(f, s / H)
J0, J1 = np.array([18.5, 6, 147]), np.array([65.5, 6.2, 122.7]); AD = (J1 - J0) / np.linalg.norm(J1 - J0)
along = (AX - J0[0]) * AD[0] + (Y - J0[1]) * AD[1] + (Z - J0[2]) * AD[2]                 # how far down the arm
armv = (along > -1) & (AX > 15)


def surf(f):
    v, t, _, _ = marching_cubes(f, 0); return v * H + LO, t


neck = lambda c, a, b: (np.hypot(c[:, 0] / a, (c[:, 1] - 3.5) / b) < 1) & (c[:, 2] > 138) | (c[:, 2] > 160)
if WHAT == "pants":
    s = sol & ~armv
    def leg(sgn):
        side = s & (X * sgn > -.5); d = blur(dist(nd.binary_closing(side, iterations=4)), 1.0)
        ease = 1.0 + .5 * ss(92, 76, Z) + .5 * ss(62, 48, Z) + .5 * ss(44, 34, Z) - 1.7 * ss(31, 24.5, Z) - .3 * ss(95, 101, Z)
        f = d - ease
        return np.maximum(f, np.where(Z < 84, .7 - X * sgn, -9))                       # keep the legs apart
    f = np.minimum(leg(1), leg(-1)); f = blur(f, .7); cut = lambda c: (c[:, 2] > 103.5) | (c[:, 2] < 22)
    pin = lambda v: np.maximum(ss(98, 101, v[:, 2]), ss(27, 24, v[:, 2])); grow, core, frames = .05, s, 30
elif WHAT == "shirt":
    s = nd.binary_closing(sol & ~armv & (Z < 141), iterations=6) | (sol & ~armv & (Z < 162)); f = blur(dist(s), 1.3) - (.9 + .5 * ss(125, 105, Z))
    cut = lambda c: (c[:, 2] < 93) | (abs(c[:, 0]) > 19.5) | neck(c, 8.2, 8.9)
    pin = lambda v: ss(141, 146, v[:, 2]); grow, core, frames = .035, sol & ~armv, 24
else:
    s = nd.binary_closing(sol & ~armv & (Z < 141), iterations=6) | (sol & ~armv & (Z < 162))
    rib = ss(99, 95, Z); dt = blur(dist(s), 1.6) - (1.7 + .7 * ss(142, 130, Z) + 1.9 * ss(132, 108, Z) * (1 - rib))
    a = sol & armv; cuff = ss(45, 48.5, along); da = blur(dist(a), 1.0) - (.7 + 1.5 * ss(4, 24, along) * (1 - cuff) + .1 * ss(28, 38, along) * (1 - cuff) + .1 * cuff)
    k = 1.6; h = np.clip(.5 + .5 * (da - dt) / k, 0, 1); f = da * (1 - h) + dt * h - k * h * (1 - h); f = blur(f, .6)
    gap = lambda z: 4.6 + 2.2 * ss(142, 118, z) + .4 * ss(112, 96, z)
    al = lambda c: (abs(c[:, 0]) - J0[0]) * AD[0] + (c[:, 1] - J0[1]) * AD[1] + (c[:, 2] - J0[2]) * AD[2]
    arm_ = lambda c: (al(c) > 4) & (abs(c[:, 0]) > 24)
    cut = lambda c: (~arm_(c) & (c[:, 2] < 90.5)) | (arm_(c) & (al(c) > 54)) | neck(c, 9.3, 9.9) | ((c[:, 1] < 2) & (abs(c[:, 0]) < gap(c[:, 2])))
    pin = lambda v: np.maximum.reduce([ss(141, 145, v[:, 2]) * (abs(v[:, 0]) < 15), ss(97, 94, v[:, 2]) * (~arm_(v)), ss(46, 49, al(v)) * arm_(v)]); grow, core, frames = .035, sol, 30

v, t = surf(f); t = t[~cut(v[t].mean(1))]
# the biggest joined piece only
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
def tidy(v, t):
    lab = connected_components(coo_matrix((np.ones(len(t) * 2), (np.r_[t[:, 0], t[:, 1]], np.r_[t[:, 1], t[:, 2]])), (len(v),) * 2), directed=False)[1]
    t = t[lab[t[:, 0]] == np.bincount(lab[t[:, 0]]).argmax()]; u, i = np.unique(t, return_inverse=True); return v[u], i.reshape(-1, 3)
v, t = tidy(v, t)
e = np.unique(np.sort(np.r_[t[:, :2], t[:, 1:], t[:, ::2]], 1), axis=0); es, cnt = np.unique(np.sort(np.r_[t[:, :2], t[:, 1:], t[:, ::2]], 1), axis=0, return_counts=True)
bd = es[cnt == 1]; isb = np.zeros(len(v), bool); isb[bd] = True
def relax(v, ed, mask, n, a=.5):
    for _ in range(n):
        s = np.zeros_like(v); d = np.zeros(len(v)); np.add.at(s, ed[:, 0], v[ed[:, 1]]); np.add.at(s, ed[:, 1], v[ed[:, 0]]); np.add.at(d, ed.ravel(), 1)
        q = v + a * (s / np.maximum(d, 1)[:, None] - v); v = np.where(mask[:, None], q, v)
    return v
v = relax(v, bd, isb, 14)
# straight hems: put the edge points exactly on the cutting line
AD3 = np.array([AD[0], AD[1], AD[2]]); i = np.nonzero(isb)[0]; q = v[i]
if WHAT == "jacket":
    a_ = al(q); k = (abs(a_ - 54) < 2) & (abs(q[:, 0]) > 24); sgn = np.sign(q[:, :1]); q[k] += ((54 - a_)[:, None] * AD3 * np.c_[sgn, np.ones_like(sgn), np.ones_like(sgn)])[k]; k = (abs(q[:, 2] - 90.5) < 1.6) & (abs(q[:, 0]) < 24); q[k, 2] = 90.5
else: z0 = {"shirt": (93,), "pants": (103.5, 22)}[WHAT]; [q.__setitem__((abs(q[:, 2] - z) < 1.6, 2), z) for z in z0]
v[i] = q; v = relax(v, bd, isb, 1, .2); v = relax(v, es, ~isb, 6)

# ---- hang it
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
def obj(n, v, t):
    m = bpy.data.meshes.new(n); m.from_pydata((v * .01).tolist(), [], t.tolist()); o = bpy.data.objects.new(n, m); sc.collection.objects.link(o); return o
bv, bt = surf(blur(dist(core), .6) - .15); bo = obj("Body", bv, bt); d = bo.modifiers.new("D", "DECIMATE"); d.ratio = .25; c = bo.modifiers.new("C", "COLLISION"); bo.collision.thickness_outer = .003; bo.collision.cloth_friction = 12
# marching cubes faces can point inwards; clothes must face out
n = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]).sum(0); o = obj("Cloth", v, t)
g = o.vertex_groups.new(name="pin"); w = pin(v)
for i in np.nonzero(w > .01)[0]: g.add([int(i)], float(w[i]), "REPLACE")
m = o.modifiers.new("Cloth", "CLOTH"); s = m.settings; s.quality = 5; s.mass = .25; s.tension_stiffness = s.compression_stiffness = 22; s.shear_stiffness = 9; s.bending_stiffness = {"pants": 4, "shirt": 1.5, "jacket": 9}[WHAT]
s.tension_damping = s.compression_damping = 12; s.air_damping = 3; s.vertex_group_mass = "pin"; s.pin_stiffness = 1; s.shrink_min = -grow
q = m.collision_settings; q.distance_min = .004; q.collision_quality = 2; q.use_self_collision = WHAT == "pants"; q.self_distance_min = .004
sc.frame_start, sc.frame_end = 1, frames; m.point_cache.frame_end = frames
for fr in range(1, frames + 1): sc.frame_set(fr)
me = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); r = np.empty(len(me.vertices) * 3, np.float32); me.vertices.foreach_get("co", r); r = r.reshape(-1, 3) * 100.
if WHAT == "jacket":                                     # no puffy shoulders
    d = blur(dist(sol), .8); g = np.stack(np.gradient(d, H), -1)
    for _ in range(4):
        q = ((r - LO) / H).T; at = nd.map_coordinates(d, q, order=1); gr = np.stack([nd.map_coordinates(g[..., i], q, order=1) for i in range(3)], 1); m_ = ss(143, 149, r[:, 2]) * ss(10, 14, abs(r[:, 0])) * ss(36, 27, abs(r[:, 0])); r = r - gr * (np.clip(at - .9, 0, None) * m_ * .5)[:, None]
    r = relax(r, es, ~isb, 1, .4)
r = relax(r, es, ~isb, 1, .4)
print(WHAT, "verts", len(r), "faces", len(t), "moved avg", np.linalg.norm(r - v, axis=1).mean().round(2), "max", np.linalg.norm(r - v, axis=1).max().round(2), r.min(0).round(1), r.max(0).round(1))
np.savez(OUT, v=r, t=t, rest=v)
