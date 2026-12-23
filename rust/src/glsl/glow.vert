layout(location=0) in vec2 a_p;
layout(location=6) in vec4 i_a;   // tâm, bán kính
layout(location=7) in vec4 i_b;   // màu
uniform mat4 u_vp; uniform vec3 u_right; uniform vec3 u_up; uniform vec3 u_cam;
out vec2 v_p; out vec4 v_c;
void main() {
    vec3 d = normalize(u_cam - i_a.xyz);
    v_p = a_p; v_c = i_b;
    gl_Position = u_vp * vec4(i_a.xyz + d * 0.25 + (u_right * a_p.x + u_up * a_p.y) * i_a.w, 1.0);
}
