shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D stone : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 sun_view;
uniform bool icy = false;
varying vec3 tint;

void vertex() {
    // Each catalog row retains its shape, orientation and mineral tint.
    float seed = INSTANCE_CUSTOM.w;
    vec3 p = VERTEX;
    float ridge = sin(4.3*p.x + 2.8*p.y + 31.0*seed) * sin(5.7*p.z - 3.1*p.x);
    float stone_edge = sin(8.2*p.y + 5.6*p.z + 15.0*seed);
    VERTEX *= 0.92 + 0.13*ridge + 0.07*stone_edge;
    VERTEX.yz *= vec2(0.57+0.32*seed,0.95-0.24*seed);
    tint = mix(vec3(0.78,0.81,0.89),vec3(1.0,0.82,0.67),seed);
    if (icy) {
        tint = mix(vec3(0.51,0.76,1.0),vec3(0.9,0.96,1.0),seed);
    }
    sun_view = mat3(VIEW_MATRIX) * (INSTANCE_CUSTOM.xyz*2.0-1.0);
}

void fragment() {
    vec3 facet = normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
    if (dot(facet,VIEW) < 0.0) { facet = -facet; }
    vec3 n = normalize(mix(NORMAL,facet,0.68));
    float mu = dot(n,normalize(sun_view));
    float rock = texture(stone,UV).r;
    float rim = pow(clamp(1.0-dot(n,VIEW),0.0,1.0),3.0);
    vec3 albedo = tint * clamp(0.26+0.95*rock,0.22,0.96);
    ALBEDO = albedo * (0.19+0.83*sqrt(max(mu,0.0))) + vec3(0.13,0.14,0.16)*rim;
}
