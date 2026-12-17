#!/usr/bin/env python3
"""Derive the two maps the StandardMaterial3D pipeline needs but never had.

normal maps  — sobel of luminance, wrapped so the result tiles with the albedo
grunge map   — tileable low-frequency mottle, used as a *detail albedo* multiply
               so aging is not identical on every wall

Run from the project root:  python3 tools/make_material_maps.py
Writes assets/textures/<name>_n.png and assets/textures/grunge_detail.jpg.
"""
import math, os, random
from PIL import Image, ImageFilter

TEX = "assets/textures"
# (source, output size, strength) — walls and floors carry the relief; the
# plaster and the rug get a soft version so they stop reading as flat colour.
NORMAL_TARGETS = [
    ("wallpaper.jpg", 256, 1.10),
    ("wood_floor.jpg", 512, 1.60),
    ("wood_dark.jpg", 256, 1.20),
    ("plaster_ceiling.jpg", 256, 0.70),
    ("rug.jpg", 256, 0.80),
    ("curtain.jpg", 128, 0.90),
]


def luma(im):
    g = im.convert("L")
    return g


def tiled_blur(im, radius):
    """Blur that wraps at the edges so the map stays tileable."""
    w, h = im.size
    big = Image.new("L", (w * 3, h * 3))
    for yy in range(3):
        for xx in range(3):
            big.paste(im, (xx * w, yy * h))
    big = big.filter(ImageFilter.GaussianBlur(radius))
    return big.crop((w, h, w * 2, h * 2))


def normal_from(path, out_size, strength):
    src = Image.open(path)
    if src.mode != "L":
        src = luma(src)
    if src.size != (out_size, out_size):
        src = src.resize((out_size, out_size), Image.LANCZOS)
    # tame the high frequencies first: raw photo noise becomes gravel otherwise
    src = tiled_blur(src, 1.2)
    w, h = src.size
    px = src.load()
    out = Image.new("RGB", (w, h))
    op = out.load()
    for y in range(h):
        ym = (y - 1) % h
        yp = (y + 1) % h
        for x in range(w):
            xm = (x - 1) % w
            xp = (x + 1) % w
            dx = (px[xp, y] - px[xm, y]) / 255.0
            dy = (px[x, yp] - px[x, ym]) / 255.0
            nx = -dx * strength * 4.0
            ny = -dy * strength * 4.0
            nz = 1.0
            inv = 1.0 / math.sqrt(nx * nx + ny * ny + nz * nz)
            op[x, y] = (
                max(0, min(255, int((nx * inv * 0.5 + 0.5) * 255))),
                max(0, min(255, int((ny * inv * 0.5 + 0.5) * 255))),
                max(0, min(255, int((nz * inv * 0.5 + 0.5) * 255))),
            )
    return out


def make_grunge(out="assets/textures/grunge_detail.jpg", size=256, seed=7):
    rnd = random.Random(seed)
    # two octaves of coarse noise, each built on a wrapped tile
    acc = Image.new("L", (size, size), 128)
    for cell, weight in ((8, 0.55), (3, 0.45)):
        small = Image.new("L", (size // cell, size // cell))
        sp = small.load()
        for y in range(size // cell):
            for x in range(size // cell):
                sp[x, y] = int(128 + (rnd.random() - 0.5) * 120)
        up = small.resize((size, size), Image.BICUBIC)
        acc = Image.blend(acc, up, weight)
    # compress around mid-grey: a multiply that stays within +-8%
    px = acc.load()
    out_im = Image.new("L", (size, size))
    op = out_im.load()
    for y in range(size):
        for x in range(size):
            v = px[x, y] / 255.0
            v = 0.5 + (v - 0.5) * 0.30
            v = 0.96 + v * 0.08
            op[x, y] = max(0, min(255, int(v * 255)))
    out_im.convert("RGB").save(out, quality=88)


def main():
    for name, out_size, strength in NORMAL_TARGETS:
        src = os.path.join(TEX, name)
        if not os.path.exists(src):
            print("skip (missing):", src)
            continue
        dst = os.path.join(TEX, os.path.splitext(name)[0] + "_n.png")
        normal_from(src, out_size, strength).save(dst, optimize=True)
        print("normal:", dst, os.path.getsize(dst) // 1024, "KB")
    make_grunge()
    print("grunge:", os.path.join(TEX, "grunge_detail.jpg"),
          os.path.getsize(os.path.join(TEX, "grunge_detail.jpg")) // 1024, "KB")


if __name__ == "__main__":
    main()
