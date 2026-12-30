"""The front of Ward Zero's broken soda machine (our own drink: VOLT COLA) and its notice board.
    python3 tools/make_ward_pictures.py  -> assets/textures/ward/"""
import os, random
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops
import numpy as np
H = os.path.join(os.path.dirname(__file__), ".."); O = os.path.join(H, "assets/textures/ward"); random.seed(3); rng = np.random.default_rng(3)
def font(s, bold=True):
    from fontTools.ttLib import TTFont
    import io
    f = TTFont(os.path.join(H, "assets/fonts/Oswald-Bold.woff2" if bold else "assets/fonts/IBMPlexMono-500.woff2")); f.flavor = None; b = io.BytesIO(); f.save(b); b.seek(0); return ImageFont.truetype(b, s)
def dirty(im, much=.55):
    w, h = im.size; g = Image.open(os.path.join(H, "assets/textures/grime_noise.png")).convert("RGB").resize((w, h)); n = np.asarray(g, float) / 255; a = np.asarray(im, float)
    m = np.clip((n[..., 1:2] * .6 + n[..., 0:1] * .4 - .42) * 3, 0, 1) * much; a = a * (1 - m) + np.array([26, 20, 14]) * m
    y = np.linspace(0, 1, h)[:, None, None]; a *= .92 - .35 * y ** 3; return Image.fromarray(np.clip(a, 0, 255).astype("uint8"))
W, T = 512, 1024; im = Image.new("RGB", (W, T), (18, 40, 44)); d = ImageDraw.Draw(im); glow = Image.new("L", (W, T), 0); gd = ImageDraw.Draw(glow)
for y in range(40, 700): k = (y - 40) / 660; d.line([(28, y), (360, y)], fill=(int(196 - 60 * k), int(150 - 88 * k), int(52 - 30 * k)))
gd.rectangle([28, 40, 360, 700], fill=255)
bolt = [(225, 70), (120, 330), (190, 330), (140, 560), (300, 270), (222, 270), (285, 70)]; d.polygon(bolt, fill=(238, 226, 178)); d.line(bolt + bolt[:1], fill=(60, 30, 14), width=5)
t = Image.new("L", (640, 160), 0); ImageDraw.Draw(t).text((10, 0), "VOLT COLA", font=font(112), fill=255); t = t.rotate(90, expand=True); im.paste((112, 22, 14), (30, 60), t.resize((92, 600)))
d.text((160, 590), "WAKES THE DEAD", font=font(28), fill=(70, 24, 12)); d.text((160, 630), "ICE COLD   10c", font=font(28), fill=(70, 24, 12))
for i in range(6):
    y = 90 + i * 62; d.rectangle([388, y, 484, y + 44], fill=(150, 138, 104) if i != 3 else (30, 26, 22), outline=(8, 10, 10), width=3); d.text((398, y + 6), ["VOLT", "LEMON", "VOLT", "", "SOLD", "OUT"][i], font=font(24), fill=(90, 24, 14)); gd.rectangle([388, y, 484, y + 44], fill=140 if i in (0, 1, 4) else 0)
d.rectangle([400, 480, 472, 560], fill=(60, 64, 62), outline=(8, 8, 8), width=3); d.rectangle([432, 495, 440, 545], fill=(4, 4, 4)); d.rectangle([396, 590, 476, 650], fill=(12, 14, 14), outline=(90, 94, 90), width=3)
d.rectangle([90, 770, 420, 880], fill=(5, 6, 6), outline=(90, 94, 90), width=5); d.text((130, 905), "NO CREDIT.  NO REFUNDS.", font=font(26), fill=(120, 116, 96))
p = Image.new("RGBA", (190, 120), (176, 168, 138, 255)); pd = ImageDraw.Draw(p); pd.text((14, 8), "OUT OF ORDER", font=font(27), fill=(40, 10, 8)); pd.text((14, 52), "do NOT put your\nhand inside again", font=font(16, False), fill=(30, 30, 40)); p = p.rotate(7, expand=True); im.paste(p, (120, 420), p)
im = dirty(im); d = ImageDraw.Draw(im)
c = (285, 180)  # somebody punched it
for i in range(17):
    import math
    a = i * math.tau / 17 + random.uniform(-.15, .15); x, y = c
    for s in range(5):
        a += random.uniform(-.25, .25); nx, ny = x + math.cos(a) * random.uniform(10, 34), y + math.sin(a) * random.uniform(10, 34)
        if 28 < nx < 360 and 40 < ny < 700: d.line([(x, y), (nx, ny)], fill=(214, 206, 180), width=2)
        x, y = nx, ny
im.save(f"{O}/vending.jpg", quality=88); glow.filter(ImageFilter.GaussianBlur(3)).save(f"{O}/vending_glow_mask.png"); ImageChops.multiply(im, Image.merge("RGB", [glow] * 3)).save(f"{O}/vending_glow.jpg", quality=85); os.remove(f"{O}/vending_glow_mask.png")
b = Image.new("RGB", (1024, 640)); a = np.array([92, 62, 36]) * (1 + rng.normal(0, .16, (640, 1024, 1))); b = Image.fromarray(np.clip(a, 0, 255).astype("uint8"))
def note(x, y, w, h, turn, text, size, color=(182, 174, 146), ink=(28, 26, 30)):
    p = Image.new("RGBA", (w, h), (*color, 255)); ImageDraw.Draw(p).multiline_text((14, 12), text, font=font(size, False), fill=ink, spacing=5); p = p.rotate(turn, expand=True, resample=Image.BICUBIC); b.paste((20, 12, 8), (x + 5, y + 7), p.split()[3]); b.paste(p, (x, y), p); ImageDraw.Draw(b).ellipse([x + w // 2 - 6, y + 8, x + w // 2 + 7, y + 21], fill=(130, 20, 14))
note(50, 40, 330, 250, 3, "NIGHT STAFF\n\nCount the patients\nat 9, 12, 3 and 6.\n\nIf there is one\ntoo many, leave.", 22); note(430, 60, 250, 190, -4, "BED 7\nno food\nno mirrors\nno names", 28, (190, 180, 120)); note(730, 40, 240, 300, 2, "VISITORS\n\nnone\nnone\nnone\nnone\nnone\nnone", 24)
note(90, 340, 300, 230, -2, "He is still\ngrowing.\nThe straps are\nthe wrong size\nagain.", 24, (170, 176, 170)); note(460, 330, 440, 230, 1, "WARD ZERO DOES NOT EXIST.\n\nIf anyone upstairs asks,\nyou work in the laundry.\n\n        - Dr. Calloway", 24)
dirty(b, .4).save(f"{O}/board.jpg", quality=88)
