shader_type spatial;
// Iris, Glanzpunkt, Brauen, Wimpern: dünne Ebenen über dem Gesicht.
// Weich überblendet und fast lichtunabhängig, damit der Blick immer klar bleibt.
render_mode unshaded, cull_disabled, depth_draw_never;
#include "res://hero_common.gdshaderinc"

uniform float glow = 1.0;
uniform float depth_bias = 0.03;   // Meter Richtung Kamera, damit die Ebenen vor der Haut liegen

void vertex() {
    // VRoid-Gesichtsebenen liegen exakt auf der Haut -> leichter Tiefen-Vorzug
    // verhindert Z-Fighting bzw. ein Verdecken durch die Haut.
    vec4 vp = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
    vp.xyz += normalize(-vp.xyz) * depth_bias;
    POSITION = PROJECTION_MATRIX * vp;
}

void fragment() {
    vec4 tex = texture(albedo_tex, UV);
    ALBEDO = grade(tex.rgb * ink.rgb) * glow + overlay(clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0)) * 0.4;
    ALPHA = tex.a;
}
