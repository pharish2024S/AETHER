shader_type spatial;
render_mode unshaded, cull_back;
#include "res://world/ring_profile.gdshaderinc"

uniform bool cinema = false;
uniform sampler2D surface_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool detailed = true;
uniform bool rocky = false;
uniform bool ringed = false;
uniform vec3 haze = vec3(0.0);
uniform float phase = 0.0;

#include "res://world/weather.gdshaderinc"

uniform bool enhanced = false;

void fragment() {
    vec3 axis_scale = vec3(1.0, polar_ratio, 1.0);
    vec3 p = normalize(local_point / axis_scale) * axis_scale;
    vec3 normal_local = normalize(p / (axis_scale * axis_scale));
    float facing = max(dot(normalize(NORMAL), VIEW), 0.0);
    float mu = dot(normal_local, local_sun);
    vec2 coord = UV;
    bool close_up = detailed && length(fwidth(p)) < 0.055;
    if (!rocky && close_up && !cinema) {
        // Slight differential drift, illustrative rather than measured winds.
        coord.x += 0.007 * sin(phase + p.y * 17.0) * cos(p.y * 9.0);
    }
    vec3 base = texture(surface_map, coord).rgb;
    if (cinema && close_up && !rocky) {
        base = storm_color(coord,false);
    } else if (enhanced && close_up) {
        vec3 broad = texture(surface_map,coord,1.3).rgb;
        base = clamp(base+clamp((base-broad)*0.36,vec3(-0.04),vec3(0.04)),0.0,1.0);
    }
    float diffuse = mu;
    if (rocky && close_up) {
        vec2 texel = 1.0 / vec2(textureSize(surface_map, 0));
        vec3 east = normalize(vec3(p.z, 0.0, -p.x) + vec3(0.000001, 0.0, 0.0));
        vec3 south = cross(east, normal_local);
        float dx = texture(surface_map, coord + vec2(texel.x, 0.0)).r - texture(surface_map, coord - vec2(texel.x, 0.0)).r;
        float dy = texture(surface_map, coord + vec2(0.0, texel.y)).r - texture(surface_map, coord - vec2(0.0, texel.y)).r;
        diffuse = dot(normalize(normal_local - 1.3 * (east * dx + south * dy)), local_sun);
    }
    float transmission = 1.0;
    if (ringed && abs(local_sun.y) > 0.0001) {
        float t = -p.y / local_sun.y;
        vec4 band = profile(length(p.xz + local_sun.xz * t));
        if (t > 0.0) {
            transmission = 1.0 - 0.87 * band.a;
        }
    }
    float direct = smoothstep(-0.065, 0.13, mu) * transmission;
    float light = mix(0.15, 1.045, pow(max(diffuse, 0.0), 0.66));
    float rim = pow(1.0 - min(facing, 1.0), 3.2);
    if (enhanced && !rocky) {
        // A soft limb darkens the cloud deck as its projected depth grows.
        light *= mix(0.76,1.0,sqrt(clamp(facing,0.0,1.0)));
    }
    ALBEDO = base * (0.036 + light * direct) + haze * rim * smoothstep(-0.22, 0.55, mu) * transmission;
    if (cinema && close_up) {
        float limb = 1.0-clamp(facing,0.0,1.0);
        float air = smoothstep(-0.17,0.45,mu)*transmission;
        if (rocky) {
            float ls = max(mu,0.0)/(max(mu,0.0)+facing+0.04);
            ALBEDO += base*ls*0.18+0.43*haze*limb*limb*air;
        } else {
            ALBEDO *= 1.0-0.22*limb*limb;
            ALBEDO += 0.53*haze*limb*limb*air;
            if (ringed) {
                // Faint, warm light reflected onto the planet by the rings.
                float equator = exp(-abs(p.y)*4.0);
                ALBEDO += vec3(0.16,0.123,0.080)*equator*(1.0-direct);
            }
        }
    }
}
