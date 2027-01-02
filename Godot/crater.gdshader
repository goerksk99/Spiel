shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

// Bodenrisse: zackige Radialrisse mit kurz nachglühender Energie.
uniform vec4 tint : source_color = vec4(1.0, 0.6, 0.3, 1.0);
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform float glow : hint_range(0.0, 1.0) = 1.0;
uniform float seed = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7)) + seed) * 43758.5453); }
vec2 hash2(vec2 p) { return vec2(hash(p), hash(p + 19.7)); }

void fragment() {
    vec2 p = UV * 2.0 - 1.0;
    float r = length(p);
    float a = atan(p.y, p.x);
    // Voronoi in Polarkoordinaten -> Schollen, die nach außen größer werden
    vec2 q = vec2(a / 6.28318 * 11.0, pow(r, 0.6) * 3.4);
    vec2 cell = floor(q);
    vec2 f = fract(q);
    float d1 = 8.0, d2 = 8.0;
    for (int y = -1; y <= 1; y++) {
        for (int x = -1; x <= 1; x++) {
            vec2 g = vec2(float(x), float(y));
            vec2 c = cell + g;
            c.x = mod(c.x + 11.0, 11.0);
            vec2 o = g + hash2(c) * 0.9 - f;
            float d = dot(o, o);
            if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
        }
    }
    float w = mix(0.15, 0.035, r);
    float crack = 1.0 - smoothstep(0.0, w, sqrt(d2) - sqrt(d1));
    float reach = 0.62 + 0.36 * hash(vec2(floor(a / 6.28318 * 11.0 + 11.0), 3.0));
    crack *= smoothstep(reach, reach - 0.30, r);
    float scorch = smoothstep(0.62, 0.0, r) * 0.42;
    vec3 hot = tint.rgb * 2.2;
    ALBEDO = mix(vec3(0.045, 0.035, 0.045), hot, crack * glow * smoothstep(0.85, 0.1, r));
    ALPHA = clamp(max(crack * 0.92, scorch), 0.0, 1.0) * fade;
}
