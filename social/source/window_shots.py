"""Three pictures of the same window: dark, somebody there, nobody there. window_shots.py station.jpg outfolder"""
import sys
from PIL import Image, ImageDraw, ImageFilter, ImageEnhance
im = Image.open(sys.argv[1]).convert("RGB"); out = sys.argv[2]
def grade(i): return ImageEnhance.Contrast(ImageEnhance.Brightness(i).enhance(1.35)).enhance(1.08)
m = Image.new("L", im.size); ImageDraw.Draw(m).rectangle((508, 236, 582, 340), fill=255); m = m.filter(ImageFilter.GaussianBlur(5))
moved = Image.new("RGB", im.size); moved.paste(im.crop((600, 243, 680, 360)), (508 - 1, 236)); moved.paste(im.crop((590, 233, 684, 357)), (498, 226))
dark = im.copy(); dark.paste(moved, mask=m); grade(dark).save(out + "/w1.png")
grade(im).save(out + "/w2.png")
gone = im.copy(); pane = im.crop((524, 264, 568, 324)); px = pane.load(); w, h = pane.size
lit = Image.new("RGB", (w, h)); q = lit.load()
for y in range(h):
    row = sorted((px[x, y] for x in range(w)), key=sum)[int(w * .8)]
    for x in range(w): q[x, y] = tuple(int(c * (.97 + .03 * ((x * 7 + y * 13) % 5) / 4)) for c in row)
d = ImageDraw.Draw(lit)
for k in (1, 2): d.line((w * k / 3, 0, w * k / 3, h), fill=(94, 58, 24))
for k in (1, 2, 3): d.line((0, h * k / 4, w, h * k / 4 + 1), fill=(94, 58, 24))
pm = Image.new("L", (w, h)); ImageDraw.Draw(pm).polygon(((2, 2), (w - 3, 4), (w - 3, h - 2), (1, h - 4)), fill=255); gone.paste(lit, (524, 264), pm.filter(ImageFilter.GaussianBlur(1)))
# ... and somebody is standing on the path now
k = 6; s = Image.new("L", (60 * k, 90 * k)); d = ImageDraw.Draw(s); P = lambda *q: [(a * k, b * k) for a, b in q]
d.ellipse((26.6 * k, 20 * k, 33.4 * k, 29.5 * k), fill=255); d.rectangle((28.6 * k, 28 * k, 31.4 * k, 33 * k), fill=255)
d.polygon(P((28.6, 31.5), (31.4, 31.5), (36.5, 34), (38, 42), (37.4, 57), (36, 57), (35.4, 43), (34.6, 54), (34.4, 80), (31.6, 80), (30.2, 56), (28.6, 80), (25.8, 80), (25.4, 54), (24.6, 43), (24, 58), (22.6, 58), (22, 42), (23.5, 34)), fill=255)
s = s.resize((48, 72), Image.LANCZOS).filter(ImageFilter.GaussianBlur(.8)).point(lambda v: int(v * .86)); f = Image.new("L", im.size); f.paste(s, (846, 556)); s = f
gone.paste((6, 8, 11), mask=s); grade(gone).save(out + "/w3.png")
