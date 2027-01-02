shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

// Zeichen der Kämpfer auf einem Quad. shape: 0 Stern, 1 Pinselkreis, 2 Störungs-Tafel,
// 3 Zahnkranz/Kettenrad, 4 Sternbild-Kreis, 5 Blitzring
uniform int shape = 0;
uniform bool billboard = true;
uniform vec4 color : source_color = vec4(1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform float strength = 1.0;                       // im laufenden Kampf gedämpft, damit die Figuren lesbar bleiben
uniform float turn = 0.0;
uniform float seed = 0.0;

float hash(float n) { return fract(sin(n * 78.233 + seed) * 43758.5453); }
float seg(vec2 p, vec2 a, vec2 b) { vec2 d = b - a; return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0)); }

void vertex() {
    if (billboard) {
        float c = cos(turn), s = sin(turn);
        mat4 bb = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
        mat4 rot = mat4(vec4(c, s, 0, 0), vec4(-s, c, 0, 0), vec4(0, 0, 1, 0), vec4(0, 0, 0, 1));
        mat4 sc = mat4(vec4(length(MODEL_MATRIX[0].xyz), 0, 0, 0), vec4(0, length(MODEL_MATRIX[1].xyz), 0, 0), vec4(0, 0, 1, 0), vec4(0, 0, 0, 1));
        MODELVIEW_MATRIX = VIEW_MATRIX * bb * rot * sc;
    }
}

void fragment() {
    vec2 p = UV * 2.0 - 1.0;
    p.y = -p.y;
    float r = length(p), a = atan(p.y, p.x);
    vec3 col = color.rgb;
    float v = 0.0, white = 0.0;
    if (shape == 0) {
        vec2 q = abs(p);
        float star = clamp(1.0 - (sqrt(q.x) + sqrt(q.y)), 0.0, 1.0);
        v = smoothstep(0.0, 0.35, star) + smoothstep(0.5, 0.0, r) * 0.35;
        white = smoothstep(0.2, 0.55, star);
    } else if (shape == 1) {
        float u = fract(a / 6.28318 + 0.27);
        float rough = hash(floor(r * 46.0)) * 0.5 + 0.5;
        float w = mix(0.15, 0.035, u);
        float ring = smoothstep(w, w * 0.45, abs(r - 0.78 + 0.03 * sin(u * 9.0)));
        v = ring * step(u, progress * 1.15) * mix(1.0, rough, smoothstep(0.3, 1.0, u));
        white = ring * 0.6;
    } else if (shape == 2) {
        float row = floor(p.y * 9.0), t = floor(TIME * 22.0);
        vec2 q = p;
        q.x += (hash(row + t) - 0.5) * 0.35 * step(0.62, hash(row * 3.1 + t));
        float inside = step(abs(q.x), 0.92) * step(abs(q.y), 0.92);
        float frame = inside * (1.0 - step(abs(q.x), 0.82) * step(abs(q.y), 0.82));
        // Pfeil in die falsche Richtung
        float bar = step(abs(q.y), 0.13) * step(abs(q.x + 0.12), 0.5);
        float tip = step(abs(q.y), (q.x + 0.62) * 0.9) * step(-0.62, q.x) * step(q.x, -0.15);
        float mark = max(bar * step(-0.3, q.x), tip) * inside;
        float scan = 0.65 + 0.35 * step(0.5, fract(UV.y * 26.0));
        v = max(frame, mark) + inside * 0.12 * scan;
        col = mix(col, vec3(1.0, 0.15, 0.55), step(0.7, hash(row + t * 1.7)));
        white = mark * 0.25;
    } else if (shape == 3) {
        float teeth = step(0.0, sin(a * 12.0 + turn * 8.0)) * 0.07;
        v = smoothstep(0.03, 0.0, abs(r - 0.82 - teeth)) + smoothstep(0.05, 0.0, abs(r - 0.66)) + smoothstep(0.02, 0.0, abs(r - 0.34));
        float spoke = abs(sin(a * 4.0)) * r;
        v += smoothstep(0.03, 0.0, spoke) * step(0.34, r) * step(r, 0.66);
        v *= step(r, 0.97);
        white = 0.25;
    } else if (shape == 4) {
        v = smoothstep(0.012, 0.0, abs(r - 0.94)) + smoothstep(0.008, 0.0, abs(r - 0.86));
        for (int i = 0; i < 6; i++) {
            float b0 = float(i) * 1.0472 + 0.3, b1 = float((i * 5 + 2)) * 1.0472 + 0.3;
            vec2 s0 = vec2(cos(b0), sin(b0)) * (0.45 + 0.35 * hash(float(i))), s1 = vec2(cos(b1), sin(b1)) * (0.45 + 0.35 * hash(float((i * 5 + 2) % 6)));
            v += smoothstep(0.010, 0.0, seg(p, s0, s1)) * 0.7 * step(float(i) / 6.0, progress);
            v += smoothstep(0.06, 0.0, length(p - s0)) * 1.5;
        }
        white = 0.35;
    } else {
        float jag = (hash(floor(a * 7.0) + floor(TIME * 24.0)) - 0.5) * 0.13;
        v = smoothstep(0.05, 0.0, abs(r - 0.80 + jag)) + smoothstep(0.02, 0.0, abs(r - 0.60 - jag)) * 0.7;
        white = v * 0.5;
    }
    ALBEDO = mix(col * 1.35, vec3(1.9), clamp(white, 0.0, 1.0));
    ALPHA = clamp(v * fade * strength, 0.0, 1.0);
}
