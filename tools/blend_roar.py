"""Blends a recorded monster roar into the Creep's own sounds: the recording is
its voice, the sounds from make_creep_sounds.py are the rumble underneath.
Run make_creep_sounds.py first (so it's never blended twice), then:

    python tools/blend_roar.py roar.mp3        (needs numpy, scipy, ffmpeg)"""
import subprocess
import sys
import wave

import numpy as np
from scipy.signal import butter, fftconvolve, sosfilt

R = 44100
OUT = ["assets/audio/", "unity/Deepwell/Assets/Resources/Audio/"]
PITCH = 0.88  # a bigger throat


def load(path):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-ac", "1", "-ar", str(R), "-f", "s16le", "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.int16) / 32768.0


def filt(x, kind, hz, order=2):
    return sosfilt(butter(order, hz, kind, fs=R, output="sos"), x)


def loud(x):
    e = np.abs(x)
    return x / np.sqrt(np.mean(x[e > e.max() * 0.05] ** 2))


def mix(*parts):
    """(sound, start in seconds, volume)..."""
    n = max(int(at * R) + len(x) for x, at, _ in parts)
    out = np.zeros(n)
    for x, at, volume in parts:
        i = int(at * R)
        out[i:i + len(x)] += x * volume
    return out


def save(name, x, seconds, drive):
    x = x[:int(seconds * R)].copy()
    x = np.tanh(x / np.abs(x).max() * drive)
    x *= 0.95 / np.abs(x).max()
    n = int(0.25 * R)
    x[-n:] *= np.linspace(1, 0, n)
    for folder in OUT:
        with wave.open(f"{folder}{name}.wav", "wb") as w:
            w.setnchannels(1); w.setsampwidth(2); w.setframerate(R)
            w.writeframes((x * 32767).astype(np.int16).tobytes())
    print("made", name, round(len(x) / R, 2), "s")


real = load(sys.argv[1])
start = np.argmax(np.abs(real) > np.abs(real).max() * 0.2) - int(0.06 * R)  # where it opens its mouth
real = real[max(start, 0):]
real = np.interp(np.arange(0, len(real) - 1, PITCH), np.arange(len(real)), real)
n = int(0.03 * R)
real[:n] *= np.linspace(0, 1, n)
real = loud(real + filt(real, "band", [1500, 4500]) * 1.2)  # some teeth: the recording is dull up there

own = loud(load(OUT[0] + "creep_roar.wav"))
under = filt(own, "low", 260) * 1.0 + filt(own, "high", 2500) * 0.35
save("creep_roar", mix((under, 0.0, 0.75), (real, 0.18, 1.0)), 4.2, 1.7)

tail = np.random.default_rng(5).standard_normal(int(2.6 * R)) * np.exp(-np.arange(int(2.6 * R)) / R * 2.4)
tail = filt(tail, "low", 1500)
tail /= np.sqrt(np.sum(tail ** 2))
far = filt(np.concatenate([real, np.zeros(len(tail))]), "low", 650)
save("creep_roar_far", mix((far, 0.0, 0.5), (fftconvolve(far, tail)[:len(far)], 0.0, 1.0), (loud(load(OUT[0] + "creep_roar_far.wav")), 0.0, 0.5)), 5.5, 1.1)

attack = loud(load(OUT[0] + "creep_attack.wav"))
save("creep_attack", mix((attack, 0.0, 0.9), (real[:int(2.3 * R)], 0.0, 1.0)), 2.5, 1.3)
