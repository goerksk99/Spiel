shader_type canvas_item;

// Anime-Speedlines: feine, spitz zulaufende Striche nur am Bildrand.
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform vec4 line_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

float hash(float n) {
    return fract(sin(n * 12.9898) * 43758.5453);
}

void fragment() {
    vec2 p = (UV - 0.5) * vec2(1.6, 1.0);
    float r = length(p);
    float cell = (atan(p.y, p.x) / 6.28318 + 0.5) * 150.0;
    float id = floor(cell);
    float tick = floor(TIME * 24.0);                       // springt wie gezeichnete Einzelbilder
    float on = step(0.70, hash(id + tick * 7.0));
    float start = mix(0.50, 0.86, hash(id * 1.7 + tick)) - intensity * 0.12;
    float grow = clamp((r - start) / 0.45, 0.0, 1.0);      // Spitze innen, außen breiter
    float f = abs(fract(cell) - 0.5) * 2.0;
    float line = smoothstep(grow * 0.9, grow * 0.9 - 0.22, f) * step(0.001, grow);
    COLOR = vec4(line_color.rgb, line * on * intensity * 0.62);
}
