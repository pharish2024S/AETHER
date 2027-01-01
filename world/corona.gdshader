shader_type spatial;
render_mode unshaded, blend_add, cull_front, depth_draw_never;

uniform bool cinema = false;
uniform float phase = 0.0;
uniform bool detailed = true;
uniform float shell_radius = 1.62;


// The perpendicular distance from the camera ray to the sphere center
// is independent of how far the camera is from the Sun.
void fragment() {
    float strength = 1.0 - 0.78*smoothstep(0.02,0.18,length(fwidth(NORMAL)));
    float distance_radii = length(cross(NORMAL,VIEW)) * shell_radius;
    float h = max(0.0,distance_radii-1.0);
    float angle = atan(NORMAL.y,NORMAL.x+0.000001);
    float flux = 0.66 + 0.18*sin(9.0*angle+phase) + 0.14*sin(23.0*angle-phase);
    float rim = exp(-h*48.0);
    float field = flux*exp(-h*9.0);
    float loops = 0.0;
    if (detailed) {
        float stream = angle + 0.042*sin(6.0*angle + phase + 5.0*h);
        field *= 0.94 + 0.17*sin(stream*80.0) + 0.14*sin(stream*157.0+phase);
        // Localized paired arcs along active sectors of the limb.
        float sector = angle * 2.864789 + 0.09*sin(phase);
        float x = (fract(sector)-0.5)*0.349066;
        float seed = floor(sector);
        float extent = 0.065 + 0.045*sin(phase+seed*7.0);
        float tube = length(vec2(x, h*0.72+0.016));
        float activity = smoothstep(-0.2,0.87,sin(seed*3.7+phase));
        loops = activity*(exp(-abs(tube-extent)*190.0)+0.3*exp(-abs(tube-extent*0.7)*350.0));
    }
    if (cinema) { loops = 0.0; }
    ALBEDO = (vec3(1.0,0.55,0.12)*rim + vec3(0.73,0.26,0.048)*field + vec3(1.0,0.23,0.03)*loops)*strength;
    ALPHA = smoothstep(0.975,1.002,distance_radii)*(1.0-smoothstep(0.38,0.61,h));
    if (cinema && detailed) {
        // Animated illustrative streamers. Integer harmonics join at ±pi.
        float bend = angle+0.018*sin(angle*13.0+phase+8.0*h);
        float filter_width = length(fwidth(NORMAL));
        float threads = 0.5+0.26*sin(191.0*bend+phase)+0.24*sin(347.0*bend-phase);
        float filaments = (1.0-smoothstep(0.002,0.015,filter_width))*threads;
        float jets = pow(max(0.0,cos(5.0*bend+phase)),8.0);
        ALBEDO += vec3(1.0,0.38,0.11)*strength*(0.46*filaments*exp(-h*19.0)+0.31*jets*exp(-h*5.0));
    }
}
