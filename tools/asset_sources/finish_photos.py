"""Post-process raw generated photos into game-ready JPGs (faded print grade + grain)."""
import os, sys
import numpy as np
from PIL import Image, ImageFilter

RAW = os.path.join(os.path.dirname(os.path.abspath(__file__)), "raw_photos")
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "photographs")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(1974)

def fade_grade(im, mode="sepia"):
    arr = np.asarray(im.convert("RGB")).astype(np.float32) / 255.0
    # gentle S-curve / contrast drop, lifted blacks (faded print)
    arr = np.clip(arr, 0, 1)
    arr = 0.08 + arr * 0.86
    gray = arr @ np.array([0.299, 0.587, 0.114], dtype=np.float32)
    if mode == "sepia":
        # push toward warm faded tones
        tone = np.stack([gray * 1.07 + 0.02, gray * 0.98 + 0.01, gray * 0.84], axis=-1)
        arr = 0.55 * arr + 0.45 * tone
    elif mode == "cool":
        tone = np.stack([gray * 0.92, gray * 0.98, gray * 1.05], axis=-1)
        arr = 0.55 * arr + 0.45 * tone
    else:  # mono / warm neutral
        tone = np.stack([gray * 1.02, gray * 0.99, gray * 0.93], axis=-1)
        arr = 0.45 * arr + 0.55 * tone
    # film grain
    g = rng.normal(0.0, 0.028, size=gray.shape).astype(np.float32)
    arr = arr + g[..., None]
    # vignette
    h, w = gray.shape
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    cx, cy = w / 2.0, h / 2.0
    r = np.sqrt(((xx - cx) / cx) ** 2 + ((yy - cy) / cy) ** 2) / 1.4142
    vig = 1.0 - 0.38 * np.clip(r * 1.25, 0, 1) ** 2
    arr = arr * vig[..., None]
    return Image.fromarray((np.clip(arr, 0, 1) * 255).astype(np.uint8))

jobs = [
    ("raw_study_1974.png", "photo_study_1974.jpg", "sepia", (960, 720)),
    ("raw_study_chair_turned.png", "photo_study_chair_turned.jpg", "sepia", (960, 720)),
    ("raw_family_before.png", "photo_family_before.jpg", "mono", (960, 720)),
    ("raw_family_after.png", "photo_family_after.jpg", "mono", (960, 720)),
    ("raw_window.png", "photo_window.jpg", "cool", (960, 720)),
    ("raw_clock.png", "photo_clock.jpg", "sepia", (960, 720)),
]

for src, dst, mode, size in jobs:
    im = Image.open(os.path.join(RAW, src)).convert("RGB")
    # cover-crop to 4:3 at target size
    tw, th = size
    sw, sh = im.size
    target_ratio = tw / th
    cur = sw / sh
    if cur > target_ratio:
        nw = int(sh * target_ratio); x0 = (sw - nw) // 2; im = im.crop((x0, 0, x0 + nw, sh))
    else:
        nh = int(sw / target_ratio); y0 = (sh - nh) // 2; im = im.crop((0, y0, sw, y0 + nh))
    im = im.resize(size, Image.LANCZOS)
    im = fade_grade(im, mode)
    im.save(os.path.join(OUT, dst), "JPEG", quality=84, optimize=True, progressive=True)
    print(dst, os.path.getsize(os.path.join(OUT, dst)))
