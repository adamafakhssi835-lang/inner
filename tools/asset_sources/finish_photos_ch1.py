"""Post-process Chapter 01 raw photographs into game-ready JPGs.

Reads tools/asset_sources/raw_photos_ch1/*.png (AI-generated originals, see
assets/photographs/CREDITS.md) and writes faded-print graded 960x720 JPGs to
assets/photographs/. Same look as the Phase 1 pipeline (finish_photos.py):
lifted blacks, warm/cool tone push, film grain, vignette.

Run:  PYTHONPATH=<dir with pillow+numpy> python3 tools/asset_sources/finish_photos_ch1.py
"""
import os
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
RAW = os.path.join(HERE, "raw_photos_ch1")
OUT = os.path.join(HERE, "..", "..", "assets", "photographs")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(1701)


def fade_grade(im, mode="sepia"):
    arr = np.asarray(im.convert("RGB")).astype(np.float32) / 255.0
    arr = np.clip(arr, 0, 1)
    arr = 0.08 + arr * 0.86
    gray = arr @ np.array([0.299, 0.587, 0.114], dtype=np.float32)
    if mode == "sepia":
        tone = np.stack([gray * 1.07 + 0.02, gray * 0.98 + 0.01, gray * 0.84], axis=-1)
        arr = 0.55 * arr + 0.45 * tone
    elif mode == "cool":
        tone = np.stack([gray * 0.92, gray * 0.98, gray * 1.05], axis=-1)
        arr = 0.55 * arr + 0.45 * tone
    else:  # mono / warm neutral
        tone = np.stack([gray * 1.02, gray * 0.99, gray * 0.93], axis=-1)
        arr = 0.45 * arr + 0.55 * tone
    g = rng.normal(0.0, 0.026, size=gray.shape).astype(np.float32)
    arr = arr + g[..., None]
    h, w = gray.shape
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    cx, cy = w / 2.0, h / 2.0
    r = np.sqrt(((xx - cx) / cx) ** 2 + ((yy - cy) / cy) ** 2) / 1.4142
    vig = 1.0 - 0.36 * np.clip(r * 1.25, 0, 1) ** 2
    arr = arr * vig[..., None]
    return Image.fromarray((np.clip(arr, 0, 1) * 255).astype(np.uint8))


# (raw file, output jpg, grade mode, crop-fraction to trim a printed border)
JOBS = [
    ("raw_hall_1974.png", "photo_hall_1974.jpg", "sepia", 0.045),
    ("raw_hall_exposure.png", "photo_hall_exposure.jpg", "cool", 0.0),
    ("raw_photo_camera.png", "photo_study_desk.jpg", "sepia", 0.045),
    ("raw_room17_prev.png", "photo_room17_prev.jpg", "sepia", 0.045),
    ("raw_room17_now.png", "photo_room17_now.jpg", "cool", 0.0),
]

SIZE = (960, 720)

for src, dst, mode, trim in JOBS:
    path = os.path.join(RAW, src)
    if not os.path.exists(path):
        print("MISSING", path)
        continue
    im = Image.open(path).convert("RGB")
    sw, sh = im.size
    if trim > 0.0:
        cx, cy = int(sw * trim), int(sh * trim)
        im = im.crop((cx, cy, sw - cx, sh - cy))
        sw, sh = im.size
    tw, th = SIZE
    target_ratio = tw / th
    cur = sw / sh
    if cur > target_ratio:
        nw = int(sh * target_ratio)
        x0 = (sw - nw) // 2
        im = im.crop((x0, 0, x0 + nw, sh))
    else:
        nh = int(sw / target_ratio)
        y0 = (sh - nh) // 2
        im = im.crop((0, y0, sw, y0 + nh))
    im = im.resize(SIZE, Image.LANCZOS)
    im = fade_grade(im, mode)
    out = os.path.join(OUT, dst)
    im.save(out, "JPEG", quality=84, optimize=True, progressive=True)
    print(dst, os.path.getsize(out))
