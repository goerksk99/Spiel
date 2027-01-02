shader_type spatial;
// Kampfbanner aus Stoff; UV.y 0 oben, 1 unten
render_mode cull_disabled;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 cloth : source_color = vec3(0.52, 0.03, 0.06);
uniform vec3 mark : source_color = vec3(0.95, 0.80, 0.52);
uniform float seed = 0.0;
void vertex() {
    float k = UV.y * 0.55 + UV.x * 0.45;
    float t = TIME * 2.1 + seed;
    VERTEX.z += (sin(t + UV.y * 5.0 + UV.x * 3.0) * 0.16 + sin(t * 1.9 + UV.y * 9.0) * 0.05) * k;
    VERTEX.x += sin(t * 0.7 + UV.y * 3.0) * 0.05 * k;
}
void fragment() {
    vec2 q = vec2((UV.x - 0.5) * 0.95, (UV.y - 0.30) * 3.4);
    float r = length(q);
    float ring = smoothstep(0.34, 0.32, r) * smoothstep(0.24, 0.26, r);
    float a = atan(q.y, q.x);
    float star = smoothstep(0.02, -0.02, r - 0.19 * (0.55 + 0.45 * cos(a * 4.0)));
    float edge = max(smoothstep(0.045, 0.03, UV.x), smoothstep(0.955, 0.97, UV.x));
    float stripe = smoothstep(0.012, 0.0, abs(UV.y - 0.60) - 0.006) + smoothstep(0.012, 0.0, abs(UV.y - 0.64) - 0.003);
    float m = clamp(max(max(ring, star), max(edge, stripe)), 0.0, 1.0);
    float n = texture(noise_tex, UV * vec2(0.3, 0.9) + seed).b;
    vec3 c = mix(cloth, mark, m) * mix(0.65, 1.1, n);
    ALBEDO = c;
    BACKLIGHT = c * 0.7;
    ROUGHNESS = 0.9;
    ALPHA = step(smoothstep(0.90, 1.0, UV.y) * 0.9, texture(noise_tex, UV * vec2(0.9, 0.2) + seed).a + 0.12);
    ALPHA_SCISSOR_THRESHOLD = 0.5;
}
