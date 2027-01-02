shader_type spatial;
// Teich: Tiefe, Lichtbrechung, Himmelsspiegelung und Schaum am Ufer.
render_mode cull_disabled, specular_schlick_ggx;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 shallow : source_color = vec3(0.16, 0.50, 0.48);
uniform vec3 deep : source_color = vec3(0.02, 0.16, 0.20);

varying vec3 wpos;

void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

float h(vec2 p) {
    return textureLod(noise_tex, p / 9.0 + TIME * vec2(0.010, 0.007), 2.0).g + textureLod(noise_tex, p / 6.0 - TIME * vec2(0.009, 0.013), 2.0).g * 0.7;
}

void fragment() {
    vec2 p = wpos.xz;
    float e = 0.12;
    vec2 g = vec2(h(p + vec2(e, 0.0)) - h(p - vec2(e, 0.0)), h(p + vec2(0.0, e)) - h(p - vec2(0.0, e))) / (2.0 * e);
    vec3 wn = normalize(vec3(-g.x * 0.035, 1.0, -g.y * 0.035));
    vec2 suv = SCREEN_UV + wn.xz * 0.06;
    float z = texture(depth_tex, suv).r;
    vec4 up = INV_PROJECTION_MATRIX * vec4(suv * 2.0 - 1.0, z, 1.0);
    float thick = max(-up.z / up.w + VERTEX.z, 0.0);
    vec3 below = textureLod(screen_tex, suv, 1.0).rgb;
    float d = 1.0 - exp(-thick * 0.9);
    float foam = (1.0 - smoothstep(0.0, 0.16, thick)) * smoothstep(0.45, 0.6, texture(noise_tex, p / 1.9 + TIME * 0.02).b);
    ALBEDO = mix(mix(shallow, deep, d) * d, vec3(0.85, 0.9, 0.92), foam * 0.35);
    EMISSION = below * (1.0 - d) * 0.85 * (1.0 - foam);
    ROUGHNESS = 0.1;
    SPECULAR = 0.42;
    NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
}
