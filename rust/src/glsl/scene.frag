in vec3 v_wp; in vec3 v_n; in vec2 v_uv; in vec4 v_col; in vec3 v_lit; in vec3 v_sh; in vec3 v_dy; in float v_glow;
flat in vec4 v_mat;
uniform sampler2DArray u_tex;
uniform sampler2DArray u_nrm;
uniform sampler2D u_sign;
uniform sampler2DShadow u_sm;
uniform sampler2DShadow u_dm;
uniform vec3 u_cam;
uniform vec3 u_amb_u;
uniform vec3 u_amb_d;
uniform float u_fog;
uniform vec4 u_head;      // đèn pha: vị trí, độ sáng
uniform vec3 u_head_d;
uniform float u_wet;
out vec4 o;

float shadow() {
    vec3 e = abs(v_sh - 0.5);
    float s = 1.0;
    if (max(e.x, e.y) < 0.495 && v_sh.z < 1.0) {
        const float t = 1.0 / 2048.0;
#ifdef HQ
        s = (texture(u_sm, v_sh + vec3(-0.7, -0.3, 0.0) * t) + texture(u_sm, v_sh + vec3(0.7, -0.4, 0.0) * t) + texture(u_sm, v_sh + vec3(-0.3, 0.7, 0.0) * t) + texture(u_sm, v_sh + vec3(0.5, 0.8, 0.0) * t)) * 0.25;
#else
        s = texture(u_sm, v_sh);
#endif
        s = mix(s, 1.0, smoothstep(0.42, 0.495, max(e.x, e.y)));
    }
    vec3 d = abs(v_dy - 0.5);
    if (max(d.x, d.y) < 0.49 && v_dy.z < 1.0) s = min(s, texture(u_dm, v_dy));
    return s;
}
// nhiễu tĩnh cho mặt đường
float h1(vec2 p) { p = fract(p * vec2(0.1031, 0.1137)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }

void main() {
    int k = int(v_mat.x + 0.5);
    float ly = v_mat.y, gl = v_mat.z / 255.0;
    vec3 v = u_cam - v_wp;
    float dist = length(v);
    v /= dist;
    vec3 n = normalize(v_n);
    if (!gl_FrontFacing) n = -n;
    vec3 al = v_col.rgb;
    float open = v_col.a, rough = 0.85, spec = 0.03, alpha = 1.0;
    vec3 em = vec3(0.0);
    vec4 tx = vec4(1.0);
    if (k == 6) { tx = texture(u_sign, v_uv); al = tx.rgb; em = al * v_glow * (0.05 + 1.25 * u_night); rough = 0.4; }
    else if (ly > 0.5) {
        tx = texture(u_tex, vec3(v_uv, ly));
        if (k == 7) {
            alpha = tx.a;
#ifdef A2C
            alpha = clamp((alpha - 0.42) / max(fwidth(alpha), 0.001) + 0.5, 0.0, 1.0);
            if (alpha < 0.02) discard;
#else
            if (alpha < 0.42) discard;
#endif
            al *= tx.rgb * 1.7;
        } else {
            al *= tx.rgb * 1.42;
#ifdef BUMP
            if (dist < 34.0) {
                vec3 m = texture(u_nrm, vec3(v_uv, ly)).xyz * 2.0 - 1.0;
                vec3 dx = dFdx(v_wp), dy = dFdy(v_wp);
                vec2 ux = dFdx(v_uv), uy = dFdy(v_uv);
                vec3 T = dx * uy.y - dy * ux.y, B = dy * ux.x - dx * uy.x;
                float q = inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-12));
                float f = 1.0 - smoothstep(18.0, 34.0, dist);
                if (k == 8) m.xy *= 0.35;
                n = normalize(n * m.z + (T * m.x - B * m.y) * q * f * sign(ux.x * uy.y - ux.y * uy.x));
            }
#endif
        }
    }
    float ndl = dot(n, u_sun);
    float sh = ndl > 0.0 || k == 7 ? shadow() : 0.0;
    float d = max(ndl, 0.0);
    vec3 sun = u_sun_c * sh;
    vec3 amb = mix(u_amb_d, u_amb_u, n.y * 0.5 + 0.5) * (0.10 + 0.90 * open * open);
    // ánh nắng dội từ mặt đường lên
    amb += u_sun_c * 0.055 * (1.0 - n.y * 0.6) * open * (1.0 - u_night);
    vec3 lit = v_lit;
    // đèn pha
    if (u_head.w > 0.0) {
        vec3 h = u_head.xyz - v_wp; float r = length(h); h /= r;
        float c = dot(-h, u_head_d);
        lit += vec3(1.0, 0.94, 0.80) * u_head.w * smoothstep(0.86, 0.985, c) * (0.25 + 0.75 * max(dot(n, h), 0.0)) / (1.0 + r * r * 0.030);
    }
    float fr = pow(1.0 - max(dot(n, v), 0.0), 5.0);
    vec3 hv = normalize(u_sun + v);
    vec3 col;
    if (k == 9) { // mặt nước
        float t = u_time;
        vec2 q = v_wp.xz;
        float nx = vn(q * 0.55 + t * 0.45) + vn(q * 1.7 - t * 0.6) * 0.5 - 0.75;
        float nz = vn(q * 0.55 + 31.0 - t * 0.4) + vn(q * 1.7 + 11.0 + t * 0.5) * 0.5 - 0.75;
        n = normalize(vec3(nx * 0.16, 1.0, nz * 0.16));
        fr = 0.03 + 0.97 * pow(1.0 - max(dot(n, v), 0.0), 5.0);
        vec3 r = reflect(-v, n); r.y = abs(r.y);
        col = mix(al * (amb + sun * 0.25), sky(r), fr * 0.92) + u_sun_c * pow(max(dot(n, normalize(u_sun + v)), 0.0), 420.0) * 3.0 + v_lit * 0.12;
    } else if (k == 10) { // đèn, đèn lồng
        col = al * (amb + sun * d) * 0.8 + al * v_glow * mix(0.55, 3.2, u_night) * (0.65 + 0.35 * max(dot(n, v), 0.0));
    } else if (k == 11) { // cửa sổ: phòng phía sau và rèm
        vec3 up = vec3(0.0, 1.0, 0.0), tg = normalize(cross(up, n));
        vec2 par = vec2(dot(v, tg), dot(v, up)) / max(dot(v, n), 0.25);
        vec2 b = v_uv + vec2(-par.x, par.y) * 0.30;
        float cu = smoothstep(0.02, 0.0, abs(v_uv.x - 0.5) - 0.5 + gl * 0.42);
        cu = 1.0 - cu;
        float fold = 0.80 + 0.20 * sin(v_uv.x * 70.0 + sin(v_uv.x * 13.0) * 3.0);
        float room = 0.35 + 0.65 * smoothstep(1.1, 0.0, b.y) * smoothstep(-0.25, 0.3, b.x) * smoothstep(1.25, 0.7, b.x);
        float cup = step(0.55, b.y) * step(0.12, b.x) * step(b.x, 0.48);
        room *= 1.0 - cup * 0.45;
        vec3 curt = mix(vec3(0.62, 0.52, 0.40), vec3(0.42, 0.50, 0.55), step(0.5, gl)) * fold;
        vec3 inner = mix(vec3(0.10, 0.085, 0.07) * room * 1.4, curt * (amb * 0.55 + sun * d * 0.4), cu);
        vec3 g = al * v_glow * mix(room * 2.4, fold * 1.3, cu);
        inner += g * (0.10 + 0.95 * u_night);
        vec3 r = reflect(-v, n);
        float f2 = 0.05 + 0.75 * fr;
        col = inner + sky(vec3(r.x, abs(r.y) + 0.05, r.z)) * f2 * (0.35 + 0.65 * open) + u_sun_c * sh * pow(max(dot(n, hv), 0.0), 300.0) * 2.0;
    } else {
        if (k == 1) { rough = 0.1; spec = 0.10; al *= 0.55; }
        else if (k == 2) { rough = 0.28; spec = 0.06; }
        else if (k == 3) { rough = 0.55; spec = 0.03; }
        else if (k == 4) { spec = 0.0; }
        else if (k == 5) { rough = 0.45; spec = 0.04; }
        else if (k == 8) {
            // đường: loang vết, lốp xe, mép bụi; ướt nhẹ
            float big = vn(v_wp.xz * 0.14) * 0.6 + vn(v_wp.xz * 0.61) * 0.4;
            al *= 0.80 + 0.36 * big;
            float w = smoothstep(0.52, 0.95, vn(v_wp.xz * 0.23 + 40.0) * 0.8 + vn(v_wp.xz * 1.9) * 0.2) * u_wet;
            al *= 1.0 - 0.35 * w; rough = mix(0.72, 0.20, w); spec = mix(0.035, 0.05, w);
            n = normalize(mix(n, vec3(0.0, 1.0, 0.0), w * 0.85));
        }
        else if (ly == 13.0 || ly == 15.0) { rough = 0.22; spec = 0.045; }
        float wrap = d;
        if (k == 3) wrap = max((ndl + 0.30) / 1.30, 0.0);
        if (k == 7) wrap = d * 0.75 + 0.45 * pow(max(dot(-v, u_sun), 0.0), 2.0) + 0.16;
        if (k == 4) wrap = max((ndl + 0.15) / 1.15, 0.0);
        vec3 df = amb + sun * wrap + lit;
        col = al * df;
        if (k == 3) col += al * vec3(0.35, 0.10, 0.04) * sun * max(0.25 - abs(ndl), 0.0);
        if (k == 4 || k == 5) col += al * fr * 0.7 * (amb + sun * 0.3);
        if (spec > 0.0 && dist < 120.0) {
            float a2 = rough * rough; a2 *= a2;
            float nh = max(dot(n, hv), 0.0);
            float D = a2 / max(3.14159 * pow(nh * nh * (a2 - 1.0) + 1.0, 2.0), 1e-4);
            col += sun * d * min(D * 0.25 * (spec + (1.0 - spec) * fr * 0.5), 6.0);
            if (rough < 0.6) {
                vec3 r = reflect(-v, n);
                float f2 = (spec + (1.0 - spec) * fr) * (1.0 - rough);
                float hz = smoothstep(-0.25, 0.35, r.y);
                vec3 env = mix(u_amb_d * 0.7, sky(vec3(r.x, max(r.y, 0.0), r.z)), hz);
                col += env * f2 * (0.3 + 0.7 * open);
                col += v_lit * f2 * 1.8;
            } else if (k == 8) col += v_lit * fr * 0.22;
        }
        col += em;
    }
    float f = 1.0 - exp(-pow(dist * u_fog, 1.35));
    f *= mix(1.0, 0.55, clamp(v_wp.y / 60.0, 0.0, 1.0));
    vec3 fc = sky(normalize(vec3(-v.x, 0.03, -v.z)));
    col = mix(col, fc, f);
    o = vec4(tone(col), alpha);
}
