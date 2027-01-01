shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

// Weicher Kontaktschatten (Blob-Shadow) unter Charakteren.
uniform float alpha : hint_range(0.0, 1.0) = 0.55;

void fragment() {
    float d = length(UV - vec2(0.5)) * 2.0;
    ALBEDO = vec3(0.01, 0.012, 0.035);
    ALPHA = alpha * pow(smoothstep(1.0, 0.15, d), 1.6);
}
