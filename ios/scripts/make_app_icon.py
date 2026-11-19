# Draws Career Pilot's app icon: a rising path (your career) with milestones, leading to a guiding
# star. Makes the three versions iOS uses: normal, Dark Mode, and tinted (grayscale; iOS colors it).
#
#   python3 ios/scripts/make_app_icon.py
#
# Writes AppIcon.png, AppIcon-Dark.png and AppIcon-Tinted.png (1024 x 1024, no transparency) into
# the asset catalog, and preview.png / preview-small.png (with iOS's rounded corners) into /tmp.
# Colors are from Theme.swift's Classic palette (agent 0x3550E6).
import math, sys
from PIL import Image, ImageDraw, ImageFilter

N = 1024; K = 4; W = N * K

def diagonal(top, bottom):
    # smooth top-left → bottom-right fade, computed per pixel at low size, then enlarged
    n = 256
    g = Image.new("L", (n, n))
    g.putdata([int(255 * (x + y) / (2 * (n - 1))) for y in range(n) for x in range(n)])
    g = g.resize((W, W), Image.BICUBIC)
    return Image.composite(Image.new("RGB", (W, W), bottom), Image.new("RGB", (W, W), top), g)

def background(top, bottom, glow):
    img = diagonal(top, bottom)
    if glow:
        light = Image.new("L", (W, W), 0)
        ImageDraw.Draw(light).ellipse([-W * 0.3, -W * 0.4, W * 0.8, W * 0.5], fill=glow)
        light = light.filter(ImageFilter.GaussianBlur(W * 0.14))
        img = Image.composite(Image.new("RGB", (W, W), (255, 255, 255)), img, light)
    return img.convert("RGBA")

def bezier(p0, p1, p2, t):
    a = (1 - t) ** 2; b = 2 * (1 - t) * t; c = t * t
    return (a * p0[0] + b * p1[0] + c * p2[0], a * p0[1] + b * p1[1] + c * p2[1])

def star(cx, cy, R, inner=0.26):
    pts = []
    for k in range(8):
        a = -math.pi / 2 + k * math.pi / 4
        r = R if k % 2 == 0 else R * inner
        pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return pts

def icon(bg_top, bg_bottom, glow, path_color, dot_fill, star_color, sparkle_color, shadow):
    img = background(bg_top, bg_bottom, glow)
    layer = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    p0, p1, p2 = (W * 0.22, W * 0.76), (W * 0.545, W * 0.78), (W * 0.615, W * 0.45)
    T = W * 0.072
    # the rising path, drawn as overlapping round dots for smooth round ends
    for i in range(0, 601):
        x, y = bezier(p0, p1, p2, i / 600)
        d.ellipse([x - T / 2, y - T / 2, x + T / 2, y + T / 2], fill=path_color)
    # milestones along the way: rings on the path
    for t in (0.0, 0.52):
        x, y = bezier(p0, p1, p2, t)
        r = T * 0.95
        d.ellipse([x - r, y - r, x + r, y + r], fill=path_color)
        r2 = T * 0.48
        d.ellipse([x - r2, y - r2, x + r2, y + r2], fill=dot_fill)
    # the guiding star at the top, with a soft glow and a small sparkle beside it
    sx, sy, SR = W * 0.70, W * 0.27, W * 0.165
    if shadow:
        g = Image.new("RGBA", (W, W), (0, 0, 0, 0))
        ImageDraw.Draw(g).polygon(star(sx, sy, SR * 1.15), fill=shadow)
        g = g.filter(ImageFilter.GaussianBlur(W * 0.03))
        layer = Image.alpha_composite(g, layer)
        d = ImageDraw.Draw(layer)
    d.polygon(star(sx, sy, SR), fill=star_color)
    d.polygon(star(W * 0.865, W * 0.47, W * 0.055), fill=sparkle_color)
    return Image.alpha_composite(img, layer).convert("RGB").resize((N, N), Image.LANCZOS)

import os
here = os.path.dirname(os.path.abspath(__file__))
out = os.path.join(here, "..", "CareerPilot", "Assets.xcassets", "AppIcon.appiconset")
white = (255, 255, 255, 255)
light = icon((0x5E, 0x78, 0xFF), (0x22, 0x2C, 0xB0), 60, white, (0x35, 0x50, 0xE6, 255),
             white, (0xC9, 0xD3, 0xFF, 255), (255, 255, 255, 90))
dark = icon((0x1E, 0x24, 0x38), (0x0A, 0x0C, 0x16), 20, (0x9E, 0xAE, 0xFF, 255), (0x14, 0x18, 0x26, 255),
            (0xDC, 0xE2, 0xFF, 255), (0x7D, 0x90, 0xFF, 255), (0x7D, 0x90, 0xFF, 110))
tint = icon((0, 0, 0), (0, 0, 0), 0, white, (0, 0, 0, 255), white, (0xA0, 0xA0, 0xA0, 255), None).convert("L")
light.save(f"{out}/AppIcon.png"); dark.save(f"{out}/AppIcon-Dark.png"); tint.save(f"{out}/AppIcon-Tinted.png")

prev = Image.new("RGB", (N * 3 + 160, N + 80), (0xE9, 0xEB, 0xE5))
mask = Image.new("L", (N, N), 0); ImageDraw.Draw(mask).rounded_rectangle([0, 0, N - 1, N - 1], radius=int(N * 0.2237), fill=255)
for i, im in enumerate([light, dark, tint.convert("RGB")]):
    prev.paste(im, (40 + i * (N + 40), 40), mask)
prev.resize((prev.width // 3, prev.height // 3), Image.LANCZOS).save("/tmp/preview.png")
# also how it looks small, at home-screen size (60 pt ≈ 180 px)
small = Image.new("RGB", (3 * 180 + 80, 220), (0xE9, 0xEB, 0xE5))
m = mask.resize((180, 180), Image.LANCZOS)
for i, im in enumerate([light, dark, tint.convert("RGB")]):
    small.paste(im.resize((180, 180), Image.LANCZOS), (20 + i * 200, 20), m)
small.save("/tmp/preview-small.png")
print("ok")
