shader_type spatial;
// Felsen und Klippen: triplanarer Fels, Moos wächst auf allem, was nach oben zeigt.
uniform sampler2D cliff_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cliff_nrm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float scale = 0.42;
uniform vec3 tint : source_color = vec3(0.80, 0.79, 0.86);
uniform float moss_amount = 1.0;

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
    wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    wnrm = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
    vec3 n = normalize(wnrm);
    vec3 b = pow(abs(n), vec3(5.0));
    b /= b.x + b.y + b.z;
    vec3 q = wpos * scale;
    vec4 a = texture(cliff_alb, q.zy) * b.x + texture(cliff_alb, q.xz) * b.y + texture(cliff_alb, q.xy) * b.z;
    vec4 nx = texture(cliff_nrm, q.zy), ny = texture(cliff_nrm, q.xz), nz = texture(cliff_nrm, q.xy);
    vec3 tx = nx.rgb * 2.0 - 1.0, ty = ny.rgb * 2.0 - 1.0, tz = nz.rgb * 2.0 - 1.0;
    vec3 wn = normalize(n + 0.9 * (vec3(0.0, tx.y, tx.x) * b.x + vec3(ty.x, 0.0, ty.y) * b.y + vec3(tz.x, tz.y, 0.0) * b.z));
    float rgh = nx.a * b.x + ny.a * b.y + nz.a * b.z;
    vec3 col = a.rgb * tint;
    col *= mix(0.62, 1.1, texture(noise_tex, wpos.xz / 9.0 + wpos.y * 0.07).g);
    float moss = smoothstep(0.42, 0.72, wn.y * 0.8 + (texture(noise_tex, wpos.xz / 5.0).b - 0.5) * 0.7 + (1.0 - a.a) * 0.2) * moss_amount;
    col = mix(col, texture(moss_alb, wpos.xz / 1.7).rgb * vec3(0.46, 0.62, 0.28), moss);
    ALBEDO = col;
    ROUGHNESS = mix(rgh, 0.95, moss);
    SPECULAR = 0.35;
    AO = 0.55 + 0.45 * a.a;
    NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
}
