"""Composes the PBR fight-ring textures (albedo RGBA, normal GL, roughness)
from the Poly Haven wood + stone PBR sets in Godot/art/pbr/.

Output (2048x2048, covers 12.6 m x 12.6 m, radius 6.3 m):
  Godot/art/arena/ring_pbr_albedo.png
  Godot/art/arena/ring_pbr_normal.png
  Godot/art/arena/ring_pbr_rough.png
The emission layer stays Godot/art/arena/ring_emission.png (Tools/ring_texture.py).

Usage: py -3 Tools/ring_pbr.py   (needs Pillow + numpy)
"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
PBR = os.path.join(ROOT, "Godot", "art", "pbr")
OUT = os.path.join(ROOT, "Godot", "art", "arena")
S = 2048
WORLD = 12.6
PX = S / WORLD
C = S / 2.0
WOOD_TILE_M = 3.2
STONE_TILE_M = 3.6
random.seed(7331)


def P(r, a):
    return (C + r * PX * math.cos(a), C + r * PX * math.sin(a))


def circle(r):
    return [C - r * PX, C - r * PX, C + r * PX, C + r * PX]


def tile_layer(path, tile_m, mode="RGB"):
    tile_px = int(round(tile_m * PX))
    im = Image.open(path).convert(mode).resize((tile_px, tile_px), Image.LANCZOS)
    arr = np.asarray(im).astype(np.float32)
    if arr.ndim == 2:
        arr = arr[:, :, None]
    xs = (np.arange(S) - C) / PX
    idx = ((xs % tile_m) / tile_m * tile_px).astype(np.int32) % tile_px
    tiled = arr[idx][:, idx]
    if tiled.ndim == 2:
        tiled = tiled[:, :, None]
    return tiled


# ---------------------------------------------------------------- Basistexturen kacheln
wood_alb = tile_layer(os.path.join(PBR, "wood", "japanese_wooden_wall_diff_2k.jpg"), WOOD_TILE_M)
stone_alb = tile_layer(os.path.join(PBR, "stone", "stone_tiles_diff_2k.jpg"), STONE_TILE_M)
wood_nor = tile_layer(os.path.join(PBR, "wood", "japanese_wooden_wall_nor_gl_2k.png"), WOOD_TILE_M)
stone_nor = tile_layer(os.path.join(PBR, "stone", "stone_tiles_nor_gl_2k.png"), STONE_TILE_M)
wood_rgh = tile_layer(os.path.join(PBR, "wood", "japanese_wooden_wall_rough_2k.png"), WOOD_TILE_M, "L")
stone_rgh = tile_layer(os.path.join(PBR, "stone", "stone_tiles_rough_2k.png"), STONE_TILE_M, "L")

# Dunkles Poly-Haven-Holz (Mittelwert ~22/255) auf warmen Braunton anheben
wood_alb = np.clip(wood_alb * np.array([3.9, 2.95, 2.05], dtype=np.float32), 0, 255)
# Stein leicht wärmer/heller für die Abendstimmung
stone_alb = np.clip(stone_alb * np.array([1.08, 1.03, 1.02], dtype=np.float32), 0, 255)
# Holz-Roughness bleibt matt (0.75-1.0), Stein wie geliefert
wood_rgh = np.clip(wood_rgh, 0, 255)

# ---------------------------------------------------------------- Masken (Weltmeter)
xs = (np.arange(S) - C) / PX
zz, xx = np.meshgrid(xs, xs, indexing="ij")  # yy = z, xx = x
rr = np.sqrt(xx * xx + zz * zz)
wood_mask = ((np.abs(xx) <= 5.0) & (np.abs(zz) <= 5.0) & (rr <= 6.3))[:, :, None]

alb = np.where(wood_mask, wood_alb, stone_alb)
nor = np.where(wood_mask, wood_nor, stone_nor)
rgh = np.where(wood_mask, wood_rgh, stone_rgh)

alb_img = Image.fromarray(np.clip(alb, 0, 255).astype(np.uint8), "RGB")
# Stein/Holz außerhalb des Kreises neutralisieren
alb_img = Image.composite(alb_img, Image.new("RGB", (S, S), (26, 24, 22)), Image.fromarray((rr <= 6.32).astype(np.uint8) * 255, "L"))

# ---------------------------------------------------------------- Overlay: Fugen, Ringe, Medaillon, Moos
overlay = Image.new("RGBA", (S, S), (0, 0, 0, 0))
od = ImageDraw.Draw(overlay)

# --- Holz: Plankenkanten (entsprechen den 0.8-m-Spalten der Kachel) + Querfugen
for k in range(-6, 7):
    x = k * 0.8
    if abs(x) <= 5.0:
        od.line([(C + x * PX, 0), (C + x * PX, S)], fill=(24, 15, 10, 175), width=5)
        od.line([(C + x * PX + 3, 0), (C + x * PX + 3, S)], fill=(150, 104, 66, 38), width=1)
for k in range(-6, 6):
    x0 = k * 0.8 + 0.02
    x1 = x0 + 0.78
    y_m = -5.0 + random.uniform(0.2, 1.4)
    while y_m < 5.0:
        y = C + y_m * PX
        od.line([(C + x0 * PX + 4, y), (C + x1 * PX - 4, y)], fill=(22, 14, 9, 130), width=3)
        od.line([(C + x0 * PX + 4, y + 3), (C + x1 * PX - 4, y + 3)], fill=(160, 112, 72, 26), width=1)
        y_m += 1.95 + random.uniform(-0.25, 0.25)

# --- Steinerne Rand-Fugen (30 Segmente)
N = 30
for i in range(N):
    a = math.tau * i / N + 0.012
    od.line([P(4.80, a), P(6.28, a)], fill=(20, 20, 28, 205), width=6)
    od.line([P(4.82, a + 0.012), P(6.26, a + 0.012)], fill=(196, 190, 186, 24), width=2)
# Risse im Stein
for i in range(46):
    a = random.uniform(0, math.tau)
    r = random.uniform(5.0, 6.15)
    x0, y0 = P(r, a)
    dx, dy = random.uniform(-26, 26), random.uniform(-26, 26)
    od.line([(x0, y0), (x0 + dx * 0.5 + random.uniform(-4, 4), y0 + dy * 0.5), (x0 + dx, y0 + dy)], fill=(22, 20, 28, 150), width=2)
# Moos im Steinband
for i in range(34):
    a = random.uniform(0, math.tau)
    r = random.uniform(5.45, 6.2)
    x, y = P(r, a)
    rad = random.uniform(8, 22)
    od.ellipse([x - rad, y - rad * 0.55, x + rad, y + rad * 0.55], fill=(58, 104, 60, 150))
    od.ellipse([x - rad * 0.5, y - rad * 0.35, x + rad * 0.4, y + rad * 0.3], fill=(86, 138, 78, 110))

# --- Ring-Ränder
od.ellipse(circle(4.82), outline=(18, 11, 7, 235), width=14)
od.ellipse(circle(4.56), outline=(176, 124, 78, 70), width=3)
od.ellipse(circle(6.24), outline=(16, 14, 20, 200), width=10)

# --- Zentrales Medaillon (Holz, dunkel gebeizt, mit Sonnenstern)
od.ellipse(circle(1.74), fill=(42, 26, 16, 240))
od.ellipse(circle(1.68), fill=(104, 70, 42, 235))
od.ellipse(circle(1.60), fill=(50, 32, 21, 240))
for i in range(8):
    a = math.tau * i / 8.0
    a2 = a + math.tau / 16.0
    od.polygon([P(0.0, 0), P(1.36, a), P(0.52, a2)], fill=(172, 122, 72, 240))
od.ellipse(circle(0.64), fill=(36, 22, 15, 245))
od.ellipse(circle(0.64), outline=(150, 104, 60, 140), width=3)

# ---------------------------------------------------------------- Zusammenbau
alb_rgba = Image.alpha_composite(alb_img.convert("RGBA"), overlay).convert("RGB")

# Weiche Alpha-Maske (Kreisradius 6.3 m)
mask = Image.new("L", (S, S), 0)
md = ImageDraw.Draw(mask)
md.ellipse([C - 6.3 * PX + 3, C - 6.3 * PX + 3, C + 6.3 * PX - 3, C + 6.3 * PX - 3], fill=255)
mask = mask.filter(ImageFilter.GaussianBlur(1.6))
alb_rgba = alb_rgba.filter(ImageFilter.GaussianBlur(0.4))
alb_out = Image.merge("RGBA", (*alb_rgba.split(), mask))
alb_out.save(os.path.join(OUT, "ring_pbr_albedo.png"))
print("saved ring_pbr_albedo.png")

# Normal Map (GL, bereits 0..1): außerhalb des Kreises flach
flat = np.array([128, 128, 255], dtype=np.float32)
nor_out = np.where((rr <= 6.32)[:, :, None], nor, flat).astype(np.uint8)
Image.fromarray(nor_out, "RGB").save(os.path.join(OUT, "ring_pbr_normal.png"))
print("saved ring_pbr_normal.png")

# Roughness (Graustufen)
rgh_out = np.clip(rgh[:, :, 0], 0, 255).astype(np.uint8)
Image.fromarray(rgh_out, "L").save(os.path.join(OUT, "ring_pbr_rough.png"))
print("saved ring_pbr_rough.png")
