"""Packt die CC0-Bodentexturen (ambientCG) für die Arena und erzeugt die Rauschtextur.

Ausgabe Godot/art/map/: <name>_alb.webp (RGB Farbe, A Höhe), <name>_nrm.webp
(RGB Normal GL, A Rauheit), noise.png (RGBA, kachelbares fBm in vier Frequenzen).
Aufruf: python3 Tools/map_textures.py <Ordner mit den Quelltexturen>
"""
import os, sys
import numpy as np
from PIL import Image

SRC = sys.argv[1]
OUT = os.path.join(os.path.dirname(__file__), "..", "Godot", "art", "map")
os.makedirs(OUT, exist_ok=True)
SIZE = 1024


def im(name, mode):
    return Image.open(os.path.join(SRC, name)).convert(mode).resize((SIZE, SIZE), Image.LANCZOS)


def pack(name, rgb, alpha, kind):
    rgb = rgb.copy()
    rgb.putalpha(alpha)
    rgb.save(os.path.join(OUT, f"{name}_{kind}.webp"), quality=93 if kind == "alb" else 96, method=6, exact=True)


def stretch(h):
    a = np.asarray(h).astype(np.float32)
    lo, hi = np.percentile(a, 1), np.percentile(a, 99)
    return Image.fromarray((np.clip((a - lo) / max(hi - lo, 1), 0, 1) * 255).astype(np.uint8))


for name, alb, hgt, nrm, rgh in [
    ("leaves", "leaves_albedo.png", "leaves_depth.png", "leaves_normal.png", "leaves_roughness.png"),
    ("gravel", "sand_albedo.png", "sand_depth.png", "sand_normal.png", "sand_roughness.png"),
]:
    pack(name, im(alb, "RGB"), stretch(im(hgt, "L")), "alb")
    pack(name, im(nrm, "RGB"), im(rgh, "L"), "nrm")
for name, stem in [("moss", "ground037"), ("cliff", "rock023")]:
    a, n = im(stem + "_alb_ht.png", "RGBA"), im(stem + "_nrm_rgh.png", "RGBA")
    pack(name, a.convert("RGB"), stretch(a.getchannel("A")), "alb")
    pack(name, n.convert("RGB"), n.getchannel("A"), "nrm")

# --- kachelbares fBm über gefiltertes Spektrum
rng = np.random.default_rng(42)
N = 512


def fbm(lo, slope, warp=None):
    f = np.fft.fftfreq(N) * N
    r = np.hypot(*np.meshgrid(f, f))
    amp = np.where(r >= lo, 1.0 / np.maximum(r, 1) ** slope, 0)
    x = np.real(np.fft.ifft2(np.fft.fft2(rng.standard_normal((N, N))) * amp))
    rank = np.argsort(np.argsort(x.ravel())).reshape(N, N) / (N * N - 1)   # gleichverteilt
    return rank


layers = [fbm(2, 2.2), fbm(3, 1.9), fbm(5, 1.6), fbm(24, 1.0)]
Image.fromarray((np.stack(layers, -1) * 255).astype(np.uint8), "RGBA").save(os.path.join(OUT, "noise.png"))
