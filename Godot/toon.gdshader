shader_type spatial;

// Cel-Shading mit echten Lichtstufen + Schatten (Forward+), Rim-Light und Neon-Puls.
uniform vec4 ink : source_color = vec4(1.0);
uniform vec4 rim_color : source_color = vec4(0.45, 0.95, 1.0, 1.0);
uniform float rim_strength : hint_range(0.0, 2.0) = 0.35;
uniform float emission : hint_range(0.0, 3.0) = 0.0;
uniform float pulse_speed = 4.0;
uniform float shade_mid : hint_range(0.0, 1.0) = 0.64;
uniform float shade_dark : hint_range(0.0, 1.0) = 0.42;

void fragment() {
    ALBEDO = ink.rgb;
    ROUGHNESS = 1.0;
    SPECULAR = 0.0;
    METALLIC = 0.0;
    vec3 n = normalize(NORMAL);
    vec3 v = normalize(VIEW);
    float rim = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 2.6);
    vec3 e = rim_color.rgb * rim * rim_strength * 0.32;
    e += ink.rgb * emission * (0.7 + 0.3 * sin(TIME * pulse_speed));
    EMISSION = e;
}

void light() {
    float ndl = dot(NORMAL, LIGHT);
    float band = shade_dark;
    if (ndl > 0.32) {
        band = 1.0;
    } else if (ndl > -0.08) {
        band = shade_mid;
    }
    DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * band * 0.3183;
}
