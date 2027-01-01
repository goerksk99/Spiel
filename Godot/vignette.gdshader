shader_type canvas_item;

// Dezente Vignette + feine Scanlines über der 3D-Szene (unter dem HUD).
uniform float strength : hint_range(0.0, 1.0) = 0.62;
uniform vec4 tint : source_color = vec4(0.02, 0.025, 0.06, 1.0);
uniform float scanline : hint_range(0.0, 0.2) = 0.03;

void fragment() {
    vec2 p = UV - 0.5;
    p.x *= 1.25;
    float d = smoothstep(0.32, 0.88, length(p));
    float lines = 0.5 + 0.5 * sin(UV.y * 1400.0);
    float alpha = clamp(d * strength + lines * scanline, 0.0, 0.92);
    COLOR = vec4(tint.rgb, alpha);
}
