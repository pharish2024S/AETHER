shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform float weather_time = 0.0;

void vertex() {
    // UV2 stores active region phase and strand phase. Footpoints stay fixed.
    float arch = sin(PI*UV.x);
    float scale = 1.0 + 0.17*sin(0.8*weather_time+UV2.x) + 0.045*sin(2.0*weather_time+UV2.y+UV.x*5.0);
    VERTEX += normalize(VERTEX)*(length(VERTEX)-0.995)*(scale-1.0)*arch;
}
void fragment() {
    float curl = sin(UV.x*15.0+UV2.y+weather_time*1.5)*sin(PI*UV.x);
    float profile = max(0.0,1.0-abs(UV.y+0.21*curl));
    float pulse = 0.5+0.5*cos(10.0*UV.x-2.8*weather_time+UV2.y);
    float activity = smoothstep(-0.82,0.78,sin(0.63*weather_time+UV2.x));
    float flare = pow(pulse,4.0);
    ALBEDO = vec3(1.0,0.21,0.032)+vec3(0.5,0.36,0.07)*flare;
    ALPHA = (0.09*profile+0.42*pow(profile,4.0))*(0.045+0.86*activity)*(0.35+0.65*flare);
}
