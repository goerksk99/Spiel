shader_type spatial;
// Gebirge als Gemälde: Fels und Schnee mit eigener Luftperspektive, unten im Dunst.
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 sun_dir = vec3(0.0, 0.3, -1.0);
uniform vec3 haze : source_color = vec3(0.86, 0.56, 0.50);
uniform vec3 rock_lit : source_color = vec3(0.62, 0.42, 0.42);
uniform vec3 rock_shade : source_color = vec3(0.17, 0.16, 0.30);
uniform float haze_amount = 0.4;
uniform float top = 40.0;
uniform float snow = 0.55;
uniform float tension = 0.0;
varying vec3 wpos;
varying vec3 wnrm;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wnrm = NORMAL; }
void fragment() {
    float a = atan(wpos.z, wpos.x) * 9.0;
    float d1 = texture(noise_tex, vec2(a * 0.5, wpos.y / 46.0)).b;
    float d2 = texture(noise_tex, vec2(a * 1.7, wpos.y / 15.0)).a;
    vec3 n = normalize(wnrm + vec3(d1 - 0.5, 0.0, d2 - 0.5) * 1.1);
    vec3 side = normalize(vec3(sun_dir.z, 0.9, -sun_dir.x));       // Streiflicht, damit Grate lesbar bleiben
    float lit = smoothstep(0.0, 0.75, dot(n, side));
    vec3 c = mix(rock_shade, rock_lit, lit) * mix(0.8, 1.15, d2);
    float s = smoothstep(snow - 0.08, snow + 0.10, wpos.y / top + (d1 - 0.5) * 0.35) * smoothstep(0.25, 0.6, n.y + d2 * 0.25);
    c = mix(c, mix(vec3(0.42, 0.44, 0.70), vec3(1.0, 0.80, 0.70), lit), s);
    float sunward = pow(max(dot(normalize(wpos.xz), normalize(sun_dir.xz)), 0.0), 6.0);
    vec3 hz = mix(haze, vec3(1.0, 0.68, 0.42), sunward);
    float k = clamp(haze_amount + (1.0 - smoothstep(0.0, top * 0.62, wpos.y)) * 0.75 + sunward * 0.18, 0.0, 1.0);
    ALBEDO = mix(c, hz, k) * mix(vec3(1.0), vec3(0.46, 0.20, 0.24), tension);
}
