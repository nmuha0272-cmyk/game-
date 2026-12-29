#!/usr/bin/env python3
"""Makes the storm's sound from nothing (no downloads): assets/audio/rain_storm.wav (out in
it) and rain_in_car.wav (drops drumming on the roof), both 10 second loops. Needs numpy, scipy."""
import os
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt

R, SECONDS = 32000, 10
N = R * SECONDS
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")
rng = np.random.default_rng(12)


def band(x, lo, hi):
    """Filtered so the end runs into the start without a click."""
    y = sosfilt(butter(2, [lo, hi], "band", fs=R, output="sos"), np.tile(x, 2))[N:]
    return y / np.sqrt(np.mean(y ** 2))


def swell(parts, deep):
    t = np.arange(N) / N * 2 * np.pi
    return 1 + deep * sum(np.sin(k * t + rng.uniform(0, 6)) / k ** .5 for k in parts) / len(parts)


def drops(count, lo, hi, ring, loud):
    out = np.zeros(N)
    for at, f, v in zip(rng.integers(0, N, count), rng.uniform(lo, hi, count), rng.lognormal(0, .8, count)):
        n = int(R * ring * rng.uniform(.6, 1.6)); t = np.arange(n) / R
        s = (np.sin(2 * np.pi * f * (1 - .25 * t / t[-1]) * t) * .6 + rng.standard_normal(n) * .5) * np.exp(-t / ring * 5) * v
        out[(at + np.arange(n)) % N] += s
    return out / np.abs(out).max() * loud


def save(name, x, level):
    x = x * level / np.sqrt(np.mean(x ** 2)); x = np.tanh(x * 1.1) / 1.1
    wavfile.write(os.path.join(OUT, name + ".wav"), R, (np.clip(x, -1, 1) * 32767).astype(np.int16))


noise = rng.standard_normal(N)
save("rain_storm", band(noise, 900, 9000) * swell((1, 2, 3, 5), .35) + .55 * band(rng.standard_normal(N), 150, 700) * swell((1, 3), .5)
     + 6 * drops(1400, 1500, 5200, .012, 1.0), .11)
save("rain_in_car", .8 * band(noise, 120, 900) * swell((1, 2, 3), .3) + .16 * band(rng.standard_normal(N), 1200, 5000)
     + 9 * drops(520, 240, 900, .035, 1.0) + 5 * drops(700, 900, 2600, .012, 1.0), .10)
