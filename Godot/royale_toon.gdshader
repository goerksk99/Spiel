shader_type spatial;
render_mode depth_prepass_alpha;

// NEON BREAKERS – einheitlicher Kritika-Style-Cel-Shader (3 Lichtbänder,
// optional Textur, Rim-Light in Charakterfarbe, Emission für Neon).
uniform vec4 ink : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform bool use_texture = false;
uniform vec4 rim_color : source_color = vec4(0.45, 0.95, 1.0, 1.0);
uniform float rim_strength : hint_range(0.0, 2.0) = 0.45;
uniform float emission : hint_range(0.0, 3.0) = 0.0;
uniform float pulse_speed = 4.0;
uniform float shade_mid : hint_range(0.0, 1.0) = 0.62;
uniform float shade_dark : hint_range(0.0, 1.0) = 0.40;
// Helligkeit/Sättigung (z. B. Spotlight im Hauptmenü: helle Texturen wie Kais Hoodie dimmen)
uniform float brightness : hint_range(0.0, 2.0) = 1.0;
uniform float saturation : hint_range(0.0, 2.0) = 1.0;
// Glanz: gloss 0 = matt (Default für Props), Haare z. B. roughness 0.35 + gloss 0.55
uniform float roughness : hint_range(0.0, 1.0) = 0.8;
uniform float gloss : hint_range(0.0, 1.0) = 0.0;

void fragment() {
    vec3 base = ink.rgb;
    if (use_texture) {
        vec4 tex = texture(albedo_tex, UV);
        base *= tex.rgb;
        ALPHA = tex.a;
    } else {
        ALPHA = 1.0;
    }
    float luma = dot(base, vec3(0.299, 0.587, 0.114));
    base = mix(vec3(luma), base, saturation) * brightness;
    ALBEDO = base;
    ROUGHNESS = 1.0;
    SPECULAR = 0.0;
    METALLIC = 0.0;
    vec3 n = normalize(NORMAL);
    vec3 v = normalize(VIEW);
    float rim = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 2.4);
    vec3 e = rim_color.rgb * rim * rim_strength * 0.55;
    e += base * emission * (0.7 + 0.3 * sin(TIME * pulse_speed));
    EMISSION = e;
}

void light() {
    float ndl = dot(NORMAL, LIGHT);
    float band = shade_dark;
    if (ndl > 0.42) {
        band = 1.0;
    } else if (ndl > 0.02) {
        band = shade_mid;
    }
    DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * band * 0.3183;
    if (gloss > 0.001) {
        vec3 h = normalize(LIGHT + VIEW);
        float ndh = max(dot(NORMAL, h), 0.0);
        float a = max(roughness * roughness, 0.02);
        float exponent = max(2.0 / (a * a) - 2.0, 1.0);
        SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * pow(ndh, exponent) * gloss * 0.55;
    }
}
