in vec2 v_p;
uniform mat4 u_ivp;
out vec4 o;
float h2(vec2 p) { p = fract(p * vec2(0.1031, 0.1137)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void main() {
    vec4 a = u_ivp * vec4(v_p, -1.0, 1.0), b = u_ivp * vec4(v_p, 1.0, 1.0);
    vec3 d = normalize(b.xyz / b.w - a.xyz / a.w);
    vec3 c = sky(d);
    if (d.y > 0.0) {
        vec2 q = d.xz / (d.y + 0.16) * 1.5 + u_time * 0.004;
        float f = vn(q) * 0.5 + vn(q * 2.1 + 7.0) * 0.27 + vn(q * 4.3 + 3.0) * 0.15 + vn(q * 9.0) * 0.08;
        float e = smoothstep(0.46, 0.80, f) * smoothstep(0.0, 0.18, d.y);
        float s = max(dot(d, u_sun), 0.0);
        vec3 lit = mix(u_hor * 1.05 + 0.03, u_sun_c * 0.16 + u_hor * 0.7, 0.35 + 0.65 * pow(s, 3.0));
        lit *= mix(1.0, 0.72, smoothstep(0.60, 0.85, f));
        c = mix(c, lit, e * mix(0.85, 0.35, u_night));
        if (u_night > 0.3) { vec2 g = floor(d.xz / (d.y + 0.4) * 190.0); float t = h2(g); c += step(0.9975, t) * (1.0 - e) * u_night * 0.35 * d.y; }
    }
    float s = dot(d, u_sun);
    c += u_sun_c * smoothstep(0.99955, 0.9998, s) * mix(4.0, 2.2, u_night);
    o = vec4(tone(c), 1.0);
}
