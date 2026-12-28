// Coordinates in equatorial radii, matching the NASA Saturn mesh.
uniform sampler2D ring_map : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 local_sun = vec3(1.0, 0.0, 0.0);
uniform float polar_ratio = 1.0;
varying vec3 local_point;

vec4 profile(float radius) {
    float u = (radius - 1.232301) / (2.330901 - 1.232301);
    vec4 band = texture(ring_map, vec2(u, 0.5));
    // Preserve the Cassini Division at small screen sizes.
    float division = smoothstep(1.948, 1.958, radius) * (1.0 - smoothstep(2.018, 2.030, radius));
    band.a *= (1.0 - 0.74 * division) * smoothstep(0.0, 0.02, u) * (1.0 - smoothstep(0.98, 1.0, u));
    return band;
}

void vertex() {
    local_point = VERTEX;
}
