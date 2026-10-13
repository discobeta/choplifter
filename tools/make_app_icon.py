"""Renders the tvOS app icon layers and Top Shelf banners from the title-screen chopper sprite.

Run from the repo root:  python3 tools/make_app_icon.py
Outputs land in ./icon-out; copy them into
ChopLifter/Assets.xcassets/"App Icon & Top Shelf Image.brandassets" (same file names).
Requires Pillow (pip install pillow) and the Futura font that ships with macOS.
"""
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from pathlib import Path
import math, random

SRC = Path(__file__).resolve().parents[1] / 'ChopLifter/Assets.xcassets/heli_utility_body.imageset/heli_utility_body.png'
FONT = '/System/Library/Fonts/Supplemental/Futura.ttc'

def font(size):
    for i in range(12):
        try:
            f = ImageFont.truetype(FONT, size, index=i)
            if 'Condensed ExtraBold' in f.getname()[1]:
                return f
        except Exception:
            break
    return ImageFont.truetype(FONT, size)

def lerp(a, b, t): return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))

def back_layer(w, h, seed=7):
    """Opaque dusk sky with sun, stars, mountain ridges and a ground strip."""
    rnd = random.Random(seed)
    img = Image.new('RGB', (w, h))
    px = img.load()
    top, mid, hor = (41, 26, 82), (199, 82, 77), (255, 184, 92)
    for y in range(h):
        t = y / (h - 1)
        c = lerp(top, mid, t / 0.55) if t < 0.55 else lerp(mid, hor, (t - 0.55) / 0.45)
        for x in range(w):
            px[x, y] = c
    d = ImageDraw.Draw(img, 'RGBA')
    for _ in range(int(w * h / 4000)):
        x, y = rnd.randint(0, w - 1), rnd.randint(0, int(h * 0.55))
        r = rnd.choice([1, 1, 1, 2])
        a = rnd.randint(90, 220)
        d.ellipse([x - r, y - r, x + r, y + r], fill=(255, 255, 255, a))
    # sun with glow
    sx, sy, sr = int(w * 0.30), int(h * 0.62), int(h * 0.11)
    glow = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse([sx - sr * 3, sy - sr * 3, sx + sr * 3, sy + sr * 3], fill=(255, 160, 60, 110))
    glow = glow.filter(ImageFilter.GaussianBlur(sr * 0.9))
    img.paste(glow, (0, 0), glow)
    d = ImageDraw.Draw(img, 'RGBA')
    d.ellipse([sx - sr, sy - sr, sx + sr, sy + sr], fill=(255, 158, 56))
    # ridges
    def ridge(base, amp, seg, color, seed2):
        r2 = random.Random(seed2)
        pts = [(0, h)]
        x = -20; y = base - r2.uniform(0, amp)
        while x < w + seg:
            pts.append((x, y))
            x += seg
            y = base - r2.uniform(0, amp)
        pts.append((w, h)); pts.append((0, h))
        d.polygon(pts, fill=color)
    ridge(h * 0.72, h * 0.16, w * 0.11, (107, 56, 102), seed + 1)
    ridge(h * 0.86, h * 0.10, w * 0.08, (66, 36, 71), seed + 2)
    d.rectangle([0, h * 0.90, w, h], fill=(48, 28, 40))
    d.rectangle([0, h * 0.90, w, h * 0.905], fill=(120, 70, 50))
    return img

def middle_layer(w, h, text='CHOPLIFTER', y_frac=0.74, size_frac=0.30):
    img = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    f = font(int(h * size_frac))
    d = ImageDraw.Draw(img)
    bbox = d.textbbox((0, 0), text, font=f)
    tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
    x = (w - tw) / 2 - bbox[0]
    y = h * y_frac - th / 2 - bbox[1]
    off = max(3, int(h * 0.012))
    d.text((x + off, y + off), text, font=f, fill=(60, 20, 30, 230))
    d.text((x, y), text, font=f, fill=(255, 200, 76, 255), stroke_width=max(1, int(h * 0.004)), stroke_fill=(120, 50, 30, 255))
    return img

def front_layer(w, h, chopper_w_frac=0.66, cx_frac=0.5, cy_frac=0.36):
    img = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    ch = Image.open(SRC).convert('RGBA')
    ch = ch.crop(ch.getbbox())
    scale = (w * chopper_w_frac) / ch.width
    ch = ch.resize((int(ch.width * scale), int(ch.height * scale)), Image.LANCZOS)
    shadow = Image.new('RGBA', ch.size, (0, 0, 0, 0))
    shadow.paste((20, 10, 30, 170), (0, 0), ch.split()[3])
    shadow = shadow.filter(ImageFilter.GaussianBlur(max(2, int(h * 0.02))))
    x = int(w * cx_frac - ch.width / 2); y = int(h * cy_frac - ch.height / 2)
    img.paste(shadow, (x + int(h * 0.02), y + int(h * 0.03)), shadow)
    img.paste(ch, (x, y), ch)
    return img

def flatten(layers):
    out = layers[0].convert('RGBA')
    for l in layers[1:]:
        out.alpha_composite(l)
    return out

def save_icon(dirname, w, h):
    b, m, f = back_layer(w, h), middle_layer(w, h), front_layer(w, h)
    b.save(f'{dirname}/back_{w}x{h}.png'); m.save(f'{dirname}/middle_{w}x{h}.png'); f.save(f'{dirname}/front_{w}x{h}.png')
    flatten([b, m, f]).save(f'{dirname}/preview_{w}x{h}.png')

def save_shelf(name, w, h):
    b = back_layer(w, h, seed=11)
    m = middle_layer(w, h, y_frac=0.50, size_frac=0.40)
    # title on the left third, chopper on the right
    m = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    f = font(int(h * 0.27)); d = ImageDraw.Draw(m)
    bbox = d.textbbox((0, 0), 'CHOPLIFTER', font=f)
    tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
    x = w * 0.06 - bbox[0]; y = h * 0.40 - th / 2 - bbox[1]
    off = int(h * 0.012)
    d.text((x + off, y + off), 'CHOPLIFTER', font=f, fill=(60, 20, 30, 230))
    d.text((x, y), 'CHOPLIFTER', font=f, fill=(255, 200, 76, 255), stroke_width=int(h * 0.004), stroke_fill=(120, 50, 30, 255))
    f2 = font(int(h * 0.10))
    d.text((x + int(h * 0.02), y + th + int(h * 0.09)), 'H O S T A G E   R E S C U E', font=f2, fill=(255, 240, 220, 255))
    fr = front_layer(w, h, chopper_w_frac=0.36, cx_frac=0.77, cy_frac=0.44)
    out = flatten([b, m, fr]).convert('RGB')
    out.save(f'{name}_{w}x{h}.png')

import os
os.makedirs('icon-out', exist_ok=True)
save_icon('icon-out', 800, 480)
save_icon('icon-out', 400, 240)
save_icon('icon-out', 1280, 768)
save_shelf('icon-out/shelf', 1920, 720); save_shelf('icon-out/shelf', 3840, 1440)
save_shelf('icon-out/shelfwide', 2320, 720); save_shelf('icon-out/shelfwide', 4640, 1440)
print('generated', sorted(os.listdir('icon-out')))
