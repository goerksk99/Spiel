shader_type spatial;
// Laub: Wind, kugelige Kronenschattierung und durchscheinende Blätter im Gegenlicht.
render_mode cull_disabled, alpha_to_coverage, specular_disabled;
uniform sampler2D leaf_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 crown = vec3(0.0, 4.0, 0.0);
uniform float crown_radius = 3.0;
uniform float wind = 1.0;
uniform float use_tint = 1.0;       // 1: Farbe aus der Instanz, 0: Textur
uniform float backlight = 0.55;

varying vec3 tone;
varying float depth_in;
varying vec3 wpos;

void vertex() {
    vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    vec3 off = VERTEX - crown;
    depth_in = clamp(length(off) / crown_radius, 0.0, 1.0);
    float gust = textureLod(noise_tex, w.xz / 42.0 + vec2(TIME * 0.035, TIME * 0.02), 0.0).g;
    float sway = sin(TIME * 1.3 + w.x * 0.35 + w.z * 0.3) * 0.5 + (gust - 0.4) * 2.2;
    float flutter = sin(TIME * 6.5 + w.x * 5.0 + w.y * 7.0 + w.z * 4.0);
    float h = max(VERTEX.y, 0.0);
    VERTEX.xz += vec2(0.8, 0.5) * sway * 0.016 * h * wind;
    VERTEX += NORMAL * flutter * 0.022 * wind * (0.4 + gust);
    NORMAL = normalize(mix(NORMAL, normalize(off + vec3(0.0, 0.3, 0.0)), 0.82));
    tone = mix(vec3(1.0), COLOR.rgb, use_tint);
    wpos = w;
}

void fragment() {
    vec4 t = texture(leaf_tex, UV);
    ALPHA = t.a;
    ALPHA_SCISSOR_THRESHOLD = 0.42;
    ALPHA_ANTIALIASING_EDGE = 0.35;
    ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(leaf_tex, 0));
    float l = dot(t.rgb, vec3(0.4, 0.45, 0.15));
    vec3 c = mix(t.rgb, tone * (0.45 + l * 0.95), use_tint);
    float patch_n = texture(noise_tex, (wpos.xz + wpos.y) / 5.0).b;
    c *= mix(0.72, 1.18, patch_n) * mix(0.30, 1.0, smoothstep(0.25, 0.95, depth_in));
    ALBEDO = c;
    ROUGHNESS = 0.85;
    AO = mix(0.35, 1.0, depth_in);
    AO_LIGHT_AFFECT = 0.4;
    BACKLIGHT = c * backlight;
    if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
