shader_type spatial;
// Lichtbahnen der tiefen Sonne
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never, blend_add, fog_disabled;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 tint : source_color = vec3(1.0, 0.66, 0.36);
uniform float strength = 0.16;
uniform float seed = 0.0;
void fragment() {
    float streak = texture(noise_tex, vec2(UV.x * 0.55 + seed, TIME * 0.006 + seed)).g;
    float shape = smoothstep(0.0, 0.3, UV.x) * smoothstep(1.0, 0.7, UV.x) * smoothstep(0.0, 0.25, UV.y) * smoothstep(1.0, 0.45, UV.y);
    float z = texture(depth_tex, SCREEN_UV).r;
    vec4 up = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
    float soft = clamp((-up.z / up.w + VERTEX.z) / 2.5, 0.0, 1.0);
    float side = smoothstep(0.1, 0.6, abs(dot(normalize(NORMAL), normalize(VIEW))));
    ALBEDO = tint;
    ALPHA = shape * smoothstep(0.3, 0.8, streak) * soft * side * smoothstep(2.0, 9.0, -VERTEX.z) * strength;
}
