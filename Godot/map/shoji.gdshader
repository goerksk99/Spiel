shader_type spatial;
// Erleuchtete Papierwand mit Holzgitter; UV in Metern
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 paper : source_color = vec3(1.0, 0.66, 0.34);
uniform vec3 wood : source_color = vec3(0.10, 0.045, 0.03);
uniform float glow = 1.5;
void fragment() {
    vec2 c = abs(fract(UV * vec2(2.6, 2.1)) - 0.5);
    vec2 aa = fwidth(UV * vec2(2.6, 2.1)) + 0.01;
    float bars = max(smoothstep(0.455 - aa.x, 0.455, c.x), smoothstep(0.455 - aa.y, 0.455, c.y));
    float n = texture(noise_tex, UV * 0.13).g;
    ALBEDO = mix(paper * 0.55, wood, bars);
    EMISSION = paper * glow * (1.0 - bars) * mix(0.55, 1.1, n) * (0.95 + 0.05 * sin(TIME * 2.3 + n * 9.0));
    ROUGHNESS = 0.8;
}
