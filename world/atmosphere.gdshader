shader_type spatial;
render_mode unshaded, blend_add, cull_front, depth_draw_never;
uniform vec3 sun_dir = vec3(0.0,0.0,1.0);
void fragment() {
    vec3 n = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
    float angle = abs(dot(NORMAL, VIEW));
    float sunlit = smoothstep(-0.22,0.45,dot(n,sun_dir));
    ALBEDO = vec3(0.18,0.52,1.0);
    ALPHA = smoothstep(0.0,0.24,angle) * (0.09 + 0.46*sunlit);
}
