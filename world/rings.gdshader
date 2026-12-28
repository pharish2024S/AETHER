shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;
#include "res://world/ring_profile.gdshaderinc"

void fragment() {
    vec4 band = profile(length(local_point.xz));
    // Transform the oblate planet to a unit sphere for the sun ray test.
    vec3 ray = normalize(local_sun / vec3(1.0, polar_ratio, 1.0));
    float t = max(0.0, -dot(local_point, ray));
    float miss = length(local_point + t * ray);
    float sunlit = smoothstep(0.991, 1.009, miss);
    float incidence = sqrt(abs(local_sun.y));
    float brightness = mix(0.074, 0.61 + 0.39 * incidence, sunlit);
    ALBEDO = band.rgb * brightness * (0.71 + 0.29 * band.a);
    ALPHA = band.a;
}
