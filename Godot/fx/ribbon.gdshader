shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

// Energiebänder: Blitze, Schnitte, Kometenschweife. UV.x quer, UV.y entlang des Bandes.
uniform vec4 color : source_color = vec4(0.3, 0.95, 0.9, 1.0);
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform float strength = 1.0;                       // im laufenden Kampf gedämpft, damit die Figuren lesbar bleiben
uniform float grow : hint_range(0.0, 1.0) = 1.0;    // wie weit das Band schon gezeichnet ist
uniform float flicker = 0.0;
uniform float taper = 0.0;                          // 1 = zu beiden Enden spitz

void fragment() {
    float across = abs(UV.x * 2.0 - 1.0);
    float width = mix(1.0, sin(clamp(UV.y, 0.0, 1.0) * 3.14159), taper);
    across = across / max(width, 0.02);
    float core = smoothstep(0.34, 0.10, across);
    float glow = pow(clamp(1.0 - across, 0.0, 1.0), 2.2);
    float shown = step(UV.y, grow);
    float pulse = 1.0 - flicker * step(0.55, fract(sin(floor(TIME * 34.0) * 12.9898) * 43758.5));
    ALBEDO = mix(color.rgb * 1.5, vec3(2.0), core);
    ALPHA = clamp((glow * 0.75 + core) * fade * strength * shown * pulse, 0.0, 1.0);
}
