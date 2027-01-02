shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled;

// Trefferstern: gezackte Strahlen, heller Kern und dünner Druckring (Billboard).
uniform vec4 tint : source_color = vec4(1.0, 0.75, 0.3, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float seed = 0.0;
uniform float rays = 13.0;

float hash(float n) { return fract(sin(n * 91.345 + seed * 17.1) * 47453.55); }

void vertex() {
    float sc = length(MODEL_MATRIX[0].xyz);
    MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * sc, INV_VIEW_MATRIX[1] * sc, INV_VIEW_MATRIX[2] * sc, MODEL_MATRIX[3]);
}

void fragment() {
    vec2 p = UV * 2.0 - 1.0;
    float r = length(p);
    float a = atan(p.y, p.x) / 6.28318 + 0.5;
    float cell = a * rays;
    float id = floor(cell);
    float f = abs(fract(cell) - 0.5) * 2.0;
    float len = mix(0.42, 1.0, hash(id)) * mix(0.55, 1.0, smoothstep(0.0, 0.3, progress));
    // Strahl: am Kern breit, nach außen spitz
    float taper = clamp(1.0 - r / len, 0.0, 1.0);
    float ray = smoothstep(0.0, 0.10, taper * mix(0.55, 1.0, hash(id + 31.0)) - f * mix(0.20, 1.0, clamp(r * 1.3, 0.0, 1.0)));
    ray *= smoothstep(progress * 1.1 - 0.15, progress * 1.1 + 0.05, r);   // brennt von innen aus
    float core = smoothstep(0.24, 0.06, r) * (1.0 - smoothstep(0.15, 0.55, progress));
    float rr = mix(0.18, 0.96, sqrt(progress));
    float ring = smoothstep(0.045, 0.0, abs(r - rr)) * (1.0 - progress) * 0.85;
    float fade = 1.0 - smoothstep(0.55, 1.0, progress);
    float m = clamp(max(ray, core), 0.0, 1.0);
    vec3 col = mix(tint.rgb * 1.35, vec3(1.5, 1.45, 1.3), smoothstep(0.36, 0.04, r) * (1.0 - progress * 0.8));
    ALBEDO = mix(col, tint.rgb * 1.2, step(m, ring));
    ALPHA = clamp(max(m, ring) * fade, 0.0, 1.0);
}
