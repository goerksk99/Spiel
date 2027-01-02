shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

// Anime-Slash-Bogen: scharfe Außenkante, ausgefranster Schweif, läuft in Schlagrichtung aus.
uniform vec4 color : source_color = vec4(0.4, 0.96, 0.9, 1.0);
uniform float fade : hint_range(0.0, 1.0) = 1.0;

float hash(float n) { return fract(sin(n * 78.233) * 43758.5453); }

void fragment() {
    float sweep = 1.0 - fade;
    float head = smoothstep(0.0, 0.06, UV.y) * smoothstep(1.0, 0.90, UV.y);
    float tail = smoothstep(sweep * 1.2 - 0.25, sweep * 1.2 + 0.15, UV.y);
    float streak = mix(0.35, 1.0, hash(floor(UV.x * 16.0)));
    float thin = mix(0.95, 0.25, sin(UV.y * 3.14159));       // Sichelform: Mitte dick, Enden spitz
    float body = smoothstep(thin, 1.0, UV.x) * smoothstep(1.0, 0.985, UV.x);
    float core = smoothstep(0.84, 0.97, UV.x);
    ALBEDO = mix(color.rgb * 1.0, vec3(1.3), core * 0.8);
    ALPHA = clamp(body * (streak * 0.75 + core) * head * tail * fade * 1.25, 0.0, 1.0);
}
