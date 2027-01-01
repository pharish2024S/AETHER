shader_type spatial;
render_mode unshaded, cull_back;

uniform bool cinema = false;
uniform sampler2D surface_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D night_map : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D cloud_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D relief : filter_linear_mipmap, repeat_enable;
uniform int kind = 0; // 1 Moon, 2 Jupiter, 3 Io, 4 Europa, 5 Ganymede, 6 Callisto
uniform bool detailed = true;
uniform float phase = 0.0;
uniform bool pluto = false;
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

#include "res://world/weather.gdshaderinc"

uniform bool enhanced = false;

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
        if (!cinema) { sample_uv.x += flow*smoothstep(0.04,0.11,spot_dist); }
    }
    if (pluto) {
        // Illustrative prime meridian chosen to show the heart on arrival.
        sample_uv.x -= 0.13;
        sample_uv.y = clamp(UV.y,0.005,0.99);
    }
    vec3 base = texture(surface_map,sample_uv).rgb;
    if (cinema && fine && kind == 2) {
        base = storm_color(sample_uv,true);
    } else if (enhanced && fine && !pluto) {
        // Local contrast from the adjacent mip. Keep the boost bounded near
        // high-contrast ice, limb pixels and shadowed craters.
        vec3 soft = texture(surface_map,sample_uv,1.15).rgb;
        base = clamp(base + clamp((base-soft)*0.32,vec3(-0.045),vec3(0.045)),0.0,1.0);
    }
    if (pluto) {
        // The MVIC mosaic ends in an unmapped southern cap. Fade to neutral ice.
        float missing = 1.0-smoothstep(0.003,0.045,max(base.r,max(base.g,base.b)));
        float polar = max(missing*smoothstep(0.58,0.66,UV.y),smoothstep(0.64,0.82,UV.y));
        base = mix(base,vec3(0.39,0.34,0.32),polar);
    }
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
            if (cinema && kind == 1 && mu > -0.09 && mu < 0.5) {
                // Sample LOLA elevations uphill towards the sun. The height
                // scale is for visual readability, not a terrain prediction.
                vec3 ray = mat3(VIEW_MATRIX)*sun_dir;
                vec2 tangent = vec2(dot(TANGENT,ray),-dot(BINORMAL,ray));
                tangent.x /= max(0.25,sin(3.14159265*UV.y));
                vec2 stride = step_uv*tangent;
                float origin = texture(relief,UV).r;
                float horizon = 0.0;
                for(int i=1; i<=5; i++){
                    float d = float(i*i);
                    float height = texture(relief,UV+stride*d).r;
                    horizon = max(horizon,(height-origin-0.003)*7.0/d);
                }
                float shade = smoothstep(mu-0.048,mu+0.048,horizon);
                direct *= 1.0-0.84*shade*(1.0-smoothstep(0.3,0.5,mu));
            }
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
        if (cinema && fine) {
            // Sight line and shadow meet the cloud deck at different points.
            // Limit both offsets as the tangent plane degenerates.
            vec3 ray = mat3(VIEW_MATRIX)*sun_dir;
            vec2 axes = vec2(0.000245/max(0.26,sin(UV.y*3.14159265)),-0.00049);
            vec2 parallax = axes*vec2(dot(VIEW,TANGENT),dot(VIEW,BINORMAL))/max(0.14,dot(n,v));
            vec2 sun_step = axes*vec2(dot(ray,TANGENT),dot(ray,BINORMAL))/max(mu,0.13);
            float sheet = texture(cloud_map,uv+parallax).r;
            float ridges = sheet-texture(cloud_map,uv+parallax+sun_step*0.62,0.8).r;
            cloud = smoothstep(0.055,0.90,sheet+0.38*ridges);
            shade = texture(cloud_map,uv+sun_step,0.45).r;
        } else if (enhanced && fine) {
            // Approximate cloud height and project the shadow along sunlight
            // on the tangent plane. Limit displacement at poles and dusk.
            vec3 ray = mat3(VIEW_MATRIX) * sun_dir;
            vec2 dir = vec2(dot(ray,TANGENT),dot(ray,BINORMAL));
            float arc = max(0.30,sin(3.14159265*UV.y));
            vec2 offset = dir * vec2(0.00032/arc,0.00064) / max(mu,0.22);
            shade = texture(cloud_map,uv+offset,0.45).r;
            float loft = texture(cloud_map,uv-offset*0.5,0.9).r;
            cloud = clamp(cloud*(1.0+0.32*(cloud-loft)),0.0,1.0);
        }
        vec3 night = texture(night_map,UV).rgb;
        float lit = smoothstep(-0.12,0.12,mu);
        // Blue dominance is a visual ocean mask, not a land classification.
        float water = smoothstep(0.025,0.14,base.b-max(base.r,base.g));
        float facing = clamp(dot(n,v),0.0,1.0);
        float horizon = 1.0 - facing;
        if (cinema && fine) {
            // The larger daylight composite omits seabed shading.
            water = smoothstep(0.012,0.075,base.b-max(base.r,base.g));
            base = mix(base,vec3(0.013,0.077,0.145)+0.73*base,water);
        }
        vec3 day = base * mix(vec3(1.03,1.06,1.04),vec3(1.02,1.04,0.93),water);
        day *= 1.0 - 0.32 * shade;
        vec3 halfway = normalize(sun_dir + v + vec3(0.00001));
        float gleam = pow(clamp(dot(n,halfway),0.0,1.0),105.0);
        float reflection = water * gleam * (0.23 + 0.32*horizon*horizon);
        if (enhanced && fine) {
            // A broader shoulder around the narrow reflected solar highlight.
            float glint = pow(clamp(dot(n,halfway),0.0,1.0),28.0);
            reflection = reflection*0.72 + water*glint*(0.085+0.13*horizon);
            day *= mix(vec3(0.99,1.0,1.01),vec3(0.82,0.91,1.02),water);
        }
        day += vec3(0.97,0.97,1.0) * reflection;
        color = (0.04 + direct) * mix(day,vec3(1.01),cloud);
        if (cinema && fine) {
            // Select lit settlements from Black Marble, then integrate a
            // softer halo over a wider footprint with one coarser mip.
            float lights = smoothstep(0.14,0.76,night.r);
            float glow = max(texture(night_map,UV,2.2).r-0.115,0.0);
            night = night*vec3(0.31,0.35,0.40)+lights*vec3(0.63,0.39,0.15)+glow*vec3(1.0,0.49,0.18);
        }
        color += night * (1.0 - lit) * (1.0 - 0.58*cloud) * 1.36;
        // Blend toward sunlit haze at shallow viewing angles without clipping ice.
        float rim = horizon*horizon*horizon;
        float twilight = 1.0 - smoothstep(0.0,0.18,abs(mu));
        float skylight = smoothstep(-0.18,0.35,mu) * (1.0-0.96*cover);
        vec3 sky = mix(vec3(0.32,0.63,0.97),vec3(0.93,0.49,0.26),twilight);
        color = mix(color,sky,rim*(0.025 + 0.67*skylight));
        if (enhanced && fine) {
            float path = horizon*horizon;
            float sunset = twilight * (1.0-0.96*cover);
            color = mix(color,vec3(0.25,0.52,0.96),0.19*path*skylight);
            color += vec3(0.22,0.092,0.034)*sunset*(0.19+0.55*path+0.25*cloud);
            color += vec3(0.10,0.17,0.28)*cloud*smoothstep(-0.23,0.06,mu)*(1.0-lit);
            if (cinema) {
                float beam = 1.0-0.96*cover;
                float blue = smoothstep(-0.22,0.18,mu)*beam;
                float path_air = 1.0/max(0.07,facing+0.045);
                vec3 transmission = exp(-vec3(0.018,0.038,0.091)*path_air);
                vec3 light_air = vec3(0.39,0.65,1.0)*blue;
                color = color*transmission + light_air*(1.0-transmission);
                float dusk = exp(-abs(mu+0.03)*17.0)*beam;
                color += vec3(0.30,0.118,0.022)*dusk*(cloud*0.4+path);
                color += vec3(0.045,0.10,0.22)*cloud*blue*(1.0-lit);
            }
        }
    }
    if (kind == 8) {
        float limb = pow(1.0 - max(0.0,dot(n,v)),2.4);
        color += vec3(0.44,0.60,0.84) * limb * smoothstep(-0.38,0.4,mu);
    }
    if (cinema && fine) {
        float facing_c = clamp(dot(n,v),0.0,1.0);
        float limb_c = 1.0-facing_c;
        float beam = 1.0-0.96*cover;
        if (kind == 2) {
            // Cloud bands seen at grazing incidence have a long optical path.
            // Use the local map contrast to keep the bright zones soft.
            float high = smoothstep(0.40,0.86,base.b);
            float path = limb_c*limb_c;
            color *= mix(1.0,0.61+0.13*high,path);
            color += vec3(0.44,0.54,0.76)*path*path*smoothstep(-0.12,0.38,mu)*beam;
            color = mix(color,vec3(dot(color,vec3(0.30,0.56,0.14))),-0.19);
        } else if (!earth && kind != 8) {
            // Airless surfaces retain contrast near the limb. Keep the
            // geometric eclipse separate from local relief.
            float backscatter = pow(max(0.0,dot(v,sun_dir)),12.0);
            float regolith = max(0.0,mu)/(max(0.0,mu)+facing_c+0.05);
            color += base*(beam*regolith*(0.17+0.17*backscatter)-0.062);
        } else if (kind == 8) {
            color = mix(color,vec3(0.96,0.54,0.19),0.45*limb_c*smoothstep(-0.2,0.3,mu)*beam);
        }
    }
    ALBEDO = max(color,vec3(0.0));
}
