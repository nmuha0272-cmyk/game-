"""Draws the four X-ray films and the chapel window, and makes the nurse-call bell, for the old hospital.

    python3 tools/make_hospital_extras.py      (needs numpy and Pillow)
"""
import math, os, random, wave
import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

HERE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets")
OUT = os.path.join(HERE, "textures", "old_hospital"); os.makedirs(OUT, exist_ok=True)
W, H = 512, 640


def film(name, flesh, bones, holes=()):
    """flesh/bones: functions that draw on a grayscale picture. Bones glow, edges glow more than the middle."""
    soft = Image.new("L", (W, H), 0); flesh(ImageDraw.Draw(soft)); soft = soft.filter(ImageFilter.GaussianBlur(16))
    hard = Image.new("L", (W, H), 0); bones(ImageDraw.Draw(hard))
    for hole in holes: ImageDraw.Draw(hard).ellipse(hole, fill=0)
    core = hard.filter(ImageFilter.GaussianBlur(9)); edge = ImageChops.subtract(hard.filter(ImageFilter.GaussianBlur(2)), core.point(lambda v: int(v * 0.8)))
    a = np.asarray(soft, float) * 0.30 + np.asarray(hard.filter(ImageFilter.GaussianBlur(3)), float) * 0.42 + np.asarray(edge, float) * 0.75
    grain = np.random.default_rng(len(name)).normal(0, 5, (H, W)); y, x = np.mgrid[0:H, 0:W]
    a = np.clip(a + grain + 10, 0, 255) * (1 - 0.35 * (((x - W / 2) / W) ** 2 + ((y - H / 2) / H) ** 2) * 2)
    rgb = np.stack([a * 0.72, a * 0.88, a * 1.0], -1).clip(0, 255).astype(np.uint8)
    picture = Image.fromarray(rgb); d = ImageDraw.Draw(picture)
    d.rectangle((0, 0, W - 1, H - 1), outline=(12, 16, 20), width=14)
    picture.save(os.path.join(OUT, name + ".jpg"), quality=88)


def bone(d, a, b, r, v=230):
    d.line((*a, *b), fill=v, width=int(r * 1.3))
    for p in (a, b): d.ellipse((p[0] - r, p[1] - r, p[0] + r, p[1] + r), fill=v)


def skull_f(d): d.ellipse((96, 60, 416, 440), fill=220); d.rectangle((180, 400, 332, 640), fill=190)
def skull_b(d):
    d.ellipse((110, 74, 402, 400), fill=190); d.polygon([(160, 360), (352, 360), (322, 520), (190, 520)], fill=185)
    for k in range(6): d.rectangle((196 + k * 20, 424, 212 + k * 20, 452), fill=255); d.rectangle((200 + k * 19, 458, 214 + k * 19, 486), fill=255)
    for k in range(4): d.rounded_rectangle((222, 540 + k * 30, 290, 562 + k * 30), 6, fill=210)
def ribs_f(d): d.rounded_rectangle((40, 40, 472, 620), 120, fill=200)
def ribs_b(d):
    for k in range(15): d.rounded_rectangle((234, 20 + k * 41, 278, 52 + k * 41), 8, fill=235)
    for k in range(9):
        y = 90 + k * 50; w = 120 + 62 * math.sin((k + 1.4) / 9 * math.pi)
        for s in (-1, 1):
            box = (256 - w, y - 20, 256, y + 120) if s < 0 else (256, y - 20, 256 + w, y + 120)
            d.arc((256 - w, y - 26, 256 + w, y + 130), 180 if s < 0 else 270, 268 if s < 0 else 360, fill=200, width=15)
    bone(d, (80, 72), (236, 96), 11); bone(d, (432, 72), (276, 96), 11)
def hand_f(d): hand(d, 34, 150)
def hand_b(d): hand(d, 11, 235, True)
def hand(d, r, v, joints=False):
    wrist = (256, 520)
    for k, (tx, ty, n) in enumerate([(92, 330, 2), (152, 120, 3), (236, 60, 3), (322, 78, 3), (408, 160, 3)]):
        base = (176 + k * 40, 340 if k else 420); pts = [wrist, base] + [(base[0] + (tx - base[0]) * q / n, base[1] + (ty - base[1]) * q / n) for q in range(1, n + 1)]
        for a, b in zip(pts, pts[1:]):
            if joints:
                dx, dy = b[0] - a[0], b[1] - a[1]; L = math.hypot(dx, dy); g = 13 / L
                bone(d, (a[0] + dx * g, a[1] + dy * g), (b[0] - dx * g, b[1] - dy * g), r, v)
            else: bone(d, a, b, r, v)
    for x in (232, 284): bone(d, (x, 540), (x + (x - 258) * 0.2, 660), r * 1.3, v)
    if joints:
        for k in range(7): d.ellipse((212 + (k % 4) * 24, 478 + (k // 4) * 26, 236 + (k % 4) * 24, 502 + (k // 4) * 26), fill=v)
def long_f(d): d.ellipse((130, 20, 382, 700), fill=180)
def long_b(d):  # a leg bone that is far too long, and has one joint too many
    bone(d, (256, 10), (244, 190), 22); bone(d, (244, 226), (276, 400), 20); bone(d, (276, 432), (250, 630), 19); bone(d, (300, 440), (286, 630), 9)
    for p in ((244, 208), (276, 416)): d.ellipse((p[0] - 34, p[1] - 22, p[0] + 34, p[1] + 22), fill=220)


film("xray_1", skull_f, skull_b, [(158, 210, 238, 294), (274, 210, 354, 294), (236, 310, 276, 362)])
film("xray_2", ribs_f, ribs_b); film("xray_3", hand_f, hand_b); film("xray_4", long_f, long_b)

# --- the chapel window: bits of colored glass between lead lines
random.seed(11); w, h = 384, 768
pts = [(random.uniform(0, w), random.uniform(0, h)) for _ in range(150)]
y, x = np.mgrid[0:h, 0:w]; near = np.full((h, w), 1e9); second = near.copy(); which = np.zeros((h, w), int)
for k, (px, py) in enumerate(pts):
    dist = np.hypot(x - px, y - py); closer = dist < near
    second = np.where(closer, near, np.minimum(second, dist)); which = np.where(closer, k, which); near = np.where(closer, dist, near)
glass = []
for px, py in pts:
    ring = math.hypot((px - w / 2) / 90, (py - 230) / 90)
    if ring < 1: c = (210, 150, 50)                                   # a pale sun
    elif abs(px - w / 2) < 46 and py > 300: c = (150, 26, 20)          # someone tall in red
    elif abs(px - w / 2) < 120 and 330 < py < 420: c = (150, 26, 20)   # his arms, too long
    else: c = random.choice([(20, 46, 96), (16, 70, 84), (34, 30, 88), (24, 74, 50)])
    f = random.uniform(0.6, 1.15); glass.append([min(255, v * f) for v in c])
img = np.array(glass)[which] * np.clip((second - near) / 5.0, 0.03, 1)[..., None]
Image.fromarray(img.clip(0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.8)).save(os.path.join(OUT, "window.jpg"), quality=88)

# --- the call bell: a little hammer on a brass cup, far too fast
rate = 32000; t = np.arange(int(rate * 2.2)) / rate; s = np.zeros_like(t); dice = np.random.default_rng(3)
for k in range(26):
    at = k / 17.0 + dice.normal(0, 0.002); m = t >= at; q = t[m] - at
    for f, a, d in ((1870, 1, 9), (2960, .55, 13), (4420, .4, 20), (6130, .22, 30), (930, .25, 7)): s[m] += a * np.sin(2 * np.pi * f * (1 + 0.002 * k % 0.004) * q) * np.exp(-q * d)
    s[m] += dice.normal(0, 1, m.sum()) * np.exp(-q * 320) * 0.9
s = np.tanh(s / np.abs(s).max() * 1.8) * 0.72; s[-3000:] *= np.linspace(1, 0, 3000)
with wave.open(os.path.join(HERE, "audio", "call_bell.wav"), "wb") as f:
    f.setnchannels(1); f.setsampwidth(2); f.setframerate(rate); f.writeframes((s * 32000).astype("<i2").tobytes())
print("old hospital extras written")
