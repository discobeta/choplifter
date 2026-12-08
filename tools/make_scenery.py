#!/usr/bin/env python3
"""Paints the Mekong Crossing panoramas (missions 11-20), their foreground sprites and
the original soundtrack covers. Everything is procedural: no source images are used.

    python3 tools/make_scenery.py            # writes into ChopLifter/Assets.xcassets
    python3 tools/make_scenery.py <out dir>  # writes loose files for review
"""
import json
import os
import sys
import zlib

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

W, H = 1672, 941
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CATALOG = os.path.join(ROOT, "ChopLifter", "Assets.xcassets")
REVIEW_DIR = sys.argv[1] if len(sys.argv) > 1 else None
YY = np.arange(H, dtype=np.float32)[:, None]
XX = np.arange(W, dtype=np.float32)[None, :]


# ---------------------------------------------------------------- noise helpers

def noise1d(n, scale, r):
    count = int(n / scale) + 3
    values = r.random(count)
    x = np.arange(n) / scale
    i = x.astype(int)
    f = x - i
    f = f * f * (3 - 2 * f)
    return values[i] * (1 - f) + values[i + 1] * f


def fbm1d(n, scale, octaves, r, gain=0.5):
    total, amp, norm = np.zeros(n), 1.0, 0.0
    for _ in range(octaves):
        total += noise1d(n, scale, r) * amp
        norm += amp
        amp *= gain
        scale = max(2.0, scale / 2)
    return total / norm


def noise2d(scale_x, scale_y, r, w=W, h=H):
    small = r.random((int(h / scale_y) + 3, int(w / scale_x) + 3)).astype(np.float32)
    image = Image.fromarray(small, mode="F").resize((w, h), Image.BICUBIC)
    return np.clip(np.asarray(image), 0, 1)


def fbm2d(scale_x, scale_y, octaves, r, w=W, h=H, gain=0.5):
    total, amp, norm = np.zeros((h, w), np.float32), 1.0, 0.0
    for _ in range(octaves):
        total += noise2d(scale_x, scale_y, r, w, h) * amp
        norm += amp
        amp *= gain
        scale_x, scale_y = max(2.0, scale_x / 2), max(2.0, scale_y / 2)
    return total / norm


# ---------------------------------------------------------------- paint helpers

def rgb(hex_color):
    hex_color = hex_color.lstrip("#")
    return np.array([int(hex_color[i:i + 2], 16) for i in (0, 2, 4)], np.float32) / 255


def vertical_gradient(stops):
    """stops: [(fraction from top, hex)] -> H x W x 3."""
    positions = [s[0] * H for s in stops]
    colors = np.array([rgb(s[1]) for s in stops])
    column = np.stack([np.interp(YY[:, 0], positions, colors[:, c]) for c in range(3)], axis=1)
    return np.repeat(column[:, None, :], W, axis=1).astype(np.float32)


def blend(image, color, mask):
    mask = np.clip(mask, 0, 1)[..., None]
    color = np.asarray(color, np.float32)
    return image * (1 - mask) + color * mask


def glow(image, cx, cy, radius, color, strength=1.0, power=2.0):
    distance = np.sqrt((XX - cx) ** 2 + (YY - cy) ** 2) / radius
    falloff = np.clip(1 - distance, 0, 1) ** power * strength
    return image + rgb(color) * falloff[..., None]


def disc(image, cx, cy, radius, color):
    distance = np.sqrt((XX - cx) ** 2 + (YY - cy) ** 2)
    return blend(image, rgb(color), np.clip(radius - distance + 0.5, 0, 1))


def below(heights):
    """Soft mask of everything under a ridge line given as y (from the top) per column."""
    return np.clip(YY - heights[None, :] + 0.5, 0, 1)


def ridge(image, heights, top, bottom, r, haze=None, haze_amount=0.0, texture=0.12,
          snow=None, snow_depth=0, base_fog=0.0, strata=None):
    """One mountain layer: vertical colour ramp, rock texture, optional snow caps and strata."""
    mask = below(heights)
    depth = np.clip((YY - heights[None, :]) / max(1.0, H * 0.35), 0, 1)
    color = rgb(top)[None, None, :] * (1 - depth[..., None]) + rgb(bottom)[None, None, :] * depth[..., None]
    grain = fbm2d(70, 26, 4, r) - 0.5
    streaks = fbm2d(18, 90, 3, r) - 0.5
    color = color * (1 + texture * 2 * grain[..., None] + texture * 1.4 * streaks[..., None])
    if strata is not None:
        bands = np.sin((YY + fbm2d(260, 40, 2, r) * 46) / strata) * 0.5 + 0.5
        color = color * (0.86 + 0.24 * bands[..., None])
    if snow is not None:
        ragged = snow_depth * (0.45 + 1.1 * fbm2d(46, 30, 3, r))
        cap = np.clip((ragged - (YY - heights[None, :])) / 14, 0, 1)
        color = blend(color, rgb(snow), cap * 0.94)
    if haze is not None:
        color = blend(color, rgb(haze), np.full((H, W), haze_amount, np.float32))
        if base_fog > 0:
            color = blend(color, rgb(haze), np.clip(depth * 2.2, 0, 1) * base_fog)
    return blend(image, color, mask)


def peaks(r, base, amplitude, scale, sharp=0.0, seed_shift=0.0):
    """Ridge heights (y from top). `sharp` mixes in ridged noise for alpine crests."""
    smooth = fbm1d(W, scale, 5, r)
    if sharp > 0:
        crests = 1 - np.abs(fbm1d(W, scale * 0.6, 5, r) * 2 - 1)
        smooth = smooth * (1 - sharp) + crests ** 1.6 * sharp
    return base - (smooth - 0.3 + seed_shift) * amplitude


def clouds(image, r, color, top, bottom, coverage=0.5, softness=0.18, scale=(340, 90), alpha=0.9):
    field = fbm2d(scale[0], scale[1], 5, r)
    band = np.clip((YY - top * H) / 60, 0, 1) * np.clip((bottom * H - YY) / 120, 0, 1)
    mask = np.clip((field - (1 - coverage)) / softness, 0, 1) * band * alpha
    shade = 0.82 + 0.3 * fbm2d(160, 50, 3, r)[..., None]
    return blend(image, rgb(color)[None, None, :] * shade, mask)


def stars(image, r, count, max_y, tint="#ffffff"):
    for _ in range(count):
        x, y = int(r.random() * W), int(r.random() ** 1.4 * max_y * H)
        brightness = 0.25 + r.random() * 0.75
        image[y, x] = np.clip(image[y, x] + rgb(tint) * brightness, 0, 1.4)
        if brightness > 0.86 and 0 < x < W - 1 and 0 < y < H - 1:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                image[y + dy, x + dx] += rgb(tint) * 0.3
    return image


def overlay(image, drawing):
    """Composite a PIL RGBA drawing over the float canvas."""
    rgba = np.asarray(drawing, np.float32) / 255
    return blend(image, rgba[..., :3], rgba[..., 3])


def canvas():
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    return layer, ImageDraw.Draw(layer)


def fill(hex_color, alpha=255):
    c = rgb(hex_color)
    return (int(c[0] * 255), int(c[1] * 255), int(c[2] * 255), alpha)


def pine(draw, x, base, height, color, tiers=4, snow=None):
    width = height * 0.42
    draw.rectangle([x - height * 0.03, base - height * 0.16, x + height * 0.03, base], fill=color)
    for tier in range(tiers):
        t = tier / tiers
        y0 = base - height * (0.12 + 0.88 * t)
        y1 = base - height * min(1.0, 0.12 + 0.88 * (t + 1.5 / tiers))
        half = width * (1 - t * 0.78) / 2 + 1
        draw.polygon([(x - half, y0), (x, y1), (x + half, y0)], fill=color)
        if snow:
            draw.polygon([(x - half * 0.45, y0 - (y0 - y1) * 0.42), (x, y1), (x + half * 0.5, y0 - (y0 - y1) * 0.5)], fill=snow)


def bare_tree(draw, x, base, height, color, r, lean=0.0):
    top = (x + lean * height, base - height)
    draw.line([(x, base), top], fill=color, width=max(2, int(height * 0.045)))
    for _ in range(int(3 + r.random() * 4)):
        t = 0.35 + r.random() * 0.6
        ox, oy = x + lean * height * t, base - height * t
        side = -1 if r.random() < 0.5 else 1
        length = height * (0.12 + r.random() * 0.22) * (1.15 - t)
        draw.line([(ox, oy), (ox + side * length, oy - length * (0.3 + r.random() * 0.6))],
                  fill=color, width=max(1, int(height * 0.018)))


def canopy(draw, x, base, height, color, r):
    """Broad mangrove crown on stilt roots."""
    for _ in range(4):
        root = x + (r.random() - 0.5) * height * 0.5
        draw.line([(x, base - height * 0.35), (root, base)], fill=color, width=max(1, int(height * 0.03)))
    for _ in range(7):
        cx = x + (r.random() - 0.5) * height * 0.9
        cy = base - height * (0.5 + r.random() * 0.45)
        rx, ry = height * (0.2 + r.random() * 0.18), height * (0.12 + r.random() * 0.1)
        draw.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=color)


def tree_line(image, heights, r, kind, color, spacing, size, snow=None, alpha=255, offset=4):
    layer, draw = canvas()
    x = r.random() * spacing
    while x < W:
        xi = int(min(W - 1, max(0, x)))
        base = heights[xi] + offset
        height = size[0] + r.random() * (size[1] - size[0])
        if kind == "pine":
            pine(draw, x, base, height, fill(color, alpha), snow=fill(snow, alpha) if snow else None)
        elif kind == "bare":
            bare_tree(draw, x, base, height, fill(color, alpha), r, lean=(r.random() - 0.5) * 0.25)
        else:
            canopy(draw, x, base, height, fill(color, alpha), r)
        x += spacing * (0.45 + r.random() * 1.1)
    return overlay(image, layer)


def reflect(image, horizon, strength=0.55, tint="#000000", ripple_seed=1):
    """Mirrors what lies above `horizon` into the water below it, with ripples."""
    r = np.random.default_rng(ripple_seed)
    out = image.copy()
    shift = (noise2d(60, 5, r) - 0.5) * 22
    for y in range(int(horizon), H):
        source = int(np.clip(2 * horizon - y, 0, H - 1))
        row = image[source]
        offsets = np.clip(np.arange(W) + shift[y].astype(int), 0, W - 1)
        fade = strength * (1 - (y - horizon) / (H - horizon) * 0.6)
        out[y] = out[y] * (1 - fade) + row[offsets] * fade
    return blend(out, rgb(tint), np.where(YY >= horizon, 0.12, 0.0) * np.ones((H, W), np.float32))


def ground_plane(image, horizon, near, far, r, streak="#000000", streak_amount=0.1):
    t = np.clip((YY - horizon) / (H - horizon), 0, 1)
    color = rgb(far)[None, None, :] * (1 - t[..., None]) + rgb(near)[None, None, :] * t[..., None]
    lines = fbm2d(520, 9, 4, r) - 0.5
    patches = fbm2d(240, 34, 4, r) - 0.5
    color = color * (1 + 0.5 * patches[..., None]) + rgb(streak) * 0  # keep dtype
    color = blend(color, rgb(streak), np.clip(lines * 4, 0, 1) * streak_amount * (0.4 + t))
    return blend(image, color, np.clip(YY - horizon + 0.5, 0, 1) * np.ones((1, W), np.float32))


def finish(image, r, grain=0.018, vignette=0.22, blur=0.7):
    falloff = ((XX / W - 0.5) ** 2 + ((YY / H - 0.48) ** 2) * 0.7) * 2.2
    image = image * (1 - vignette * np.clip(falloff, 0, 1)[..., None])
    image = image + (r.random((H, W, 1)).astype(np.float32) - 0.5) * grain * 2
    picture = Image.fromarray((np.clip(image, 0, 1) * 255).astype(np.uint8), "RGB")
    return picture.filter(ImageFilter.GaussianBlur(blur))


# ---------------------------------------------------------------- Southeast Asia motifs

def palm(draw, x, base, height, color, r, lean=None):
    lean = (r.random() - 0.5) * 0.36 if lean is None else lean
    trunk = [(x + lean * height * t ** 1.6, base - height * t) for t in np.linspace(0, 1, 8)]
    draw.line(trunk, fill=color, width=max(2, int(height * 0.05)))
    top = trunk[-1]
    for k in range(9):
        angle = -0.25 + k * (np.pi + 0.5) / 8
        length = height * (0.3 + r.random() * 0.14)
        frond = [(top[0] + np.cos(angle) * length * t, top[1] - np.sin(angle) * length * t + t * t * length * 0.5)
                 for t in np.linspace(0, 1, 6)]
        draw.line(frond, fill=color, width=max(2, int(height * 0.04)))


def stilt_house(draw, x, base, width, color, lit=None):
    height = width * 0.5
    floor = base - width * 0.32
    for post in (-0.42, -0.14, 0.14, 0.42):
        draw.line([(x + post * width, base), (x + post * width, floor)], fill=color, width=max(1, int(width * 0.035)))
    draw.rectangle([x - width * 0.48, floor - height * 0.5, x + width * 0.48, floor], fill=color)
    draw.polygon([(x - width * 0.62, floor - height * 0.46), (x - width * 0.2, floor - height * 1.15),
                  (x + width * 0.2, floor - height * 1.15), (x + width * 0.62, floor - height * 0.46)], fill=color)
    if lit:
        draw.rectangle([x - width * 0.12, floor - height * 0.36, x + width * 0.1, floor - height * 0.1], fill=lit)


def sampan(draw, x, y, length, color):
    draw.polygon([(x - length / 2, y - length * 0.09), (x - length * 0.36, y), (x + length * 0.36, y),
                  (x + length / 2, y - length * 0.12), (x + length * 0.3, y - length * 0.04), (x - length * 0.3, y - length * 0.04)], fill=color)
    draw.pieslice([x - length * 0.18, y - length * 0.2, x + length * 0.14, y + length * 0.1], 180, 360, fill=color)
    draw.line([(x + length * 0.34, y - length * 0.04), (x + length * 0.3, y - length * 0.32)], fill=color, width=max(1, int(length * 0.02)))
    draw.ellipse([x + length * 0.25, y - length * 0.38, x + length * 0.36, y - length * 0.3], fill=color)


def tower(draw, x, base, width, height, color):
    """Tiered sanctuary tower ending in a lotus-bud finial."""
    tiers, y = 6, base
    for tier in range(tiers):
        t = tier / tiers
        w = width * (1 - t * 0.72)
        h = height * 0.62 / tiers * (1.25 - t * 0.5)
        draw.rectangle([x - w / 2, y - h, x + w / 2, y], fill=color)
        draw.rectangle([x - w * 0.56, y - h * 0.22, x + w * 0.56, y], fill=color)
        y -= h
    bud = width * 0.3
    draw.polygon([(x - bud / 2, y), (x - bud * 0.62, y - height * 0.12), (x, y - height * 0.34), (x + bud * 0.62, y - height * 0.12), (x + bud / 2, y)], fill=color)


def temple(draw, x, base, scale, color):
    """Five towers on a galleried terrace, drawn as a single silhouette."""
    draw.rectangle([x - 300 * scale, base - 34 * scale, x + 300 * scale, base], fill=color)
    draw.rectangle([x - 210 * scale, base - 62 * scale, x + 210 * scale, base - 30 * scale], fill=color)
    for offset in np.arange(-280, 281, 40):
        draw.rectangle([x + offset * scale - 5 * scale, base - 46 * scale, x + offset * scale + 5 * scale, base - 30 * scale], fill=color)
    for offset, width, height in ((-250, 60, 120), (250, 60, 120), (-125, 74, 170), (125, 74, 170), (0, 104, 270)):
        tower(draw, x + offset * scale, base - 30 * scale, width * scale, height * scale, color)


def karst(r, base, count, tallest, widths=(40, 110)):
    """Limestone towers: steep sides, rounded tops."""
    heights = np.zeros(W)
    for _ in range(count):
        centre, width = r.random() * W, widths[0] + r.random() * (widths[1] - widths[0])
        height = tallest * (0.35 + r.random() * 0.65)
        profile = height * np.exp(-np.abs((XX[0] - centre) / width) ** 3.2)
        heights = np.maximum(heights, profile)
    return base - heights - fbm1d(W, 40, 4, r) * 22


def terraces(image, heights, r, low, high, glint, step=20, warp=46):
    """Contour-banded rice terraces, each ledge edged with standing water."""
    value = (YY - heights[None, :]) + (fbm2d(300, 60, 3, r) - 0.5) * warp * 2
    band = np.floor(value / step)
    fraction = value / step - band
    tone = (np.sin(band * 12.9898) * 43758.5453) % 1
    color = rgb(low)[None, None, :] * (1 - tone[..., None]) + rgb(high)[None, None, :] * tone[..., None]
    color = color * (0.9 + 0.2 * fbm2d(80, 20, 3, r)[..., None])
    mask = below(heights)
    image = blend(image, color, mask)
    return blend(image, rgb(glint), np.clip(1 - fraction / 0.13, 0, 1) * mask * 0.75)


def props(image, items):
    """items: callables taking an ImageDraw."""
    layer, draw = canvas()
    for item in items:
        item(draw)
    return overlay(image, layer)


def palm_row(image, r, base, spacing, size, color, jitter=14):
    layer, draw = canvas()
    x = r.random() * spacing
    while x < W:
        palm(draw, x, base + (r.random() - 0.5) * jitter, size[0] + r.random() * (size[1] - size[0]), fill(color), r)
        x += spacing * (0.4 + r.random() * 1.2)
    return overlay(image, layer)


def water(image, horizon, near, far, tint, seed, strength=0.5):
    surface = vertical_gradient([(0, far), (horizon / H, far), (1, near)])
    image = blend(image, surface, np.clip(YY - horizon + 0.5, 0, 1) * np.ones((1, W), np.float32))
    return reflect(image, horizon, strength, tint, seed)


def fireflies(image, r, count, top, bottom, color="#e6ff8a"):
    for _ in range(count):
        x, y = r.random() * W, top + r.random() * (bottom - top)
        radius, strength = 5 + r.random() * 7, 0.55 + r.random() * 0.4
        x0, x1, y0, y1 = int(max(0, x - radius)), int(min(W, x + radius + 1)), int(y - radius), int(y + radius + 1)
        distance = np.sqrt((XX[:, x0:x1] - x) ** 2 + (YY[y0:y1] - y) ** 2) / radius
        image[y0:y1, x0:x1] += rgb(color) * (np.clip(1 - distance, 0, 1) ** 1.5 * strength)[..., None]
    return image


# ---------------------------------------------------------------- the ten panoramas

def paddy_1(r):
    """Rice terraces at first light."""
    image = vertical_gradient([(0, "#6f9fc4"), (0.34, "#b9d3d6"), (0.55, "#f6e3b4"), (0.62, "#fbd89a"), (1, "#fbd89a")])
    image = glow(image, 1240, 520, 560, "#fff0c0", 0.6, 2.2)
    image = disc(image, 1240, 520, 36, "#fffbe6")
    image = clouds(image, r, "#fff3dc", 0.04, 0.46, coverage=0.42, softness=0.12, alpha=0.8)
    image = ridge(image, peaks(r, 520, 230, 340, sharp=0.2), "#6f93a4", "#93b0b3", r, haze="#e9dfc0", haze_amount=0.5, base_fog=0.6)
    image = ridge(image, peaks(r, 570, 200, 260, sharp=0.15), "#3f6f5c", "#5c8a66", r, haze="#e9dfc0", haze_amount=0.28, base_fog=0.5)
    hills = peaks(r, 610, 190, 360)
    image = terraces(image, hills, r, "#3f7d3a", "#8fbf4f", "#e8f3c9")
    image = palm_row(image, r, 690, 190, (60, 110), "#1f3d26")
    image = props(image, [lambda d, x=x: stilt_house(d, x, 694, 54, fill("#3a2a1c")) for x in (300, 372, 1010, 1390)])
    image = ground_plane(image, 690, "#5f9a3f", "#9fc86a", r, streak="#dff0d6", streak_amount=0.75)
    image = palm_row(image, r, 800, 330, (150, 250), "#14291a")
    return image


def paddy_2(r):
    """Flooded paddies under a full moon."""
    image = vertical_gradient([(0, "#060b1c"), (0.4, "#14284a"), (0.62, "#2f5a6c"), (1, "#2f5a6c")])
    image = stars(image, r, 520, 0.55, "#e4ecff")
    image = glow(image, 440, 250, 420, "#cfe2ff", 0.38, 2.2)
    image = disc(image, 440, 250, 50, "#f3f6e6")
    image = clouds(image, r, "#22405c", 0.08, 0.55, coverage=0.4, softness=0.2, scale=(440, 44), alpha=0.75)
    image = ridge(image, peaks(r, 530, 230, 340, sharp=0.2), "#16304a", "#1f4257", r, haze="#2f5a6c", haze_amount=0.4, base_fog=0.5)
    hills = peaks(r, 600, 190, 360)
    image = terraces(image, hills, r, "#0f2f33", "#1f4f45", "#9fd0d6")
    image = palm_row(image, r, 688, 190, (60, 110), "#06141c")
    image = props(image, [lambda d, x=x: stilt_house(d, x, 692, 54, fill("#08131a"), lit=fill("#ffc56a")) for x in (540, 610, 1180)])
    image = water(image, 690, "#0c2030", "#2f5f70", "#081622", 3, strength=0.55)
    grid = np.clip(1 - np.abs((np.maximum(YY - 690, 0) ** 0.5 * 9) % 9 - 0.5) / 0.5, 0, 1) * (YY > 694)
    image = blend(image, rgb("#0a1c1c"), grid * 0.7)
    image = fireflies(image, r, 110, 560, 860)
    image = palm_row(image, r, 805, 330, (150, 250), "#030a10")
    return image


def jungle(image, r, layers, haze):
    """Stacked canopy ridges fading into haze. layers: (base, amplitude, top, bottom, haze amount, tree size)."""
    for base, amplitude, top, bottom, amount, size in layers:
        line = peaks(r, base, amplitude, 260)
        image = ridge(image, line, top, bottom, r, haze=haze, haze_amount=amount, base_fog=0.45, texture=0.08)
        image = tree_line(image, line, r, "canopy", top, size[0] * 0.9, size, alpha=255, offset=size[0] * 0.3)
    return image


def temple_1(r):
    """Sanctuary towers above the jungle, mid-morning."""
    image = vertical_gradient([(0, "#4f8fc0"), (0.36, "#a9cfe0"), (0.58, "#f3e6bf"), (0.63, "#f6e2b0"), (1, "#f6e2b0")])
    image = glow(image, 380, 430, 600, "#fff2c4", 0.4, 2.0)
    image = clouds(image, r, "#fffaf0", 0.03, 0.46, coverage=0.45, softness=0.1, scale=(300, 80), alpha=0.9)
    image = jungle(image, r, [(560, 90, "#7fa58f", "#9dbca0", 0.55, (30, 60))], "#e6e2c4")
    image = props(image, [lambda d: temple(d, 900, 600, 1.0, fill("#8f8a78"))])
    image = blend(image, rgb("#e6e2c4"), np.clip(1 - np.abs(YY - 600) / 70, 0, 1) * 0.5 * fbm2d(500, 30, 3, r))
    image = jungle(image, r, [(628, 70, "#3f7045", "#56894f", 0.2, (44, 90)), (668, 50, "#234f2c", "#2f6535", 0.05, (60, 120))], "#e6e2c4")
    image = ground_plane(image, 700, "#7a4a2c", "#a36a3c", r, streak="#3f5f2c", streak_amount=0.4)
    image = palm_row(image, r, 800, 360, (160, 260), "#12301a")
    return image


def temple_2(r):
    """The same towers in silhouette at sundown, mirrored in the moat."""
    image = vertical_gradient([(0, "#2a1a4a"), (0.3, "#8a3f6a"), (0.5, "#f08a4a"), (0.61, "#ffd27a"), (1, "#ffd27a")])
    image = glow(image, 900, 560, 640, "#ffe08a", 0.65, 2.0)
    image = disc(image, 900, 560, 60, "#fff3c4")
    image = clouds(image, r, "#f29a5a", 0.06, 0.48, coverage=0.45, softness=0.14, scale=(440, 46), alpha=0.85)
    image = jungle(image, r, [(590, 60, "#5a2f4a", "#7a3f4a", 0.35, (30, 60))], "#f5a868")
    image = props(image, [lambda d: temple(d, 900, 648, 1.25, fill("#1f1220"))])
    image = palm_row(image, r, 650, 150, (70, 130), "#1a0f1c")
    image = water(image, 652, "#3a1c2c", "#f0a060", "#1f1020", 9, strength=0.7)
    image = jungle(image, r, [(770, 40, "#120a14", "#1a0e18", 0.0, (70, 130))], "#f5a868")
    return image


def delta_1(r):
    """River village on stilts in the morning fog."""
    image = vertical_gradient([(0, "#8fa39a"), (0.4, "#bcc7b3"), (0.6, "#e2dcc0"), (1, "#e2dcc0")])
    image = glow(image, 520, 380, 520, "#fff3c9", 0.38, 2.0)
    image = clouds(image, r, "#e9e9dc", 0.0, 0.55, coverage=0.6, softness=0.3, alpha=0.6)
    horizon = 640
    far = np.full(W, horizon - 36.0) - fbm1d(W, 160, 4, r) * 50
    image = ridge(image, far, "#8ea08c", "#a9b6a0", r, haze="#d9d9c2", haze_amount=0.55, texture=0.04)
    image = tree_line(image, far, r, "canopy", "#8a9c88", 60, (40, 80), alpha=235, offset=12)
    image = palm_row(image, r, horizon - 8, 120, (70, 140), "#6f8672")
    image = props(image, [lambda d, x=x, w=w: stilt_house(d, x, horizon + 4, w, fill("#4f5a48")) for x, w in
                          ((180, 80), (275, 66), (600, 90), (706, 70), (1100, 84), (1196, 64), (1470, 88))])
    image = palm_row(image, r, horizon + 2, 260, (110, 190), "#44584a")
    image = water(image, horizon, "#6b6a4c", "#b7b497", "#4a4a34", 7, strength=0.5)
    fog = fbm2d(600, 40, 3, r) * np.clip(1 - np.abs(YY - horizon) / 150, 0, 1)
    image = blend(image, rgb("#e8e6d4"), fog * 0.7)
    image = props(image, [lambda d, x=x, y=y, s=s: sampan(d, x, y, s, fill("#2f3328")) for x, y, s in
                          ((380, 730, 120), (980, 700, 90), (1380, 770, 150))])
    return image


def delta_2(r):
    """Mangrove channels at night, lamps in the stilt houses."""
    image = vertical_gradient([(0, "#050d16"), (0.42, "#0f2a33"), (0.63, "#2a5a55"), (1, "#2a5a55")])
    image = stars(image, r, 380, 0.5, "#d8f0e6")
    image = glow(image, 1150, 420, 430, "#bfe9c9", 0.4, 2.2)
    image = disc(image, 1150, 420, 56, "#eef7dc")
    image = clouds(image, r, "#1d4247", 0.1, 0.6, coverage=0.4, softness=0.2, scale=(460, 40), alpha=0.75)
    horizon = 650
    far = np.full(W, horizon - 30.0) - fbm1d(W, 170, 4, r) * 60
    image = ridge(image, far, "#173c3d", "#1d4a48", r, haze="#2f6660", haze_amount=0.4, texture=0.04)
    image = tree_line(image, far, r, "canopy", "#163a3b", 70, (50, 100), offset=14)
    image = palm_row(image, r, horizon - 2, 170, (90, 170), "#0b2428")
    image = props(image, [lambda d, x=x, w=w: stilt_house(d, x, horizon + 4, w, fill("#081c20"), lit=fill("#ffc56a")) for x, w in
                          ((240, 84), (340, 66), (820, 90), (1420, 80), (1512, 64))])
    image = water(image, horizon, "#0a1c22", "#1f4b49", "#06161b", 11, strength=0.6)
    fog = fbm2d(520, 36, 3, r) * np.clip(1 - np.abs(YY - horizon - 10) / 120, 0, 1)
    image = blend(image, rgb("#5fa394"), fog * 0.45)
    image = fireflies(image, r, 150, 500, 830)
    image = palm_row(image, r, 815, 330, (170, 270), "#030c10")
    return image


def highlands_1(r):
    """Limestone towers rising out of the valley mist."""
    image = vertical_gradient([(0, "#4a86b8"), (0.38, "#a4c8d8"), (0.6, "#e8ecd8"), (1, "#e8ecd8")])
    image = clouds(image, r, "#ffffff", 0.03, 0.44, coverage=0.4, softness=0.1, scale=(320, 80), alpha=0.9)
    image = ridge(image, karst(r, 620, 9, 400, (60, 130)), "#8fb0b4", "#a9c4c0", r, haze="#e4ead8", haze_amount=0.55, base_fog=0.75)
    image = ridge(image, karst(r, 640, 8, 360, (50, 110)), "#5f8f7c", "#7fa88c", r, haze="#e4ead8", haze_amount=0.3, base_fog=0.8, texture=0.14)
    image = ridge(image, karst(r, 660, 6, 300, (44, 96)), "#2f6a4a", "#4a8458", r, haze="#e4ead8", haze_amount=0.08, base_fog=0.7, texture=0.18)
    mist = fbm2d(520, 40, 3, r) * np.clip(1 - np.abs(YY - 640) / 90, 0, 1)
    image = blend(image, rgb("#f1f3e6"), mist * 0.85)
    image = jungle(image, r, [(680, 40, "#255a34", "#33703c", 0.05, (50, 100))], "#e4ead8")
    image = ground_plane(image, 705, "#4f8a3a", "#7aa850", r, streak="#2a5a2c", streak_amount=0.35)
    image = palm_row(image, r, 800, 380, (150, 250), "#12331c")
    return image


def highlands_2(r):
    """Monsoon over the limestone country."""
    image = vertical_gradient([(0, "#0e141c"), (0.36, "#2a3540"), (0.57, "#5f6a62"), (0.63, "#93a08a"), (1, "#93a08a")])
    image = glow(image, 1250, 600, 520, "#d9e0b0", 0.3, 2.2)
    image = clouds(image, r, "#18212a", 0.0, 0.62, coverage=0.74, softness=0.22, scale=(420, 120), alpha=0.95)
    image = clouds(image, r, "#4f5c66", 0.05, 0.5, coverage=0.36, softness=0.16, scale=(260, 70), alpha=0.6)
    shafts = np.clip(noise1d(W, 90, r)[None, :] - 0.5, 0, 1) * 2.2 * np.clip((YY - 230) / 200, 0, 1) * np.clip((660 - YY) / 80, 0, 1)
    image = blend(image, rgb("#8f9c9c"), shafts * 0.5)
    image = ridge(image, karst(r, 620, 9, 400, (60, 130)), "#3a4a50", "#4c5c5c", r, haze="#7a8880", haze_amount=0.5, base_fog=0.7)
    image = ridge(image, karst(r, 640, 8, 360, (50, 110)), "#22352f", "#30463a", r, haze="#7a8880", haze_amount=0.2, base_fog=0.7, texture=0.14)
    image = ridge(image, karst(r, 660, 6, 300, (44, 96)), "#122019", "#1b2f22", r, base_fog=0.0, texture=0.18)
    mist = fbm2d(520, 40, 3, r) * np.clip(1 - np.abs(YY - 645) / 80, 0, 1)
    image = blend(image, rgb("#a9b4a8"), mist * 0.7)
    image = jungle(image, r, [(680, 40, "#0f2418", "#17301e", 0.0, (50, 100))], "#7a8880")
    image = ground_plane(image, 705, "#24402a", "#3f5a3a", r, streak="#0e1a12", streak_amount=0.4)
    image = palm_row(image, r, 800, 380, (150, 250), "#060f0a")
    return image


def coast_1(r):
    """Fishing shore at dawn, islets on the horizon."""
    image = vertical_gradient([(0, "#3f5f9a"), (0.3, "#9a8fc0"), (0.5, "#f5a88a"), (0.6, "#ffd9a0"), (1, "#ffd9a0")])
    image = glow(image, 560, 590, 600, "#ffe2a0", 0.6, 2.0)
    image = disc(image, 560, 590, 44, "#fff6d6")
    image = clouds(image, r, "#f7b99a", 0.05, 0.46, coverage=0.45, softness=0.14, scale=(420, 50), alpha=0.85)
    horizon = 600
    image = ridge(image, karst(r, horizon + 6, 7, 190, (50, 120)), "#7f7fa8", "#a08fa8", r, haze="#f7c8a0", haze_amount=0.5, base_fog=0.5)
    sea = vertical_gradient([(0, "#f0b890"), (horizon / H, "#f0b890"), (0.74, "#5f8fa0"), (1, "#5f8fa0")])
    image = blend(image, sea, np.clip(YY - horizon + 0.5, 0, 1) * np.ones((1, W), np.float32))
    image = reflect(image, horizon, 0.45, "#3f5f7a", 13)
    image = props(image, [lambda d, x=x, y=y, s=s: sampan(d, x, y, s, fill("#3a2f3f")) for x, y, s in ((300, 640, 70), (1120, 628, 54), (1400, 664, 96))])
    shore = 690 + (fbm1d(W, 500, 2, r) - 0.5) * 30
    image = ridge(image, shore, "#f1d9a4", "#d9b47a", r, texture=0.05)
    image = props(image, [lambda d, x=x, w=w: stilt_house(d, x, 716, w, fill("#4a3424")) for x, w in ((860, 86), (960, 70), (1560, 90))])
    image = ground_plane(image, 720, "#c99a5c", "#e6c68a", r, streak="#a87a44", streak_amount=0.3)
    image = palm_row(image, r, 730, 210, (110, 200), "#2a3a2c")
    image = palm_row(image, r, 810, 400, (170, 270), "#172419")
    return image


def coast_2(r):
    """A bay of limestone islands at night, lanterns on the water."""
    image = vertical_gradient([(0, "#050818"), (0.4, "#101f44"), (0.62, "#2a4f74"), (1, "#2a4f74")])
    image = stars(image, r, 560, 0.55, "#e4ecff")
    image = glow(image, 1180, 260, 460, "#cfe0ff", 0.4, 2.2)
    image = disc(image, 1180, 260, 52, "#f4f6ea")
    image = clouds(image, r, "#1c3358", 0.08, 0.5, coverage=0.38, softness=0.2, scale=(460, 44), alpha=0.75)
    horizon = 640
    image = ridge(image, karst(r, horizon + 6, 9, 330, (50, 120)), "#1a3558", "#234668", r, haze="#2f5578", haze_amount=0.45, base_fog=0.5)
    image = ridge(image, karst(r, horizon + 6, 6, 400, (60, 130)), "#0a1a30", "#10243c", r, haze="#2f5578", haze_amount=0.12, texture=0.14)
    image = water(image, horizon, "#050d1c", "#1f4064", "#040a16", 5, strength=0.62)
    boats = ((260, 700, 110), (700, 672, 70), (1010, 740, 140), (1480, 690, 90))
    image = props(image, [lambda d, x=x, y=y, s=s: sampan(d, x, y, s, fill("#02060e")) for x, y, s in boats])
    for x, y, s in boats:
        image = glow(image, x + s * 0.3, y - s * 0.4, 46, "#ffb85a", 1.0, 1.6)
        image = glow(image, x + s * 0.3, y + s * 0.3, 60, "#ff9a3a", 0.3, 1.4)
    return image


PANORAMAS = {
    "paddy_1": paddy_1, "paddy_2": paddy_2,
    "temple_1": temple_1, "temple_2": temple_2,
    "delta_1": delta_1, "delta_2": delta_2,
    "highlands_1": highlands_1, "highlands_2": highlands_2,
    "coast_1": coast_1, "coast_2": coast_2,
}


# ---------------------------------------------------------------- foreground sprites

def sprite(name, painter, size=(512, 768)):
    scale = 2
    layer = Image.new("RGBA", (size[0] * scale, size[1] * scale), (0, 0, 0, 0))
    painter(ImageDraw.Draw(layer), size[0] * scale, size[1] * scale, np.random.default_rng(zlib.crc32(name.encode())))
    return layer.resize(size, Image.LANCZOS)


def paint_mangrove(draw, w, h, r):
    cx, base = w / 2, h - 6
    trunk = fill("#1c2a22")
    for _ in range(7):
        root = cx + (r.random() - 0.5) * w * 0.7
        draw.line([(cx + (r.random() - 0.5) * w * 0.08, base - h * 0.36), (root, base)], fill=trunk, width=int(w * 0.022))
    draw.line([(cx, base - h * 0.3), (cx + w * 0.04, base - h * 0.74)], fill=trunk, width=int(w * 0.06))
    for _ in range(6):
        t = 0.45 + r.random() * 0.3
        side = -1 if r.random() < 0.5 else 1
        draw.line([(cx + w * 0.02, base - h * t), (cx + side * w * (0.2 + r.random() * 0.2), base - h * (t + 0.12 + r.random() * 0.1))],
                  fill=trunk, width=int(w * 0.022))
    for shade, count, spread in (("#1f3a2c", 16, 1.0), ("#2f5a3c", 12, 0.8), ("#4a7a4c", 7, 0.55)):
        for _ in range(count):
            x = cx + (r.random() - 0.5) * w * 0.9 * spread
            y = base - h * (0.62 + r.random() * 0.32)
            rx, ry = w * (0.1 + r.random() * 0.1), h * (0.035 + r.random() * 0.03)
            draw.ellipse([x - rx, y - ry, x + rx, y + ry], fill=fill(shade))
    for _ in range(9):
        x = cx + (r.random() - 0.5) * w * 0.8
        y = base - h * (0.5 + r.random() * 0.2)
        draw.line([(x, y), (x + (r.random() - 0.5) * 8, y + h * (0.08 + r.random() * 0.14))], fill=fill("#33503a", 200), width=3)


def paint_bamboo(draw, w, h, r):
    base = h - 6
    for index in range(9):
        x0 = w * (0.3 + 0.4 * r.random())
        lean = (r.random() - 0.5) * 0.5
        height = h * (0.6 + r.random() * 0.38)
        shade = ("#4f7a2f", "#6f9a3a", "#3f6426")[index % 3]
        previous = (x0, base)
        segments = 9
        for segment in range(1, segments + 1):
            t = segment / segments
            point = (x0 + lean * height * t ** 1.8, base - height * t)
            draw.line([previous, point], fill=fill(shade), width=int(w * 0.03 * (1.15 - t * 0.6)))
            draw.line([(point[0] - w * 0.02, point[1]), (point[0] + w * 0.02, point[1])], fill=fill("#2a4a1c"), width=4)
            if t > 0.45:
                for side in (-1, 1):
                    if r.random() < 0.7:
                        length = w * (0.1 + r.random() * 0.14)
                        tip = (point[0] + side * length, point[1] + length * (0.1 + r.random() * 0.4))
                        draw.polygon([point, ((point[0] + tip[0]) / 2, point[1] - length * 0.12), tip,
                                      ((point[0] + tip[0]) / 2, point[1] + length * 0.14)], fill=fill("#5f9a3a" if side > 0 else "#3f7a2c"))
            previous = point


def paint_ruin(draw, w, h, r):
    """Weathered stone gate pillar with a carved cap, half taken by vines."""
    cx, base = w / 2, h - 6
    stone, shade, light = fill("#8a8674"), fill("#5f5c50"), fill("#a8a48e")
    draw.rectangle([cx - w * 0.3, base - h * 0.08, cx + w * 0.3, base], fill=shade)
    y, width = base - h * 0.08, w * 0.4
    for course in range(9):
        step = h * 0.068
        wobble = (r.random() - 0.5) * w * 0.02
        draw.rectangle([cx - width / 2 + wobble, y - step, cx + width / 2 + wobble, y], fill=stone)
        draw.rectangle([cx + width * 0.18 + wobble, y - step, cx + width / 2 + wobble, y], fill=shade)
        draw.line([(cx - width / 2 + wobble, y - step), (cx + width / 2 + wobble, y - step)], fill=fill("#4a473d"), width=3)
        draw.rectangle([cx - width / 2 + wobble, y - step, cx - width * 0.36 + wobble, y], fill=light)
        y -= step
    for tier, scale in enumerate((1.5, 1.2, 0.9, 0.55)):
        step = h * 0.045
        draw.rectangle([cx - width * scale / 2, y - step, cx + width * scale / 2, y], fill=stone if tier % 2 else light)
        y -= step
    draw.polygon([(cx - width * 0.2, y), (cx, y - h * 0.09), (cx + width * 0.2, y)], fill=stone)
    for _ in range(26):
        x = cx + (r.random() - 0.3) * w * 0.5
        vine_y = base - h * (0.15 + r.random() * 0.6)
        radius = w * (0.03 + r.random() * 0.05)
        draw.ellipse([x - radius, vine_y - radius * 0.7, x + radius, vine_y + radius * 0.7],
                     fill=fill(("#2f5a2c", "#3f7a34", "#24481f")[int(r.random() * 3)]))


SPRITES = {
    "scenery_delta": paint_mangrove,
    "scenery_highlands": paint_bamboo,
    "scenery_temple": paint_ruin,
}


# ---------------------------------------------------------------- soundtrack covers

COVERS = [
    ("my_life_my_rules", "MY LIFE, MY RULES", "paddy_1", "DJ ELYNZOO"), ("never_gonna_give_you_up", "NEVER GONNA GIVE YOU UP", "paddy_2", "8-BIT CHIPTUNE"),
    ("money_for_nothing", "MONEY FOR NOTHING", "temple_1", "8-BIT  ·  RAXLEN SLICE"), ("rockit", "ROCKIT", "temple_2", "8-BIT  ·  RAXLEN SLICE"),
    ("any_way_you_want_it", "ANY WAY YOU WANT IT", "delta_1", "8-BIT  ·  RAXLEN SLICE"), ("paradise_city", "PARADISE CITY", "delta_2", "8-BIT  ·  RAXLEN SLICE"),
    ("were_not_gonna_take_it", "WE'RE NOT GONNA TAKE IT", "highlands_1", "8-BIT  ·  RAXLEN SLICE"), ("girls_girls_girls", "GIRLS, GIRLS, GIRLS", "highlands_2", "8-BIT  ·  RAXLEN SLICE"),
    ("everybody_wants_to_rule_the_world", "EVERYBODY WANTS TO RULE THE WORLD", "coast_1", "8-BIT  ·  RAXLEN SLICE"), ("take_my_breath_away", "TAKE MY BREATH AWAY", "coast_2", "8-BIT  ·  RAXLEN SLICE"),
]


def font(size, index=0, path="/System/Library/Fonts/Supplemental/Futura.ttc"):
    try:
        return ImageFont.truetype(path, size, index=index)
    except OSError:
        return ImageFont.load_default()


def cover(title, panorama, number, credit="MEKONG CROSSING  ·  ORIGINAL SCORE"):
    side = 600
    crop = panorama.crop((W // 2 - 330, 200, W // 2 + 330, 860)).resize((side, side), Image.LANCZOS)
    art = crop.filter(ImageFilter.GaussianBlur(1.2)).convert("RGBA")
    shade = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    draw = ImageDraw.Draw(shade)
    draw.rectangle([0, 0, side, 128], fill=(14, 19, 16, 205))
    draw.rectangle([0, side - 74, side, side], fill=(14, 19, 16, 205))
    draw.rectangle([18, 18, side - 18, side - 18], outline=(240, 232, 207, 150), width=2)
    art = Image.alpha_composite(art, shade)
    draw = ImageDraw.Draw(art)
    amber, paper = (240, 168, 71, 255), (240, 232, 207, 255)
    size = 58
    while size > 30 and draw.textlength(title, font=font(size, 4)) > side - 80:
        size -= 2
    draw.text((40, 76 - size * 0.62), title, font=font(size, 4), fill=paper)
    draw.text((40, side - 56), credit, font=font(19, 0), fill=amber)
    draw.text((side - 78, side - 60), f"{number:02d}", font=font(30, 4), fill=amber)
    return art.convert("RGB")


# ---------------------------------------------------------------- output

def save(image, name, filename, quality=None):
    if REVIEW_DIR:
        os.makedirs(REVIEW_DIR, exist_ok=True)
        path = os.path.join(REVIEW_DIR, f"{name}{os.path.splitext(filename)[1]}")
    else:
        folder = os.path.join(CATALOG, f"{name}.imageset")
        os.makedirs(folder, exist_ok=True)
        with open(os.path.join(folder, "Contents.json"), "w") as handle:
            json.dump({"images": [{"filename": filename, "idiom": "universal"}],
                       "info": {"author": "xcode", "version": 1}}, handle, indent=2)
            handle.write("\n")
        path = os.path.join(folder, filename)
    if quality:
        image.save(path, quality=quality)
    else:
        image.save(path, optimize=True)
    print("wrote", path)


def main():
    painted = {}
    for index, (name, painter) in enumerate(PANORAMAS.items()):
        r = np.random.default_rng(1100 + index)
        painted[name] = finish(painter(r), r)
        save(painted[name], f"background_{name}", f"background_{name}.png")
    for name, painter in SPRITES.items():
        save(sprite(name, painter), name, f"{name}.png")
    for index, (slug, title, source, *credit) in enumerate(COVERS):
        save(cover(title, painted[source], index + 11, *credit), f"album_{slug}", "cover.jpg", quality=90)


if __name__ == "__main__":
    main()
