layout(location=0) in vec3 a_pos;
layout(location=1) in vec4 a_nrm;
layout(location=2) in vec2 a_uv;
layout(location=3) in vec4 a_col;
layout(location=4) in vec2 a_uv2;
uniform mat4 u_vp; uniform mat4 u_m; uniform mat4 u_svp;
uniform vec3 u_org;
out vec3 v_wp; out vec3 v_n; out vec3 v_op; out vec3 v_on; out vec2 v_uv; out vec2 v_uv2; out vec4 v_col; out vec4 v_sh;
void main() {
    vec4 w = u_m * vec4(a_pos, 1.0);
    gl_Position = u_vp * w;
#ifndef DEPTH
    v_wp = w.xyz - u_org; v_n = normalize(mat3(u_m) * a_nrm.xyz + 1e-7); v_op = a_pos; v_on = a_nrm.xyz; v_uv = a_uv; v_uv2 = a_uv2; v_col = a_col;
#ifdef LIT
    v_sh = u_svp * vec4(w.xyz + v_n * 0.02, 1.0);
#endif
#endif
}
