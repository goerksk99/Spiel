// Gemeinsame Bausteine von hero.gdshader, hero_face.gdshader
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 ink : source_color = vec4(1.0);
uniform vec4 shade_color : source_color = vec4(0.72, 0.74, 0.92, 1.0);
uniform vec3 ambient_color = vec3(0.92, 0.94, 1.0);
uniform float ambient = 0.14;
uniform float light_cap = 0.80;       // obere Grenze der Summe aller Lichter
uniform float brightness = 1.0;
uniform float saturation = 1.02;
uniform vec4 rim_color : source_color = vec4(0.45, 0.95, 1.0, 1.0);
uniform float rim_strength = 0.6;
uniform float energy = 0.0;           // Aufladung/Overdrive
uniform float hit_flash = 0.0;        // kurzer Blitz bei Treffern
uniform vec4 team_color : source_color = vec4(0.0);      // Teamkante: Cyan = eigenes Team, Rot = Gegner
uniform float team_edge = 0.0;

float n_hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float n_noise(vec3 p) {
    vec3 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(mix(n_hash(i), n_hash(i + vec3(1, 0, 0)), f.x), mix(n_hash(i + vec3(0, 1, 0)), n_hash(i + vec3(1, 1, 0)), f.x), f.y),
        mix(mix(n_hash(i + vec3(0, 0, 1)), n_hash(i + vec3(1, 0, 1)), f.x), mix(n_hash(i + vec3(0, 1, 1)), n_hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

vec3 grade(vec3 c) {
    float luma = dot(c, vec3(0.299, 0.587, 0.114));
    return max(mix(vec3(luma), c, saturation), vec3(0.0)) * brightness;
}

// Farbstich der Arena-Lichter halbieren, damit Haut und Stoff ihre Farbe behalten
vec3 soften_light(vec3 c) {
    return mix(vec3(dot(c, vec3(0.333))), c, 0.5);
}

vec3 overlay(float ndv) {
    float rim = pow(1.0 - ndv, 2.4);
    vec3 e = rim_color.rgb * energy * (pow(rim, 0.6) * 1.5 + 0.10) * (0.85 + 0.15 * sin(TIME * 22.0));
    e += team_color.rgb * team_edge * smoothstep(0.52, 0.92, 1.0 - ndv);
    return e + vec3(1.0, 0.93, 0.85) * hit_flash * (0.10 + 0.55 * rim);
}
