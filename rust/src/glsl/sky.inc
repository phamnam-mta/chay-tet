uniform vec3 u_sun;          // hướng tới mặt trời (đêm: mặt trăng)
uniform vec3 u_sun_c;
uniform vec3 u_zen;
uniform vec3 u_hor;
uniform float u_night;
uniform float u_time;
vec3 sky(vec3 d) {
    float h = max(d.y, 0.0);
    vec3 c = mix(u_hor, u_zen, 1.0 - exp(-h * 3.6));
    float s = max(dot(d, u_sun), 0.0);
    c += u_sun_c * (0.10 * pow(s, 6.0) + 0.05 * pow(s, 40.0)) * (1.0 - u_night * 0.8);
    return c;
}
vec3 tone(vec3 c) {
    // đường cong kiểu phim, giữ màu ấm ở vùng sáng
    c = max(c, 0.0);
    vec3 a = c * (2.51 * c + 0.03);
    vec3 b = c * (2.43 * c + 0.59) + 0.14;
    c = clamp(a / b, 0.0, 1.0);
    float l = dot(c, vec3(0.3, 0.59, 0.11));
    c = mix(vec3(l), c, 1.10);
    c = pow(max(c, 0.0), vec3(1.0 / 2.2));
    return c + vec3(-0.006, 0.0, 0.010) * (1.0 - l);
}
