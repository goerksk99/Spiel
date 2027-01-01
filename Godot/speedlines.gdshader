shader_type canvas_item;

// Anime-Speedlines für Dash, Treffer und Overdrive-Cut-ins (unter dem HUD).
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform vec4 line_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

float hash(float n) {
    return fract(sin(n * 12.9898) * 43758.5453);
}

void fragment() {
    vec2 p = UV - 0.5;
    float r = length(p);
    float ang = atan(p.y, p.x);
    float band = floor((ang + 3.14159265) * 34.0);
    float lines = step(0.78, hash(band));
    float radial = smoothstep(0.20, 0.52, r);
    COLOR = vec4(line_color.rgb, lines * radial * intensity * 0.72);
}
