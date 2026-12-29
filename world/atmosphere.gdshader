shader_type spatial;
render_mode unshaded, blend_add, cull_front, depth_draw_never;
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
}
