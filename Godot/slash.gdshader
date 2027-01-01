shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;

// Anime-Slash-Bogen: leuchtender Sichel-Effekt bei Schlägen.
uniform vec4 color : source_color = vec4(0.4, 0.96, 0.9, 1.0);
uniform float fade : hint_range(0.0, 1.0) = 1.0;

void fragment() {
    float radial = smoothstep(0.0, 0.28, UV.x) * smoothstep(1.0, 0.62, UV.x);
    float along = smoothstep(0.0, 0.3, UV.y) * smoothstep(1.0, 0.7, UV.y);
    float core = smoothstep(0.55, 0.95, UV.x) * along;
    vec3 col = mix(color.rgb * 1.25, vec3(1.0), core * 0.75);
    ALBEDO = col * (1.0 + 1.4 * fade);
    ALPHA = radial * along * fade * 0.92;
}
