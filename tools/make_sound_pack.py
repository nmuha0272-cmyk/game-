#!/usr/bin/env python3
"""Turns the downloaded sound effects into the game's private sound pack.

    python3 tools/make_sound_pack.py FOLDER_WITH_THE_MP3S

Trims the silence, evens out the loudness, cuts the running recording into
single footsteps and makes a smooth engine loop. Writes assets/audio/pack/*.wav.
(That folder is not in the public repo.) Needs numpy, scipy and ffmpeg.
"""
import glob, os, subprocess, sys
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt

RATE = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio", "pack")
# our name: (their file name, how loud: RMS in dB of the loud part)
SOUNDS = {
    "flashlight_on": ("Flashlight_on", -22), "flashlight_off": ("Flashlight_off", -22),
    "phone": ("Phone_vibration", -20), "phone_long": ("Phone_vibration_2", -20),
    "car_start": ("Car_starting", -18), "car_rev": ("Car_rev_start", -16),
    "car_pass_1": ("Car_Driving_By", -22), "car_pass_2": ("Car_driving_by_1", -22),
    "car_pass_fast": ("Car_Driving_By_Fast", -18), "car_away": ("Car_driving_away_fast", -18),
    "grunt_1": ("Monster_grunt_5", -14), "grunt_2": ("Monster_grunt_7", -14), "grunt_3": ("Monster", -15),
    "hurt": ("Monster_hurt_3", -13), "groan": ("Monster_Groan_3", -17), "monster_breath": ("Monster_breath", -19),
    "moan_1": ("Monster_moan_distant", -15), "moan_2": ("Monster_suspense_moan_distant", -15),
    "mech_1": ("Monster_Mech", -14), "mech_2": ("Monster_Mech_2", -12),
    "robot_1": ("robotic_groan", -18), "robot_2": ("robotic_groan_3", -18),
    "roar_1": ("Monster_Roar_3", -11), "roar_2": ("Monster_Roar_6", -11), "bark": ("Monster_Roar_2", -12),
    "eating_1": ("Monster_eating", -19), "eating_2": ("Monster_eating_2", -19),
    "bite": ("Bite_2", -17),
    "wet_1": ("Gore_Wet_3", -19), "wet_2": ("Gore_Wet_7", -19), "wet_3": ("Gore_Wet_8", -19), "wet_4": ("Gore_Wet_9", -19),
    "wet_long": ("Gore_Wet_Long", -23),
    "rip_1": ("Gore_Ripping", -21), "rip_2": ("Gore_Ripping_2", -21), "rip_3": ("Gore_Ripping_3", -21),
    "rip_4": ("Gore_Ripping_4", -21), "rip_5": ("Gore_Ripping_5", -21), "rip_6": ("Gore_Ripping_6", -21),
}


def db(x): return 10 ** (x / 20)


def find(folder, name):
    for f in sorted(glob.glob(os.path.join(folder, "*.mp3"))):
        base = os.path.basename(f)[:-4]
        if base == name or (len(base) > 9 and base[8] == "-" and base[9:] == name):
            return f
    return None


def read(path):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).astype(np.float64)


def levels(a, w=RATE // 20):
    n = max(len(a) // w, 1)
    return np.array([np.sqrt(np.mean(a[i * w:(i + 1) * w] ** 2) + 1e-14) for i in range(n)]), w


def trim(a):
    e, w = levels(a)
    loud = np.where(e > max(e.max() * db(-42), db(-70)))[0]
    return a[max(loud[0] * w - w // 2, 0):(loud[-1] + 2) * w]


def finish(a, target):
    """The loud part (top quarter) comes to `target`, peaks are squashed softly, ends fade."""
    e, _ = levels(a)
    top = np.sqrt(np.mean(np.sort(e)[-max(len(e) // 4, 1):] ** 2))
    a = a * db(target) / top
    knee = 0.6
    over = np.abs(a) > knee
    a[over] = np.sign(a[over]) * (knee + (0.97 - knee) * np.tanh((np.abs(a[over]) - knee) / (0.97 - knee)))
    k = min(int(RATE * 0.004), len(a) // 4)
    a[:k] *= np.linspace(0, 1, k)
    k = min(int(RATE * 0.05), len(a) // 4)
    a[-k:] *= np.linspace(1, 0, k)
    return a


def save(name, a):
    wavfile.write(os.path.join(OUT, name + ".wav"), RATE, (np.clip(a, -1, 1) * 32767).astype(np.int16))


def footsteps(a):
    """One file per step: cut wherever the sound suddenly jumps up."""
    e, w = levels(a, RATE // 100)
    e = np.convolve(e, np.ones(3) / 3, "same")
    starts, last = [], -99
    for i in range(1, len(e) - 5):
        if e[i] > e.max() * 0.22 and e[i] == e[max(i - 9, 0):i + 10].max() and i - last > 14:
            starts.append(i); last = i
    steps = []
    for k, s in enumerate(starts):
        a0 = max(s - 3, 0) * w
        a1 = min(a0 + int(RATE * 0.26), len(a), (starts[k + 1] - 3) * w if k + 1 < len(starts) else len(a))
        if a1 - a0 > RATE * 0.12:
            steps.append(a[a0:a1])
    return steps


def engine(a):
    """The steady engine after the rev, spread out into an 8 second loop."""
    steady = a[int(RATE * 1.4):int(RATE * 2.42)]
    rng = np.random.default_rng(7)
    n, g = RATE * 8, int(RATE * 0.4)
    hop, win, out = g // 2, np.sin(np.linspace(0, np.pi, g, False)), np.zeros(n)
    for at in range(0, n, hop):
        s = rng.integers(0, len(steady) - g)
        np.add.at(out, (at + np.arange(g)) % n, steady[s:s + g] * win)
    out = np.tile(out, 2)
    low = sosfilt(butter(2, 900, "low", fs=RATE, output="sos"), out)[n:]  # heard from inside the car
    return low * db(-20) / np.sqrt(np.mean(low ** 2))


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    os.makedirs(OUT, exist_ok=True)
    for name, (theirs, loud) in SOUNDS.items():
        path = find(sys.argv[1], theirs)
        if path is None:
            print("missing:", theirs); continue
        a = trim(read(path))[:RATE * 18]  # nothing needs to be longer than this
        save(name, finish(a, loud))
    path = find(sys.argv[1], "Footsteps__running")
    if path:
        steps = footsteps(read(path))
        for k, step in enumerate(steps):
            save("step_%d" % (k + 1), finish(step.copy(), -13))
        print("footsteps:", len(steps), [round(len(s) / RATE, 2) for s in steps])
    path = find(sys.argv[1], "Car_rev_start")
    if path:
        save("engine_loop", engine(read(path)))


main()
