shader_type canvas_item;

// Bildschirm-Effekte für den Kampf (liegt unter dem HUD): radiale Unschärfe und
// Farbsaum bei harten Treffern, Vignette, Aufladungs-Tönung, Schwarz-Weiß-Impact.
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform vec2 center = vec2(0.5, 0.5);
uniform float blur : hint_range(0.0, 1.0) = 0.0;
uniform float fringe : hint_range(0.0, 1.0) = 0.0;
uniform float vignette : hint_range(0.0, 1.0) = 0.34;
uniform vec4 tint : source_color = vec4(0.3, 0.9, 0.9, 1.0);
uniform float tint_amount : hint_range(0.0, 1.0) = 0.0;
uniform float glitch : hint_range(0.0, 1.0) = 0.0;
uniform float impact_frame : hint_range(0.0, 1.0) = 0.0;

float hash(float n) { return fract(sin(n * 91.17) * 43758.5453); }

void fragment() {
    vec2 uv = SCREEN_UV;
    if (glitch > 0.01) {      // Jinx: verschobene Bildzeilen
        float row = floor(uv.y * 26.0), t = floor(TIME * 26.0);
        uv.x += (hash(row + t * 1.3) - 0.5) * 0.14 * glitch * step(1.0 - glitch * 0.55, hash(row * 2.7 + t));
    }
    vec2 dir = uv - center;
    float edge = smoothstep(0.06, 0.62, length(dir));
    vec3 col = vec3(0.0);
    if (blur > 0.004) {
        for (int i = 0; i < 9; i++) {
            col += textureLod(screen_tex, uv - dir * (float(i) / 8.0) * blur * 0.16 * edge, 0.0).rgb;
        }
        col /= 9.0;
    } else {
        col = textureLod(screen_tex, uv, 0.0).rgb;
    }
    if (fringe > 0.004) {
        vec2 o = dir * fringe * 0.022 * edge;
        col.r = mix(col.r, textureLod(screen_tex, uv - o, 0.0).r, 0.8);
        col.b = mix(col.b, textureLod(screen_tex, uv + o, 0.0).b, 0.8);
    }
    if (glitch > 0.01) {
        float slip = 0.010 * glitch;
        col.r = mix(col.r, textureLod(screen_tex, uv + vec2(slip, 0.0), 0.0).r, 0.9);
        col.b = mix(col.b, textureLod(screen_tex, uv - vec2(slip, 0.0), 0.0).b, 0.9);
    }
    float luma = dot(col, vec3(0.299, 0.587, 0.114));
    // Overdrive: Umgebung dunkler und in Kämpferfarbe, helle Energie bleibt stehen
    vec3 mood = mix(vec3(luma), col, 0.55) * mix(vec3(0.62), tint.rgb, 0.45);
    col = mix(col, mood, tint_amount * edge * (1.0 - smoothstep(0.75, 1.0, luma)));
    // Impact-Frame: harter Schwarz-Weiß-Kontrast mit Kämpferfarbe im Licht
    float ink = smoothstep(0.34, 0.42, luma);
    col = mix(col, mix(vec3(0.02, 0.02, 0.05), mix(vec3(1.0), tint.rgb, 0.18), ink) * 0.92, impact_frame);
    float v = smoothstep(0.38, 0.95, length((SCREEN_UV - 0.5) * vec2(1.2, 1.0)));
    col *= 1.0 - v * vignette;
    COLOR = vec4(col, 1.0);
}
