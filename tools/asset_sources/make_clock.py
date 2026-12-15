import os
import math
from PIL import Image, ImageDraw, ImageFilter
S = 256
im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
d = ImageDraw.Draw(im)
c = S // 2
# wooden rim
d.ellipse([4, 4, S - 4, S - 4], fill=(62, 40, 24, 255))
d.ellipse([14, 14, S - 14, S - 14], fill=(92, 62, 38, 255))
d.ellipse([22, 22, S - 22, S - 22], fill=(48, 32, 20, 255))
# dial
d.ellipse([30, 30, S - 30, S - 30], fill=(214, 204, 178, 255))
d.ellipse([36, 36, S - 36, S - 36], outline=(120, 104, 82, 255), width=2)
# stains
for i, (x, y, r) in enumerate([(100, 120, 26), (150, 160, 30), (120, 70, 18)]):
    overlay = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    od = ImageDraw.Draw(overlay)
    od.ellipse([x - r, y - r, x + r, y + r], fill=(160, 140, 104, 70))
    overlay = overlay.filter(ImageFilter.GaussianBlur(6))
    im = Image.alpha_composite(im, overlay)
d = ImageDraw.Draw(im)
# minute ticks + hour marks
for i in range(60):
    ang = math.tau * i / 60 - math.pi / 2
    r0 = 94 if i % 5 else 82
    r1 = 100
    w = 2 if i % 5 == 0 else 1
    col = (34, 28, 22, 255) if i % 5 == 0 else (92, 82, 68, 255)
    d.line([c + math.cos(ang) * r0, c + math.sin(ang) * r0, c + math.cos(ang) * r1, c + math.sin(ang) * r1], fill=col, width=w)
# roman numerals as simple glyph text
def roman(n):
    vals = [(10, "X"), (9, "IX"), (5, "V"), (4, "IV"), (1, "I")]
    out = ""
    for v, s in vals:
        while n >= v:
            out += s; n -= v
    return out
for i in range(1, 13):
    if i in (3, 9):
        # IIII style: use IIII for 4; 9 is IX fine
        pass
    ang = math.tau * i / 12 - math.pi / 2
    rx = c + math.cos(ang) * 66; ry = c + math.sin(ang) * 66
    txt = roman(i)
    bbox = d.textbbox((0, 0), txt)
    tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
    d.text((rx - tw / 2, ry - th / 2 - 2), txt, fill=(30, 24, 20, 255))
# hands stopped at 3:17
def hand(angle_deg, length, width, col):
    ang = math.radians(angle_deg - 90)
    x = c + math.cos(ang) * length; y = c + math.sin(ang) * length
    d.line([c, c, x, y], fill=col, width=width)
    # diamond tip
    d.polygon([(x, y), (c + math.cos(ang + 0.5) * (length - 14), c + math.sin(ang + 0.5) * (length - 14)), (c + math.cos(ang) * (length - 22), c + math.sin(ang) * (length - 22)), (c + math.cos(ang - 0.5) * (length - 14), c + math.sin(ang - 0.5) * (length - 14))], fill=col)
hour_angle = (3 + 17 / 60.0) * 30.0
min_angle = 17 * 6.0
hand(hour_angle, 52, 7, (28, 22, 18, 255))
hand(min_angle, 80, 4, (28, 22, 18, 255))
d.ellipse([c - 6, c - 6, c + 6, c + 6], fill=(40, 30, 22, 255))
im = im.filter(ImageFilter.GaussianBlur(0.4))
im.save(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "textures", "clock_face.png"))
print("clock_face.png")
