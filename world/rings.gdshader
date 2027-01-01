shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;
#include "res://world/ring_profile.gdshaderinc"

uniform bool cinema = false;
uniform float sun_radius_ratio;

uniform bool enhanced = false;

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
    if (enhanced) {
        // Resolve the measured radial profile more clearly at close range.
        float r = length(local_point.xz);
        float delta = max(fwidth(r),0.002);
        vec4 average = 0.5*(profile(r-delta)+profile(r+delta));
        vec3 edges = clamp(band.rgb-average.rgb,vec3(-0.14),vec3(0.14));
        ALBEDO = clamp(ALBEDO+0.46*edges*brightness,0.0,1.0);
    }
    ALPHA = band.a;
    if (cinema) {
        // Looking through the ring plane increases the optical depth.
        // Derive the plane normal in view space from the frame transform.
        float incidence_view = dot(normalize(MODEL_MATRIX[1].xyz),mat3(INV_VIEW_MATRIX)*VIEW);
        float path = min(3.8,1.0/max(0.13,abs(incidence_view)));
        float opacity = 1.0-pow(max(0.0,1.0-band.a),path);
        float gap = smoothstep(1.94,1.96,length(local_point.xz))*(1.0-smoothstep(2.01,2.04,length(local_point.xz)));
        ALPHA = mix(band.a,opacity,0.68*(1.0-gap));
        float reflected = smoothstep(-0.005,0.005,incidence_view*local_sun.y);
        vec3 transmitted = vec3(1.0,0.82,0.61)*(1.0-0.67*band.a);
        ALBEDO *= mix(transmitted,vec3(1.09,1.045,0.985),reflected);
        ALBEDO += band.rgb*fill*vec3(0.38,0.28,0.17)*(1.0-sunlit);
    }
}
