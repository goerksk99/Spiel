"""Generates the detailed centre fight-ring texture (albedo RGBA + emission).
Covers 12.6 m x 12.6 m (radius 6.3 m). Requires Pillow.  Usage: py -3 Tools/ring_texture.py
"""
import math, os, random
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT = os.path.join(ROOT, "Godot", "art", "arena")
S = 1024
WORLD = 12.6
PX = S / WORLD
C = S / 2.0
random.seed(7331)

alb = Image.new("RGB", (S, S), (38, 32, 28))
ad = ImageDraw.Draw(alb)
emi = Image.new("RGB", (S, S), (0, 0, 0))
ed = ImageDraw.Draw(emi)


def P(r, a):
    return (C + r * PX * math.cos(a), C + r * PX * math.sin(a))


def circle(r, **kw):
    return [C - r * PX, C - r * PX, C + r * PX, C + r * PX]


# ---------- Steinband (4.78 - 6.3 m)
ad.ellipse(circle(6.3), fill=(52, 46, 60))
N = 30
stones = [(126, 120, 132), (108, 103, 118), (136, 128, 138), (98, 95, 110), (118, 108, 116)]
for i in range(N):
    a0 = math.tau * i / N + 0.012
    a1 = math.tau * (i + 1) / N - 0.012
    r_in, r_out = 4.80 + random.uniform(-0.05, 0.05), 6.26
    pts = []
    for k in range(5):
        pts.append(P(r_out, a0 + (a1 - a0) * k / 4))
    for k in range(5):
        pts.append(P(r_in, a1 - (a1 - a0) * k / 4))
    c = random.choice(stones)
    k = random.uniform(0.9, 1.08)
    ad.polygon(pts, fill=tuple(int(v * k) for v in c))
# Fugen nachziehen + Risse + Moos
for i in range(N):
    a = math.tau * i / N
    ad.line([P(4.80, a), P(6.28, a)], fill=(32, 27, 40), width=4)
for i in range(34):
    a = random.uniform(0, math.tau)
    r = random.uniform(5.0, 6.15)
    x0, y0 = P(r, a)
    dx, dy = random.uniform(-14, 14), random.uniform(-14, 14)
    ad.line([(x0, y0), (x0 + dx, y0 + dy)], fill=(40, 34, 46), width=2)
for i in range(26):
    a = random.uniform(0, math.tau)
    r = random.uniform(5.55, 6.2)
    x, y = P(r, a)
    rad = random.uniform(5, 12)
    ad.ellipse([x - rad, y - rad * 0.6, x + rad, y + rad * 0.6], fill=(64, 108, 68))

# ---------- Holzplanken (0 - 4.78 m)
ad.ellipse(circle(4.80), fill=(60, 38, 24))
plank_w = 0.56
woods = [(146, 96, 56), (128, 82, 46), (158, 108, 64), (118, 76, 42), (138, 90, 52), (108, 70, 40)]
x_m = -5.0
pi = 0
while x_m < 5.0:
    x0 = C + x_m * PX
    x1 = C + (x_m + plank_w) * PX
    col = woods[pi % len(woods)]
    ad.rectangle([x0, 0, x1, S], fill=col)
    ad.line([(x0, 0), (x0, S)], fill=(52, 32, 18), width=4)
    # Fugen quer
    y_m = -5.0 + random.uniform(0, 1.2) + (pi % 3) * 0.5
    while y_m < 5.0:
        y = C + y_m * PX
        ad.line([(x0 + 2, y), (x1 - 2, y)], fill=(58, 36, 20), width=3)
        y_m += 2.35
    # Holzmaserung
    for k in range(3):
        gx = x0 + (x1 - x0) * (0.25 + 0.25 * k) + random.uniform(-4, 4)
        pts = [(gx + random.uniform(-3, 3), y) for y in range(0, S + 1, 64)]
        ad.line(pts, fill=tuple(max(0, v - 22) for v in col), width=2)
    x_m += plank_w
    pi += 1

# Ränder / Abnutzung
ad.ellipse(circle(4.80), outline=(48, 28, 16), width=9)
ad.ellipse(circle(4.48), outline=(70, 44, 24), width=3)

# Zentrales Medaillon (r 1.62 m)
ad.ellipse(circle(1.72), fill=(56, 36, 24))
ad.ellipse(circle(1.66), fill=(96, 66, 40))
ad.ellipse(circle(1.58), fill=(58, 38, 26))
# Stern im Medaillon
for i in range(8):
    a = math.tau * i / 8.0
    a2 = a + math.tau / 16.0
    ad.polygon([P(0.0, 0), P(1.35, a), P(0.5, a2)], fill=(124, 86, 52))
ad.ellipse(circle(0.62), fill=(48, 30, 20))

# ---------- Emission
TEAL = (95, 240, 222)
GOLD = (255, 205, 120)
# gluehender Ring am Steinband-Rand
ed.ellipse(circle(6.14), outline=TEAL, width=6)
ed.ellipse(circle(4.86), outline=GOLD, width=4)
# Runen im Steinband
for i in range(N):
    if i % 2 == 0:
        a0 = math.tau * (i + 0.25) / N
        a1 = math.tau * (i + 0.75) / N
        ed.arc(circle(5.55), math.degrees(a0), math.degrees(a1), fill=TEAL, width=4)
for i in range(5):
    a = math.tau * i / 5.0 + 0.3
    ed.line([P(5.25, a), P(5.95, a)], fill=TEAL, width=3)
# Medaillon
ed.ellipse(circle(1.62), outline=GOLD, width=5)
ed.ellipse(circle(1.05), outline=TEAL, width=4)
for i in range(16):
    a = math.tau * i / 16.0
    ed.line([P(1.1, a), P(1.52, a)], fill=TEAL if i % 2 == 0 else GOLD, width=3)
for i in range(8):
    a = math.tau * i / 8.0
    ed.line([P(0.28, a), P(0.62, a)], fill=GOLD, width=4)

# ---------- Weiche Alpha-Maske (Kreisradius 6.3 m -> Kanten weich)
mask = Image.new("L", (S, S), 0)
md = ImageDraw.Draw(mask)
md.ellipse([C - 6.3 * PX + 2, C - 6.3 * PX + 2, C + 6.3 * PX - 2, C + 6.3 * PX - 2], fill=255)
mask = mask.filter(ImageFilter.GaussianBlur(1.2))
alb = alb.filter(ImageFilter.GaussianBlur(0.5))
emi = emi.filter(ImageFilter.GaussianBlur(1.0))
out_alb = Image.merge("RGBA", (*alb.split(), mask))
out_alb.save(os.path.join(OUT, "ring_albedo.png"))
emi.save(os.path.join(OUT, "ring_emission.png"))
print("RING TEXTURES SAVED", OUT)
