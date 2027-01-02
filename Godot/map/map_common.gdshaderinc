// Gemeinsame Masken der Arena. arena_map.gd rechnet sie für die Grasverteilung auf der CPU nach.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

// x: Steinpflaster, y: festgetretene Erde, z: Laub
vec3 ground_masks(vec2 p) {
    float r = length(p);
    float n1 = textureLod(noise_tex, p / 46.0, 0.0).r;
    float n2 = textureLod(noise_tex, p / 17.0, 0.0).g;
    float n3 = textureLod(noise_tex, p / 7.0, 0.0).b;
    float plaza = 1.0 - smoothstep(8.3, 8.7, r + (n3 - 0.5) * 1.5);
    float wobble = (n3 - 0.5) * 0.9;
    float north = (1.0 - smoothstep(1.7, 1.95, abs(p.x + sin(p.y * 0.35) * 0.3) + wobble)) * step(p.y, -5.0) * step(-31.0, p.y);
    float fade = (r - 8.0) * 0.16;
    float cross_path = (1.0 - smoothstep(1.45, 1.7, min(abs(p.y), p.y > 0.0 ? abs(p.x) : 9.0) + wobble + fade * n2 * 1.6)) * step(r, 17.5);
    float stone = max(plaza, max(north, cross_path));
    float dirt = smoothstep(0.50, 0.66, n1 * 0.55 + n2 * 0.45 + (1.0 - smoothstep(8.5, 13.0, r)) * 0.26 - smoothstep(20.0, 28.0, r) * 0.3);
    float leaf = smoothstep(0.52, 0.68, n2 * 0.5 + (1.0 - n1) * 0.42 + smoothstep(12.0, 27.0, r) * 0.24);
    return vec3(stone, dirt, leaf);
}
