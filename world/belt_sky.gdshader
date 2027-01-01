shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;

uniform bool outer_belt = false;
uniform int sample_count;
uniform vec3 eye_au;
uniform float elapsed_days;
uniform float shell;
uniform vec2 handoff;
varying vec3 light_color;

void vertex() {
    vec3 elements = MODEL_MATRIX[3].xyz;
    bool marker = INSTANCE_ID < sample_count;
    float seed = fract(float(INSTANCE_ID) * 0.618034);
    float shine = seed*seed*seed;
    vec3 center;
    if (marker) {
        float m = elements.x + elapsed_days * elements.z;
        float e = elements.y;
        float angle = m;
        for (int i = 0; i < 4; i++) {
            angle -= (angle - e*sin(angle) - m) / (1.0 - e*cos(angle));
        }
        center = MODEL_MATRIX[0].xyz*(cos(angle)-e) + MODEL_MATRIX[1].xyz*sin(angle);
    } else {
        // Fine illustrative grain follows circular paths, with varied heights.
        float r = outer_belt ? mix(30.0,53.0,(elements.z-2.1)/1.18) : elements.z;
        float az = elements.x + elapsed_days*0.0172021/(r*sqrt(r));
        center = vec3(r*cos(az), elements.y*(outer_belt ? 42.0 : 1.0), -r*sin(az));
    }
    vec3 ray = center-eye_au;
    float d = max(length(ray),0.00001);
    vec3 view_ray = mat3(VIEW_MATRIX)*ray;
    // Project in the current camera frame, behind local bodies without
    // expanding the camera's depth range to encompass the Solar System.
    vec4 clip = PROJECTION_MATRIX*vec4(view_ray*(shell/d),1.0);
    float visual_d = d/(outer_belt ? 15.0 : 1.0);
    float close_up = 1.0-smoothstep(0.7,3.8,visual_d);
    float size_px = marker ? (1.43+1.27*shine)*(1.0+0.75*close_up) : (1.22+1.18*shine);
    float dim = 1.0/(1.0+0.058*visual_d*visual_d);
    float fade = marker ? 1.0 - smoothstep(0.0,0.7,handoff.x)*(1.0-smoothstep(0.58,1.0,d/handoff.y)) : smoothstep(0.12,0.6,d);
    float intensity = marker ? (0.38+0.56*seed)*sqrt(dim) : (0.125+0.47*shine)*dim;
    light_color = mix(vec3(1.0,0.61,0.34),vec3(1.0,0.91,0.77),seed)*intensity*fade;
    if (outer_belt) {
        float visibility = mix(0.24,1.0,smoothstep(6.0,27.0,length(eye_au)));
        light_color = mix(vec3(0.43,0.76,1.0),vec3(0.86,0.94,1.0),seed)*intensity*fade*visibility;
    }
    clip.xy += (UV-0.5)*4.0*size_px*clip.w / VIEWPORT_SIZE;
    POSITION = clip;
}

void fragment() {
    vec2 delta = UV*2.0-1.0;
    float r2 = dot(delta,delta);
    ALBEDO = light_color;
    ALPHA = exp(-5.0*r2)*(1.0-smoothstep(0.65,1.0,r2));
}
