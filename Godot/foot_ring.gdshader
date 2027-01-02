shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

// Dünner, halbtransparenter Team-/Zielring unter den Füßen mit leichtem Puls.
uniform vec4 tint : source_color = vec4(0.4, 0.95, 0.9, 1.0);
uniform float pulse : hint_range(0.0, 2.0) = 1.0;

void fragment() {
    float d = length(UV - vec2(0.5)) * 2.0;
    float ring = smoothstep(0.80, 0.86, d) * smoothstep(1.0, 0.92, d);
    float soft = smoothstep(0.52, 0.9, d) * smoothstep(1.0, 0.9, d) * 0.20;
    float breath = 0.72 + 0.28 * sin(TIME * 3.6 + tint.r * 4.0);
    ALBEDO = mix(tint.rgb, vec3(1.0), ring * 0.35);
    ALPHA = clamp((ring + soft) * breath * (0.5 + 0.3 * pulse), 0.0, 1.0);
}
