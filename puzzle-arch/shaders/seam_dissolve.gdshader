shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform float dissolve_progress : hint_range(0.0, 1.0) = 1.0;
uniform vec3 seam_color : source_color = vec3(0.35, 0.85, 1.0);
uniform float seam_width : hint_range(0.01, 0.25) = 0.06;
uniform vec3 albedo : source_color = vec3(0.8, 0.8, 0.8);
uniform float roughness : hint_range(0.0, 1.0) = 0.5;

// Procedural noise function (no external texture required)
float random(vec2 st) {
    return fract(sin(dot(st.xy, vec2(12.9898, 78.233))) * 43758.5453123);
}

float noise(vec2 st) {
    vec2 i = floor(st);
    vec2 f = fract(st);

    float a = random(i);
    float b = random(i + vec2(1.0, 0.0));
    float c = random(i + vec2(0.0, 1.0));
    float d = random(i + vec2(1.0, 1.0));

    vec2 u = f * f * (3.0 - 2.0 * f);

    return mix(a, b, u.x) + (c - a) * u.y * (1.0 - u.x) + (d - b) * u.x * u.y;
}

void fragment() {
    // Procedural noise based on UV or world coordinates
    float n = noise(UV * 8.0);
    
    // Compare dissolve progress with noise
    float threshold = dissolve_progress * 1.05 - 0.025;
    float diff = n - threshold;
    
    if (dissolve_progress < 1.0 && diff < 0.0) {
        discard;
    }
    
    ALBEDO = albedo;
    ROUGHNESS = roughness;
    
    // Seam glow emission at the edge
    if (dissolve_progress < 1.0 && diff < seam_width && diff >= 0.0) {
        float emission_factor = 1.0 - (diff / seam_width);
        EMISSION = seam_color * emission_factor * 3.0;
    }
}
