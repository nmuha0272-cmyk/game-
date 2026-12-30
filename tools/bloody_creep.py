"""Repaints the Creep's skin with more blood and detail. Only pictures: the model and its
animations stay exactly as andriichykrii made them.
    python3 tools/bloody_creep.py creepuv.npz albedo.webp ao.webp normal.webp out-folder
creepuv.npz has the model's points (v), triangles (t) and picture coordinates (uv), standing
up along Z and facing -Y, so blood can be painted where it belongs on the body and run down.
Writes creep_color.webp, creep_wet.webp (roughness) and creep_skin_normal.webp."""
import sys
import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt, gaussian_filter as blur, map_coordinates
N = 2048
data = np.load(sys.argv[1]); V, T, UV = data["v"].astype(np.float32), data["t"], data["uv"].astype(np.float32); OUT = sys.argv[5]
load = lambda p, m: np.asarray(Image.open(p).convert(m).resize((N, N), Image.LANCZOS), np.float32) / 255
albedo, ao, bumps = load(sys.argv[2], "RGB"), load(sys.argv[3], "L"), load(sys.argv[4], "RGB")

# Where on the body is every dot of the picture, and which way does it face?
where = np.zeros((N, N, 3), np.float32); face = np.zeros((N, N, 3), np.float32); got = np.zeros((N, N), bool)
smooth = np.zeros_like(V); flat = np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]])
for k in range(3): np.add.at(smooth, T[:, k], flat)
smooth /= np.linalg.norm(smooth, axis=1, keepdims=True) + 1e-9
for t, uv in zip(T, UV):
    p = uv * [N, -N] + [0, N]; x0, y0 = np.floor(p.min(0)).astype(int); x1, y1 = np.ceil(p.max(0)).astype(int)
    x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, N - 1), min(y1, N - 1)
    if x1 < x0 or y1 < y0: continue
    X, Y = np.meshgrid(np.arange(x0, x1 + 1) + .5, np.arange(y0, y1 + 1) + .5); a, b, c = p
    d = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
    if abs(d) < 1e-9: continue
    u = ((b[1] - c[1]) * (X - c[0]) + (c[0] - b[0]) * (Y - c[1])) / d; v = ((c[1] - a[1]) * (X - c[0]) + (a[0] - c[0]) * (Y - c[1])) / d; w = 1 - u - v
    ok = (u > -.02) & (v > -.02) & (w > -.02); W = np.stack([u, v, w], -1)[ok].astype(np.float32); s = (Y[ok].astype(int), X[ok].astype(int))
    where[s] = W @ V[t]; face[s] = W @ smooth[t]; got[s] = True
near = distance_transform_edt(~got, return_distances=False, return_indices=True); where = where[tuple(near)]; face = face[tuple(near)]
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

# ---- the skin
light = albedo.mean(2)[..., None]; clouds, mid, fine, tiny = lumps(.9), lumps(.3), lumps(.09), lumps(.028)
skin = albedo * rgb(1.03, .86, .77)
skin = mix(skin, light * rgb(1.12, .66, .56), step(.42, .72, lumps(.6)) * .55)            # raw patches
skin = mix(skin, light * rgb(.60, .46, .66), step(.54, .68, clouds) * .6)                  # bruises
skin = mix(skin, light * rgb(.80, .78, .42), step(.60, .72, lumps(.7)) * .35)              # rot
skin = mix(skin, light * rgb(.55, .13, .13), step(.72, .28, ao) * .8)                      # dark red in every fold
def veins(size, thin):
    a, b = lumps(size), lumps(size * .8); return np.maximum(step(thin, 0, np.abs(a - .5)), step(thin, 0, np.abs(b - .5)) * .8)
big = veins(.55, .010) * step(.38, .58, clouds + (mid - .5) * .3); small = veins(.22, .013) * step(.42, .62, lumps(.5))
skin = mix(skin, light * rgb(.30, .15, .33), big * .75); skin = mix(skin, light * rgb(.62, .16, .16), small * .6)
skin *= (.80 + .22 * fine + .20 * tiny)[..., None]
scab = step(.63, .70, fine) * step(.52, .66, mid); skin = mix(skin, rgb(.13, .045, .03) * (.6 + light), scab * .8)
height = .5 * big + .28 * small + .55 * scab + .35 * tiny + .25 * fine
skin *= .80

# ---- open cuts: dark meat inside, pale torn edges
cuts = [((-.95, -.95, 4.35), (-.15, -1.0, 3.72), .055), ((-.75, -1.0, 4.15), (.05, -1.0, 3.52), .05), ((-.5, -1.0, 3.98), (.25, -.95, 3.36), .045),   # claws across the chest
        ((.35, .55, 4.75), (1.0, .35, 3.9), .07), ((-1.1, .4, 4.6), (-.35, .6, 3.75), .06), ((-.15, .6, 3.5), (.45, .55, 2.9), .055),                     # back
        ((1.45, -.2, 4.2), (1.75, -.45, 3.6), .055), ((-1.55, -.35, 4.1), (-1.9, -.6, 3.45), .05), ((.72, -.55, 2.25), (.98, -.5, 1.6), .06), ((-1.0, -.35, 2.3), (-.72, -.5, 1.75), .05),
        ((-.32, -.75, 5.42), (.12, -1.15, 5.3), .045), ((1.95, -.85, 3.0), (2.1, -1.0, 2.55), .04)]
hole = np.zeros((N, N), np.float32); lip = hole.copy(); runs = hole.copy()
for a, b, wide in cuts:
    d, k = line(a, b); w = wide * np.sqrt(np.clip(np.sin(np.pi * np.clip(k, .02, .98)), 0, 1)) * (.65 + .8 * fine) + 1e-4
    here = step(w * 1.02, w * .72, d); hole = np.maximum(hole, here); lip = np.maximum(lip, step(w * 2.1, w * 1.15, d) * (1 - here))
    # what ran out of it: starts at the cut itself and goes straight down, in separate trickles
    flat_way = np.array([b[0] - a[0], b[1] - a[1]]); kh = ((x - a[0]) * flat_way[0] + (y - a[1]) * flat_way[1]) / (flat_way @ flat_way)
    off = np.hypot(x - a[0] - np.clip(kh, 0, 1) * flat_way[0], y - a[1] - np.clip(kh, 0, 1) * flat_way[1]); drop = a[2] + np.clip(kh, 0, 1) * (b[2] - a[2]) - z
    long = .12 + 1.5 * cloud(.055, (1, 1, 400)) ** 2.2
    runs = np.maximum(runs, step(-.02, .05, drop) * step(.03, -.12, drop - long) * step(.62, .42, off) * step(.03, -.03, np.abs(kh - .5) - .5) * step(.50, .60, cloud(.042, (1, 1, 60))))
meat = rgb(.20, .012, .010) * (.45 + 1.3 * lumps(.05, (1, 1, .4))[..., None])

# ---- blood
front = step(-.05, .45, -face[..., 1]); mouth = np.sqrt((x / .78) ** 2 + ((y + 2.0) / .80) ** 2 + ((z - 4.70) / .58) ** 2)
thick = step(1.12, .50, mouth + (mid - .5) * 1.1 + (fine - .5) * .5)                                             # the whole muzzle
down = 4.62 - z; ways = cloud(.075, (1, 1, 45)); length = .25 + 2.7 * cloud(.085, (1, 1, 400)) ** 1.7                      # and it ran down his front
near_face = step(1.15, .35, np.abs(x) + .10 * down + (mid - .5) * .5)
chin = step(-.15, .45, down) * near_face * front * step(-.35, -.75, y)
thick = np.maximum(thick, chin * step(.10, -.25, down - length) * step(.47, .60, ways + .22 * step(1.1, .1, down)))
spray = step(.60, .66, lumps(.055)) * step(1.9, .5, mouth * .55 + np.abs(x) * .3) * front; thick = np.maximum(thick, spray)
for s in (-1, 1):
    d, k = line((1.95 * s, -.85, 3.1), (2.35 * s, -1.55, 1.2)); arm = np.abs(x) > 1.35
    thick = np.maximum(thick, step(.32, .58, (3.15 - z) / 1.5 + (mid - .5) * .9 + (cloud(.07, (1, 1, 50)) - .5) * .5) * arm * (z < 3.4))   # hands and lower arms
    thick = np.maximum(thick, step(.55, .05, z + (mid - .5) * 1.0) * (np.abs(x) > .4) * .9)     # he walks through it
drops = step(.70, .735, lumps(.075)) * step(.44, .60, mid); thick = np.maximum(thick, drops * .95); thick = np.maximum(thick, runs)
thick = np.clip(thick, 0, 1) * (.38 + .62 * step(.36, .54, fine * .6 + mid * .4 + .14 * step(.6, .3, ao))); old = step(.42, .62, lumps(.4))
fresh, dry = rgb(.30, .005, .004), rgb(.10, .014, .009); blood = mix(np.broadcast_to(fresh, albedo.shape), dry, old * step(.95, .5, thick) * .9) * (.55 + .75 * np.clip(light * 1.3, 0, 1))
out = mix(skin, light * rgb(.92, .50, .44), lip * .75); out = mix(out, meat, hole)
teeth = step(.30, .52, albedo.mean(2)) * step(.055, .10, albedo[..., 0] - albedo[..., 2]) * (mouth < 1.0) * step(.6, .2, ao)
out = mix(out, blood, thick * (1 - .45 * teeth) * .95); out = mix(out, rgb(.10, .003, .003), step(.55, .9, thick) * step(.6, .3, ao) * .6)

rough = np.clip(.60 + .18 * (tiny - .5) - .16 * step(.6, .3, ao) + .12 * scab - .12 * big, .2, 1); rough = rough * (1 - thick) + (.10 + .38 * old * step(.95, .5, thick) + .05 * tiny) * thick; rough = rough * (1 - hole) + .16 * hole
# ---- the bumps: veins stand out, cuts go in, thick blood is smooth and a little raised
height = height * (1 - .75 * thick) + .5 * blur(thick, 2) - 1.7 * blur(hole, 1.2) + .8 * lip
gy, gx = np.gradient(blur(height, .8)); n = bumps * 2 - 1; n[..., 0] -= gx * 2.6; n[..., 1] += gy * 2.6; n /= np.linalg.norm(n, axis=-1, keepdims=True)
save = lambda a, name, q=90: Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).save(f"{OUT}/{name}", quality=q)
save(out, "creep_color.webp"); save(rough, "creep_wet.webp"); save(n * .5 + .5, "creep_skin_normal.webp", 94)
