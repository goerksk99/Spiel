"""Converts Poly Haven EXR PBR maps (which use EXR compression Godot cannot read)
to 2K PNGs using Blender's EXR loader + numpy. Writes raw data (no color transform).

Run:  blender --background --factory-startup --python Tools/blender/convert_exr_maps.py
"""
import os
import struct
import zlib

import bpy
import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SRC = os.path.join(os.path.expanduser("~"), "Desktop", "Texture", "Textures 2")
DST = os.path.join(ROOT, "Godot", "art", "pbr")

JOBS = [
    ("wooden wall/textures/japanese_wooden_wall_nor_gl_4k.exr", "wood/japanese_wooden_wall_nor_gl_2k.png", "normal"),
    ("wooden wall/textures/japanese_wooden_wall_rough_4k.exr", "wood/japanese_wooden_wall_rough_2k.png", "rough"),
    ("stone tiles/textures/stone_tiles_nor_gl_4k.exr", "stone/stone_tiles_nor_gl_2k.png", "normal"),
]


def save_png(path, rgb8):
    h, w, _ = rgb8.shape
    rows = b"".join(b"\x00" + rgb8[y].tobytes() for y in range(h))

    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    png = (b"\x89PNG\r\n\x1a\n"
           + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
           + chunk(b"IDAT", zlib.compress(rows, 6))
           + chunk(b"IEND", b""))
    with open(path, "wb") as f:
        f.write(png)


def convert(rel_src, rel_dst, kind):
    src = os.path.join(SRC, rel_src)
    dst = os.path.join(DST, rel_dst)
    img = bpy.data.images.load(src)
    w, h = img.size
    ch = img.channels
    arr = np.empty(w * h * ch, dtype=np.float32)
    img.pixels.foreach_get(arr)
    arr = arr.reshape(h, w, ch)
    if ch == 1:
        print("  channels=1 (gray)")
    print(" ", os.path.basename(src), w, "x", h, "ch=", ch, "range", float(arr.min()), "..", float(arr.max()))
    rgb = arr[:, :, :3] if ch >= 3 else np.repeat(arr[:, :, :1], 3, axis=2)
    if kind == "normal" and float(rgb.min()) < -0.05:
        print("  signed normal -> remap to 0..1")
        rgb = rgb * 0.5 + 0.5
    # 2x2 box downsample 4K -> 2K
    hh, ww, _ = rgb.shape
    rgb = rgb.reshape(hh // 2, 2, ww // 2, 2, 3).mean(axis=(1, 3))
    rgb = np.flipud(rgb)  # Blender images are bottom-up
    rgb8 = np.clip(rgb * 255.0 + 0.5, 0, 255).astype(np.uint8)
    save_png(dst, np.ascontiguousarray(rgb8))
    print("  ->", dst, os.path.getsize(dst), "bytes")
    bpy.data.images.remove(img)


for job in JOBS:
    convert(*job)
print("DONE")
