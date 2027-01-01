shader_type spatial;
render_mode unshaded, cull_back;

uniform float weather_time = 0.0;
uniform sampler2D cells_map : filter_linear_mipmap, repeat_enable;
uniform bool cinema = false;
uniform sampler2D sdo : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D granules : filter_linear_mipmap, repeat_enable;
uniform float phase = 0.0;
uniform bool detailed = true;

// Fold the observed hemisphere over the far side. No claim of far-side coverage.
void fragment() {
    float theta = UV.x * 6.2831853;
    vec2 disk = vec2(sin(theta) * sin(UV.y * 3.14159265), -cos(UV.y * 3.14159265));
    vec2 uv = vec2(0.5) + disk * 0.392;
    float grain = texture(granules, UV * vec2(6.0, 3.0)).g;
    if (detailed && fwidth(disk.x) < 0.055) {
        vec2 swirls = texture(granules, UV*vec2(2.0,1.0) + 0.035*vec2(sin(phase),cos(phase))).gb;
        uv += (swirls - vec2(0.65,0.33)) * 0.024;
        grain = mix(grain,texture(granules,UV*vec2(12.0,6.0) + swirls*0.037).g,0.43);
    }
    vec3 signal_rgb = texture(sdo,uv).rgb;
    float signal_level = 0.64*signal_rgb.r + 0.36*signal_rgb.g;
    float limb = pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),2.4);
    float energy = clamp(signal_level*1.28 + 0.31*(grain-0.54),0.0,1.0);
    vec3 warmth = mix(vec3(0.69,0.079,0.009),vec3(1.18,0.61,0.047),smoothstep(0.1,0.64,energy));
    warmth += vec3(0.16,0.45,0.71)*smoothstep(0.55,1.0,energy);
    ALBEDO = warmth + limb * vec3(0.22,0.35,0.12);
    if (cinema) {
        // Sample the archival AIA texture in the body's own frame.
        vec2 origin = vec2(0.5)+disk*0.393;
        vec2 p = UV*vec2(6.0,3.0);
        float t = weather_time;
        vec3 field = texture(cells_map, p*0.5+vec2(0.009*t,0.0)).rgb;
        vec2 flow = (field.rg-0.5)*0.026;
        vec2 bend = vec2(sin(t*0.9+p.y*8.0),cos(t*1.06+p.x*6.2831853))*0.003;
        float coarse = texture(cells_map,p+bend+flow).b;
        float fine = texture(cells_map,p*2.0-bend+flow+vec2(0.0,t*0.008)).b;
        float cell = mix(coarse,fine,0.46+0.26*sin(t+field.b*5.0));
        float signal_aia = texture(sdo,origin+flow*0.088+bend*0.26).r;
        float heat = clamp(signal_aia*0.92 + (cell-0.31)*0.48 + 0.12*field.b,0.0,1.0);
        vec3 red = vec3(0.31,0.018,0.004);
        vec3 gold = vec3(1.08,0.46,0.037);
        vec3 solar = mix(red,gold,smoothstep(0.06,0.68,heat));
        solar += vec3(0.12,0.50,0.58)*smoothstep(0.6,1.0,heat);
        ALBEDO = solar*(1.0-0.32*limb) + limb*vec3(0.39,0.11,0.014);
    }
}
