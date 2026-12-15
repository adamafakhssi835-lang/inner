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

def make_book_texture():
    # generic page edge/spine texture (not strictly needed)
    pass

make_wallpaper(); make_wood_floor(); make_wood_dark(); make_plaster(); make_rug(); make_exterior(); make_curtain(); make_dust()
