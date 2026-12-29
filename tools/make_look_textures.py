"""Makes the grime the walls and floors are dirtied with, and the flashlight's
beam. Run: python3 tools/make_look_textures.py (needs numpy, scipy, pillow)"""
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

rng = np.random.default_rng(12)
N = 1024


def clouds(power, low=1, high=N, stretch=1.0):
    """Tiling noise: random waves, bigger ones stronger."""
    fy, fx = np.meshgrid(np.fft.fftfreq(N) * N, np.fft.rfftfreq(N) * N, indexing="ij")
    f = np.sqrt(fx ** 2 + (fy * stretch) ** 2)
    f[0, 0] = 1e9
    size = np.where((f >= low) & (f <= high), f ** -power, 0)
    x = np.fft.irfft2(np.fft.rfft2(rng.standard_normal((N, N))) * size, (N, N))
    x = np.argsort(np.argsort(x.ravel())).reshape(N, N) / (N * N - 1)  # every grey equally common
    return x


big = clouds(1.7)                                    # R: soft patches
chips = clouds(1.25, 3)                              # G: where paint has flaked
drips = clouds(1.3, 4, stretch=7.0)                  # B: long streaks running down
fine = clouds(0.6, 24)                               # A: speckle
Image.fromarray((np.stack([big, chips, drips, fine], -1) * 255).astype(np.uint8), "RGBA").save("assets/textures/grime_noise.png")

# The beam: a hot middle, the faint rings of a cheap reflector, smudged glass.
S = 512
y, x = np.mgrid[-1:1:S * 1j, -1:1:S * 1j]
r = np.hypot(x * 1.02, y * 0.99)
beam = 0.62 * np.exp(-(r / 0.2) ** 2) + 0.5 * np.exp(-(r / 0.52) ** 2) + 0.2 * np.clip(1 - r, 0, 1) ** 0.6
beam *= 1 + 0.10 * np.sin(r * 46 + 0.8 * np.sin(np.arctan2(y, x) * 3)) * np.exp(-((r - 0.5) / 0.28) ** 2)
beam += 0.10 * np.exp(-((r - 0.80) / 0.035) ** 2)
smudge = gaussian_filter(rng.standard_normal((S, S)), 22, mode="wrap")
beam *= 1 + 0.10 * smudge / smudge.std()
beam *= np.clip((0.97 - r) / 0.12, 0, 1)
beam = np.clip(beam / beam.max(), 0, 1) ** 0.85
Image.fromarray((np.stack([beam, beam * (0.985 - 0.05 * np.clip(r, 0, 1)), beam * (0.96 - 0.14 * np.clip(r, 0, 1))], -1) * 255).astype(np.uint8)).save("assets/textures/flashlight_beam.png")
print("made grime_noise.png and flashlight_beam.png")
