"""Makes the Creep's own voice from math: its roar, a lower far-away roar,
and the jump scare hit. Run: python3 tools/make_creep_sounds.py (needs numpy
and scipy)."""
import wave
import numpy as np
from scipy.signal import butter, fftconvolve, sosfilt

RATE = 44100
rng = np.random.default_rng(516)
OUT = ["assets/audio/", "unity/Deepwell/Assets/Resources/Audio/"]


def save(name, x, drive=1.0):
    # Laptop speakers can't play the deepest notes: they'd only waste volume.
    x = sosfilt(butter(2, 62, "high", fs=RATE, output="sos"), x)
    x = np.tanh(x / np.max(np.abs(x)) * drive)
    x = x / np.max(np.abs(x)) * 0.95
    fade = int(RATE * 0.05)
    x[-fade:] *= np.linspace(1, 0, fade)
    for folder in OUT:
        with wave.open(f"{folder}{name}.wav", "wb") as w:
            w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
            w.writeframes((x * 32767).astype(np.int16).tobytes())
    print("made", name, round(len(x) / RATE, 2), "s")


def curve(length, points):
    """A line through (time, value) points."""
    t = np.arange(int(RATE * length)) / RATE
    return np.interp(t, [p[0] for p in points], [p[1] for p in points])


def wobble(n, hz):
    """Slow random wandering, about -1..1."""
    k = max(4, int(n / RATE * hz) + 2)
    return np.interp(np.linspace(0, k - 1, n), np.arange(k), rng.uniform(-1, 1, k))


def band(x, low, high):
    return sosfilt(butter(2, [low, high], "band", fs=RATE, output="sos"), x)


def low_pass(x, hz):
    return sosfilt(butter(3, hz, "low", fs=RATE, output="sos"), x)


def moving_mouth(x, centers, width):
    """A formant that slides as the mouth opens: filter in short pieces."""
    size, hop = 2048, 512
    window = np.hanning(size)
    out = np.zeros(len(x) + size)
    padded = np.concatenate([x, np.zeros(size)])
    freqs = np.fft.rfftfreq(size, 1 / RATE)
    for i in range(0, len(x), hop):
        c = centers[min(i, len(centers) - 1)]
        gain = 1 / (1 + ((freqs - c) / (c * width)) ** 2)
        out[i:i + size] += np.fft.irfft(np.fft.rfft(padded[i:i + size] * window) * gain) * window
    return out[:len(x)]


def throat(pitch, rough):
    """One set of vocal cords. They slap shut unevenly, so it rattles."""
    n = len(pitch)
    f = pitch * (1 + 0.05 * wobble(n, 14) + rough * 0.10 * wobble(n, 70))
    phase = np.cumsum(f) / RATE
    saw = 2 * (phase % 1) - 1
    slap = np.exp(-(phase % 1) * 7)
    every_other = 1 - 0.45 * rough * (np.floor(phase) % 2)  # the deep animal rattle
    breath = rng.standard_normal(n) * (0.25 + slap)
    return (saw * 0.6 + slap * 1.4 + breath * 0.8 * rough) * every_other


def voice(length, pitch, mouth, loud, rough=1.0):
    a = throat(pitch, rough) + 0.8 * throat(pitch * 0.503, rough) + 0.45 * throat(pitch * 1.47, rough)
    x = (moving_mouth(a, mouth, 0.35) * 1.0
         + moving_mouth(a, mouth * 2.3, 0.22) * 0.75
         + moving_mouth(a, mouth * 4.6, 0.25) * 0.5
         + low_pass(a, 260) * 0.35)
    gargle = 1 - 0.35 * (0.5 + 0.5 * np.sin(2 * np.pi * np.cumsum(27 + 6 * wobble(len(x), 5)) / RATE))
    x = np.tanh(x / np.std(x) * 1.1 * loud) * gargle * loud
    return x


def tunnel(x, seconds, wet):
    """Echo of a long concrete corridor."""
    n = int(RATE * seconds)
    room = low_pass(rng.standard_normal(n), 2600) * np.exp(-np.arange(n) / RATE * 6.9 / seconds)
    room /= np.sqrt(np.sum(room ** 2))
    tail = fftconvolve(np.concatenate([x, np.zeros(n)]), room)[:len(x) + n]
    return np.concatenate([x, np.zeros(n)]) + tail * wet


def scream(length, start, top, end):
    """The thin, torn scream on top: several clashing notes."""
    p = curve(length, [(0, start), (length * 0.18, top), (length * 0.7, top * 0.92), (length, end)])
    x = sum(throat(p * k, 1.0) * g for k, g in ((1, 1), (1.06, 0.8), (1.41, 0.6), (2.09, 0.35)))
    return band(x, 700, 6500)


# --- the roar: a wet growl that opens up into a bellow, then rattles out
L = 2.7
pitch = curve(L, [(0, 48), (0.3, 62), (0.55, 104), (1.3, 92), (2.0, 66), (L, 40)])
mouth = curve(L, [(0, 230), (0.3, 300), (0.6, 640), (1.4, 560), (2.1, 360), (L, 240)])
loud = curve(L, [(0, 0), (0.06, 0.4), (0.3, 0.5), (0.5, 1), (1.5, 0.95), (2.1, 0.5), (L, 0)])
roar = voice(L, pitch, mouth, loud)
top = np.zeros(len(roar))
s = scream(1.5, 260, 420, 210)
at = int(0.42 * RATE)
top[at:at + len(s)] = s / np.std(s) * curve(1.5, [(0, 0), (0.12, 1), (0.9, 0.7), (1.5, 0)])
save("creep_roar", tunnel(roar + top * 0.2, 1.3, 0.4), 1.6)

# --- far away: only the low part makes it through the concrete
far = low_pass(tunnel(roar, 3.0, 1.6), 420)
save("creep_roar_far", far[:int(4.6 * RATE)], 1.1)

# --- the jump scare: a slam, and the roar and scream both at full at once
L = 1.9
t = np.arange(int(RATE * L)) / RATE
boom = np.sin(2 * np.pi * np.cumsum(34 + 90 * np.exp(-t * 16)) / RATE) * np.exp(-t * 3.2)
crash = band(rng.standard_normal(len(t)), 200, 5000) * np.exp(-t * 13)
full = voice(L, curve(L, [(0, 120), (0.15, 150), (1.2, 118), (L, 70)]),
             curve(L, [(0, 620), (0.2, 780), (1.2, 640), (L, 380)]),
             curve(L, [(0, 1), (1.3, 1), (L, 0)]))
s = scream(L, 480, 760, 420)
s = s / np.std(s) * curve(L, [(0, 1), (1.0, 0.85), (L, 0)])
save("creep_attack", tunnel(full + s * 0.42 + boom * 1.0 + crash * 1.5, 0.8, 0.25), 2.2)
