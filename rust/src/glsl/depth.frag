in vec2 v_uv; flat in vec2 v_mat;
uniform sampler2DArray u_tex;
void main() { if (abs(v_mat.x - 7.0) < 0.5 && texture(u_tex, vec3(v_uv, v_mat.y)).a < 0.4) discard; }
