shader_type spatial;
render_mode unshaded;

// Cel-Shading mit Rim-Light und optionalem Neon-Puls (für Schilder, Ringe, Loot).
uniform vec4 ink : source_color = vec4(1.0);
uniform vec4 rim_color : source_color = vec4(0.45, 0.95, 1.0, 1.0);
uniform float rim_strength : hint_range(0.0, 2.0) = 0.35;
uniform float emission : hint_range(0.0, 3.0) = 0.0;
uniform float pulse_speed = 4.0;

void fragment() {
    vec3 n = normalize(NORMAL);
    vec3 v = normalize(VIEW);
    vec3 direction = normalize((VIEW_MATRIX * vec4(-0.4, 0.9, 0.5, 0.0)).xyz);
    float lighting = dot(n, direction);
    float shade = lighting > 0.45 ? 1.0 : (lighting > -0.15 ? 0.68 : 0.36);
    float edge = smoothstep(0.04, 0.2, abs(dot(n, v)));
    vec3 col = ink.rgb * shade * edge;
    float rim = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 2.5);
    col += rim_color.rgb * rim * rim_strength;
    col += ink.rgb * emission * (0.7 + 0.3 * sin(TIME * pulse_speed)) * (0.8 + 0.2 * edge);
    ALBEDO = col;
}
