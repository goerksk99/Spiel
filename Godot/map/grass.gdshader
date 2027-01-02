shader_type spatial;
// Grashalme (MultiMesh): Windböen laufen sichtbar über die Wiese, Kämpfer drücken Halme weg.
render_mode cull_disabled, specular_schlick_ggx;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec4 pushers[12];            // xyz Position, w Stärke
uniform float fade_from = 26.0;
uniform float fade_to = 38.0;

varying vec3 tint;
varying float tip;
varying float gust_v;

void vertex() {
    vec3 root = MODEL_MATRIX[3].xyz;
    tip = UV.y;
    vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    float gust = textureLod(noise_tex, root.xz / 30.0 - vec2(TIME * 0.06, TIME * 0.035), 0.0).g;
    gust_v = gust;
    float bend = tip * tip;
    vec2 dir = vec2(0.85, 0.5) * (gust * 0.34 - 0.04 + sin(TIME * 3.1 + root.x * 2.0 + root.z * 1.7) * 0.03);
    for (int i = 0; i < 12; i++) {
        vec2 d = root.xz - pushers[i].xz;
        float k = (1.0 - smoothstep(0.15, 1.15, length(d))) * pushers[i].w;
        dir += normalize(d + 0.001) * k * 0.42;
        w.y -= k * bend * 0.22;
    }
    w.xz += dir * bend;
    w.y -= dot(dir, dir) * bend * 0.35;
    float dist = distance(w, CAMERA_POSITION_WORLD);
    w.y = mix(w.y, root.y - 0.1, smoothstep(fade_from, fade_to, dist));
    VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
    NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.75));
    tint = COLOR.rgb;
}

void fragment() {
    float t = clamp(tip, 0.0, 1.0);
    vec3 c = mix(tint * 0.16, tint, t);
    c += tint * vec3(0.55, 0.45, 0.16) * smoothstep(0.55, 1.0, t) * gust_v * 0.9;
    ALBEDO = c;
    ROUGHNESS = 0.62;
    SPECULAR = 0.25;
    AO = mix(0.35, 1.0, t);
    BACKLIGHT = c * 0.6;
    if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
