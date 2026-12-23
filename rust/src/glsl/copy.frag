in vec2 v_p; uniform sampler2D u_src; uniform vec2 u_px; uniform float u_sharp; out vec4 o;
void main() {
    vec2 u = v_p * 0.5 + 0.5;
    vec3 c = texture(u_src, u).rgb;
    vec3 n = texture(u_src, u + vec2(0, u_px.y)).rgb, s = texture(u_src, u - vec2(0, u_px.y)).rgb, e = texture(u_src, u + vec2(u_px.x, 0)).rgb, w = texture(u_src, u - vec2(u_px.x, 0)).rgb;
    vec3 lo = min(c, min(min(n, s), min(e, w))), hi = max(c, max(max(n, s), max(e, w)));
    o = vec4(clamp(c + (c * 4.0 - n - s - e - w) * u_sharp, lo, hi), 1.0);
}
