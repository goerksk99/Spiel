shader_type spatial;

// Cel-Shading für texturierte (skinned) GLB-Charaktere mit Lichtstufen und Schatten (Forward+).
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 rim_color : source_color = vec4(0.45, 0.95, 1.0, 1.0);
uniform float rim_strength : hint_range(0.0, 2.0) = 0.32;
uniform float emission : hint_range(0.0, 3.0) = 0.0;

void fragment() {
    vec3 tex = texture(albedo_tex, UV).rgb * tint.rgb;
    ALBEDO = tex;
    ROUGHNESS = 1.0;
    SPECULAR = 0.0;
    METALLIC = 0.0;
    vec3 n = normalize(NORMAL);
    vec3 v = normalize(VIEW);
    float rim = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 2.5);
    EMISSION = rim_color.rgb * rim * rim_strength * 0.3 + tex * emission * (0.7 + 0.3 * sin(TIME * 4.0));
}

void light() {
    float ndl = dot(NORMAL, LIGHT);
    float band = 0.5;
    if (ndl > 0.3) {
        band = 1.0;
    } else if (ndl > -0.1) {
        band = 0.7;
    }
    DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * band * 0.3183;
}
