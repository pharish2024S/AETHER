shader_type sky;

// NASA Deep Star Maps 2020, J2000 celestial coordinates.
// World space is ecliptic X, Z, -Y. Rotate into the equatorial frame.
uniform sampler2D panorama : source_color, filter_linear_mipmap, repeat_enable;
void sky() {
    float equatorial_y = -0.91748206*EYEDIR.z - 0.39777716*EYEDIR.y;
    float equatorial_z = -0.39777716*EYEDIR.z + 0.91748206*EYEDIR.y;
    float longitude = atan(equatorial_y,EYEDIR.x+0.0000001);
    vec2 uv = vec2(0.5-longitude/6.28318531,acos(clamp(equatorial_z,-1.0,1.0))/3.14159265);
    COLOR = textureLod(panorama,uv,0.0).rgb;
}
