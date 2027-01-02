# PBR-Texturen & HDRI (Poly Haven, CC0)

Quelle: lokaler Ordner `Textures 2` (Poly Haven, CC0 – https://polyhaven.com/license).
Alle Quellen waren 4K; für das Spiel wurden sie auf 2K verkleinert und als
Godot-freundliche Formate abgelegt (`Tools/convert_pbr.gd`, `Tools/blender/convert_exr_maps.py`).

## wood/ – `japanese_wooden_wall` (Poly Haven)
| Datei | Verwendung |
| --- | --- |
| `japanese_wooden_wall_diff_2k.jpg` | Albedo (aus `japanese_wooden_wall_diff_4k.jpg`) |
| `japanese_wooden_wall_nor_gl_2k.png` | Normal Map OpenGL (aus `japanese_wooden_wall_nor_gl_4k.exr`) |
| `japanese_wooden_wall_rough_2k.png` | Roughness (aus `japanese_wooden_wall_rough_4k.exr`) |
| – | `japanese_wooden_wall_disp_4k.png` (Displacement) wird nicht benötigt |

Eingesetzt für: Kampfring-Holz (in `ring_pbr_*.png` eingerechnet), Zaunpfosten (Triplanar).

## stone/ – `stone_tiles` (Poly Haven)
| Datei | Verwendung |
| --- | --- |
| `stone_tiles_diff_2k.jpg` | Albedo (aus `stone_tiles_diff_4k.jpg`) |
| `stone_tiles_nor_gl_2k.png` | Normal Map OpenGL (aus `stone_tiles_nor_gl_4k.exr`) |
| `stone_tiles_rough_2k.png` | Roughness (aus `stone_tiles_rough_4k.exr`) |
| – | `stone_tiles_disp_4k.png` (Displacement) wird nicht benötigt |

Eingesetzt für: Steinband des Rings (in `ring_pbr_*.png`), Steinkante, Steinstufen,
Grenzsteine und den neuen Steinweg zum Torii (Triplanar).

## hdri/ – `belfast_sunset` (Poly Haven)
| Datei | Verwendung |
| --- | --- |
| `belfast_sunset_2k.exr` | 2K-Panorama (aus `belfast_sunset_4k.exr`), `PanoramaSkyMaterial` in `fx.gd` |

Der Himmel wird über `Environment.sky_rotation` so gedreht, dass die untergehende
Sonne hinter Torii/Tempel im Norden steht; das `DirectionalLight3D` („SunsetKey")
zeigt auf dieselbe Sonnenrichtung (`Fx.hdri_sun_direction()`).

## Zusammengesetzter Ring
`Godot/art/arena/ring_pbr_albedo.png`, `ring_pbr_normal.png`, `ring_pbr_rough.png`
werden von `Tools/ring_pbr.py` aus den Holz- und Stein-Sets erzeugt (Holzplanken im
Quadrat ±5 m, Steinband im Kreis bis r = 6,3 m, Medaillon, Fugen, Moos).
Die Runen-/Glüh-Ebene bleibt `ring_emission.png` (aus `Tools/ring_texture.py`).

## Nicht verwendet
`*_disp_4k.png` (Displacement), `*.blend`-Dateien sowie `Textures/` (Baum-/Busch-Rohdaten
aus dem Quellpaket) – im Godot-Spiel nicht enthalten.
