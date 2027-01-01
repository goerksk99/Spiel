shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

// Additiver Energie-Effekt für Nachbilder, Kettenstrahlen und Dash-Spuren.
uniform vec4 color : source_color = vec4(0.4, 0.96, 0.9, 1.0);
uniform float fade : hint_range(0.0, 1.0) = 1.0;

void fragment() {
    vec3 n = normalize(NORMAL);
    vec3 v = normalize(VIEW);
    float rim = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 1.4);
    ALBEDO = color.rgb * (1.1 + rim * 1.6);
    ALPHA = clamp(fade * (0.18 + 0.55 * rim), 0.0, 1.0);
}
