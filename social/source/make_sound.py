"""The sound for the tall teaser videos. make_sound.py info.json audiofolder outfolder"""
import sys, json, numpy as np
from scipy.io import wavfile
from scipy.signal import resample_poly, butter, sosfilt
I, A, O = json.load(open(sys.argv[1])), sys.argv[2], sys.argv[3]; SR = 48000; rng = np.random.default_rng(1)
def load(n):
    r, a = wavfile.read(f"{A}/{n}.wav"); a = a.astype(float)
    if a.ndim > 1: a = a.mean(1)
    a = resample_poly(a, SR, r); return a / (np.abs(a).max() + 1e-9)
def band(a, lo, hi): return sosfilt(butter(2, (lo, hi), "band", fs=SR, output="sos"), a)
class Mix:
    def __init__(s, T): s.m = np.zeros((int(T * SR), 2)); s.T = T
    def add(s, a, t, v=1., pan=0., end=None, fade=.02):
        i = int(t * SR); a = a[:len(s.m) - i].copy()
        if end: a = a[:int((end - t) * SR)]
        k = min(int(fade * SR), len(a) // 2); a[:k] *= np.linspace(0, 1, k); a[-k:] *= np.linspace(1, 0, k)
        s.m[i:i + len(a), 0] += a * v * min(1, 1 - pan); s.m[i:i + len(a), 1] += a * v * min(1, 1 + pan)
    def bed(s, a, v, t=0., end=None):
        n = int(((end or s.T) - t) * SR); s.add(np.tile(a, n // len(a) + 1)[:n], t, v, 0, None, .25)
    def save(s, n):
        m = np.tanh(s.m * 1.1); m *= .89 / np.abs(m).max(); k = int(.5 * SR); m[-k:] *= np.linspace(1, 0, k)[:, None]
        wavfile.write(f"{O}/{n}.wav", SR, (m * 32767).astype(np.int16))
def boom(T=2.4, f=46): t = np.arange(int(T * SR)) / SR; return np.sin(2 * np.pi * (f * t + 26 * (1 - np.exp(-t * 14)) / 14)) * np.exp(-t * 2.1)
def rise(T): t = np.arange(int(T * SR)) / SR; return (band(rng.normal(size=len(t)), 200, 2600) * 1.4 + .35 * np.sin(2 * np.pi * (70 * t + 45 * t * t / T))) * (t / T) ** 2.4
def scratch(T):
    n = int(T * SR); t = np.arange(n) / SR; e = np.clip(np.sin(2 * np.pi * 5.3 * t + 1.5 * np.sin(2 * np.pi * 1.7 * t)) + .35, 0, 1) ** .7
    a = band(rng.normal(size=n), 1900, 7200) * e; return a / np.abs(a).max()
def tap(): t = np.arange(int(.05 * SR)) / SR; a = band(rng.normal(size=len(t)), 700, 5200) * np.exp(-t * 130); return a / np.abs(a).max()
hit = lambda m, t, v=1.: (m.add(boom(), t, v), m.add(load("stinger"), t, .55 * v, end=min(m.T, t + 2.4), fade=.01))
drone, static, rain = load("ambient_drone"), load("radio_static"), load("rain_storm")

m = Mix(I["sign"]["len"]); m.bed(drone, .3, 0, 17); m.bed(load("fluorescent_buzz"), .05, 0, 9.5)
for a, l in zip(I["sign"]["at"], I["sign"]["rl"]):
    for p, q in ((0, .45), (.5, .7), (.75, 1)): m.add(scratch(l * (q - p)), a + l * p, .34, .15)
m.add(load("distant_clank"), 9.45, .5, -.4); m.add(boom(), 11.95, .7); m.add(scratch(.8), 13, .4, .15); m.add(scratch(.9), 14.1, .5, .1); m.add(rise(4), 13, .5); m.add(scratch(1.2), 15.2, .55, .1); hit(m, 17.05, 1); m.save("sign")

m = Mix(I["window"]["len"]); m.bed(rain, .2, 0, 14.75); m.bed(drone, .3, 0, 14)
for g in (3.5, 7.9, 10.7, 13.9): m.add(static, g - .12, .6, end=g + .22, fade=.01)
m.add(tap(), 3.5, .9); m.add(boom(), 3.55, .5); m.add(boom(), 8, .6); m.add(load("distant_clank"), 9.3, .35, .6); m.add(rise(3.2), 10.7, .75)
m.add(load("monster_screech"), 14, .75, end=14.8); m.add(boom(), 14, 1); m.add(boom(3, 40), 14.8, .6); m.save("window")

m = Mix(I["signal"]["len"]); Z = I["signal"]["morse"]; m.bed(static, .13, 0, Z + 3); m.bed(drone, .25, 0, Z + 3)
for a, l in I["signal"]["dots"]:
    t = np.arange(int(l * SR)) / SR; m.add(np.sin(2 * np.pi * 640 * t) + .2 * np.sin(2 * np.pi * 1280 * t), a, .4, fade=.006)
m.add(boom(), Z, .7); m.add(load("monster_breath"), Z + 1.2, .6, -.7, end=Z + 2.9); hit(m, Z + 3, .9); m.save("signal")

m = Mix(I["story"]["len"]); m.bed(drone, .3, 0, 12.5); m.bed(static, .05, 0, 12.5)
for s, t in (("Your brother went in there", 1), ("three weeks ago.", 2.3), ("Tonight, his voice", 4), ("came over the radio.", 5), ("He said,", 6.9), ("“Don't come.”", 7.9), ("Then something else said,", 10.3)):
    for i, c in enumerate(s):
        if c != " ": m.add(tap(), t + i / 24, .2 + .1 * rng.random(), .1)
m.add(static, 4, .22, end=6.4, fade=.3); m.add(boom(), 7.9, .6); m.add(load("creep_roar_far"), 12.6, .8, end=14.9); m.add(boom(2.6, 38), 12.6, 1); m.add(boom(), 14.9, .6); m.save("story")
