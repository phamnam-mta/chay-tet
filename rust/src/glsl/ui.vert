layout(location=0) in vec2 a_p;
layout(location=1) in vec2 a_uv;
layout(location=2) in vec4 a_c;
layout(location=3) in vec4 a_r;   // nửa rộng, nửa cao, bo góc, kiểu
uniform vec2 u_res;
out vec2 v_uv; out vec4 v_c; flat out vec4 v_r;
void main() { v_uv = a_uv; v_c = a_c; v_r = a_r; gl_Position = vec4(a_p.x / u_res.x * 2.0 - 1.0, 1.0 - a_p.y / u_res.y * 2.0, 0.0, 1.0); }
