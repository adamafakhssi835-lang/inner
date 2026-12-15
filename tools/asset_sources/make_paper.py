import os
from PIL import Image, ImageDraw, ImageFilter, ImageFont
import random
rnd = random.Random(14)
W, H = 256, 340
im = Image.new("RGB", (W, H), (203, 193, 165))
d = ImageDraw.Draw(im)
# ageing: blotches
for _ in range(60):
    x = rnd.randint(0, W); y = rnd.randint(0, H); r = rnd.randint(8, 44)
    shade = rnd.choice([(188, 176, 146), (214, 205, 178), (176, 162, 130)])
    d.ellipse([x - r, y - r, x + r, y + r], fill=shade)
im = im.filter(ImageFilter.GaussianBlur(5))
d = ImageDraw.Draw(im)
try:
    font = ImageFont.truetype(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "fonts", "SpecialElite-Regular.ttf"), 15)
    big = ImageFont.truetype(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "fonts", "SpecialElite-Regular.ttf"), 19)
except Exception:
    font = big = ImageFont.load_default()
d.text((22, 24), "NOTICE OF DEMOLITION", fill=(36, 30, 24), font=big)
d.line([(22, 52), (W - 22, 52)], fill=(60, 50, 40), width=2)
y = 68
for i in range(15):
    w = W - 44 - rnd.randint(0, 70)
    if i in (4, 9):
        y += 8
        continue
    d.line([(22, y), (22 + w, y)], fill=(52, 44, 36), width=2 if i == 0 else 1)
    y += 15
# handwritten note in blue ink
for i in range(3):
    d.line([(30, 250 + i * 16), (30 + rnd.randint(110, 190), 250 + i * 16 + rnd.randint(-2, 2))], fill=(40, 44, 96), width=2)
# red stamp
d.rectangle([150, 236, 232, 300], outline=(130, 40, 34), width=3)
d.text((160, 252), "CONDEMNED", fill=(130, 40, 34), font=font)
# pin
d.ellipse([W // 2 - 6, 8, W // 2 + 6, 20], fill=(60, 44, 30))
im.save(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "textures", "notice_paper.png"))
print("notice_paper.png")
