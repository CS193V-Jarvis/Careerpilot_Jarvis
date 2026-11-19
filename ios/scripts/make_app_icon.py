# Draws Career Pilot's app icon: an AI orb. A glowing ring in Apple-Intelligence-like colors
# (blue, violet, pink, orange) around a bright four-point spark, on deep navy. Makes the three
# versions iOS uses: normal, Dark Mode, and tinted (grayscale; iOS colors it).
#
#   python3 ios/scripts/make_app_icon.py
#
# Writes AppIcon.png, AppIcon-Dark.png and AppIcon-Tinted.png (1024 x 1024, no transparency) into
# the asset catalog, and /tmp/preview.png and /tmp/preview-small.png (with iOS's rounded corners).
import math, os
from PIL import Image, ImageDraw, ImageFilter

N = 1024; K = 3; W = N * K
here = os.path.dirname(os.path.abspath(__file__))
out = os.path.join(here, "..", "CareerPilot", "Assets.xcassets", "AppIcon.appiconset")

def field(fn, n=256):
    """A smooth color field: fn(u, v) per pixel at low size, then enlarged."""
    img = Image.new("RGB", (n, n))
    img.putdata([fn(x / (n - 1), y / (n - 1)) for y in range(n) for x in range(n)])
    return img.resize((W, W), Image.BICUBIC)

def mix(a, b, t):
    t = max(0.0, min(1.0, t))
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))

def ramp(stops, t):
    t %= 1.0
    for (t0, c0), (t1, c1) in zip(stops, stops[1:]):
        if t0 <= t <= t1: return mix(c0, c1, (t - t0) / (t1 - t0))
    return stops[-1][1]

def star(cx, cy, R, inner=0.24):
    return [(cx + (R if k % 2 == 0 else R * inner) * math.cos(-math.pi / 2 + k * math.pi / 4),
             cy + (R if k % 2 == 0 else R * inner) * math.sin(-math.pi / 2 + k * math.pi / 4)) for k in range(8)]

def blurred(draw, radius, strength):
    m = Image.new("L", (W, W), 0); draw(ImageDraw.Draw(m))
    return m.filter(ImageFilter.GaussianBlur(radius)).point(lambda v: min(255, int(v * strength)))

def orb(center_color, edge_color, ring_stops, spark_glow, spark, small_spark):
    c, R, T = W / 2, W * 0.33, W * 0.075
    img = field(lambda u, v: mix(center_color, edge_color, ((u - .5) ** 2 + (v - .5) ** 2) ** .5 * 1.6))
    ring = field(lambda u, v: ramp(ring_stops, math.atan2(v - .5, u - .5) / (2 * math.pi) + 0.5))
    def ringmask(d): d.ellipse([c - R, c - R, c + R, c + R], outline=255, width=int(T))
    img = Image.composite(ring, img, blurred(ringmask, W * 0.05, 1.3))   # the glow
    sharp = Image.new("L", (W, W), 0); ringmask(ImageDraw.Draw(sharp))
    img = Image.composite(ring, img, sharp)                              # the ring
    img = Image.composite(Image.new("RGB", (W, W), spark_glow), img,
                          blurred(lambda d: d.polygon(star(c, c, W * 0.2), fill=255), W * 0.04, 1.2))
    d = ImageDraw.Draw(img)
    d.polygon(star(c, c, W * 0.17), fill=spark)
    d.polygon(star(c + W * 0.15, c - W * 0.13, W * 0.05), fill=small_spark)
    return img.resize((N, N), Image.LANCZOS)

AI = [(0.0, (0x4F, 0x6B, 0xFF)), (0.25, (0x8E, 0x5C, 0xFF)), (0.5, (0xFF, 0x6F, 0xB5)),
      (0.75, (0xFF, 0xA9, 0x5C)), (1.0, (0x4F, 0x6B, 0xFF))]
GRAY = [(0.0, (0xB0, 0xB0, 0xB0)), (0.5, (0xFF, 0xFF, 0xFF)), (1.0, (0xB0, 0xB0, 0xB0))]

normal = orb((0x1A, 0x1F, 0x4A), (0x07, 0x08, 0x14), AI, (0xC9, 0xC2, 0xFF), (255, 255, 255), (0xE4, 0xDD, 0xFF))
dark = orb((0x10, 0x12, 0x2A), (0x00, 0x00, 0x00), AI, (0xB0, 0xA6, 0xF0), (0xF2, 0xF0, 0xFF), (0xC9, 0xC2, 0xFF))
tinted = orb((0x00, 0x00, 0x00), (0x00, 0x00, 0x00), GRAY, (0x90, 0x90, 0x90), (255, 255, 255), (0xC8, 0xC8, 0xC8)).convert("L")
normal.save(os.path.join(out, "AppIcon.png"))
dark.save(os.path.join(out, "AppIcon-Dark.png"))
tinted.save(os.path.join(out, "AppIcon-Tinted.png"))

mask = Image.new("L", (N, N), 0)
ImageDraw.Draw(mask).rounded_rectangle([0, 0, N - 1, N - 1], radius=int(N * 0.2237), fill=255)
prev = Image.new("RGB", (3 * N + 160, N + 80), (0xF2, 0xF2, 0xF7))
for i, im in enumerate([normal, dark, tinted.convert("RGB")]):
    prev.paste(im, (40 + i * (N + 40), 40), mask)
prev.resize((prev.width // 3, prev.height // 3), Image.LANCZOS).save("/tmp/preview.png")
small = Image.new("RGB", (3 * 200 + 40, 230), (0xF2, 0xF2, 0xF7))
m = mask.resize((180, 180), Image.LANCZOS)
for i, im in enumerate([normal, dark, tinted.convert("RGB")]):
    small.paste(im.resize((180, 180), Image.LANCZOS), (30 + i * 200, 25), m)
small.save("/tmp/preview-small.png")
print("ok")
