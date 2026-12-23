in vec2 v_p; in vec4 v_c; out vec4 o;
void main() {
    float r = length(v_p);
    if (v_c.a > 1.5) { // bụi, khói, bóng mờ: hòa trộn thường
        o = vec4(v_c.rgb, (v_c.a - 2.0) * pow(max(1.0 - r, 0.0), 1.4)); return;
    }
    float g = pow(max(1.0 - r, 0.0), 3.0) + 0.6 * pow(max(1.0 - r * 3.2, 0.0), 2.0);
    o = vec4(v_c.rgb * g * v_c.a, 0.0);
}
