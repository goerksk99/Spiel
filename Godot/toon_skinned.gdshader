shader_type spatial;
render_mode unshaded;

// Cel-Shading für texturierte (skinned) GLB-Charaktere mit Rim-Light.
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 rim_color : source_color = vec4(0.45, 0.95, 1.0, 1.0);
uniform float rim_strength : hint_range(0.0, 2.0) = 0.32;
uniform float emission : hint_range(0.0, 3.0) = 0.0;

void fragment() {
    vec3 tex = texture(albedo_tex, UV).rgb * tint.rgb;
    vec3 n = normalize(NORMAL);
    vec3 v = normalize(VIEW);
    vec3 direction = normalize((VIEW_MATRIX * vec4(-0.4, 0.9, 0.5, 0.0)).xyz);
    float lighting = dot(n, direction);
    float shade = lighting > 0.45 ? 1.0 : (lighting > -0.15 ? 0.74 : 0.48);
    float edge = mix(0.62, 1.0, smoothstep(0.02, 0.14, abs(dot(n, v))));
    vec3 col = tex * shade * edge;
    float rim = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 2.5);
    col += rim_color.rgb * rim * rim_strength;
    col += tex * emission * (0.7 + 0.3 * sin(TIME * 4.0));
    ALBEDO = col;
}
