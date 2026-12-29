#!/usr/bin/env python3
"""Paints the forest road's pictures from nothing: wet asphalt, and mud with fallen leaves.
Both repeat without a seam. Writes assets/textures/forest_*.png. Needs numpy, scipy, pillow."""
import os
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter as blur

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "textures")
N = 1024; rng = np.random.default_rng(22)
def cloud(s): a = blur(rng.standard_normal((N, N)), s, mode="wrap"); return (a - a.min()) / (a.max() - a.min())
def normal(h, k):
    n = np.stack([(np.roll(h, 1, 1) - np.roll(h, -1, 1)) * k, (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * k, np.ones_like(h)], -1)
    return n / np.linalg.norm(n, axis=-1, keepdims=True) * .5 + .5
def save(name, a): Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).save(os.path.join(OUT, name + ".png"))

# asphalt: little stones, darker tracks, and puddles that are smooth as glass
grit = blur(rng.standard_normal((N, N)), .9, mode="wrap"); grit /= np.abs(grit).max(); big = cloud(60); wet = np.clip((cloud(45) - .5) * 2.6, 0, 1)
tone = .115 + .08 * grit + .05 * (big - .5); tone *= 1 - .3 * wet
save("forest_road", np.stack([tone, tone * 1.0, tone * 1.05], -1)); save("forest_road_normal", normal(grit * (1 - wet) + .3 * blur(grit, 3, mode="wrap"), 1.6))
save("forest_road_rough", .10 + .38 * (1 - wet) + .10 * grit * (1 - wet))

# the forest floor: mud, needles, then hundreds of fallen leaves on top of each other
col = np.array([.13, .10, .07]) * (.6 + .8 * cloud(18)[..., None]) * (1 + .5 * grit[..., None]); height = .25 * cloud(10) + .1 * grit; yy, xx = np.mgrid[0:N, 0:N]
for _ in range(2600):
    x, y, a, long = rng.integers(0, N), rng.integers(0, N), rng.uniform(0, 6.3), rng.uniform(9, 30); r = int(long) + 2
    dy, dx = np.mgrid[-r:r + 1, -r:r + 1]; u = dx * np.cos(a) + dy * np.sin(a); v = -dx * np.sin(a) + dy * np.cos(a); k = np.clip(1 - np.abs(u) / long, 0, 1)
    needle = rng.random() < .35; wide = long * (.05 if needle else rng.uniform(.3, .5)) * np.sqrt(k); on = (np.abs(v) < wide) & (k > 0)
    c = np.array([(.30, .17, .06), (.36, .24, .08), (.20, .11, .05), (.26, .09, .04), (.17, .19, .07)][rng.integers(5)]) * rng.uniform(.5, 1.15)
    iy, ix = (y + dy[on]) % N, (x + dx[on]) % N; vein = 1 - .3 * (np.abs(v[on]) < .8); col[iy, ix] = c * vein[:, None]; height[iy, ix] = .4 + .3 * rng.random() + .25 * (1 - np.abs(v[on]) / np.maximum(wide[on], 1))
save("forest_floor", col); save("forest_floor_normal", normal(blur(height, .8, mode="wrap"), 2.2))
