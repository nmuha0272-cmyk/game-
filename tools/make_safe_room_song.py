"""The safe room's song: a slow, slightly out of tune music box (our own; numpy + ffmpeg).
    python3 tools/make_safe_room_song.py  -> assets/audio/safe_room_song.ogg, pencil.wav"""
import numpy as np, subprocess, os, wave
R = 32000; rng = np.random.default_rng(5); here = os.path.join(os.path.dirname(__file__), "..", "assets", "audio"); beat = .62; bars = 16; n = int(bars * 4 * beat * R); out = np.zeros(n)
hz = lambda m: 440 * 2 ** ((m - 69) / 12)
def box(at, m, loud):
    t = np.arange(int(R * 4.5)) / R; f = hz(m) * (1 + rng.normal(0, .0011)); s = np.zeros_like(t)
    for k, a, d in [(1, 1, 1.5), (2.0, .22, .8), (3.98, .3, .45), (6.7, .12, .16), (10.9, .05, .07)]: s += a * np.sin(2 * np.pi * f * k * t) * np.exp(-t / d)
    s *= np.minimum(1, t / .002) * loud; np.add.at(out, (np.arange(len(s)) + int(at * R)) % n, s)
def pad(at, m, long, loud):
    t = np.arange(int(R * long)) / R; e = np.sin(np.pi * t / long) ** 1.2
    s = sum(np.sin(2 * np.pi * hz(m) * d * t + p) for d, p in [(1, 0), (1.003, 1), (.997, 2)]) * e * loud; np.add.at(out, (np.arange(len(s)) + int(at * R)) % n, s)
chords = [(45, (69, 72, 76)), (41, (69, 72, 77)), (48, (67, 72, 76)), (43, (67, 71, 74)), (45, (69, 72, 76)), (50, (69, 74, 77)), (40, (68, 71, 76)), (45, (69, 72, 76))]
tune = [(0, 88, 1.5), (1.5, 86, .5), (2, 84, 2), (4, 81, 3), (7, 83, 1), (8, 84, 1.5), (9.5, 83, .5), (10, 79, 2), (12, 83, 3), (16, 84, 1.5), (17.5, 83, .5), (18, 81, 2), (20, 86, 2), (22, 84, 2), (24, 83, 2), (26, 80, 2), (28, 81, 4)]
for rep in range(2):
    for b, (low, c) in enumerate(chords):
        at = (rep * 8 + b) * 4 * beat; pad(at - .4, low, 4 * beat + 1.2, .05); pad(at - .4, low + 12, 4 * beat + 1.2, .028)
        for q in range(8): box(at + q * beat / 2 + rng.normal(0, .012), c[[0, 1, 2, 1][q % 4]], .10 + .03 * (q % 4 == 0))
    for at, m, _ in tune:
        if rep == 0 or rng.random() > .15: box((rep * 32 + at) * beat + rng.normal(0, .018), m, .24)
wet = out.copy()
for d, g in [(.11, .3), (.19, .25), (.31, .2), (.47, .14), (.73, .09)]: wet += g * np.roll(out, int(d * R))
hiss = np.convolve(rng.normal(0, 1, n), np.ones(12) / 12, "same") * .004; wet = wet + hiss; wet *= .7 / np.abs(wet).max()
def save(p, x, r):
    with wave.open(p, "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(r); w.writeframes((x * 32000).astype("<i2").tobytes())
save("/tmp/_song.wav", wet, R); subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", "/tmp/_song.wav", "-c:a", "libvorbis", "-q:a", "3", os.path.join(here, "safe_room_song.ogg")], check=True); os.remove("/tmp/_song.wav")
# a pencil on paper: a few short strokes of filtered noise
t = np.arange(int(R * 1.5)) / R; x = np.diff(np.convolve(rng.normal(0, 1, len(t) + 1), np.ones(4) / 4, "same")); e = np.zeros_like(t); at = .05
while at < 1.35:
    d = rng.uniform(.05, .14); e += np.where((t > at) & (t < at + d), np.sin(np.pi * np.clip((t - at) / d, 0, 1)), 0) * rng.uniform(.5, 1); at += d + rng.uniform(.01, .07)
x *= e; save(os.path.join(here, "pencil.wav"), .5 * x / np.abs(x).max(), R)
