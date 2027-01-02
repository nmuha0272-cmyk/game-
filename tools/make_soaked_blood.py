"""Draws blood that has soaked into cloth (assets/textures/decals/blood_soak.png): uneven edges that bled outward, darker rims,
a dry brown outer ring.   Run: python tools/make_soaked_blood.py   (needs numpy and Pillow)"""
import numpy as np
from PIL import Image
N = 512; rng = np.random.default_rng(77); f = np.hypot(*np.meshgrid(np.fft.fftfreq(N) * N, np.fft.fftfreq(N) * N))
def noise(size, rough=2.0):
    n = np.fft.ifft2(np.fft.fft2(rng.standard_normal((N, N))) / (f + size) ** rough).real; return (n - n.mean()) / n.std()
def ramp(v, a, b): t = np.clip((v - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
y, x = np.mgrid[-1:1:N * 1j, -1:1:N * 1j]
big, mid, weave = noise(5, 2.2), noise(18, 1.8), noise(90, 1.0)
d = np.minimum(np.hypot((x + .12) / .62, (y + .05) / .46), np.hypot((x - .34) / .36, (y - .30) / .40) + .08)
v = 1 - d + big * .13 + mid * .05 + weave * .012
wet = ramp(v, .10, .22); halo = ramp(v, -.06, .08); rim = np.exp(-((v - .15) / .045) ** 2); heart = ramp(v, .35, .75)
col = np.ones((N, N, 3)) * (.23, .075, .035)
for t, c in ((wet, (.150, .012, .008)), (rim * .8, (.075, .008, .006)), (heart * .8, (.060, .004, .004))): col += (np.array(c) - col) * t[..., None]
col *= (1 + .10 * weave + .07 * mid)[..., None]
a = np.clip(halo * .50 + wet * .46, 0, .96) * ramp(1 - np.maximum(abs(x), abs(y)), 0, .12)
Image.fromarray((np.clip(np.dstack([col ** (1 / 2.2) * .66, a]), 0, 1) * 255).astype('uint8')).save('assets/textures/decals/blood_soak.png')
