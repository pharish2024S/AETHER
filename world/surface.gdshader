shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D surface_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D night_map : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D cloud_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D relief : filter_linear_mipmap, repeat_enable;
uniform int kind = 0; // 1 Moon, 2 Jupiter, 3 Io, 4 Europa, 5 Ganymede, 6 Callisto
uniform bool detailed = true;
uniform float phase = 0.0;
uniform bool earth = false;
uniform float drift = 0.0;
uniform vec3 sun_dir = vec3(0.0, 0.0, 1.0);
uniform float sun_angle = 0.00465;
// xyz is center offset, w is radius, in units of the receiving body's radius.
uniform vec4 blocker0 = vec4(0.0);
uniform vec4 blocker1 = vec4(0.0);
uniform vec4 blocker2 = vec4(0.0);
uniform vec4 blocker3 = vec4(0.0);

float shadow(vec4 occ, vec3 p, vec3 light_dir) {
    if (occ.w <= 0.0) { return 0.0; }
    vec3 delta = occ.xyz - p;
    float depth = dot(delta, light_dir);
    if (depth <= 0.0) { return 0.0; }
    float miss = length(delta - depth * light_dir);
    float penumbra = max(depth * sun_angle, 0.0001);
    float coverage = min(1.0, occ.w / penumbra);
    return coverage * coverage * (1.0 - smoothstep(abs(occ.w - penumbra), occ.w + penumbra, miss));
}

uniform vec3 shape = vec3(1.0);

void vertex() {
    if (kind == 7) {
        VERTEX *= shape;
        NORMAL = normalize(NORMAL / shape);
    }
}

void fragment() {
    vec3 n = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
    vec3 v = normalize(mat3(INV_VIEW_MATRIX) * VIEW);
    float mu = dot(n, sun_dir);
    float cover = max(max(shadow(blocker0,n,sun_dir), shadow(blocker1,n,sun_dir)),
                      max(shadow(blocker2,n,sun_dir), shadow(blocker3,n,sun_dir)));
    float direct = sqrt(max(mu,0.0)) * (1.0 - 0.96 * cover);
    vec2 sample_uv = UV;
    // Mipmaps handle image scale. Skip fine shading on small disks.
    bool fine = detailed && length(fwidth(n)) < 0.095;
    if (kind == 2) {
        sample_uv.x += 0.286;
        float lat = (UV.y-0.5)*3.14159265;
        float west = cos(lat*18.0) + 0.47*sin(lat*47.0);
        float flow = 0.0034*sin(phase+west) + 0.0017*west*sin(phase*2.0);
        float spot_dist = length((vec2(fract(sample_uv.x),UV.y)-vec2(0.365,0.612))*vec2(1.8,1.0));
        sample_uv.x += flow*smoothstep(0.04,0.11,spot_dist);
    }
    vec3 base = texture(surface_map,sample_uv).rgb;
    if (kind == 2) {
        vec2 spot = (vec2(fract(sample_uv.x),UV.y)-vec2(0.365,0.612))*vec2(1.8,1.0);
        base *= mix(vec3(1.03,0.98,0.91),vec3(1.10,0.77,0.62),1.0-smoothstep(0.019,0.052,length(spot)));
    }
    if (kind > 0 && kind != 2 && kind != 8) {
        if (fine) {
            // Height gradients use LOLA for our Moon and an illustrative
            // contrast proxy for the Galilean moons. Preserve spherical limbs.
            vec2 step_uv = 1.0/vec2(textureSize(relief,0));
            float u = texture(relief,UV+vec2(step_uv.x,0.0)).r-texture(relief,UV-vec2(step_uv.x,0.0)).r;
            float w = texture(relief,UV+vec2(0.0,step_uv.y)).r-texture(relief,UV-vec2(0.0,step_uv.y)).r;
            float gain = kind == 1 ? 4.7 : (kind == 4 ? 0.76 : 0.49);
            vec3 normal_detail = normalize(NORMAL - gain*(u*TANGENT - w*BINORMAL));
            float slope = dot(mat3(INV_VIEW_MATRIX)*normal_detail,sun_dir);
            direct = sqrt(max(0.0,slope))*smoothstep(-0.09,0.09,mu)*(1.0-0.96*cover);
        }
        if (kind == 1) {
            base = max(vec3(0.0), (base - vec3(0.48))*1.015 + vec3(0.385));
        } else if (kind == 4) {
            float ice = smoothstep(0.47,0.79,base.b);
            float glint = pow(max(dot(n,normalize(sun_dir+v+vec3(0.00001))),0.0),54.0);
            base = base*vec3(0.96,1.0,1.06) + ice*vec3(0.015,0.053,0.085) + ice*glint*0.18;
        } else if (kind == 5) {
            base = (base - vec3(0.43))*1.15 + vec3(0.43);
        } else if (kind == 6) {
            base = base * vec3(0.94,0.97,1.03) + 0.08*smoothstep(0.65,0.89,base.r);
        }
    }
    vec3 color = base * (0.155 + direct * 0.99);
    if (kind == 3 && fine) {
        // Stylized emission in a subset of dark volcanic features on Io.
        float vent = (1.0-smoothstep(0.09,0.255,max(base.r,base.g))) * smoothstep(0.16,0.23,UV.y)*(1.0-smoothstep(0.77,0.84,UV.y));
        float pulse = 0.62+0.29*sin(phase*3.0+UV.x*134.0+UV.y*53.0);
        color += vec3(1.0,0.26,0.027)*vent*pulse*(1.0-0.82*direct);
    }
    if (kind == 2) {
        float edge = pow(clamp(1.0-dot(v,n),0.0,1.0),3.6);
        color += vec3(0.19,0.155,0.1)*edge*smoothstep(-0.14,0.5,mu);
    }
    if (earth) {
        vec2 uv = UV + vec2(drift,0.0);
        float cloud = smoothstep(0.02,0.85,texture(cloud_map,uv).r);
        float shade = texture(cloud_map,uv+vec2(0.0015,-0.001)).r;
        vec3 night = texture(night_map,UV).rgb;
        float lit = smoothstep(-0.12,0.12,mu);
        // Blue dominance is a visual ocean mask, not a land classification.
        float water = smoothstep(0.025,0.14,base.b-max(base.r,base.g));
        float facing = clamp(dot(n,v),0.0,1.0);
        float horizon = 1.0 - facing;
        vec3 day = base * mix(vec3(1.03,1.06,1.04),vec3(1.02,1.04,0.93),water);
        day *= 1.0 - 0.32 * shade;
        vec3 halfway = normalize(sun_dir + v + vec3(0.00001));
        float gleam = pow(clamp(dot(n,halfway),0.0,1.0),105.0);
        float reflection = water * gleam * (0.23 + 0.32*horizon*horizon);
        day += vec3(0.97,0.97,1.0) * reflection;
        color = (0.04 + direct) * mix(day,vec3(1.01),cloud);
        color += night * (1.0 - lit) * (1.0 - 0.58*cloud) * 1.36;
        // Blend toward sunlit haze at shallow viewing angles without clipping ice.
        float rim = horizon*horizon*horizon;
        float twilight = 1.0 - smoothstep(0.0,0.18,abs(mu));
        float skylight = smoothstep(-0.18,0.35,mu) * (1.0-0.96*cover);
        vec3 sky = mix(vec3(0.32,0.63,0.97),vec3(0.93,0.49,0.26),twilight);
        color = mix(color,sky,rim*(0.025 + 0.67*skylight));
    }
    if (kind == 8) {
        float limb = pow(1.0 - max(0.0,dot(n,v)),2.4);
        color += vec3(0.44,0.60,0.84) * limb * smoothstep(-0.38,0.4,mu);
    }
    ALBEDO = color;
}
