shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

// Boden-Schockwelle: expandierender leuchtender Ring.
uniform vec4 color : source_color = vec4(0.4, 0.96, 0.9, 1.0);
uniform float fade : hint_range(0.0, 1.0) = 1.0;

void fragment() {
    float d = length(UV - vec2(0.5)) * 2.0;
    float ring = smoothstep(0.70, 0.88, d) * smoothstep(1.0, 0.92, d);
    float inner = smoothstep(0.15, 0.72, d) * smoothstep(0.86, 0.5, d) * 0.14;
    vec3 col = mix(color.rgb, vec3(1.0), ring * 0.45);
    ALBEDO = col * (0.9 + 0.35 * fade);
    ALPHA = (ring + inner) * fade * 0.86;
}
