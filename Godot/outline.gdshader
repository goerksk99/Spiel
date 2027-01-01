shader_type spatial;
render_mode unshaded, cull_front;

// Inverted-Hull-Anime-Outline als next_pass des Toon-Materials.
uniform vec4 outline_color : source_color = vec4(0.025, 0.03, 0.075, 1.0);
uniform float thickness = 0.018;

void vertex() {
    VERTEX += NORMAL * thickness;
}

void fragment() {
    ALBEDO = outline_color.rgb;
}
