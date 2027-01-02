shader_type spatial;
// Glitch-Storm als Energiewand; Mesh: offener Zylinder mit Radius 1, wird auf den Sturmradius skaliert
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never, blend_add, fog_disabled;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 tint : source_color = vec3(1.0, 0.16, 0.52);
uniform vec3 tint2 : source_color = vec3(0.42, 0.20, 1.0);
uniform float strength = 1.0;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
    float y = max(wpos.y, 0.0);
    float arc = atan(wpos.z, wpos.x) * length(wpos.xz);
    float flow = texture(noise_tex, vec2(arc / 21.0, y / 15.0 - TIME * 0.05)).g;
    float fine = texture(noise_tex, vec2(arc / 7.0 + TIME * 0.02, y / 5.0 - TIME * 0.11)).b;
    vec2 cell = floor(vec2(arc * 1.6, y * 3.0));
    float blk = step(0.93, fract(sin(dot(cell, vec2(12.9, 78.2)) + floor(TIME * 7.0) * 3.7) * 43758.5));
    float body = smoothstep(0.42, 0.95, flow * 0.6 + fine * 0.5) * exp(-y * 0.55);
    float base = exp(-y * 5.5) * 1.5 + exp(-y * 1.3) * 0.16;
    float z = texture(depth_tex, SCREEN_UV).r;
    vec4 up = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
    float touch = exp(-max(-up.z / up.w + VERTEX.z, 0.0) * 3.0) * 0.5;
    float near = smoothstep(0.6, 4.0, -VERTEX.z);
    ALBEDO = mix(tint2, tint, clamp(base + fine * 0.8, 0.0, 1.0));
    ALPHA = clamp((body * 0.42 + base * 0.6 + blk * exp(-y * 0.5) * 0.35 + touch * exp(-y * 0.8)) * near * strength, 0.0, 1.0) * smoothstep(12.0, 5.0, y);
}
