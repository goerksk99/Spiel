shader_type spatial;
// Waldboden der Arena: Gras/Moos, Erde, Laub und Steinpflaster nach Höhe ineinander
// geblendet, dazu Pfützen. Alles aus Weltkoordinaten, daher keine sichtbaren Kacheln.
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://map/map_common.gdshaderinc"

uniform sampler2D moss_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss_nrm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D leaves_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D leaves_nrm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel_nrm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_nrm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_rgh : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cliff_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float wetness = 1.0;

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
    wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    wnrm = NORMAL;
}

void layer(sampler2D alb, sampler2D nrm, vec2 uv, float k, out vec4 a, out vec4 n) {
    // zwei gedrehte Maßstäbe mischen: bricht die Wiederholung
    vec2 uv2 = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * uv * 0.43 + 0.37;
    a = mix(texture(alb, uv), texture(alb, uv2), k);
    n = mix(texture(nrm, uv), texture(nrm, uv2), k);
}

void fragment() {
    vec2 p = wpos.xz;
    vec3 m = ground_masks(p);
    float macro = texture(noise_tex, p / 61.0).g;
    float fine = texture(noise_tex, p / 3.1).b;
    float k = smoothstep(0.35, 0.65, texture(noise_tex, p / 11.0).g);
    vec4 ga, gn, la, ln, da, dn;
    layer(moss_alb, moss_nrm, p / 3.4, k, ga, gn);
    layer(leaves_alb, leaves_nrm, p / 2.9, k, la, ln);
    layer(gravel_alb, gravel_nrm, p / 2.6, k, da, dn);
    vec2 suv = p / 3.3;
    vec3 sa = texture(stone_alb, suv).rgb;
    vec3 sn = texture(stone_nrm, suv).rgb;
    float sr = texture(stone_rgh, suv).r;
    float sl = dot(sa, vec3(0.33));
    float stone_h = smoothstep(0.04, 0.28, sl);      // dunkle Fugen liegen tiefer

    // Farben auf die Arena abstimmen: sattes Moos, glühendes Herbstlaub, warme Erde
    ga.rgb = mix(ga.rgb * vec3(0.52, 0.66, 0.34), ga.rgb * vec3(0.80, 0.74, 0.34), macro);
    la.rgb = la.rgb * mix(vec3(1.25, 0.50, 0.24), vec3(1.35, 0.82, 0.30), fine);
    da.rgb *= vec3(1.05, 0.86, 0.70);
    sa = pow(sa, vec3(0.8)) * mix(vec3(0.86, 0.88, 0.98), vec3(1.16, 1.10, 1.04), macro);

    // Höhenblendung
    float wg = 0.55 + ga.a * 0.5;
    float wd = (m.y * 1.25 + da.a * 0.35 * m.y) * (1.0 - m.x * 0.5);
    float wl = m.z * (0.72 + la.a * 0.75);
    float ws = m.x * (0.95 + stone_h * 1.1);
    wg *= 1.0 - m.x * 0.35 - m.y * 0.55;
    float top = max(max(wg, wd), max(wl, ws)) - 0.16;
    vec4 w = max(vec4(wg, wd, wl, ws) - top, 0.0);
    w /= dot(w, vec4(1.0));
    vec3 alb = ga.rgb * w.x + da.rgb * w.y + la.rgb * w.z + sa * w.w;
    vec3 nrm = gn.rgb * w.x + dn.rgb * w.y + ln.rgb * w.z + sn * w.w;
    float rgh = gn.a * w.x + dn.a * w.y + ln.a * w.z + sr * w.w;

    // Hänge außerhalb: Fels tritt hervor
    float slope = smoothstep(0.30, 0.55, 1.0 - wnrm.y);
    vec3 rock = texture(cliff_alb, vec2(p.x + p.y, wpos.y) / 5.0).rgb * vec3(0.62, 0.60, 0.66);
    alb = mix(alb, rock, slope);
    alb *= mix(0.72, 1.12, texture(noise_tex, p / 27.0).r);

    // Kampfbereich beruhigen: weniger Sprenkel, damit sich Figuren vom Boden abheben.
    // Die grobe Zeichnung (Wege, Laubflächen) bleibt, nur das Kleinmuster tritt zurück.
    float arena = 1.0 - smoothstep(15.0, 23.0, length(p));
    float far = smoothstep(3.0, 9.0, length(VERTEX));
    vec3 calm = textureLod(moss_alb, p / 3.4, 7.0).rgb * mix(vec3(0.52, 0.66, 0.34), vec3(0.80, 0.74, 0.34), macro) * w.x
        + textureLod(gravel_alb, p / 2.6, 7.0).rgb * vec3(1.05, 0.86, 0.70) * w.y
        + textureLod(leaves_alb, p / 2.9, 7.0).rgb * vec3(1.15, 0.58, 0.28) * w.z + sa * w.w;
    alb = mix(alb, calm * mix(0.80, 1.05, texture(noise_tex, p / 27.0).r), arena * (1.0 - slope) * mix(0.35, 0.68, far));
    alb = mix(alb, vec3(dot(alb, vec3(0.3, 0.55, 0.15))), arena * 0.14) * (1.0 - arena * 0.10);

    // Pfützen in Senken von Erde und Pflaster
    float pool = smoothstep(0.80, 0.86, texture(noise_tex, p / 14.0 + 0.31).g + (1.0 - stone_h) * 0.05 * m.x);
    pool *= clamp(m.x + m.y, 0.0, 1.0) * (1.0 - w.z) * (1.0 - smoothstep(18.0, 24.0, length(p))) * step(0.9, wnrm.y) * wetness * (1.0 - arena * 0.55);
    float damp = smoothstep(0.68, 0.84, texture(noise_tex, p / 14.0 + 0.31).g) * wetness * (1.0 - slope);
    alb *= 1.0 - damp * 0.28 - pool * 0.34;
    rgh = mix(rgh, rgh * 0.72, damp);
    rgh = mix(rgh, 0.05, pool);
    nrm = mix(nrm, vec3(0.5, 0.5, 1.0), pool * 0.96);

    ALBEDO = alb;
    ROUGHNESS = clamp(rgh, 0.04, 1.0);
    SPECULAR = mix(0.18, 0.55, pool);
    // Weltnormale aus der Normalmap (Boden ist nahezu eben: x->X, y->-Z)
    vec3 t = nrm * 2.0 - 1.0;
    vec3 wn = normalize(vec3(t.x * 1.1, 0.0, -t.y * 1.1) + wnrm * max(t.z, 0.35));
    NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
    AO = mix(1.0, 0.55 + 0.45 * stone_h, w.w) * mix(0.75, 1.0, la.a * w.z + (1.0 - w.z));
}
