shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

// Energie-Aura: lodernde Flammenhülle als Y-Billboard hinter/um den Kämpfer.
uniform vec4 tint : source_color = vec4(0.3, 0.95, 0.9, 1.0);
uniform float level : hint_range(0.0, 1.5) = 0.0;
uniform float seed = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
    // dreht sich um die Hochachse zur Kamera
    vec3 right = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
    vec3 fwd = normalize(cross(right, vec3(0.0, 1.0, 0.0)));
    float sc = length(MODEL_MATRIX[1].xyz);
    MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right * sc, 0.0), vec4(0.0, sc, 0.0, 0.0), vec4(fwd * sc, 0.0), MODEL_MATRIX[3]);
    MODELVIEW_MATRIX[3].z -= 0.45;   // hinter die Figur, damit sie klar lesbar bleibt
}

void fragment() {
    vec2 uv = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);   // y: 0 Boden, 1 Spitze
    float t = TIME * 2.6 + seed;
    float n = noise(vec2(uv.x * 3.2 + seed, uv.y * 3.0 - t * 1.5)) * 0.62 + noise(vec2(uv.x * 7.5 - seed, uv.y * 6.0 - t * 2.9)) * 0.38;
    // Silhouette: unten breit, oben spitz, Zungen durch Rauschen
    float width = mix(0.74, 0.10, smoothstep(0.22, 1.0, uv.y)) * smoothstep(-0.04, 0.16, uv.y);
    float edge = abs(uv.x) + (n - 0.5) * mix(0.22, 0.72, uv.y);
    float shell = smoothstep(width, width - 0.20, edge);
    float hollow = smoothstep(width - 0.52, width - 0.06, edge);   // innen durchsichtig: Figur bleibt lesbar
    float streak = smoothstep(0.60, 0.92, noise(vec2(uv.x * 15.0, uv.y * 1.7 - t * 3.0)));
    float flame = shell * (0.03 + 0.97 * hollow) * mix(0.35, 1.25, n) + shell * streak * 0.16;
    flame *= smoothstep(1.0, 0.62, uv.y);
    float core = smoothstep(0.72, 1.0, shell * hollow) * n;
    ALBEDO = mix(tint.rgb * tint.rgb, mix(tint.rgb, vec3(1.0), 0.45), core) * 1.05;
    ALPHA = clamp(flame * level * 0.62, 0.0, 1.0);
}
