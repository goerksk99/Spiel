#!/usr/bin/env python3
"""Mischt die Spielsounds aus CC0-Paketen (Quellen: Godot/art/audio/README.md).

Aufruf:  build_audio.py <Ordner mit den entpackten Paketen> <Godot/art/audio> [Namensanfang …]
Braucht: pip install numpy soundfile

Ein Sound ist eine Liste von Schichten: (Datei, dB, Tonhöhe, Beginn s, Länge s, Filter).
Filter: ("lp", Hz) Tiefpass, ("hp", Hz) Hochpass oder None.
"""
import os
import sys
import numpy as np
import soundfile as sf

RATE = 44100
SRC, OUT = sys.argv[1], sys.argv[2]
ONLY = tuple(sys.argv[3:]) or ("",)
K = "impact/addons/kenney impact sounds/"
S = "sci-fi-sounds/addons/kenney sci-fi sounds/"
R = "rpg-audio/addons/kenney rpg audio/"
U = "ui/addons/kenney_interface_sounds/"
C = "sfx/"
B, H, G, F = C + "25-CC0-bang-sfx/", C + "75-cc0-breaking-falling-hit-sfx/", C + "80-CC0-RPG-SFX/", C + "50-cc0-sci-fi-sfx/"
W, V = C + "Micro Pack - Organic Wooshes/", C + "kenney_voiceoverfighter/Audio/"


def load(name):
    d, r = sf.read(os.path.join(SRC, name), dtype="float64", always_2d=True)
    d = d.mean(1)
    if r != RATE:
        d = np.interp(np.arange(0, len(d) * RATE / r) * r / RATE, np.arange(len(d)), d)
    loud = np.nonzero(np.abs(d) > np.abs(d).max() * 0.02)[0]      # Stille am Anfang kostet Trefferschärfe
    d = d[max(0, loud[0] - 40):]
    return d / max(np.abs(d).max(), 1e-6)


def filtered(d, kind, hz):
    spec = np.fft.rfft(d)
    f = np.fft.rfftfreq(len(d), 1 / RATE) / hz
    return np.fft.irfft(spec * (1 / np.sqrt(1 + f ** 4) if kind == "lp" else f ** 2 / np.sqrt(1 + f ** 4)), len(d))


def mix(layers):
    parts = []
    for name, db, pitch, start, length, filt in layers:
        d = load(name)
        d = np.interp(np.arange(0, len(d) - 1, pitch), np.arange(len(d)), d)
        if length:
            d = d[:int(length * RATE)]
        fade = min(len(d), int(0.25 * len(d)) + 200)
        d = d.copy()
        d[-fade:] *= np.linspace(1, 0, fade) ** 1.5
        if filt:
            d = filtered(d, *filt)
        parts.append((int(start * RATE), d * 10 ** (db / 20)))
    out = np.zeros(max(a + len(d) for a, d in parts))
    for a, d in parts:
        out[a:a + len(d)] += d
    return out


def save(name, d, peak=0.89, drive=1.6):
    d = np.tanh(d / np.abs(d).max() * drive)      # leichte Sättigung: dichter und lauter ohne Übersteuern
    d = d / np.abs(d).max() * peak
    sf.write(os.path.join(OUT, name + ".ogg"), d.astype("float32"), RATE, format="OGG", subtype="VORBIS")
    print("%-20s %.2f s  rms %.2f" % (name, len(d) / RATE, np.sqrt((d ** 2).mean())))


LP, HP = (lambda hz: ("lp", hz)), (lambda hz: ("hp", hz))
SOUNDS = {
    # ---- Schläge
    "swing_1": [(W + "Swish 1.wav", 0, 1.25, 0, 0.24, HP(250))],
    "swing_2": [(W + "Swish 4.wav", 0, 1.0, 0, 0.22, HP(250))],
    "swing_3": [(W + "Classic Swish 2.wav", 0, 1.2, 0, 0.26, HP(250))],
    "swing_heavy_1": [(W + "Swish 3.wav", 0, 0.85, 0, 0.5, None), (W + "Classic Swish 3.wav", -4, 0.7, 0, 0.5, None)],
    "swing_heavy_2": [(W + "Swish 6.wav", 0, 0.8, 0, 0.5, None), (W + "Classic Swish 1.wav", -4, 0.7, 0, 0.5, None)],
    "ko": [(K + "impact_bell_heavy_002.ogg", -5, 0.6, 0, 1.3, None), (S + "explosion_crunch_001.ogg", 0, 0.9, 0, 1.0, None), (K + "impact_punch_heavy_001.ogg", 2, 0.7, 0, None, None)],
    "block_1": [(K + "impact_plate_heavy_000.ogg", 0, 1.1, 0, 0.4, None), (K + "impact_soft_heavy_000.ogg", -3, 0.9, 0, None, None)],
    "block_2": [(K + "impact_plate_heavy_002.ogg", 0, 1.1, 0, 0.4, None), (K + "impact_soft_heavy_002.ogg", -3, 0.9, 0, None, None)],
    "parry": [(K + "impact_bell_heavy_000.ogg", 0, 1.5, 0, 0.9, None), (S + "impact_metal_003.ogg", -3, 1.4, 0, 0.5, HP(600)), (R + "draw_knife_2.ogg", -6, 1.3, 0.02, None, HP(900))],
    "guard_break": [(H + "bfh1_glass_breaking_03.ogg", 0, 0.85, 0, None, None), (K + "impact_glass_heavy_001.ogg", -2, 0.7, 0, None, None), (B + "bang_03.ogg", -3, 0.9, 0, 0.7, LP(900))],
    # ---- Bewegung
    "dash_1": [(C + "100-cc0-sfx-2/sfx100v2_air_03.ogg", 0, 0.9, 0, None, None), (W + "Classic Swish 1.wav", -2, 0.9, 0, 0.35, None)],
    "dash_2": [(C + "100-cc0-sfx-2/sfx100v2_air_03.ogg", 0, 1.05, 0, None, None), (W + "Classic Swish 3.wav", -2, 1.0, 0, 0.35, None)],
    "vanish": [(F + "teleport_01.ogg", 0, 1.2, 0, None, HP(300)), (W + "Swish 5.wav", -2, 1.2, 0.03, None, None)],
    "land": [(K + "impact_wood_heavy_001.ogg", 0, 0.75, 0, 0.5, None), (K + "impact_soft_heavy_003.ogg", 0, 0.6, 0, None, LP(700))],
    "crash": [(H + "bfh1_rock_breaking_01.ogg", 0, 0.9, 0, 1.1, None), (S + "explosion_crunch_000.ogg", 0, 0.8, 0, None, None), (K + "impact_wood_heavy_003.ogg", -2, 0.7, 0, None, None)],
    "break": [(H + "bfh1_wood_breaking_03.ogg", 0, 0.9, 0, None, None), (K + "impact_plank_medium_001.ogg", -2, 0.8, 0, None, None), (H + "bfh1_wood_falling_01.ogg", -8, 1.0, 0.12, 0.6, None)],
    "pickup": [(U + "confirmation_001.wav", 0, 1.0, 0, None, None), (R + "metal_latch.ogg", -4, 1.1, 0, None, None)],
    "charge": [(S + "force_field_002.ogg", 0, 0.8, 0, None, None), (F + "rocket_01.ogg", -7, 0.8, 0, 1.2, LP(700))],
    "overdrive": [(S + "low_frequency_explosion_000.ogg", 0, 0.9, 0.05, 1.8, None), (G + "spell_fire_03.ogg", -3, 0.8, 0, 1.5, None), (S + "force_field_004.ogg", -5, 0.7, 0, None, None)],
    "ultimate": [(S + "low_frequency_explosion_000.ogg", 2, 0.75, 0, 2.2, None), (B + "cannon_02.ogg", 0, 0.8, 0, 1.6, None), (S + "explosion_crunch_004.ogg", -1, 0.75, 0, 1.8, None), (H + "bfh1_rock_falling_05.ogg", -9, 0.9, 0.4, 1.2, None)],
    "storm": [(F + "misc_03.ogg", 0, 0.7, 0, 1.4, None), (S + "low_frequency_explosion_001.ogg", -2, 0.7, 0, None, None)],
    "win": [(C + "100-CC0-SFX/gong_01.ogg", 0, 0.85, 0, None, None), (K + "impact_bell_heavy_001.ogg", -6, 0.75, 0.05, 1.5, None)],
    # ---- Handschriften der Figuren
    "kai_1": [(B + "shot_01.ogg", -4, 1.5, 0, 0.2, HP(500)), (S + "laser_small_004.ogg", 0, 0.7, 0, 0.3, HP(300))],
    "kai_2": [(B + "shot_02.ogg", -4, 1.5, 0, 0.2, HP(500)), (S + "laser_small_002.ogg", 0, 0.7, 0, 0.3, HP(300))],
    "kai_thunder": [(C + "100-cc0-sfx-2/sfx100v2_thunder_01.ogg", 2, 1.1, 0, 2.0, None), (B + "bang_06.ogg", 0, 1.0, 0, 1.0, None), (S + "laser_large_002.ogg", -6, 0.6, 0, None, None)],
    "mora_1": [(G + "chain_01.ogg", 0, 0.9, 0, None, None), (K + "impact_metal_heavy_001.ogg", -5, 0.8, 0.05, 0.4, None)],
    "mora_2": [(G + "chain_02.ogg", 0, 0.85, 0, None, None), (K + "impact_metal_heavy_003.ogg", -5, 0.8, 0.05, 0.4, None)],
    "mora_chains": [(G + "chain_03.ogg", 0, 0.85, 0, None, None), (G + "chain_01.ogg", -3, 0.75, 0.16, None, None), (K + "impact_metal_heavy_000.ogg", -3, 0.6, 0.3, 0.8, None)],
    "mora_anchor": [(K + "impact_bell_heavy_003.ogg", -2, 0.45, 0, 1.8, None), (S + "explosion_crunch_003.ogg", 0, 0.75, 0, 1.4, None), (G + "chain_03.ogg", -6, 0.8, 0.1, None, None)],
    "yuna_1": [(K + "impact_glass_light_000.ogg", 0, 1.3, 0, 0.5, HP(700)), (U + "glass_002.wav", -4, 1.5, 0.03, None, None)],
    "yuna_2": [(K + "impact_glass_light_002.ogg", 0, 1.45, 0, 0.5, HP(700)), (U + "glass_004.wav", -4, 1.5, 0.03, None, None)],
    "yuna_comet": [(C + "25-CC0-bang-sfx/fw_02.ogg", -3, 1.2, 0, 0.9, HP(300)), (W + "Swish 3.wav", 0, 0.9, 0, None, None), (U + "glass_005.wav", -4, 1.2, 0.08, None, None)],
    "yuna_stars": [(G + "spell_01.ogg", 0, 1.1, 0, None, None), (U + "glass_001.wav", -3, 1.2, 0.05, None, None), (U + "glass_003.wav", -3, 1.5, 0.15, None, None), (U + "glass_006.wav", -4, 1.8, 0.25, None, None)],
    "jinx_1": [(U + "glitch_001.wav", 0, 0.9, 0, None, None), (F + "weird_05.ogg", -4, 1.2, 0, 0.3, None)],
    "jinx_2": [(U + "glitch_003.wav", 0, 0.9, 0, None, None), (F + "terminal_04.ogg", -4, 1.0, 0, None, None)],
    "jinx_glitch": [(F + "weird_01.ogg", 0, 1.0, 0, None, None), (U + "glitch_004.wav", 0, 0.7, 0.06, None, None), (U + "glitch_002.wav", -2, 0.8, 0.2, None, None)],
    "jinx_collapse": [(F + "weird_03.ogg", -2, 0.8, 0, None, None), (H + "bfh1_glass_breaking_06.ogg", 0, 0.9, 0.12, None, None), (F + "retro_explosion.ogg", -3, 0.8, 0.12, None, None)],
    "ren_1": [(R + "knife_slice.ogg", 0, 1.3, 0, 0.35, HP(400)), (W + "Slash.wav", -3, 1.1, 0, None, None)],
    "ren_2": [(R + "knife_slice_2.ogg", 0, 1.3, 0, 0.35, HP(400)), (W + "Slash.wav", -3, 1.3, 0, None, None)],
    "ren_ring": [(C + "100-CC0-SFX/gong_02.ogg", 0, 1.3, 0, None, None), (W + "Gentle Swish.wav", -6, 0.8, 0, None, None)],
    "ren_cut": [(R + "draw_knife_3.ogg", 0, 1.1, 0, None, HP(500)), (R + "knife_slice.ogg", 0, 0.9, 0.08, None, None), (K + "impact_bell_heavy_004.ogg", -9, 1.8, 0.1, 0.9, None)],
    # ---- Menü
    "ui_move": [(U + "tick_002.wav", 0, 1.0, 0, None, None)],
    "ui_ok": [(U + "select_003.wav", 0, 0.9, 0, None, None), (U + "click_003.wav", -4, 0.8, 0, None, None)],
    "ui_back": [(U + "back_002.wav", 0, 1.0, 0, None, None)],
    # ---- Ansager
    "say_ready": [(V + "ready.ogg", 0, 1.0, 0, None, None)],
    "say_fight": [(V + "fight.ogg", 0, 1.0, 0, None, None)],
    "say_final": [(V + "final_round.ogg", 0, 1.0, 0, None, None)],
    "say_win": [(V + "you_win.ogg", 0, 1.0, 0, None, None)],
    "say_lose": [(V + "game_over.ogg", 0, 1.0, 0, None, None)],
}
for i in range(4):
    SOUNDS["hit_%d" % (i + 1)] = [(K + "impact_punch_medium_00%d.ogg" % i, 0, 0.95, 0, None, None), (C + "75-cc0-breaking-falling-hit-sfx/bfh1_hit_0%d.ogg" % (i + 1), -4, 1.1, 0, 0.25, None), (W + "Slash.wav", -10, 1.4, 0, 0.1, None)]
    SOUNDS["step_wood_%d" % (i + 1)] = [(K + "footstep_wood_00%d.ogg" % i, 0, 0.95, 0, 0.25, None)]
    SOUNDS["step_stone_%d" % (i + 1)] = [(K + "footstep_concrete_00%d.ogg" % i, 0, 0.95, 0, 0.25, None)]
    SOUNDS["step_grass_%d" % (i + 1)] = [(K + "footstep_grass_00%d.ogg" % i, 0, 0.95, 0, 0.3, None)]
    SOUNDS["step_dirt_%d" % (i + 1)] = [(K + "footstep_snow_00%d.ogg" % i, 0, 0.9, 0, 0.3, LP(2600)), (K + "footstep_concrete_00%d.ogg" % i, -9, 0.8, 0, 0.2, LP(1500))]
for i in range(3):
    SOUNDS["step_wet_%d" % (i + 1)] = [(C + "100-cc0-sfx-2/sfx100v2_footstep_wet_0%d.ogg" % (i + 1), 0, 1.0, 0, 0.35, None)]
    SOUNDS["hit_heavy_%d" % (i + 1)] = [(K + "impact_punch_heavy_00%d.ogg" % i, 1, 0.8, 0, None, None), (B + "bang_0%d.ogg" % (i + 1), -3, 0.85, 0, 0.7, LP(1400)), (S + "explosion_crunch_000.ogg", -8, 1.2 - 0.1 * i, 0.01, 0.5, None)]


def music():
    def track(name):
        d, r = sf.read(os.path.join(SRC, "mus", name), dtype="float32", always_2d=True)
        assert r == RATE
        return d

    def write(name, d, loud):
        d = d * loud / np.sqrt((d ** 2).mean())
        over = np.abs(d).max()
        if over > 0.97:
            d = np.tanh(d / over * 1.25) / np.tanh(1.25) * 0.97
        with sf.SoundFile(os.path.join(OUT, name + ".ogg"), "w", RATE, 2, format="OGG", subtype="VORBIS") as f:
            for i in range(0, len(d), 65536):
                f.write(d[i:i + 65536])
        print("%-20s %.2f s, Schleife ab %.4f s" % (name, len(d) / RATE, 0))

    for key, n in (("battle", 8), ("finale", 9)):
        start, loop = track("n%d_open.wav" % n), track("n%d_loop.wav" % n)
        write("music_" + key, np.concatenate([start, loop]), 0.16)
        print("   loop_offset", len(start) / RATE)
    moon = track("moon.mp3")
    live = np.nonzero(np.abs(moon).max(1) > 0.004)[0]
    write("music_menu", moon[live[0]:live[-1]], 0.13)


# Umgebung: nahtlose Schleifen. Wind, Wasserfall und Vögel sind hier berechnet, nur der
# Teich stammt aus einem Paket.
def ambience():
    rng = np.random.default_rng(7)

    def noise(seconds, shape):      # im Frequenzbereich geformt, dadurch ohne Naht
        n = int(seconds * RATE)
        f = np.fft.rfftfreq(n, 1 / RATE)
        d = np.fft.irfft(np.exp(2j * np.pi * rng.random(len(f))) * shape(np.maximum(f, 1.0)), n)
        return d / np.sqrt((d ** 2).mean())

    def write(name, d, loud):
        d = d * loud / np.sqrt((d ** 2).mean())
        sf.write(os.path.join(OUT, name + ".ogg"), np.clip(d, -0.97, 0.97).astype("float32"), RATE, format="OGG", subtype="VORBIS")
        print("%-20s %.2f s  peak %.2f" % (name, len(d) / RATE, np.abs(d).max()))

    span = 32.0
    t = np.arange(int(span * RATE)) / RATE
    gust = 0.55 + 0.25 * np.sin(2 * np.pi * 2 * t / span) + 0.20 * np.sin(2 * np.pi * 5 * t / span + 1.3)
    deep = noise(span, lambda f: 1 / (1 + (f / 260) ** 2) * f / (f + 60))
    leaves = noise(span, lambda f: (f / 2200) ** 2 / (1 + (f / 2200) ** 2) / (1 + (f / 5200) ** 4))
    air = deep * gust + leaves * 0.16 * gust ** 2
    for at, base, step, count in ((3.1, 3300, -260, 4), (9.4, 4100, 180, 3), (10.3, 4100, 180, 3), (17.2, 2900, 0, 6), (24.6, 3600, -320, 5), (28.3, 3300, -260, 3)):
        for i in range(count):
            n = int(0.085 * RATE)
            u = np.arange(n) / n
            freq = (base + step * i) * (1 + 0.10 * np.sin(np.pi * u))
            tone = np.sin(2 * np.pi * np.cumsum(freq) / RATE) * np.sin(np.pi * u) ** 2
            for delay, level in ((0.0, 0.34), (0.09, 0.10), (0.21, 0.05)):      # weit weg, mit Nachhall
                a = int((at + i * 0.15 + delay) * RATE)
                air[a:a + n] += tone * level
    write("amb_air", air, 0.10)
    write("amb_falls", noise(9.0, lambda f: 1 / (1 + (f / 900) ** 1.3) * f / (f + 90)), 0.14)
    d, r = sf.read(os.path.join(SRC, C + "100-cc0-sfx-2/sfx100v2_loop_water_02.ogg"), always_2d=True)
    d = d.mean(1)
    d = np.interp(np.arange(0, len(d) * RATE / r) * r / RATE, np.arange(len(d)), d)
    k = RATE // 2
    fade = np.linspace(0, 1, k)
    write("amb_pond", np.concatenate([d[-k:] * np.sqrt(1 - fade) + d[:k] * np.sqrt(fade), d[k:-k]]), 0.12)


os.makedirs(OUT, exist_ok=True)
for key in sorted(k for k in SOUNDS if k.startswith(ONLY)):
    save(key, mix(SOUNDS[key]), 0.89, 1.2 if key.startswith(("say", "ui", "step")) else 1.7)
if "amb".startswith(ONLY):
    ambience()
if "music".startswith(ONLY):
    music()
