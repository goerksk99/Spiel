shader_type spatial;
// Nebelbänke: weich gegen Geometrie ausgeblendet, ziehen langsam.
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never, fog_disabled;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 tint : source_color = vec3(1.0, 0.72, 0.56);
uniform float strength = 0.5;
uniform float drift = 0.004;
uniform float seed = 0.0;
void fragment() {
    float n = texture(noise_tex, UV * vec2(0.8, 0.28) + vec2(TIME * drift + seed, seed * 0.7)).r;
    float n2 = texture(noise_tex, UV * vec2(2.2, 0.7) - vec2(TIME * drift * 1.7, seed)).g;
    float shape = smoothstep(0.0, 0.25, UV.x) * smoothstep(1.0, 0.75, UV.x) * smoothstep(0.0, 0.55, UV.y) * smoothstep(1.0, 0.62, UV.y);
    float z = texture(depth_tex, SCREEN_UV).r;
    vec4 up = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
    float soft = clamp((-up.z / up.w + VERTEX.z) / 5.0, 0.0, 1.0);
    float near = smoothstep(5.0, 16.0, -VERTEX.z);
    ALBEDO = tint;
    ALPHA = shape * smoothstep(0.15, 0.9, n * 0.65 + n2 * 0.4) * soft * near * strength;
}
