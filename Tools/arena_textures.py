"""Generates NEON BREAKERS colosseum textures (albedo + emission for the arena floor,
soft glow sprite for torches). Requires Pillow.

Usage:  py -3 Tools/arena_textures.py   (with Pillow installed)
"""
import math, os, random
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT = os.path.join(ROOT, "Godot", "art", "arena")
os.makedirs(OUT, exist_ok=True)
S = 2048            # working resolution
R = S // 2          # center
M = R / 20.0        # pixels per meter (arena radius = 20 m)
random.seed(1337)


def p(r_m):
    return r_m * M


def col(rgb, k=1.0):
    return tuple(max(0, min(255, int(c * k))) for c in rgb)


TEAL = (95, 245, 224)
GOLD = (255, 207, 122)
CRIMSON = (255, 107, 157)
VIOLET = (170, 130, 255)
STONE = (46, 42, 64)
STONE_D = (32, 29, 46)
STONE_L = (63, 58, 86)
APRON = (20, 22, 36)

alb = Image.new("RGB", (S, S), (10, 11, 20))
ad = ImageDraw.Draw(alb)
emi = Image.new("RGB", (S, S), (0, 0, 0))
ed = ImageDraw.Draw(emi)

# --- Außenbereich (Apron) mit dunklen Steinplatten
for gx in range(-28, 29, 2):
    x0 = R + gx * M
    ad.line([(x0, 0), (x0, S)], fill=col(APRON, 0.75), width=3)
    ad.line([(0, x0), (S, x0)], fill=col(APRON, 0.75), width=3)
for gx in range(-28, 28, 2):
    for gy in range(-28, 28, 2):
        if (gx + gy) % 4 == 0:
            x0, y0 = R + gx * M, R + gy * M
            ad.rectangle([x0 + 3, y0 + 3, x0 + 2 * M - 3, y0 + 2 * M - 3], fill=(17, 18, 30))

# --- Arena-Kreisscheibe
ad.ellipse([R - p(20.6), R - p(20.6), R + p(20.6), R + p(20.6)], fill=(26, 24, 38))
ad.ellipse([R - p(20.2), R - p(20.2), R + p(20.2), R + p(20.2)], fill=STONE_D)

# Steinbänder mit Sektorfugen
bands = [20.2, 18.2, 15.5, 12.7, 10.0, 7.3, 5.0, 2.4]
segments = 32
for bi in range(len(bands) - 1):
    r_out, r_in = bands[bi], bands[bi + 1]
    for s in range(segments):
        a0 = 360.0 * s / segments + (bi % 2) * (180.0 / segments)
        a1 = a0 + 360.0 / segments
        tone = STONE_L if (s + bi) % 2 == 0 else STONE
        k = 0.86 + 0.22 * ((s * 7 + bi * 13) % 5) / 4.0
        # Bogen-Segment als Polygon (leicht vereinfacht, 12-Schritt-Bögen)
        pts = []
        steps = 8
        for i in range(steps + 1):
            a = math.radians(a0 + (a1 - a0) * i / steps)
            pts.append((R + p(r_out - 0.06) * math.cos(a), R + p(r_out - 0.06) * math.sin(a)))
        for i in range(steps + 1):
            a = math.radians(a1 - (a1 - a0) * i / steps)
            pts.append((R + p(r_in + 0.06) * math.cos(a), R + p(r_in + 0.06) * math.sin(a)))
        ad.polygon(pts, fill=col(tone, k))

# Zentrum etwas heller
ad.ellipse([R - p(5.0), R - p(5.0), R + p(5.0), R + p(5.0)], fill=(56, 50, 76))
ad.ellipse([R - p(4.2), R - p(4.2), R + p(4.2), R + p(4.2)], fill=(40, 34, 58))

# --- Ringe (Albedo + Emission)
for r_m, width_m, rgb in [(19.9, 0.26, GOLD), (18.2, 0.10, (150, 140, 120)), (15.5, 0.20, TEAL),
                          (12.7, 0.08, (120, 110, 130)), (10.0, 0.20, CRIMSON), (7.3, 0.08, (120, 110, 130)),
                          (5.0, 0.18, GOLD), (2.4, 0.07, TEAL)]:
    box = [R - p(r_m + width_m), R - p(r_m + width_m), R + p(r_m + width_m), R + p(r_m + width_m)]
    ad.ellipse(box, outline=col(rgb, 0.8), width=max(2, int(p(width_m))))
    ed.ellipse(box, outline=rgb, width=max(2, int(p(width_m))))

# --- Runenkreis (24 Glyphen bei 17.4 m)
def rune(draw, cx, cy, size, angle, rgb, width=5):
    """Kleine geometrische Rune."""
    pts = [
        [(-0.5, -0.5), (0.0, -0.8), (0.5, -0.5), (0.0, 0.0), (-0.5, 0.5)],
        [(-0.5, -0.6), (0.5, -0.6), (0.0, 0.6), (-0.5, 0.2)],
        [(-0.4, -0.7), (0.0, 0.0), (0.4, -0.7), (0.0, 0.8)],
        [(-0.5, 0.0), (0.0, -0.8), (0.5, 0.0), (0.0, 0.8), (-0.5, 0.0)],
    ][int(abs(angle) * 3) % 4]
    ca, sa = math.cos(angle), math.sin(angle)
    out = []
    for x, y in pts:
        rx = x * ca - y * sa
        ry = x * sa + y * ca
        out.append((cx + rx * size, cy + ry * size))
    draw.line(out, fill=rgb, width=width, joint="curve")


for i in range(24):
    ang = math.tau * i / 24.0 + math.pi / 24.0
    cx = R + p(17.4) * math.cos(ang)
    cy = R + p(17.4) * math.sin(ang)
    rgb = TEAL if i % 2 == 0 else GOLD
    rune(ad, cx, cy, p(0.75), ang, col(rgb, 0.85), max(3, int(p(0.07))))
    rune(ed, cx, cy, p(0.75), ang, rgb, max(3, int(p(0.09))))
    # kleine Punkte außen/innen
    for rr, cc in [(16.6, VIOLET if i % 3 == 0 else CRIMSON), (18.0, TEAL)]:
        x = R + p(rr) * math.cos(ang + 0.13)
        y = R + p(rr) * math.sin(ang + 0.13)
        ad.ellipse([x - p(0.14), y - p(0.14), x + p(0.14), y + p(0.14)], fill=col(cc, 0.85))
        ed.ellipse([x - p(0.13), y - p(0.13), x + p(0.13), y + p(0.13)], fill=cc)

# --- 8 große Markierungen bei 13.8 m
for i in range(8):
    ang = math.tau * i / 8.0 + math.pi / 8.0
    x0 = R + p(13.2) * math.cos(ang)
    y0 = R + p(13.2) * math.sin(ang)
    x1 = R + p(14.6) * math.cos(ang)
    y1 = R + p(14.6) * math.sin(ang)
    rgb = CRIMSON if i % 2 == 0 else TEAL
    ad.line([(x0, y0), (x1, y1)], fill=col(rgb, 0.85), width=int(p(0.16)))
    ed.line([(x0, y0), (x1, y1)], fill=rgb, width=int(p(0.18)))

# --- Zentrales Emblem: 8-zackiger Stern + Schwerter/Slashes
def star(draw, radius_m, points, rgb, width, inner_ratio=0.45, rot=0.0):
    pts = []
    for i in range(points * 2):
        a = math.tau * i / (points * 2) + rot
        r = radius_m if i % 2 == 0 else radius_m * inner_ratio
        pts.append((R + p(r) * math.cos(a), R + p(r) * math.sin(a)))
    pts.append(pts[0])
    draw.line(pts, fill=rgb, width=width, joint="curve")


star(ad, 4.7, 8, col(GOLD, 0.9), int(p(0.16)))
star(ed, 4.7, 8, GOLD, int(p(0.18)))
star(ad, 3.3, 8, col(TEAL, 0.9), int(p(0.12)), 0.5, math.pi / 8)
star(ed, 3.3, 8, TEAL, int(p(0.14)), 0.5, math.pi / 8)
star(ad, 1.9, 4, col(CRIMSON, 0.95), int(p(0.14)), 0.32)
star(ed, 1.9, 4, CRIMSON, int(p(0.16)), 0.32)
# Zentralauge
ad.ellipse([R - p(0.9), R - p(0.9), R + p(0.9), R + p(0.9)], fill=(24, 20, 40), outline=GOLD, width=int(p(0.12)))
ed.ellipse([R - p(0.9), R - p(0.9), R + p(0.9), R + p(0.9)], outline=GOLD, width=int(p(0.14)))
ad.ellipse([R - p(0.4), R - p(0.4), R + p(0.4), R + p(0.4)], fill=col(CRIMSON, 0.9))
ed.ellipse([R - p(0.4), R - p(0.4), R + p(0.4), R + p(0.4)], fill=CRIMSON)
# Vier diagonale Slash-Linien
for i in range(4):
    a = math.pi / 4 + i * math.pi / 2
    x0, y0 = R + p(1.2) * math.cos(a), R + p(1.2) * math.sin(a)
    x1, y1 = R + p(4.9) * math.cos(a), R + p(4.9) * math.sin(a)
    ad.line([(x0, y0), (x1, y1)], fill=col(TEAL, 0.85), width=int(p(0.12)))
    ed.line([(x0, y0), (x1, y1)], fill=TEAL, width=int(p(0.1)))

# --- Albedo-Rauschen & Vignette (nur Albedo)
pix = alb.load()
for y in range(0, S, 2):
    for x in range(0, S, 2):
        d = math.hypot(x - R, y - R) / R
        vig = 0.82 + 0.18 * max(0.0, 1.0 - d * 0.75)
        n = random.randint(-7, 7)
        r, g, b = pix[x, y]
        c = col((r + n, g + n, b + n), vig)
        for yy in range(y, min(y + 2, S)):
            for xx in range(x, min(x + 2, S)):
                if xx < S and yy < S:
                    pix[xx, yy] = c

alb = alb.filter(ImageFilter.GaussianBlur(0.6)).resize((1024, 1024), Image.LANCZOS)
emi = emi.filter(ImageFilter.GaussianBlur(1.2)).resize((1024, 1024), Image.LANCZOS)
alb.save(os.path.join(OUT, "floor_albedo.png"))
emi.save(os.path.join(OUT, "floor_emission.png"))

# --- Weicher Glow-Sprite (für Fackel-Höfe, Mond-Halo)
G = 256
glow = Image.new("RGBA", (G, G), (0, 0, 0, 0))
gp = glow.load()
for y in range(G):
    for x in range(G):
        d = math.hypot(x - G / 2, y - G / 2) / (G / 2)
        a = max(0.0, 1.0 - d) ** 2.2
        gp[x, y] = (255, 255, 255, int(a * 255))
glow.save(os.path.join(OUT, "glow.png"))
print("TEXTURES SAVED", OUT)
