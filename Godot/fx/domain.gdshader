shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

// Bühne der Ultimates: eine Kugel um den Kampf, die die Arena durch die Welt des Kämpfers ersetzt.
// theme: 0 Gewitter (Kai), 1 Eisen-Kathedrale (Mora), 2 Sternenhimmel (Yuna), 3 Bildstörung (Jinx), 4 stille Leere (Ren)
uniform int theme = 0;
uniform vec4 color : source_color = vec4(0.3, 0.95, 0.9, 1.0);
uniform float open : hint_range(0.0, 1.0) = 1.0;
uniform float clock = 0.0;
uniform bool floor_mode = false;       // spiegelnder Boden der Bühne
uniform float burst : hint_range(0.0, 1.0) = 0.0;
varying vec3 dir;
varying vec3 world;

float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { float s = 0.0, a = 0.5; for (int i = 0; i < 4; i++) { s += a * noise(p); p = p * 2.03 + 11.7; a *= 0.5; } return s; }

void vertex() { dir = VERTEX; world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
    vec3 d = normalize(dir);
    if (floor_mode) { d = normalize(world - CAMERA_POSITION_WORLD); d.y = abs(d.y); }
    float az = atan(d.z, d.x), up = d.y;
    // Naht im Rücken der Kugel vermeiden: Rauschen auf der Richtung statt auf dem Winkel
    vec2 sky = d.xz / (abs(up) + 0.55);
    if (noise(sky * 5.0 + 3.0) * 0.8 + clamp(up, 0.0, 1.0) * 0.2 > open * 1.25) { discard; }
    vec3 c = vec3(0.0);
    if (theme == 0) {
        float cloud = fbm(sky * 2.2 + vec2(clock * 0.5, clock * 0.2));
        float vein = abs(fbm(sky * 3.4 + vec2(floor(clock * 9.0) * 1.7, 0.0)) - 0.47);
        float flash = step(0.55, hash(vec2(floor(clock * 9.0), 3.0)));
        c = mix(vec3(0.012, 0.03, 0.06), color.rgb * 0.34, smoothstep(0.35, 0.85, cloud));
        c += color.rgb * smoothstep(0.016, 0.0, vein) * flash * 1.3 + vec3(0.8) * smoothstep(0.005, 0.0, vein) * flash;
        c += color.rgb * 0.10 * flash * cloud;
    } else if (theme == 1) {
        float n = 14.0;
        float cell = fract(az / 6.28318 * n) * 2.0 - 1.0, id = floor(az / 6.28318 * n);
        float h = clamp(up, 0.0, 1.0);
        // Spitzbogen: zwei Kreise, deren Schnitt das Fenster bildet
        vec2 w = vec2(cell, (h - 0.30) * 3.2);
        float arch = w.y < 0.0 ? abs(w.x) - 0.52 : max(length(w - vec2(-0.5, 0.0)), length(w - vec2(0.5, 0.0))) - 1.02;
        float win = smoothstep(0.03, -0.02, arch) * smoothstep(0.05, 0.09, h);
        float lead = step(0.06, abs(fract(w.x * 2.0) - 0.5) * 0.5) * step(0.05, abs(fract(w.y * 2.2) - 0.5) * 0.45);
        float glow = 0.55 + 0.45 * sin(clock * 2.0 + id);
        c = mix(vec3(0.030, 0.008, 0.014), vec3(0.075, 0.022, 0.032), fbm(vec2(az * 5.0, up * 9.0)));
        c += color.rgb * win * lead * (0.35 + 0.5 * glow) * mix(1.2, 0.5, h);
        c += color.rgb * smoothstep(0.07, 0.0, abs(arch)) * 0.35;
        // Ketten zwischen den Fenstern
        float cx = fract(az / 6.28318 * n + 0.5) * 2.0 - 1.0;
        float link = abs(length(vec2(cx * 9.0, (fract(up * 16.0 + clock * 0.5) - 0.5) * 1.5)) - 0.55);
        c += vec3(0.30, 0.20, 0.21) * smoothstep(0.18, 0.05, link);
    } else if (theme == 2) {
        float neb = fbm(sky * 1.8 + vec2(clock * 0.08, 0.0)), neb2 = fbm(sky * 3.1 - vec2(0.0, clock * 0.06));
        c = mix(vec3(0.010, 0.008, 0.045), color.rgb * 0.42, smoothstep(0.35, 0.8, neb));
        c += vec3(0.10, 0.22, 0.60) * smoothstep(0.45, 0.85, neb2) * 0.8;
        for (int k = 0; k < 3; k++) {
            vec2 g = sky * (10.0 + float(k) * 9.0);
            vec2 id = floor(g), f = fract(g) - 0.5;
            float h = hash(id + float(k) * 7.0);
            vec2 o = (vec2(hash(id + 1.3), hash(id + 2.7)) - 0.5) * 0.6;
            float s = step(0.72, h) * smoothstep(0.10, 0.0, length(f - o)) * (0.6 + 0.4 * sin(clock * 5.0 + h * 60.0));
            c += vec3(1.0, 0.95, 1.0) * s * 1.3;
        }
    } else if (theme == 3) {
        float t = floor(clock * 14.0);
        float row = floor(up * 30.0);
        float shift = (hash(vec2(row, t)) - 0.5) * step(0.75, hash(vec2(row * 1.7, t))) * 0.6;
        vec2 g = vec2((az + shift) * 7.0, up * 11.0);
        vec2 id = floor(g);
        float on = step(0.60, hash(id + floor(clock * 3.0)));
        vec3 a = mix(color.rgb, vec3(1.0, 0.10, 0.50), step(0.5, hash(id + 5.0)));
        a = mix(a, vec3(0.05, 0.85, 0.95), step(0.82, hash(id + 9.0)));
        vec2 f = abs(fract(g) - 0.5);
        float box = step(max(f.x, f.y), 0.43);
        c = vec3(0.035, 0.018, 0.05) + a * on * box * (0.16 + 0.34 * hash(id + t));
        c *= 0.72 + 0.28 * step(0.5, fract(up * 130.0));
        c += a * step(0.985, hash(vec2(row, t + 3.0))) * 0.8;
    } else {
        float mist = fbm(sky * 1.4 + vec2(clock * 0.05, 0.0));
        c = mix(vec3(0.30, 0.42, 0.62), vec3(0.030, 0.050, 0.11), smoothstep(-0.05, 0.60, up + (mist - 0.5) * 0.5));
        // ferne Tuschberge
        float ridge = 0.07 + 0.12 * noise(vec2(az * 2.5, 1.0)) * (0.6 + 0.4 * sin(az * 3.0));
        c = mix(c, vec3(0.035, 0.055, 0.11), smoothstep(0.02, 0.0, up - ridge) * smoothstep(-0.25, 0.10, up) * 0.75);
        float moon = length(vec2(az - 0.9, (up - 0.42) * 1.3));
        c = mix(c, vec3(0.92, 0.96, 1.05), smoothstep(0.27, 0.255, moon));
        c += vec3(0.25, 0.38, 0.62) * smoothstep(0.75, 0.2, moon) * 0.55;
    }
    if (floor_mode) {
        float r = length(dir.xz);
        c = c * 0.55 + color.rgb * (smoothstep(0.05, 0.0, abs(r - 4.2)) + smoothstep(0.03, 0.0, abs(r - 4.5))) * 0.5;
        c += color.rgb * 0.10 * smoothstep(5.0, 0.0, r);
    }
    c = mix(c, mix(color.rgb, vec3(1.0), 0.6), burst);
    ALBEDO = c;
}
