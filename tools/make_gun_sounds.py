"""The sounds of the guns: shots, empty click, reloading, a casing on the floor. Made from noise, so they are ours.
Run: python3 tools/make_gun_sounds.py"""
import numpy as np, wave
R = 44100; rng = np.random.default_rng(1105)
def band(n, lo, hi):
    f = np.fft.rfft(rng.standard_normal(n)); q = np.fft.rfftfreq(n, 1 / R)
    f *= np.exp(-(np.maximum(0, lo - q) / (lo * .5 + 1)) ** 2) * np.exp(-(np.maximum(0, q - hi) / (hi * .4)) ** 2)
    x = np.fft.irfft(f, n); return x / x.std() * .3
def room(x, long, wet):
    """Hard walls: a few early echoes, then a dark tail."""
    n = int(long * R); t = np.arange(n) / R; h = np.zeros(n)
    for lo, hi, d in ((60, 600, long * .24), (600, 2200, long * .15), (2200, 6000, long * .07)): h += band(n, lo, hi) * np.exp(-t / d)
    h[:int(.012 * R)] *= np.linspace(0, 1, int(.012 * R)); h /= np.sqrt((h ** 2).sum())
    for ms, a in ((9, .5), (17, .42), (29, .35), (43, .28), (71, .2)): h[int(ms * R / 1000)] += a
    L = len(x) + n; y = np.fft.irfft(np.fft.rfft(x, L) * np.fft.rfft(h, L), L); y[:len(x)] += x / wet
    return y * wet
def shot(size, bright, low, long, drive=3.0, wet=.55):
    n = int(.5 * R); t = np.arange(n) / R
    x = 1.5 * bright * band(n, 2500, 11000) * np.exp(-t / (.006 * size)) + 1.6 * band(n, 500, 3500) * np.exp(-t / (.018 * size)) + 1.8 * band(n, 60, 700) * np.exp(-t / (.05 * size))
    x += 1.4 * np.sin(2 * np.pi * (low * t + 90 * .03 * (1 - np.exp(-t / .03)))) * np.exp(-t / (.07 * size))
    x[:20] *= np.linspace(0, 1, 20)
    return np.tanh(room(np.tanh(x * drive), long, wet) * 1.3)
def click(n, f, d, a=1.0):
    t = np.arange(n) / R; x = .7 * band(n, 1500, 8000) * np.exp(-t / .002)
    for k, q in enumerate(f): x += np.sin(2 * np.pi * q * t) * np.exp(-t / (d / (1 + k * .4))) / (k + 1.5)
    return x * a
def put(x, y, at): i = int(at * R); m = min(len(y), len(x) - i); x[i:i + m] += y[:m]
def save(name, x, peak):
    x = x / np.abs(x).max() * peak; x[-2000:] *= np.linspace(1, 0, 2000)
    with wave.open("assets/audio/" + name + ".wav", "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32767).astype("<i2").tobytes())
if __name__ == "__main__":
    save("gun_pistol", shot(.85, 1.0, 75, 1.1), .9)
    save("gun_shotgun", shot(1.7, .8, 48, 1.7, 4), .97)
    save("gun_rifle", shot(1.25, 1.2, 60, 1.5, 3.5), .95)
    n = int(.35 * R); t = np.arange(n) / R
    q = .9 * band(n, 300, 2400) * np.exp(-t / .016) + .4 * band(n, 80, 400) * np.exp(-t / .03); put(q, click(int(.1 * R), (1900, 3100), .012, .35), .03); save("gun_quiet", room(q, .4, .25), .5)
    n = int(.2 * R); x = np.zeros(n); put(x, click(n, (2100, 3400, 5200), .008), 0); put(x, click(n, (1500, 2700), .006, .35), .05); save("gun_empty", x, .45)
    n = int(1.1 * R); x = np.zeros(n); k = int(.2 * R)
    put(x, click(k, (900, 1700, 2600), .012, .8), .02); put(x, .25 * band(k, 800, 4000) * np.sin(np.pi * np.arange(k) / k), .12)
    put(x, click(k, (420, 980, 2100), .02, 1.0), .45); put(x, .3 * band(k, 1000, 5000) * np.sin(np.pi * np.arange(k) / k) ** 2, .66); put(x, click(k, (1100, 2300, 3900), .018, 1.1), .84); save("gun_reload", room(x, .35, .2), .6)
    n = int(.6 * R); x = np.zeros(n)
    for at, a in ((0, 1), (.11, .55), (.19, .35), (.245, .2), (.28, .12)): put(x, click(n, (4300 + 60 * a, 6900, 9800), .045, a), at)
    save("gun_casing", x, .5)
    # blades and clubs, and the grenade
    n = int(.34 * R); t = np.arange(n) / n; w = band(n, 250, 900) * np.sin(np.pi * t) ** 3 + .7 * band(n, 900, 3800) * np.exp(-((t - .5) / .13) ** 2); save("melee_swing", w, .5)
    n = int(.4 * R); t = np.arange(n) / R; x = np.sin(2 * np.pi * (78 * t - 90 * t * t)) * np.exp(-t / .05) + .8 * band(n, 120, 900) * np.exp(-t / .022) + .5 * band(n, 900, 3200) * np.exp(-((t - .03) / .03) ** 2); save("melee_hit", x, .85)
    n = int(.5 * R); x = .9 * click(n, (510, 1270, 2290, 3710), .06); t = np.arange(n) / R; x += .9 * band(n, 120, 1400) * np.exp(-t / .02); save("melee_wall", room(x, .5, .2), .7)
    n = int(1.2 * R); t = np.arange(n) / R
    x = 1.6 * band(n, 25, 260) * np.exp(-t / .22) + 1.3 * band(n, 200, 2500) * np.exp(-t / .06) + .8 * band(n, 2500, 9000) * np.exp(-t / .02) + 1.8 * np.sin(2 * np.pi * (34 * t + 3.2 * (1 - np.exp(-t / .05)))) * np.exp(-t / .25)
    x[:12] *= np.linspace(0, 1, 12); save("grenade_boom", np.tanh(room(np.tanh(2.5 * x), 2.6, .6) * 1.3), .98)
