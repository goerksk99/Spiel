shader_type spatial;
render_mode unshaded;
uniform vec4 ink : source_color;
void fragment() {
    vec3 direction = normalize((VIEW_MATRIX * vec4(-0.4, 0.9, 0.5, 0.0)).xyz);
    float lighting = dot(normalize(NORMAL), direction);
    ALBEDO = ink.rgb * (lighting > 0.45 ? 1.0 : (lighting > -0.15 ? 0.65 : 0.33));
    ALBEDO *= smoothstep(0.05, 0.22, abs(dot(normalize(NORMAL), VIEW)));
}
