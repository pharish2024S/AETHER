shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D surface_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D night_map : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D cloud_map : filter_linear_mipmap, repeat_enable;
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

void fragment() {
    vec3 n = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
    vec3 v = normalize(mat3(INV_VIEW_MATRIX) * VIEW);
    float mu = dot(n, sun_dir);
    float cover = max(max(shadow(blocker0,n,sun_dir), shadow(blocker1,n,sun_dir)),
                      max(shadow(blocker2,n,sun_dir), shadow(blocker3,n,sun_dir)));
    float direct = sqrt(max(mu,0.0)) * (1.0 - 0.96 * cover);
    vec3 base = texture(surface_map,UV).rgb;
    vec3 color = base * (0.155 + direct * 0.99);
    if (earth) {
        vec2 uv = UV + vec2(drift,0.0);
        float cloud = smoothstep(0.02,0.85,texture(cloud_map,uv).r);
        float shade = texture(cloud_map,uv+vec2(0.0015,-0.001)).r;
        vec3 night = texture(night_map,UV).rgb;
        float lit = smoothstep(-0.12,0.12,mu);
        float water = smoothstep(0.02,0.14,base.b-base.r);
        vec3 day = base * vec3(1.03,1.09,1.17) * (1.0 - 0.4 * shade);
        float gleam = pow(max(0.0,dot(n,normalize(sun_dir + v + vec3(0.00001)))),80.0);
        day += vec3(0.7,0.85,1.0) * gleam * water * 0.65;
        color = (0.04 + direct) * mix(day,vec3(1.05),cloud);
        color += night * (1.0 - lit) * (1.0 - 0.58*cloud) * 1.36;
        float rim = pow(clamp(1.0-dot(v,n),0.0,1.0),3.0);
        color += vec3(0.12,0.55,1.0)*rim*(0.17+0.82*smoothstep(-0.20,0.32,mu));
        color += vec3(0.32,0.11,0.025)*rim*exp(-abs(mu)*12.0);
    }
    ALBEDO = color;
}
