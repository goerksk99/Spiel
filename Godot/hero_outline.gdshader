shader_type spatial;
// Feine Kontur: folgt der Textur-Transparenz (Haare!), ist ein dunkler Ton der
// Materialfarbe statt Schwarz und bleibt auf jede Entfernung gleich dünn.
render_mode unshaded, cull_front, shadows_disabled;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mask_tex : hint_default_white, filter_linear;
uniform vec4 ink : source_color = vec4(1.0);
uniform float darkness : hint_range(0.0, 1.0) = 0.26;
uniform float width = 0.0036;         // Meter
uniform vec4 team_color : source_color = vec4(0.0);
uniform float team_edge = 0.0;        // 0: dunkle Kontur, 1: leuchtende Teamkontur
uniform float push_back = 0.0;        // Haare: innere Linien hinter die Strähnen schieben

void vertex() {
    float mask = textureLod(mask_tex, UV, 0.0).r;
    vec4 view_pos = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
    float scale = abs(PROJECTION_MATRIX[1][1]) * 0.5;
    float depth = PROJECTION_MATRIX[3][3] == 0.0 ? max(-view_pos.z, 0.05) : 1.0;
    // Breite im Bild zwischen ~0.7 und ~2 Pixeln (bei 1080p) halten
    // Die Teamkontur ist etwas kräftiger und bleibt auch in der Ferne sichtbar
    float w = clamp(width * scale / depth * (1.0 + team_edge * 0.6), 0.0007 + 0.0011 * team_edge, 0.0019 + 0.0009 * team_edge) * depth / scale;
    vec3 n = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
    view_pos.xyz += n * w * mask;
    view_pos.xyz += normalize(view_pos.xyz) * push_back;
    POSITION = PROJECTION_MATRIX * view_pos;
}

void fragment() {
    vec4 tex = texture(albedo_tex, UV);
    ALPHA = tex.a;
    ALPHA_SCISSOR_THRESHOLD = 0.5;
    vec3 c = tex.rgb * ink.rgb;
    ALBEDO = mix(c * c * darkness + vec3(0.006, 0.004, 0.012), team_color.rgb, team_edge * 0.85);
}
