#!/usr/bin/env python3
"""Turns bloody handprint pictures into dark, wet blood for the walls.

    python3 tools/convert_handprints.py PRINT_1 PRINT_2 PRINT_3 PRINT_4

Writes assets/textures/hands_dl/hand_1.png ... (and _orm.png = how shiny). Private: we don't
know the pictures' license, so the game falls back to its own drawn handprint without them."""
import os, sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter as blur
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "textures", "hands_dl"); os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(6)
for k, path in enumerate(sys.argv[1:], 1):
    im = Image.open(path).convert("RGBA"); im = im.crop(im.getchannel("A").point(lambda v: 255 * (v > 40)).getbbox())
    im.thumbnail((720, 720)); side = 768; big = Image.new("RGBA", (side, side)); big.paste(im, ((side - im.width) // 2, (side - im.height) // 2))
    a = np.asarray(big, np.float32) / 255; rgb, alpha = a[..., :3], a[..., 3]
    # leftover white or grey edges are not blood
    red = np.clip((rgb[..., 0] - rgb[..., 1:].max(-1)) * 5, 0, 1); dark = np.clip(1 - rgb.max(-1) * 4, 0, 1); alpha = alpha * np.maximum(red, dark)
    cloud = blur(rng.standard_normal((side, side)), 14); cloud = (cloud - cloud.min()) / np.ptp(cloud)
    thick = np.clip(blur(alpha, 9) * 1.1, 0, 1)                      # the middle of a smear is thicker and darker
    light = (.62 + .5 * rgb[..., 0]) * (1.25 - .75 * thick) * (.75 + .5 * cloud)
    colour = np.stack([.40 * light, .022 * light, .018 * light], -1)
    Image.fromarray((np.dstack([np.clip(colour, 0, 1), alpha * (.72 + .28 * thick)]) * 255).astype(np.uint8)).save(f"{OUT}/hand_{k}.png")
    orm = np.dstack([np.ones_like(thick), np.clip(.42 - .30 * thick + .12 * cloud, .08, 1), np.zeros_like(thick)])
    Image.fromarray((orm * 255).astype(np.uint8)).resize((384, 384)).save(f"{OUT}/hand_{k}_orm.png"); print(k, im.size)
