// The dye and the velocity map share a periodic longitude and a 2:1 grid.
uniform sampler2D wind_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D filaments : filter_linear_mipmap, repeat_enable;
uniform float weather_time = 0.0;
uniform vec2 weather_profile = vec2(1.0,0.0);

vec3 trace_clouds(vec2 uv, vec2 offset, vec2 wind, float age, float contrast) {
    // A midpoint trace bends around the cores instead of shearing straight past.
    vec2 dx = vec2(6.0/2048.0,6.0/1024.0) * age;
    vec2 mid = uv + offset - 0.5 * wind * dx;
    vec2 q = uv - (texture(wind_map,mid).rg - 0.5)*dx;
    vec3 clouds = texture(surface_map,q).rgb;
    float dye = texture(filaments,q+offset).r - 0.5;
    // Substructure follows the same parcel as the broader curl.
    dye += 0.61*(texture(filaments,(q+offset)*4.0+0.013*dye).r-0.5);
    return clouds + contrast*dye*(vec3(0.64,0.86,1.0)+0.38*clouds);
}

vec3 storm_color(vec2 uv, bool jovian) {
    vec2 offset = vec2(weather_profile.y,0.0);
    vec3 wind = texture(wind_map,uv+offset).rgb;
    float strength = weather_profile.x * smoothstep(0.01,0.16,min(uv.y,1.0-uv.y));
    // Two staggered traces reset only at zero weight. No accumulated stretch.
    float cycle = weather_time*0.15625 + wind.b*0.32;
    float a = fract(cycle)-0.5;
    float b = fract(cycle+0.5)-0.5;
    float step_size = 34.0*strength;
    float opacity = 0.34*strength;
    vec3 gas = mix(trace_clouds(uv,offset,wind.rg-0.5,a*step_size,opacity),
                   trace_clouds(uv,offset,wind.rg-0.5,b*step_size,opacity),
                   smoothstep(0.0,0.5,abs(a)));
    if (jovian) {
        const vec2 center = vec2(0.365,0.613);
        const vec2 axes = vec2(0.025,0.030);
        vec2 v = (vec2(fract(uv.x),uv.y)-center)/axes;
        float r = length(v);
        if (r < 1.22) {
            float angle = weather_time*0.46 + 0.22*sin(r*7.0-weather_time);
            float c = cos(angle);
            float s = sin(angle);
            vec2 q = center + vec2(c*v.x-s*v.y,s*v.x+c*v.y)*axes;
            vec3 core = texture(surface_map,q).rgb;
            float wisps = texture(filaments,q).r-0.5;
            vec2 streak = vec2(atan(q.y-center.y,q.x-center.x+0.000001)/TAU,0.49*r)+wisps*0.026;
            wisps += 0.82*(texture(filaments,streak).r-0.5)*smoothstep(0.05,0.37,r);
            core += vec3(0.38,0.43,0.31)*wisps;
            gas = mix(gas,core,1.0-smoothstep(0.67,1.2,r));
        }
    }
    return max(gas,vec3(0.0));
}
