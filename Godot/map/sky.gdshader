shader_type sky;
// HDRI-Wolken, neu eingefärbt: Gold am Horizont, Rosa, darüber tiefes Blauviolett.
uniform sampler2D panorama : source_color, filter_linear, repeat_enable, hint_default_black;
uniform sampler2D noise_tex : filter_linear, repeat_enable;
uniform vec3 sun_dir = vec3(0.0, 0.2, -1.0);
uniform vec3 horizon : source_color = vec3(1.0, 0.62, 0.38);
uniform vec3 middle : source_color = vec3(0.88, 0.50, 0.46);
uniform vec3 zenith : source_color = vec3(0.17, 0.30, 0.56);
uniform vec3 ground : source_color = vec3(0.30, 0.20, 0.22);
uniform float turn = 0.0;
uniform float energy = 1.0;
uniform float tension : hint_range(0.0, 1.0) = 0.0;   // Sturm: dunkler, glutrot

float bank(vec2 q) {
    return texture(noise_tex, q * vec2(0.055, 0.075)).g * 0.62 + texture(noise_tex, q * vec2(0.16, 0.21) + 0.4).b * 0.30 + texture(noise_tex, q * 0.42).b * 0.08;
}

void sky() {
    vec3 d = EYEDIR;
    vec2 uv = vec2(atan(d.x, -d.z) / TAU + 0.5 - turn, acos(clamp(d.y, -1.0, 1.0)) / PI);
    uv.y = min(uv.y, 0.485);
    vec3 pano = texture(panorama, uv).rgb;
    float cloud = dot(pano, vec3(0.3, 0.5, 0.2));
    cloud = cloud / (1.0 + cloud * 1.1);                  // Sonnenbereich zähmen
    float up = clamp(d.y, 0.0, 1.0);
    vec3 grad = mix(horizon, middle, smoothstep(0.0, 0.16, up));
    grad = mix(grad, zenith, smoothstep(0.08, 0.42, up));
    vec3 lit = mix(vec3(1.0, 0.60, 0.52), vec3(1.0, 0.80, 0.62), smoothstep(0.3, 0.0, up));
    vec3 col = grad * mix(0.62, 1.0, smoothstep(0.02, 0.35, cloud));
    // Gemalte Wolkenbänke, zur Sonne hin mit hellem Saum
    vec2 q = d.xz / (up + 0.16);
    vec2 to_sun = normalize(sun_dir.xz) * 0.35;
    float n0 = bank(q), n1 = bank(q + to_sun);
    float c = smoothstep(0.50, 0.72, n0) * smoothstep(0.0, 0.07, up);
    float rim = clamp((n0 - n1) * 3.2 + 0.42, 0.0, 1.0);
    vec3 dark = mix(vec3(0.55, 0.34, 0.42), vec3(0.30, 0.30, 0.50), smoothstep(0.05, 0.5, up));
    col = mix(col, mix(dark, lit * 1.15, rim), c * 0.88);
    float s = max(dot(d, normalize(sun_dir)), 0.0);
    vec3 glow = vec3(1.0, 0.55, 0.25) * pow(s, 7.0) * 0.17 + vec3(1.0, 0.74, 0.42) * pow(s, 60.0) * 0.30 + vec3(1.0, 0.9, 0.7) * smoothstep(0.9988, 0.9996, s) * 1.1;
    vec3 storm = mix(vec3(0.07, 0.035, 0.10), vec3(0.72, 0.17, 0.10), smoothstep(0.30, 0.0, up) * 0.85 + c * rim * 0.30);
    storm *= mix(1.0, 0.55, c * (1.0 - rim));
    col = mix(col, storm, tension * 0.9);
    col += glow * (1.0 - tension * 0.55);
    col = mix(col, mix(ground, horizon * 0.7, 0.5), smoothstep(0.0, -0.10, d.y));
    COLOR = col * energy;
}
