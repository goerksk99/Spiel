shader_type spatial;
// Glasierte Dachziegel: Rippen und Reihen entstehen aus den UVs (x: Meter am Rand, y: Meter zur Traufe).
uniform vec3 tile : source_color = vec3(0.07, 0.20, 0.25);
uniform vec3 accent : source_color = vec3(0.20, 0.42, 0.46);
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
    float fw = fwidth(UV.x * 3.2);
    float fade = 1.0 - smoothstep(0.25, 0.8, fw);
    float ph = UV.x * 3.2 * TAU;
    float rib = sin(ph) * 0.5 + 0.5;
    float row = fract(UV.y * 2.6);
    float step_d = smoothstep(0.0, 0.14, row);
    float n = texture(noise_tex, wpos.xz / 9.0).g;
    vec3 c = mix(tile, accent, pow(rib, 2.0) * 0.55 * fade + n * 0.22);
    c *= mix(1.0, mix(0.42, 1.0, step_d), fade);
    c = mix(c, vec3(0.10, 0.15, 0.06), smoothstep(0.66, 0.86, texture(noise_tex, wpos.xz / 4.0).b) * 0.55);
    ALBEDO = c;
    ROUGHNESS = mix(0.34, 0.62, n);
    SPECULAR = 0.55;
    NORMAL = normalize(NORMAL + TANGENT * cos(ph) * 0.55 * fade + BINORMAL * (1.0 - step_d) * 0.4 * fade);
}
