shader_type spatial;
// alpha_to_coverage + MSAA: glatte Haarspitzen und Stoffkanten statt Treppen
render_mode cull_disabled, alpha_to_coverage, ambient_light_disabled, specular_disabled;

// NEON BREAKERS – Charakter-Shader für die VRoid-Kämpfer.
// Aufbau wie MToon (Licht-/Schattenfarbe je Material), aber mit begrenzter
// Gesamthelligkeit: Haut und heller Stoff behalten in jeder Arena Zeichnung.
#include "res://hero_common.gdshaderinc"

uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool use_normal = false;
uniform float normal_depth : hint_range(0.0, 3.0) = 1.0;
uniform sampler2D shine_tex : source_color, hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 shine_color : source_color = vec4(1.0, 0.95, 0.85, 1.0);
uniform float shine = 0.0;            // Haar-Glanzband
uniform float gloss = 0.0;            // weicher Glanzpunkt (Haut, Schuhe)
uniform float weave = 0.0;            // feine Stoffstruktur aus der Nähe
uniform float shade_shift = 0.0;      // > 0: bleibt länger im Licht (Gesicht)
uniform float shade_soft = 0.05;
uniform float shadow_receive = 1.0;   // Gesicht: Schlagschatten der Haare abschwächen
uniform vec3 terminator = vec3(0.0);  // farbiger Saum an der Schattenkante (Haut)
uniform float key_level = 0.76;
uniform float vertex_ink = 0.0;        // Ausrüstung: Farbe aus den Eckpunkten, Alpha = 1 - Leuchten
uniform float skin = 0.0;              // Haut: Wärme und Sättigung auch in hellem Licht halten
uniform float lift = 0.0;              // schwarzer Stoff: Falten bleiben sichtbar
uniform float wear = 0.0;
// Gesichtszüge (Nase, Mund, Brauen) aus der VRoid-Gesichtstextur hervorheben:
// dunkelt Bereiche unterhalb der Referenz-Hautluminanz gezielt nach.
uniform float face_line_boost : hint_range(0.0, 1.0) = 0.0;   // Stärke 0..1
uniform float face_line_ref = 0.857;  // Luminanz der hellsten Haut (linear)
uniform vec4 face_line_color : source_color = vec4(0.55, 0.36, 0.34, 1.0);

varying vec3 local_pos;
varying float facing_k;

void vertex() {
    local_pos = VERTEX;
}

void fragment() {
    vec4 tex = texture(albedo_tex, UV);
    ALPHA = tex.a;
    ALPHA_SCISSOR_THRESHOLD = 0.5;
    ALPHA_ANTIALIASING_EDGE = 0.35;
    ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(albedo_tex, 0));
    vec3 base = grade(tex.rgb * ink.rgb * mix(vec3(1.0), COLOR.rgb, vertex_ink));
    if (face_line_boost > 0.0) {
        float l = dot(base, vec3(0.299, 0.587, 0.114));
        // Nur deutlich dunklere Zeichnungen (Nase, Mund, Brauen, Lidschatten)
        // werden sanft verstärkt; normale Haut und Hals bleiben unberührt.
        float raw = clamp((face_line_ref - l) / max(face_line_ref, 0.01), 0.0, 1.0);
        float k = smoothstep(0.022, 0.085, raw) * face_line_boost;
        base = mix(base, base * face_line_color.rgb, k);
    }
    base += vec3(0.85, 0.9, 1.15) * lift * (1.0 - smoothstep(0.0, 0.25, max(base.r, max(base.g, base.b))));
    if (skin > 0.0) {
        // VRoid-Haut ist fast weiß; multipliziert mit sich selbst wird sie satter statt dunkler
        vec3 warm = base * mix(vec3(1.0), base / max(max(base.r, max(base.g, base.b)), 0.01), 0.75);
        base = mix(base, warm * vec3(0.93, 0.80, 0.71), skin);
    }
    if (use_normal) {
        NORMAL_MAP = texture(normal_tex, UV).rgb;
        NORMAL_MAP_DEPTH = normal_depth;
    }
    if (weave > 0.0) {
        // Gewebe nur, solange es größer als ein Pixel ist (kein Flimmern)
        vec2 w = UV * 620.0;
        float fade = 1.0 - smoothstep(0.25, 0.7, max(fwidth(w.x), fwidth(w.y)));
        float thread = sin(w.x * 3.14159) * sin(w.y * 3.14159);
        base *= 1.0 + thread * weave * fade;
        base *= 1.0 + (n_noise(local_pos * 34.0) - 0.5) * weave * 0.7;
    }
    if (wear > 0.01) {
        float grime = smoothstep(1.02 - wear * 0.55, 1.12 - wear * 0.45, n_noise(local_pos * 7.0) * 0.6 + n_noise(local_pos * 19.0) * 0.5);
        float scratch = smoothstep(0.90 - wear * 0.10, 0.94, n_noise(vec3(local_pos.x * 60.0 + local_pos.y * 42.0, local_pos.y * 7.0, local_pos.z * 9.0)));
        base = mix(base, base * vec3(0.34, 0.27, 0.26), grime * 0.85);
        base = mix(base, base * vec3(0.30, 0.16, 0.16), scratch * wear * 0.8);
    }
    ALBEDO = base;
    ROUGHNESS = 1.0;
    METALLIC = 0.0;
    vec3 n = normalize(NORMAL);
    vec3 v = normalize(VIEW);
    float ndv = clamp(dot(n, v), 0.0, 1.0);
    facing_k = ndv;
    vec3 e = base * ambient_color * ambient + base * (1.0 - COLOR.a) * vertex_ink * 0.9;
    if (shine > 0.0) {
        float band = texture(shine_tex, UV).r;
        e += shine_color.rgb * band * shine * smoothstep(0.15, 0.85, ndv);
    }
    if (skin > 0.0) {      // Kanten der Haut laufen warm und dunkler aus: Kinn, Nase und Hals bekommen Form
        float turn = smoothstep(0.28, 0.80, 1.0 - ndv) * skin;
        ALBEDO *= mix(vec3(1.0), vec3(0.80, 0.56, 0.52), turn);
        e *= mix(vec3(1.0), vec3(0.86, 0.66, 0.62), turn);
    }
    e += overlay(ndv);
    EMISSION = e;
}

void light() {
    vec3 lc = soften_light(LIGHT_COLOR) * 0.3183;
    float ndl = dot(NORMAL, LIGHT);
    float lit = smoothstep(-shade_soft, shade_soft, ndl + shade_shift - 0.08);
    float second = smoothstep(0.25, 0.75, ndl + shade_shift);      // sanfter Verlauf im Licht
    if (LIGHT_IS_DIRECTIONAL) {
        lc *= key_level / max(max(lc.r, max(lc.g, lc.b)), 1.0);      // Sonnenstärke der Arena normieren
        float k = lit * mix(1.0, smoothstep(0.1, 0.7, ATTENUATION), shadow_receive);
        vec3 tone = mix(shade_color.rgb * 0.72, vec3(mix(0.88, 1.0, second)), k);
        tone += terminator * k * (1.0 - k) * 4.0;
        DIFFUSE_LIGHT = min(DIFFUSE_LIGHT + lc * tone, vec3(light_cap));
        // Gegenlicht-Kante
        float edge = smoothstep(0.55, 0.85, 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0));
        SPECULAR_LIGHT += lc * ATTENUATION * edge * smoothstep(0.0, 0.5, ndl) * rim_strength * 0.5;
    } else {
        DIFFUSE_LIGHT = min(DIFFUSE_LIGHT + lc * ATTENUATION * lit * 0.55, vec3(light_cap));
        float edge = smoothstep(0.5, 0.9, 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0));
        SPECULAR_LIGHT += min(lc * ATTENUATION, vec3(0.8)) * edge * lit * rim_strength * 0.4;
    }
    if (gloss > 0.001) {
        float ndh = max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0);
        SPECULAR_LIGHT += min(lc * ATTENUATION, vec3(1.0)) * smoothstep(0.0, 1.0, pow(ndh, 42.0)) * gloss * lit;
    }
}
