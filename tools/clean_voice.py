"""Cleans up voice lines for the opening, makes them all equally loud, and
writes how open the mouth should be while they play.

    python tools/clean_voice.py lines_folder

lines_folder has road_01.wav, meet_06.wav... (named after the ids in
data/opening_dialogue.json). Out come assets/audio/voice/<id>.ogg and
data/voice_mouths.json. Needs numpy, scipy and ffmpeg."""
import glob
import json
import os
import subprocess
import sys
import wave

import numpy as np
from scipy.ndimage import gaussian_filter1d
from scipy.signal import butter, sosfiltfilt

R = 44100
MOUTHS = "data/voice_mouths.json"


def load(path):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-ac", "1", "-ar", str(R), "-f", "s16le", "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.int16) / 32768.0


def save(path, x):
    with wave.open(path, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R)
        w.writeframes((np.clip(x, -1, 1) * 32767).astype(np.int16).tobytes())


def band(x, kind, hz, order=2):
    return sosfiltfilt(butter(order, hz, kind, fs=R, output="sos"), x)


def level(x, ms):
    return np.sqrt(gaussian_filter1d(x ** 2, ms * R / 1000) + 1e-12)


def polish(x):
    x = band(x - x.mean(), "high", 75)
    x = x - band(x, "band", [200, 400], 1) * 0.2          # less boxy
    x = x + band(x, "band", [2200, 4500], 1) * 0.15       # clearer words
    sharp = band(x, "band", [5000, 10500])                # softer "s"
    e = level(sharp, 4)
    x = x - sharp * (1 - np.minimum(1, np.percentile(e, 88) / e))
    e = level(x, 20)                                      # quiet words up a little
    t = np.percentile(e, 95) * 0.45
    x = x * gaussian_filter1d(np.where(e > t, (e / t) ** (1 / 1.6 - 1), 1), 0.006 * R)
    e = level(x, 20)                                      # everybody equally loud
    x = x / np.sqrt(np.mean(x[e > np.percentile(e, 95) * 0.15] ** 2)) * 0.15
    peak = np.abs(x).max()
    if peak > 0.89:
        x = np.tanh(x / peak * 1.25) / np.tanh(1.25) * 0.89
    n = int(0.012 * R)
    x[:n] *= np.linspace(0, 1, n)
    x[-3 * n:] *= np.linspace(1, 0, 3 * n)
    return x


def mouth(x):
    """How open (0-1) at 24 pictures a second."""
    step = R / 24
    e = np.array([x[int(i * step):int((i + 1) * step)].std() for i in range(int(len(x) / step))])
    return [round(float(v), 2) for v in np.clip((e / np.percentile(e, 95) - 0.12) / 0.88, 0, 1) ** 0.8 * 0.85]


if __name__ == "__main__":
    mouths = json.load(open(MOUTHS)) if os.path.exists(MOUTHS) else {}
    for path in sorted(glob.glob(os.path.join(sys.argv[1], "*.wav"))):
        name = os.path.splitext(os.path.basename(path))[0]
        line = polish(load(path))
        save("/tmp/voice_line.wav", line)
        subprocess.check_call(["ffmpeg", "-v", "error", "-y", "-i", "/tmp/voice_line.wav", "-c:a", "libvorbis", "-q:a", "6",
                               f"assets/audio/voice/{name}.ogg"])
        mouths[name] = mouth(line)
        print(name, round(len(line) / R, 2), "s")
    json.dump(mouths, open(MOUTHS, "w"))
