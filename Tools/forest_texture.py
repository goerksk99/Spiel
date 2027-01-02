"""Generates NEON BREAKERS forest arena ground textures (albedo + emission).
Requires Pillow.  Usage:  py -3 Tools/forest_texture.py
"""
import math, os, random
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT = os.path.join(ROOT, "Godot", "art", "arena")
os.makedirs(OUT, exist_ok=True)
S = 1024
WORLD = 60.0            # texture covers 60 m x 60 m
PX = S / WORLD
C = S / 2
random.seed(4242)


def w2p(x, z):
    return C + x * PX, C + z * PX


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


alb = Image.new("RGB", (S, S), (26, 46, 34))
ad = ImageDraw.Draw(alb)
emi = Image.new("RGB", (S, S), (0, 0, 0))
ed = ImageDraw.Draw(emi)

# --- Grasboden mit Farbverlauf (heller in der Mitte, dunkler außen)
pix = alb.load()
for y in range(S):
    for x in range(S):
        dx, dz = (x - C) / PX, (y - C) / PX
        d = math.hypot(dx, dz)
        t = max(0.0, min(1.0, (d - 6.0) / 26.0))
        base = lerp((50, 92, 58), (22, 42, 32), t)
        n = random.randint(-9, 9)
        pix[x, y] = (max(0, min(255, base[0] + n)), max(0, min(255, base[1] + n)), max(0, min(255, base[2] + n)))

# --- Lichtung: unregelmäßige Erd-/Sandfläche im Zentrum (Kampfzone)
for i in range(140):
    ang = random.uniform(0, math.tau)
    rad = random.uniform(0.0, 13.5) ** 1.0
    ex, ez = math.cos(ang) * rad, math.sin(ang) * rad
    px_, py_ = w2p(ex, ez)
    r = random.uniform(1.4, 3.2) * PX
    col = lerp((92, 78, 58), (74, 62, 46), random.random())
    ad.ellipse([px_ - r, py_ - r * 0.8, px_ + r, py_ + r * 0.8], fill=col)
# weiche Kante: ein paar Grasinseln in der Lichtung
for i in range(60):
    ang = random.uniform(0, math.tau)
    rad = random.uniform(4.0, 14.5)
    px_, py_ = w2p(math.cos(ang) * rad, math.sin(ang) * rad)
    r = random.uniform(0.5, 1.2) * PX
    ad.ellipse([px_ - r, py_ - r * 0.7, px_ + r, py_ + r * 0.7], fill=(44, 82, 52))

# --- Steinerner Ring bei 19.5–20.4 m (mossige Grenzsteine mit Fugen)
N_STONES = 40
for i in range(N_STONES):
    a0 = math.tau * i / N_STONES
    a1 = math.tau * (i + 0.86) / N_STONES
    r_in, r_out = 19.5, 20.5
    pts = []
    for k in range(5):
        a = a0 + (a1 - a0) * k / 4
        pts.append(w2p(math.cos(a) * r_out, math.sin(a) * r_out))
    for k in range(5):
        a = a1 - (a1 - a0) * k / 4
        pts.append(w2p(math.cos(a) * r_in, math.sin(a) * r_in))
    tone = random.choice([(104, 100, 94), (92, 88, 84), (110, 106, 96)])
    ad.polygon(pts, fill=tone)
    if random.random() < 0.5:
        moss = [(x + random.randint(-3, 3), y + random.randint(-3, 3)) for x, y in pts]
        ad.polygon(moss, fill=(52, 94, 58))

# --- Abgesetzter Kampfring: Steinband + Holzplanken in der Mitte
ad.ellipse([C - 5.25 * PX, C - 5.25 * PX, C + 5.25 * PX, C + 5.25 * PX], fill=(96, 92, 88))
for i in range(24):
    a0 = math.tau * i / 24.0
    a1 = math.tau * (i + 0.92) / 24.0
    pts = []
    for k in range(4):
        a = a0 + (a1 - a0) * k / 3
        pts.append(w2p(math.cos(a) * 5.15, math.sin(a) * 5.15))
    for k in range(4):
        a = a1 - (a1 - a0) * k / 3
        pts.append(w2p(math.cos(a) * 4.35, math.sin(a) * 4.35))
    ad.polygon(pts, fill=random.choice([(112, 108, 102), (98, 94, 90), (120, 114, 104)]))
# Holzplanken (konzentrische Ringe + radiale Fugen)
wood = [(122, 86, 52), (106, 74, 45), (134, 96, 58), (98, 68, 42)]
radii = [4.35, 3.62, 2.9, 2.18, 1.46, 0.74, 0.0]
for idx in range(len(radii) - 1):
    r_o, r_i = radii[idx], radii[idx + 1]
    base = wood[idx % len(wood)]
    ad.ellipse([C - r_o * PX, C - r_o * PX, C + r_o * PX, C + r_o * PX], fill=base)
    if idx > 0:
        ad.ellipse([C - r_i * PX, C - r_i * PX, C + r_i * PX, C + r_i * PX], outline=(58, 40, 26), width=3)
for i in range(20):
    a = math.tau * i / 20.0 + (0.08 if i % 2 == 0 else 0.0)
    x0, y0 = w2p(math.cos(a) * 0.8, math.sin(a) * 0.8)
    x1, y1 = w2p(math.cos(a) * 4.3, math.sin(a) * 4.3)
    ad.line([(x0, y0), (x1, y1)], fill=(66, 46, 30), width=3)
# Steinband-Akzente + glühende Runen im Ring
ad.ellipse([C - 5.25 * PX, C - 5.25 * PX, C + 5.25 * PX, C + 5.25 * PX], outline=(150, 140, 124), width=5)
ad.ellipse([C - 4.35 * PX, C - 4.35 * PX, C + 4.35 * PX, C + 4.35 * PX], outline=(52, 46, 42), width=6)
ed.ellipse([C - 5.2 * PX, C - 5.2 * PX, C + 5.2 * PX, C + 5.2 * PX], outline=(30, 110, 98), width=3)
for i in range(16):
    a = math.tau * i / 16.0
    x0, y0 = w2p(math.cos(a) * 4.55, math.sin(a) * 4.55)
    x1, y1 = w2p(math.cos(a) * 5.05, math.sin(a) * 5.05)
    ed.line([(x0, y0), (x1, y1)], fill=(120, 220, 200), width=3)
# Zentrales Emblem (dezent)
for i in range(8):
    a = math.tau * i / 8.0
    x0, y0 = w2p(math.cos(a) * 0.7, math.sin(a) * 0.7)
    x1, y1 = w2p(math.cos(a) * 3.4, math.sin(a) * 3.4)
    ad.line([(x0, y0), (x1, y1)], fill=(58, 40, 28), width=4)
    ed.line([(x0, y0), (x1, y1)], fill=(28, 66, 58), width=3)
ad.ellipse([C - 1.5 * PX, C - 1.5 * PX, C + 1.5 * PX, C + 1.5 * PX], outline=(58, 40, 28), width=5)
# Risse im Boden
for i in range(26):
    ang = random.uniform(0, math.tau)
    rad = random.uniform(5.5, 18.5)
    x, y = math.cos(ang) * rad, math.sin(ang) * rad
    segs = random.randint(2, 4)
    for _ in range(segs):
        nx = x + random.uniform(-1.2, 1.2)
        ny = y + random.uniform(-1.2, 1.2)
        ad.line([w2p(x, y), w2p(nx, ny)], fill=(30, 26, 22), width=2)
        x, y = nx, ny
# glühende Adern im Grenzring
for i in range(24):
    a = math.tau * i / 24.0 + 0.1
    x0, y0 = w2p(math.cos(a) * 19.55, math.sin(a) * 19.55)
    x1, y1 = w2p(math.cos(a) * 20.45, math.sin(a) * 20.45)
    ed.line([(x0, y0), (x1, y1)], fill=(34, 120, 104), width=2)

# --- Blumen, Klee, Blattstreu
flower_cols = [(255, 170, 210), (255, 236, 170), (150, 246, 226), (255, 255, 255)]
for i in range(520):
    ang = random.uniform(0, math.tau)
    rad = random.uniform(5.0, 29.0)
    px_, py_ = w2p(math.cos(ang) * rad, math.sin(ang) * rad)
    c = random.choice(flower_cols)
    r = random.uniform(1.2, 2.6)
    ad.ellipse([px_ - r, py_ - r, px_ + r, py_ + r], fill=c)
    if random.random() < 0.35:
        ed.ellipse([px_ - r, py_ - r, px_ + r, py_ + r], fill=tuple(int(v * 0.55) for v in c))

# --- Falllaub-Flecken
for i in range(220):
    x, y = random.randint(0, S - 1), random.randint(0, S - 1)
    d = math.hypot(x - C, y - C) / PX
    if d < 6.5:
        continue
    c = random.choice([(120, 80, 40), (140, 110, 50), (90, 110, 50), (150, 90, 70)])
    r = random.uniform(1.5, 4.0)
    ad.ellipse([x - r, y - r * 0.6, x + r, y + r * 0.6], fill=c)

alb = alb.filter(ImageFilter.GaussianBlur(0.8))
emi = emi.filter(ImageFilter.GaussianBlur(1.0))
alb.save(os.path.join(OUT, "forest_albedo.png"))
emi.save(os.path.join(OUT, "forest_emission.png"))
print("FOREST TEXTURES SAVED", OUT)
