shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, specular_disabled;

// Weiche Staub-/Rauchwolke (Partikel-Billboard) mit ausgefranstem Rand.
uniform vec4 tint : source_color = vec4(0.62, 0.55, 0.52, 1.0);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
varying float v_seed;

void vertex() {
    float sc = length(MODEL_MATRIX[0].xyz);
    v_seed = float(INSTANCE_ID % 64) * 3.17;
    MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * sc, INV_VIEW_MATRIX[1] * sc, INV_VIEW_MATRIX[2] * sc, MODEL_MATRIX[3]);
    NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
    vec2 p = UV * 2.0 - 1.0;
    float n = noise(p * 2.2 + v_seed) * 0.65 + noise(p * 5.0 - v_seed) * 0.35;
    float d = length(p) + (n - 0.5) * 0.75;
    float body = smoothstep(0.85, 0.25, d);
    ALBEDO = tint.rgb * COLOR.rgb * mix(0.72, 1.18, smoothstep(0.7, -0.6, p.y + (n - 0.5)));
    ROUGHNESS = 1.0;
    ALPHA = body * COLOR.a * tint.a;
}
