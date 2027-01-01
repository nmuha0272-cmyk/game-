"""The sounds of the bag (Tab): opening it, closing it, moving something. Made from noise, so they are ours.
Run: python3 tools/make_bag_sounds.py"""
import numpy as np, wave
R = 44100; rng = np.random.default_rng(7)
def band(n, lo, hi):
    f = np.fft.rfft(rng.standard_normal(n)); q = np.fft.rfftfreq(n, 1 / R)
    f *= np.exp(-(np.maximum(0, lo - q) / (lo * .4)) ** 2) * np.exp(-(np.maximum(0, q - hi) / (hi * .4)) ** 2)
    x = np.fft.irfft(f, n); return x / np.abs(x).max()
def rustle(n, k):
    env = np.zeros(n); t = np.arange(n)
    for _ in range(k): env += rng.uniform(.3, 1) * np.exp(-((t - rng.uniform(.1, .85) * n) / (rng.uniform(.01, .05) * R)) ** 2)
    return band(n, 500, 5200) * env / env.max()
def zipper(n, up):
    t = np.arange(n) / n; rate = np.cumsum((70 + 130 * (t if up else 1 - t))) / R
    return band(n, 1800, 7800) * (.25 + .75 * (rate % 1 < .35)) * np.sin(np.pi * t) ** .6
def thud(n, f=95):
    t = np.arange(n) / R; return np.sin(2 * np.pi * f * t) * np.exp(-t * 34) + .35 * band(n, 200, 1500) * np.exp(-t * 60)
def save(name, x, peak):
    x = x / np.abs(x).max() * peak; x[-400:] *= np.linspace(1, 0, 400)
    with wave.open("assets/audio/" + name, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32767).astype("<i2").tobytes())
n = int(.55 * R); a = .8 * rustle(n, 7); z = int(.3 * R); a[:z] += .5 * zipper(z, True); save("bag_open.wav", a, .42)
n = int(.4 * R); a = .7 * rustle(n, 5); z = int(.24 * R); a[-z:] += .5 * zipper(z, False); save("bag_close.wav", a, .36)
n = int(.22 * R); a = .5 * rustle(n, 3); a += .8 * thud(n); save("bag_move.wav", a, .4)
