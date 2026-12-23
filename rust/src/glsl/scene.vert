layout(location=0) in vec3 a_pos;
layout(location=1) in vec4 a_nrm;
layout(location=2) in vec2 a_uv;
layout(location=3) in vec4 a_col;
layout(location=4) in vec4 a_lit;
layout(location=5) in vec4 a_mat;
layout(location=6) in vec4 i_a;
layout(location=7) in vec4 i_b;
layout(location=8) in vec4 i_c;
layout(location=9) in vec4 i_tint;
layout(location=10) in vec4 i_light;
uniform mat4 u_vp;
uniform float u_time;
#ifdef DEPTH
out vec2 v_uv; flat out vec2 v_mat;
#else
uniform mat4 u_sun_vp;
uniform mat4 u_dyn_vp;
uniform vec3 u_cam;
uniform float u_night;
out vec3 v_wp; out vec3 v_n; out vec2 v_uv; out vec4 v_col; out vec3 v_lit; out vec3 v_sh; out vec3 v_dy; out float v_glow;
flat out vec4 v_mat;
#endif
void main() {
    vec4 p = vec4(a_pos, 1.0);
    vec3 w = vec3(dot(i_a, p), dot(i_b, p), dot(i_c, p));
    float g = a_mat.w / 255.0;
    if (g > 0.0) {
        float t = u_time * 1.7 + w.x * 0.35 + w.z * 0.3;
        w += g * vec3(sin(t) * 0.10 + sin(t * 2.7 + w.y * 2.0) * 0.035, sin(t * 2.1 + a_uv.x * 6.0) * 0.03, cos(t * 0.83) * 0.09 + sin(t * 3.1 + a_pos.x * 5.0) * 0.03);
    }
    gl_Position = u_vp * vec4(w, 1.0);
#ifdef DEPTH
    v_uv = a_uv; v_mat = a_mat.xy;
#else
    vec3 n = vec3(dot(i_a.xyz, a_nrm.xyz), dot(i_b.xyz, a_nrm.xyz), dot(i_c.xyz, a_nrm.xyz));
    n = normalize(n + vec3(1e-6));
    v_wp = w; v_n = n; v_uv = a_uv;
    // vật lấy màu theo từng cái: chỉ phần sơn trắng đổi màu
    float paint = abs(a_mat.x - 2.0) < 0.5 && min(a_col.r, min(a_col.g, a_col.b)) > 0.8 ? 1.0 : i_tint.a;
    vec3 c = a_col.rgb * mix(vec3(1.0), i_tint.rgb, paint);
    v_col = vec4(pow(c, vec3(2.2)), a_col.a);
    v_lit = (a_lit.rgb * a_lit.rgb * 6.0 + i_light.rgb) * mix(0.16, 1.0, u_night);
    v_glow = a_lit.a;
    v_mat = a_mat;
    v_sh = (u_sun_vp * vec4(w + n * 0.05, 1.0)).xyz * 0.5 + 0.5;
    v_dy = (u_dyn_vp * vec4(w + n * 0.012, 1.0)).xyz * 0.5 + 0.5;
#endif
}
