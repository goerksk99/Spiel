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

// Kampfspuren: 0 = frisch, 1 = stark angeschlagen (Schmutz, Kratzer)
uniform float wear : hint_range(0.0, 1.0) = 0.0;
// Energie, die bei Aufladung/Overdrive über die Silhouette läuft
uniform float energy : hint_range(0.0, 1.0) = 0.0;
// kurzer Weißblitz bei Treffern
uniform float hit_flash : hint_range(0.0, 1.0) = 0.0;

varying vec3 local_pos;

float n_hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float n_noise(vec3 p) {
    vec3 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(mix(n_hash(i), n_hash(i + vec3(1, 0, 0)), f.x), mix(n_hash(i + vec3(0, 1, 0)), n_hash(i + vec3(1, 1, 0)), f.x), f.y),
        mix(mix(n_hash(i + vec3(0, 0, 1)), n_hash(i + vec3(1, 0, 1)), f.x), mix(n_hash(i + vec3(0, 1, 1)), n_hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
    local_pos = VERTEX;
}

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
    if (wear > 0.01) {
        float grime = smoothstep(1.02 - wear * 0.55, 1.12 - wear * 0.45, n_noise(local_pos * 7.0) * 0.6 + n_noise(local_pos * 19.0) * 0.5);
        float scratch = smoothstep(0.90 - wear * 0.10, 0.94, n_noise(vec3(local_pos.x * 60.0 + local_pos.y * 42.0, local_pos.y * 7.0, local_pos.z * 9.0)));
        base = mix(base, base * vec3(0.34, 0.27, 0.26), grime * 0.85);
        base = mix(base, base * vec3(0.30, 0.16, 0.16), scratch * wear * 0.8);
    }
    ALBEDO = base;
    ROUGHNESS = 1.0;
    SPECULAR = 0.0;
    METALLIC = 0.0;
    vec3 n = normalize(NORMAL);
    vec3 v = normalize(VIEW);
    float rim = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 2.4);
    vec3 e = rim_color.rgb * rim * rim_strength * 0.55;
    e += base * emission * (0.7 + 0.3 * sin(TIME * pulse_speed));
    e += rim_color.rgb * energy * (pow(rim, 0.6) * 1.5 + 0.10) * (0.85 + 0.15 * sin(TIME * 22.0));
    e += vec3(1.0, 0.93, 0.85) * hit_flash * (0.10 + 0.55 * rim);
    EMISSION = e;
}

void light() {
    // Drei Bänder mit schmalem weichen Übergang; ATTENUATION (Schlagschatten) wandert mit ins Band
    float ndl = dot(NORMAL, LIGHT);
    float lit = smoothstep(0.0, 0.05, ndl);
    float full = smoothstep(0.36, 0.48, ndl);
    float band = mix(shade_dark, mix(shade_mid, 1.0, full), lit);
    DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * band * 0.3183;
    // Gegenlicht-Kante: nur wo Licht schräg von hinten kommt, trennt Figuren klar vom Hintergrund
    float back = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.5) * smoothstep(-0.25, 0.35, ndl);
    SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * back * rim_strength * 0.28;
    if (gloss > 0.001) {
        vec3 h = normalize(LIGHT + VIEW);
        float ndh = max(dot(NORMAL, h), 0.0);
        float a = max(roughness * roughness, 0.02);
        float exponent = max(2.0 / (a * a) - 2.0, 1.0);
        SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * pow(ndh, exponent) * gloss * 0.55;
    }
}
