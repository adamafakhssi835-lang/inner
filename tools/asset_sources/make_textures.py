"""Procedural environment textures for THE LAST FRAME (original, generated)."""
import os, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "textures")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(414)

def smooth_noise(w, h, cells=8, seed=0, octaves=4):
    r = np.random.default_rng(seed)
    total = np.zeros((h, w), dtype=np.float32)
    amp = 1.0; norm = 0.0
    for o in range(octaves):
        cw = max(2, int(cells * (2 ** o))); ch = max(2, int(cells * (2 ** o) * h / w))
        grid = r.random((ch + 1, cw + 1)).astype(np.float32)
        # bilinear upsample with wrap for seamlessness
        ys = np.linspace(0, ch, h, endpoint=False); xs = np.linspace(0, cw, w, endpoint=False)
        y0 = ys.astype(int) % ch; x0 = xs.astype(int) % cw
        fy = (ys - ys.astype(int))[:, None]; fx = (xs - xs.astype(int))[None, :]
        # smoothstep
        fy = fy * fy * (3 - 2 * fy); fx = fx * fx * (3 - 2 * fx)
        a = grid[y0][:, x0]; b = grid[y0][:, (x0 + 1) % cw]
        c = grid[(y0 + 1) % ch][:, x0]; d = grid[(y0 + 1) % ch][:, (x0 + 1) % cw]
        total += amp * ((a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy)
        norm += amp; amp *= 0.5
    return total / norm

def save(arr, name, size=None, quality=86):
    img = Image.fromarray(np.clip(arr * 255, 0, 255).astype(np.uint8))
    if size: img = img.resize(size, Image.LANCZOS)
    img.save(os.path.join(OUT, name), quality=quality, optimize=True)
    print(name, img.size, os.path.getsize(os.path.join(OUT, name)))

def tint(gray, c0, c1):
    return c0 + (c1 - c0) * gray[..., None]

def make_wallpaper():
    w = h = 512
    n = smooth_noise(w, h, 6, 11, 5)
    fine = smooth_noise(w, h, 64, 12, 2)
    base = np.zeros((h, w, 3), dtype=np.float32)
    # faded olive-brown / sickly beige
    base[:] = (0.42, 0.40, 0.32)
    # vertical stripe damask suggestion
    xs = np.arange(w) / w
    stripe = 0.5 + 0.5 * np.cos(xs * math.tau * 8)
    stripe = (stripe ** 3)[None, :]
    # damask motif: offset rows of diamonds
    yy, xx = np.mgrid[0:h, 0:w]
    u = (xx / w) * 8.0; v = (yy / h) * 8.0
    row = np.floor(v)
    u2 = u + 0.5 * (row % 2)
    du = np.abs((u2 % 1.0) - 0.5); dv = np.abs((v % 1.0) - 0.5)
    diamond = np.clip(1.0 - (du + dv) * 2.4, 0, 1)
    motif = (diamond ** 1.5) * 0.35
    pat = (stripe * 0.12 + motif)
    shade = 0.78 + 0.30 * n + 0.08 * (fine - 0.5) - 0.22 * pat
    arr = base * shade[..., None]
    # stains / water marks near edges
    stain = smooth_noise(w, h, 3, 21, 4)
    arr *= (0.88 + 0.24 * stain[..., None])
    # peeling darker patches
    peel = (smooth_noise(w, h, 5, 31, 3) > 0.66).astype(np.float32)
    peel = np.asarray(Image.fromarray((peel * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(3))) / 255.0
    arr = arr * (1 - 0.35 * peel[..., None]) + np.array([0.33, 0.30, 0.25]) * 0.35 * peel[..., None]
    save(arr, "wallpaper.jpg")

def make_wood_floor():
    w = h = 512
    planks = 6
    arr = np.zeros((h, w, 3), dtype=np.float32)
    grain = smooth_noise(w, h, 10, 41, 5)
    fine = smooth_noise(w, 64, 32, 42, 2)
    fine = np.asarray(Image.fromarray((fine * 255).astype(np.uint8)).resize((w, h))) / 255.0
    pw = w // planks
    for p in range(planks):
        x0, x1 = p * pw, (p + 1) * pw
        tone = 0.30 + 0.10 * rng.random()
        col = np.array([0.30, 0.21, 0.14]) * (tone / 0.35)
        # grain stretched vertically
        g = np.asarray(Image.fromarray((grain[:, (p * 53) % w: (p * 53) % w + 40] * 255).astype(np.uint8)).resize((pw, h), Image.BILINEAR)) / 255.0 if False else grain[:, x0:x1]
        g2 = np.asarray(Image.fromarray((smooth_noise(pw, h, 3, 50 + p, 4) * 255).astype(np.uint8)).resize((pw, h))) / 255.0
        streak = smooth_noise(pw, h, 14, 60 + p, 2)
        arr[:, x0:x1, :] = col[None, None, :] * (0.72 + 0.35 * g2 + 0.25 * streak)[..., None]
        arr[:, x0:x1, :] *= (0.90 + 0.2 * fine[:, x0:x1])[..., None]
        # plank seams
        arr[:, x0:x0 + 2, :] *= 0.35
        arr[:, x1 - 2:x1, :] *= 0.55
        # horizontal butt joints
        for _ in range(2):
            yj = int(rng.random() * h)
            arr[yj:yj + 2, x0:x1, :] *= 0.45
    # scuffs and dust
    dust = smooth_noise(w, h, 6, 71, 4)
    arr = arr * (0.86 + 0.26 * dust[..., None])
    save(arr, "wood_floor.jpg")

def make_wood_dark():
    w = h = 256
    g = smooth_noise(w, h, 4, 81, 4)
    streak = smooth_noise(32, h, 10, 82, 3)
    streak = np.asarray(Image.fromarray((streak * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)) / 255.0
    lum = 0.55 + 0.35 * (streak - 0.5) + 0.25 * (g - 0.5)
    col = np.array([0.30, 0.195, 0.115])[None, None, :] * lum[..., None] / 0.55
    save(col, "wood_dark.jpg")

def make_plaster():
    w = h = 256
    g = smooth_noise(w, h, 5, 91, 4)
    f = smooth_noise(w, h, 40, 92, 2)
    arr = np.array([0.50, 0.47, 0.40])[None, None, :] * (0.80 + 0.25 * g + 0.10 * f)[..., None]
    stain = np.clip((smooth_noise(w, h, 3, 95, 4) - 0.55) * 3, 0, 1)
    arr *= (1 - 0.35 * stain[..., None])
    save(arr, "plaster_ceiling.jpg")

def make_rug():
    w, h = 512, 384
    img = Image.new("RGB", (w, h), (52, 40, 32))
    d = ImageDraw.Draw(img)
    # border bands
    for i, col in enumerate([(92, 72, 52), (60, 44, 34), (104, 82, 58), (44, 34, 28)]):
        m = 8 + i * 16
        d.rectangle([m, m, w - m, h - m], outline=col, width=8)
    # inner field
    d.rectangle([78, 62, w - 78, h - 62], fill=(70, 52, 40))
    cx, cy = w // 2, h // 2
    for i, col in enumerate([(96, 74, 54), (52, 40, 32), (110, 86, 60), (58, 44, 34), (86, 64, 46)]):
        rx = 170 - i * 30; ry = 118 - i * 20
        d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], outline=col, width=7)
    d.polygon([(cx, cy - 52), (cx + 66, cy), (cx, cy + 52), (cx - 66, cy)], fill=(100, 78, 56))
    d.polygon([(cx, cy - 30), (cx + 38, cy), (cx, cy + 30), (cx - 38, cy)], fill=(58, 44, 34))
    # corner spandrels
    for sx, sy in [(1, 1), (-1, 1), (1, -1), (-1, -1)]:
        px = cx + sx * 196; py = cy + sy * 130
        d.ellipse([px - 22, py - 22, px + 22, py + 22], fill=(88, 68, 50))
        d.ellipse([px - 10, py - 10, px + 10, py + 10], fill=(52, 40, 32))
    img = img.filter(ImageFilter.GaussianBlur(0.6))
    arr = np.asarray(img).astype(np.float32) / 255.0
    n = smooth_noise(w, h, 8, 101, 4)
    wear = smooth_noise(w, h, 3, 102, 3)
    arr *= (0.72 + 0.42 * n)[..., None]
    # worn patches
    arr = arr * (0.75 + 0.45 * wear[..., None])
    arr *= np.array([1.0, 0.93, 0.82])
    save(arr, "rug.jpg", size=(512, 384))

def make_exterior():
    w, h = 768, 512
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    v = yy / h
    # overcast dusk gradient: cool grey top, pale cold horizon, dark ground
    top = np.array([0.16, 0.19, 0.25]); mid = np.array([0.50, 0.53, 0.56]); hor = np.array([0.62, 0.60, 0.55]); gnd = np.array([0.07, 0.085, 0.075])
    arr = np.zeros((h, w, 3), dtype=np.float32)
    t1 = np.clip(v / 0.62, 0, 1)[..., None]
    t2 = np.clip((v - 0.62) / 0.10, 0, 1)[..., None]
    t3 = np.clip((v - 0.72) / 0.28, 0, 1)[..., None]
    arr = top * (1 - t1) + mid * t1
    arr = arr * (1 - t2) + hor * t2
    arr = arr * (1 - t3) + gnd * t3
    clouds = smooth_noise(w, h, 4, 111, 5)
    arr[: int(h * 0.62)] *= (0.82 + 0.36 * clouds[: int(h * 0.62), :, None])
    img = Image.fromarray(np.clip(arr * 255, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(img)
    # distant treeline
    r = np.random.default_rng(7)
    for layer, (base_y, col, n_trees, hmax) in enumerate([(0.60, (26, 32, 34), 60, 0.10), (0.655, (15, 20, 21), 42, 0.16)]):
        x = -20
        while x < w + 20:
            th = int(h * (hmax * (0.55 + 0.45 * r.random())))
            tw = int(14 + 34 * r.random())
            by = int(h * base_y)
            d.rectangle([x, by - th // 3, x + 5, by], fill=col)
            d.ellipse([x - tw // 2, by - th, x + tw + tw // 2, by - th // 3], fill=col)
            x += int(tw * (0.6 + 0.8 * r.random()))
        d.rectangle([0, int(h * base_y), w, h], fill=col)
    # wrought iron gate in the middle distance (closed)
    gx, gy = w // 2, int(h * 0.70)
    gc = (18, 20, 22)
    d.rectangle([gx - 90, gy - 92, gx - 84, gy + 6], fill=gc)
    d.rectangle([gx + 84, gy - 92, gx + 90, gy + 6], fill=gc)
    for i in range(-8, 9):
        bx = gx + i * 10
        d.rectangle([bx - 1, gy - 86, bx + 1, gy + 4], fill=gc)
    d.arc([gx - 88, gy - 128, gx + 88, gy - 44], 180, 360, fill=gc, width=5)
    d.rectangle([gx - 92, gy - 66, gx + 92, gy - 60], fill=gc)
    # low stone wall left and right of the gate
    for sx in (-1, 1):
        d.rectangle([gx + sx * 92 if sx > 0 else 0, gy - 44, w if sx > 0 else gx - 92, gy + 4], fill=(40, 42, 40))
    # wet path leading to gate
    d.polygon([(gx - 14, gy + 4), (gx + 14, gy + 4), (gx + 120, h), (gx - 120, h)], fill=(52, 52, 48))
    # bare trees framing
    for tx, th in [(w * 0.16, 0.62), (w * 0.84, 0.58), (w * 0.27, 0.50), (w * 0.72, 0.52)]:
        x = int(tx); topy = int(h * (1 - th))
        d.rectangle([x - 4, topy, x + 4, h], fill=(12, 14, 15))
        for k in range(7):
            ang = (-0.9 + k * 0.3) + r.normal(0, 0.05)
            ln = h * (0.12 + 0.1 * r.random())
            x0 = x; y0 = topy + ln * 0.4
            d.line([x0, y0, x0 + math.sin(ang) * ln, y0 - math.cos(ang) * ln], fill=(12, 14, 15), width=2)
    img = img.filter(ImageFilter.GaussianBlur(1.2))
    arr = np.asarray(img).astype(np.float32) / 255.0
    grain = rng.normal(0, 0.02, size=(h, w, 1)).astype(np.float32)
    arr = np.clip(arr + grain, 0, 1)
    # darken edges
    ex = np.abs(xx / w - 0.5) * 2; ey = np.abs(yy / h - 0.5) * 2
    arr *= (1 - 0.25 * np.clip(ex, 0, 1)[..., None] ** 2) * (1 - 0.15 * np.clip(ey, 0, 1)[..., None] ** 2)
    save(arr, "exterior_dusk.jpg", size=(768, 512))

def make_curtain():
    w, h = 128, 256
    xs = np.arange(w) / w
    fold = 0.5 + 0.5 * np.cos(xs * math.tau * 5.5) ** 2
    arr = np.zeros((h, w, 3), dtype=np.float32)
    col = np.array([0.20, 0.17, 0.145])
    arr[:] = col[None, None, :] * (0.55 + 0.75 * fold)[None, :, None]
    n = smooth_noise(w, h, 8, 121, 3)
    arr *= (0.85 + 0.3 * n)[..., None]
    save(arr, "curtain.jpg")

def make_dust():
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    px = im.load()
    for y in range(32):
        for x in range(32):
            dx, dy = x - 15.5, y - 15.5
            d = math.sqrt(dx * dx + dy * dy) / 15.5
            a = max(0.0, 1 - d) ** 2.2
            px[x, y] = (255, 246, 230, int(a * 255))
    im.save(os.path.join(OUT, "dust_mote.png"))
    print("dust_mote.png")

def make_shaft():
    """Soft window light-shaft gradient (additive quad): bright at the top of
    the image (the window end), fading down its length and at the side edges."""
    w, h = 128, 256
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    u = xx / (w - 1)
    v = 1.0 - yy / (h - 1)                       # 1 at image top (window), 0 at far end
    edge = np.clip(u / 0.28, 0, 1) * np.clip((1.0 - u) / 0.28, 0, 1)
    edge = edge * edge * (3 - 2 * edge)          # smoothstep
    n = smooth_noise(w, h, 10, 77, 3)
    alpha = edge * np.power(v, 1.5) * (0.82 + 0.28 * n) * 0.92
    arr = np.zeros((h, w, 4), dtype=np.float32)
    arr[..., 0] = 1.0
    arr[..., 1] = 0.965
    arr[..., 2] = 0.895
    arr[..., 3] = np.clip(alpha, 0, 1)
    img = Image.fromarray((np.clip(arr, 0, 1) * 255).astype(np.uint8), "RGBA")
    img.save(os.path.join(OUT, "light_shaft.png"))
    print("light_shaft.png")

def make_book_texture():
    # generic page edge/spine texture (not strictly needed)
    pass

make_wallpaper(); make_wood_floor(); make_wood_dark(); make_plaster(); make_rug(); make_exterior(); make_curtain(); make_dust(); make_shaft()


# =============================================================================
# Chapter 01 textures: chalk marks, number plates, blueprint sheet
# =============================================================================
import random
from PIL import ImageFont

def make_chalk_marks():
    """Little scratched/drawn marks the household left on wallpaper and frames."""
    # drawn as white chalk lines on transparent background (used on quads)
    for idx, marks in enumerate([[[(10, 40), (14, 4), (40, 8), (44, 44), (8, 42)]],  # rough tally square
                                  ]):
        pass
    W, H = 256, 256
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    r = random.Random(77)
    # four upright strokes and one struck through: a tally of five
    for i in range(4):
        x0 = 54 + i * 28 + r.randint(-3, 3)
        d.line([(x0, 92 + r.randint(-4, 4)), (x0 + r.randint(-4, 4), 168 + r.randint(-4, 4))], fill=(228, 222, 206, 190), width=5)
    d.line([(40, 142), (168, 124)], fill=(228, 222, 206, 190), width=5)
    # a faint second row, shorter
    for i in range(3):
        x0 = 74 + i * 28 + r.randint(-3, 3)
        d.line([(x0, 186 + r.randint(-3, 3)), (x0 + r.randint(-3, 3), 226 + r.randint(-3, 3))], fill=(228, 222, 206, 120), width=4)
    im = im.filter(ImageFilter.GaussianBlur(0.8))
    im.save(os.path.join(OUT, "chalk_tally.png"))
    print("chalk_tally.png")


def make_number_plate():
    """Oval brass plate reading 17 (the number on the door of the hidden studio)."""
    W, H = 256, 160
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse([4, 4, W - 4, H - 4], fill=(164, 134, 70, 255), outline=(74, 56, 24, 255), width=6)
    d.ellipse([16, 14, W - 16, H - 14], outline=(206, 178, 110, 255), width=3)
    try:
        font = ImageFont.truetype(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "fonts", "IMFellEnglishSC-Regular.ttf"), 86)
    except Exception:
        font = ImageFont.load_default()
    txt = "17"
    bb = d.textbbox((0, 0), txt, font=font)
    tw, th = bb[2] - bb[0], bb[3] - bb[1]
    d.text(((W - tw) // 2 - bb[0], (H - th) // 2 - bb[1] + 2), txt, font=font, fill=(48, 34, 14, 255))
    im.save(os.path.join(OUT, "plate_17.png"))
    print("plate_17.png")


def make_blueprint():
    """Surveyor's blueprint of the first floor: a thin cyan plan on aged paper."""
    rnd = random.Random(414)
    W, H = 512, 384
    im = Image.new("RGB", (W, H), (22, 40, 66))
    d = ImageDraw.Draw(im)
    # paper ageing blotches
    for _ in range(70):
        x = rnd.randint(0, W); y = rnd.randint(0, H); r = rnd.randint(14, 60)
        shade = rnd.choice([(28, 50, 80), (16, 32, 54), (36, 60, 92)])
        d.ellipse([x - r, y - r, x + r, y + r], fill=shade)
    im = im.filter(ImageFilter.GaussianBlur(6))
    d = ImageDraw.Draw(im)
    ink = (196, 220, 232)
    dim = (120, 150, 172)
    # outer border + title block
    d.rectangle([14, 14, W - 14, H - 14], outline=dim, width=1)
    try:
        font = ImageFont.truetype(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "fonts", "CourierPrime-Regular.ttf"), 13)
        small = ImageFont.truetype(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "fonts", "CourierPrime-Regular.ttf"), 10)
    except Exception:
        font = small = ImageFont.load_default()
    d.text((26, 22), "BLACKWOOD HOUSE — FIRST FLOOR SURVEY", fill=ink, font=font)
    d.text((26, 40), "RECEIVER'S OFFICE · SHEET 2 OF 3 · NOT TO SCALE", fill=dim, font=small)
    # plan outline: hall (long), family room (above left), studio 17 (above middle),
    # photography study (above right), entrance (below)
    def room(x0, y0, x1, y1, label=None, door_side=None, dashed=False):
        if dashed:
            # dashed rectangle
            for xx in range(x0, x1, 8):
                d.line([(xx, y0), (min(xx + 4, x1), y0)], fill=ink, width=2)
                d.line([(xx, y1), (min(xx + 4, x1), y1)], fill=ink, width=2)
            for yy in range(y0, y1, 8):
                d.line([(x0, yy), (x0, min(yy + 4, y1))], fill=ink, width=2)
                d.line([(x1, yy), (x1, min(yy + 4, y1))], fill=ink, width=2)
        else:
            d.rectangle([x0, y0, x1, y1], outline=ink, width=2)
        if label:
            d.text((x0 + 8, y0 + 6), label, fill=ink, font=small)
        if door_side == "S":
            mx = (x0 + x1) // 2
            d.arc([mx - 16, y1 - 16, mx + 16, y1 + 16], 180, 360, fill=ink, width=2)
            d.line([(mx - 16, y1), (mx + 16, y1)], fill=(22, 40, 66), width=4)
        if door_side == "N":
            mx = (x0 + x1) // 2
            d.arc([mx - 16, y0 - 16, mx + 16, y0 + 16], 0, 180, fill=ink, width=2)
            d.line([(mx - 16, y0), (mx + 16, y0)], fill=(22, 40, 66), width=4)

    # Hall: long horizontal room across the middle
    room(96, 190, 430, 268, "MAIN HALL", None)
    # Entrance, below-left of hall (opens from hall)
    room(110, 268, 210, 338, "ENTRANCE", "S")
    # Family room, above-left
    room(110, 118, 226, 190, "FAMILY ROOM", None)
    # Hidden studio: between family room and photo study, connected to the hall by a doorway
    room(252, 122, 330, 190, None, "S")
    d.text((260, 128), "17", fill=ink, font=font)
    # Photography study, above-right
    room(356, 118, 470, 190, "PHOTO STUDY", None)
    # Family room <-> 17 and 17 <-> Photography study doorways (thin gaps)
    d.line([(226, 138), (252, 138)], fill=(22, 40, 66), width=6)
    d.line([(330, 138), (356, 138)], fill=(22, 40, 66), width=6)
    d.arc([226, 138, 252, 160], 270, 90, fill=dim, width=1)
    d.arc([330, 138, 356, 160], 90, 270, fill=dim, width=1)
    # dashed measurement lines
    d.line([(96, 104), (430, 104)], fill=dim, width=1)
    d.line([(96, 98), (96, 110)], fill=dim, width=1)
    d.line([(430, 98), (430, 110)], fill=dim, width=1)
    d.text((230, 90), "38 ft", fill=dim, font=small)
    # legend/note
    d.text((356, 200), "SERVICE PASSAGE", fill=dim, font=small)
    d.text((356, 214), "(SEALED — 1974)", fill=dim, font=small)
    d.line([(330, 190), (330, 214), (352, 214)], fill=dim, width=1)
    d.text((26, H - 52), "Note: Room 17 is not listed in the rate book.", fill=dim, font=small)
    d.text((26, H - 38), "A doorway from the hall at the north wall, left of the radiator.", fill=dim, font=small)
    # slightly dim + grainy
    im = im.filter(ImageFilter.GaussianBlur(0.4))
    im.save(os.path.join(OUT, "blueprint_floor1.png"))
    print("blueprint_floor1.png")


make_chalk_marks(); make_number_plate(); make_blueprint()


def make_door_plates():
    """Small brass doorplates naming the two open rooms off the main hall."""
    for fname, text in [("plate_family.png", "FAMILY ROOM"), ("plate_study.png", "PHOTOGRAPHY STUDY")]:
        W, H = 384, 96
        im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        d = ImageDraw.Draw(im)
        d.rectangle([2, 2, W - 2, H - 2], fill=(150, 122, 66, 255), outline=(70, 54, 24, 255), width=4)
        d.rectangle([10, 10, W - 10, H - 10], outline=(204, 176, 110, 255), width=2)
        try:
            font = ImageFont.truetype(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "fonts", "IMFellEnglishSC-Regular.ttf"), 40 if len(text) < 14 else 30)
        except Exception:
            font = ImageFont.load_default()
        bb = d.textbbox((0, 0), text, font=font)
        tw, th = bb[2] - bb[0], bb[3] - bb[1]
        d.text(((W - tw) // 2 - bb[0], (H - th) // 2 - bb[1]), text, font=font, fill=(44, 32, 14, 255))
        im.save(os.path.join(OUT, fname))
        print(fname)


make_door_plates()


def make_chalk_17():
    """The number 17 scratched through the wallpaper in chalk (a decal quad)."""
    W, H = 256, 128
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    r = random.Random(17)
    col = (226, 220, 204, 170)
    # a rough "1" made of two strokes
    d.line([(62 + r.randint(-2, 2), 26), (78, 98)], fill=col, width=7)
    d.line([(46, 42), (74, 24)], fill=col, width=6)
    d.line([(62, 100), (96, 100)], fill=col, width=6)
    # a rough "7"
    d.line([(126, 30), (186, 26)], fill=col, width=7)
    d.line([(186, 28), (140, 104)], fill=col, width=7)
    im = im.filter(ImageFilter.GaussianBlur(0.9))
    im.save(os.path.join(OUT, "chalk_17.png"))
    print("chalk_17.png")


make_chalk_17()
