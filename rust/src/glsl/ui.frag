in vec2 v_uv; in vec4 v_c; flat in vec4 v_r;
uniform sampler2D u_font;
out vec4 o;
void main() {
    float a;
    if (v_r.w < -0.5) { vec2 q = abs(v_uv) - v_r.xy + v_r.z; float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - v_r.z; a = clamp(0.5 - d, 0.0, 1.0) * clamp(0.5 + d - v_r.w, 0.0, 1.0); }
    else if (v_r.w < 0.5) { vec2 q = abs(v_uv) - v_r.xy + v_r.z; float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - v_r.z; a = clamp(0.5 - d, 0.0, 1.0); }
    else if (v_r.w < 1.5) a = texture(u_font, v_uv).r;
    else { vec2 q = abs(v_uv) - v_r.xy + v_r.z; float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - v_r.z; a = pow(clamp(1.0 - (d + v_r.w) / v_r.w, 0.0, 1.0), 2.0); }
    o = vec4(v_c.rgb, v_c.a * a);
}
