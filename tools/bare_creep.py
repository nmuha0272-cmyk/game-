"""Paints a bare skin for the Creep when its own pictures are missing: pale wrinkled hide, ivory
teeth and a raw mouth. He has no eyes. bloody_creep.py then puts the blood on top.
    python3 tools/bare_creep.py creepuv.npz ao.png out-folder
Writes creep_albedo, creep_ao, creep_normal, creep_rough and creep_eyes (.webp)."""
import sys
import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt, gaussian_filter as blur, map_coordinates
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
N = 2048
data = np.load(sys.argv[1]); V, T, UV = data["v"].astype(np.float32), data["t"], data["uv"].astype(np.float32); OUT = sys.argv[3]
ao = np.asarray(Image.open(sys.argv[2]).convert("L").resize((N, N), Image.LANCZOS), np.float32) / 255
# loose parts of the model: everything that is not the body is a tooth row, except the tongue
same = np.unique(np.round(V, 4), axis=0, return_inverse=True)[1].ravel()[T]; size = same.max() + 1
_, part = connected_components(coo_matrix((np.ones(2 * len(T)), (np.r_[same[:, 0], same[:, 1]], np.r_[same[:, 1], same[:, 2]])), shape=(size, size)), directed=False); part = part[same[:, 0]]
body = np.bincount(part).argmax(); kind = np.ones(len(T), np.float32)
for k in np.unique(part):
    p = V[T[part == k]].reshape(-1, 3)
    if k == body: kind[part == k] = 0
    elif np.ptp(p[:, 1]) > .3 and abs(p[:, 0].mean()) < .03: kind[part == k] = 2
# Where on the body is every dot of the picture, and which way does it face?
where = np.zeros((N, N, 3), np.float32); face = np.zeros((N, N, 3), np.float32); got = np.zeros((N, N), bool); what = np.zeros((N, N), np.float32)
smooth = np.zeros_like(V); flat = np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]])
for k in range(3): np.add.at(smooth, T[:, k], flat)
smooth /= np.linalg.norm(smooth, axis=1, keepdims=True) + 1e-9
for t, uv, sort in zip(T, UV, kind):
    p = uv * [N, -N] + [0, N]; x0, y0 = np.floor(p.min(0)).astype(int); x1, y1 = np.ceil(p.max(0)).astype(int)
    x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, N - 1), min(y1, N - 1)
    if x1 < x0 or y1 < y0: continue
    X, Y = np.meshgrid(np.arange(x0, x1 + 1) + .5, np.arange(y0, y1 + 1) + .5); a, b, c = p
    d = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
    if abs(d) < 1e-9: continue
    u = ((b[1] - c[1]) * (X - c[0]) + (c[0] - b[0]) * (Y - c[1])) / d; v = ((c[1] - a[1]) * (X - c[0]) + (a[0] - c[0]) * (Y - c[1])) / d; w = 1 - u - v
    ok = (u > -.02) & (v > -.02) & (w > -.02); W = np.stack([u, v, w], -1)[ok].astype(np.float32); s = (Y[ok].astype(int), X[ok].astype(int))
    where[s] = W @ V[t]; face[s] = W @ smooth[t]; got[s] = True; what[s] = sort
near = distance_transform_edt(~got, return_distances=False, return_indices=True); where = where[tuple(near)]; face = face[tuple(near)]; what = what[tuple(near)]; ao = ao[tuple(near)]
x, y, z = where[..., 0], where[..., 1], where[..., 2]; print("covered", got.mean().round(2))

rng = np.random.default_rng(13)
def cloud(size, stretch=(1, 1, 1)):  # soft lumps of about this size, in body units (he is 5.5 tall)
    box = rng.random((40, 40, 40)).astype(np.float32)
    at = where
    if stretch == (1, 1, 1):  # turned some random way and bent a little, so nothing looks square
        turn, _ = np.linalg.qr(rng.normal(size=(3, 3))); at = where @ turn.astype(np.float32); at = at + .35 * size * np.sin(at[..., [1, 2, 0]] / size * 2.1)
    at = [at[..., k] / (size * stretch[k]) + 100.3 * k for k in range(3)]; at = [np.floor(q) + (lambda f: f * f * (3 - 2 * f))(q - np.floor(q)) for q in at]
    return map_coordinates(box, at, order=1, mode="grid-wrap")
def lumps(size, stretch=(1, 1, 1)): return cloud(size, stretch) * .5 + cloud(size * .47, stretch) * .3 + cloud(size * .21, stretch) * .2
def step(a, b, v): t = np.clip((v - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
mix = lambda a, b, t: a * (1 - t[..., None]) + b * t[..., None]
rgb = lambda *c: np.array(c, np.float32)
def line(a, b):  # how far from the line a-b, and how far along it
    a, b = np.array(a, np.float32), np.array(b, np.float32); q = where - a; k = np.clip((q @ (b - a)) / ((b - a) @ (b - a)), 0, 1); return np.linalg.norm(q - k[..., None] * (b - a), axis=-1), k


clouds, mid, fine, tiny = lumps(.9), lumps(.3), lumps(.09), lumps(.028); front = step(.2, -.5, face[..., 1])
skin = mix(np.broadcast_to(rgb(.50, .44, .39), where.shape), rgb(.36, .30, .29), step(.35, .68, clouds)); skin = mix(skin, rgb(.57, .50, .42), step(.55, .75, mid) * .5)
back = step(-.2, .6, face[..., 1]) * step(1.5, 3.5, z); skin = mix(skin, rgb(.22, .18, .19), back * .55)                     # darker along the back
far = np.maximum(step(1.75, 2.35, np.abs(x)), step(.9, .15, z)); skin = mix(skin, rgb(.17, .13, .13), far * .7)               # hands and feet nearly black
# wrinkles: thin creases across the limbs, belly and neck; pores everywhere
bend = z + .10 * (mid - .5) + .05 * (fine - .5) + .12 * np.abs(x); crease = np.abs(np.sin(bend * 46 + 7 * clouds)) ** .5; crease = step(.55, .12, crease) * step(.42, .62, lumps(.4))
cell = np.maximum(step(.022, 0, np.abs(lumps(.10) - .5)), step(.022, 0, np.abs(lumps(.075) - .5)))                            # leathery cracks
skin *= (1 - .30 * crease - .22 * cell)[..., None]; skin *= (.72 + .30 * fine + .26 * tiny)[..., None]; skin *= (.35 + .65 * ao)[..., None]
mouth = np.sqrt((x / .34) ** 2 + ((y + 1.95) / .42) ** 2 + ((z - 4.50) / .30) ** 2); inside = step(1.15, .8, mouth) * step(.75, .5, ao)
meat = rgb(.42, .10, .10) * (.5 + .8 * lumps(.06))[..., None]; skin = mix(skin, meat, inside)
tongue = what > 1.5; teeth = (what > .5) & ~tongue
skin[tongue] = (rgb(.46, .13, .14) * (.55 + .7 * lumps(.05))[..., None])[tongue]
ivory = rgb(.78, .69, .47) * (.72 + .4 * lumps(.05))[..., None] * (.45 + .55 * step(.05, .6, ao))[..., None]; skin[teeth] = ivory[teeth]
glow = np.zeros_like(z)                                                      # he is blind: no eyes at all, nothing glows
height = -.55 * crease - .45 * cell + .30 * tiny + .35 * fine + .4 * mid; height[what > .5] = .1 * fine[what > .5]
gy, gx = np.gradient(blur(height, .9)); n = np.stack([-gx * 3.2, gy * 3.2, np.ones_like(gx)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
rough = np.clip(.66 + .2 * (tiny - .5) + .1 * crease, 0, 1); rough = np.where(what > .5, .3, rough) * (1 - inside) + .22 * inside
save = lambda a, name, q=92: Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).save(f"{OUT}/{name}", quality=q)
save(skin, "creep_albedo.webp"); save(ao, "creep_ao.webp"); save(n * .5 + .5, "creep_normal.webp", 95); save(rough, "creep_rough.webp"); save(np.repeat(glow[..., None], 3, -1), "creep_eyes.webp")
