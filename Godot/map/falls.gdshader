shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(0.86, 0.88, 0.98);
void fragment() {
    float a = texture(noise_tex, vec2(UV.x * 0.9, UV.y * 0.55 - TIME * 0.16)).b;
    float b = texture(noise_tex, vec2(UV.x * 2.1 + 0.3, UV.y * 0.9 - TIME * 0.27)).a;
    float s = smoothstep(0.25, 0.85, a * 0.6 + b * 0.5);
    float edge = smoothstep(0.0, 0.18, UV.x + (a - 0.5) * 0.2) * smoothstep(1.0, 0.82, UV.x + (b - 0.5) * 0.2);
    ALBEDO = tint * mix(0.42, 1.0, s);
    ALPHA = edge * mix(0.55, 0.95, s) * smoothstep(1.0, 0.86, UV.y);
}
