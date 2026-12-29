shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;
#include "res://world/ring_profile.gdshaderinc"

uniform float sun_radius_ratio;

void fragment() {
    vec4 band = profile(length(local_point.xz));
    // Transform the oblate planet to a unit sphere for the sun ray test.
    vec3 ray = normalize(local_sun / vec3(1.0, polar_ratio, 1.0));
    float t = max(0.0, -dot(local_point, ray));
    float miss = length(local_point + t * ray);
    // Approximate the solar disk at the ring and filter subpixel shadows.
    float width = max(t * sun_radius_ratio, clamp(0.75*fwidth(miss),0.0001,0.065));
    float sunlit = smoothstep(1.0-width,1.0+width,miss);
    float incidence = sqrt(abs(local_sun.y));
    // A small, illustrative warm fill keeps the icy bands visible in shadow.
    float fill = 0.055 + 0.19 / max(dot(local_point,local_point),1.0);
    vec3 brightness = mix(vec3(1.0,0.90,0.79)*fill,vec3(0.61+0.39*incidence),sunlit);
    ALBEDO = band.rgb * brightness * (0.71 + 0.29 * band.a);
    ALPHA = band.a;
}
