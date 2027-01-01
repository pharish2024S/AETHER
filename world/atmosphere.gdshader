shader_type spatial;
render_mode unshaded, blend_add, cull_front, depth_draw_never;
uniform bool cinema = false;
uniform vec3 sun_dir = vec3(0.0,0.0,1.0);
uniform float limb_cos;

void fragment() {
    // The far side of the shell is visible only outside the solid disk.
    // Use the tangent point so the twilight band lines up with the surface.
    vec3 n = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
    vec3 v = normalize(mat3(INV_VIEW_MATRIX) * VIEW);
    float angle = dot(n,v);
    vec3 tangent_n = n - angle*v;
    float mu = dot(tangent_n,sun_dir);
    float density = smoothstep(0.0,1.0,abs(angle)/max(limb_cos,0.001));
    float twilight = 1.0 - smoothstep(0.0,0.18,abs(mu));
    ALBEDO = mix(vec3(0.32,0.63,0.97),vec3(0.93,0.49,0.26),twilight);
    ALPHA = density*density * (0.025 + 0.61*smoothstep(-0.18,0.35,mu));
    if (cinema) {
        // A back face can arrive with its normal flipped toward the camera.
        // The outward normal on the far shell must point away from it.
        if (angle > 0.0) { mu = -mu; }
        // Tangent altitude in shell thicknesses. Thin, bright lower air
        // transitions to a wider, faint upper layer without an outline.
        float x = clamp(abs(angle)/max(limb_cos,0.001),0.0,1.0);
        float altitude = 1.0-x*x;
        float lower = exp(-4.2*altitude);
        float upper = exp(-1.8*altitude);
        float day = smoothstep(-0.23,0.25,mu);
        vec3 air = vec3(0.11,0.40,1.0)*upper+vec3(0.50,0.46,0.17)*lower;
        ALBEDO = air*(0.03+0.94*day)+vec3(1.0,0.26,0.04)*lower*exp(-abs(mu+0.04)*10.0);
        ALPHA = smoothstep(0.0,0.54,x);
    }
}
