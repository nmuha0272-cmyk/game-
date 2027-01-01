"""Draws the game's painted, rusting metal (assets/textures/rusty_metal_*.jpg). Every edge meets the other side,
so it repeats without a seam.   Run: python tools/make_rusty_metal.py   (needs numpy and Pillow)"""
import numpy as np
from PIL import Image
N = 1024
rng = np.random.default_rng(1105)
fx, fy = np.meshgrid(np.fft.fftfreq(N) * N, np.fft.fftfreq(N) * N)

def noise(size, rough=2.0, stretch=1.0, most=None):
    """Cloudy noise from 0 to 1. size: how many big blobs fit; stretch > 1: long from top to bottom."""
    f = np.hypot(fx, fy * stretch); amp = 1 / (f + size) ** rough; amp[f < size * .6] *= .15
    if most: amp[f > most] = 0
    n = np.fft.ifft2(np.fft.fft2(rng.standard_normal((N, N))) * amp).real
    r = n.argsort(axis=None).argsort().reshape(N, N) / (N * N - 1)
    return r

def ramp(v, a, b): t = np.clip((v - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def mix(a, b, t): return a + (np.asarray(b) - a) * t[..., None]
def rgb(r, g, b): return np.ones((N, N, 3)) * (r, g, b)

big, mid, fine, speck = noise(4, 1.9), noise(14, 1.7), noise(70, 1.3), noise(260, .8)
runs = noise(9, 1.7, 14)  # water that ran down
# the paint: a dull gray green, darker and yellower in patches
col = rgb(.33, .36, .325) * (.80 + .36 * mid[..., None]) * (.94 + .12 * speck[..., None])
col = mix(col, col * (1.02, .90, .70), ramp(big, .45, .9) * .7)
# where the paint has come off: first a pale lifted edge, then orange rust, then deep brown in the middle
v = big * .50 + mid * .34 + fine * .16
chip = ramp(v, .640, .652); deep = ramp(v, .67, .78)
little = ramp(mid * .25 + fine * .55 + speck * .20, .775, .79) * ramp(big, .25, .7)  # small chips everywhere
chip = np.maximum(chip, little)
halo = ramp(v, .565, .645) * (1 - chip)  # rust water soaked into the paint around it
col = mix(col, col * (.92, .66, .42), halo * .75)
col = mix(col, col * (.62, .44, .29), ramp(runs * .75 + big * .25, .60, .86) * .62 * (1 - chip))
rust = mix(rgb(.33, .155, .062), (.155, .070, .036), deep * .8) * (.62 + .70 * fine[..., None]) * (.8 + .4 * speck[..., None])
rust = mix(rust, (.43, .235, .095), ramp(fine * .6 + speck * .4, .74, .88) * .55)
col = mix(col, rust, chip)
# scratches down to bare steel
cut = np.zeros((N, N))
for i in range(95):
    x, y, a, l = rng.random() * N, rng.random() * N, rng.normal(0, .5) + (np.pi / 2 if i % 3 == 0 else 0), rng.integers(30, 260)
    t = np.arange(l); px = (x + np.cos(a) * t + 2 * np.sin(t / 37)).astype(int) % N; py = (y + np.sin(a) * t).astype(int) % N
    cut[py, px] = np.maximum(cut[py, px], rng.uniform(.25, .9) * np.sin(np.pi * (t + 1) / (l + 1)))
cut *= 1 - chip
col = mix(col, (.50, .49, .46), cut)
height = -chip * .9 - deep * .5 + chip * (fine - .5) * 1.3 + chip * (speck - .5) * .5 + halo * .25 * mid - cut * .5 + .05 * mid + .025 * speck
gx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * 1.5; gy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * 1.5
n = np.dstack([-gx, gy, np.ones((N, N))]); n /= np.linalg.norm(n, axis=2, keepdims=True)
rough = .46 + .20 * mid + .08 * speck; rough = rough * (1 - chip) + chip * (.84 + .14 * fine); rough -= cut * .15
metal = .30 * (1 - chip) + cut * .5
def save(name, a): Image.fromarray((np.clip(a, 0, 1) * 255).astype('uint8')).save(f'assets/textures/rusty_metal_{name}.jpg', quality=92)
save('albedo', col); save('normal', n * .5 + .5); save('rough', rough); save('metal', metal)
