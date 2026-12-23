#define PI 3.14159265
in vec3 v_wp; in vec3 v_n; in vec3 v_op; in vec3 v_on; in vec2 v_uv; in vec2 v_uv2; in vec4 v_col; in vec4 v_sh;
uniform sampler2D u_tex; uniform sampler2D u_lm; uniform highp sampler3D u_probe; uniform sampler2DArray u_arr; uniform sampler2DShadow u_smap;
uniform vec3 u_cam; uniform vec3 u_org; uniform float u_time; uniform float u_exp;
uniform vec4 u_tint; uniform vec4 u_k;   // by_vertex, glow, weave, skin
uniform vec4 u_k2;                        // cỡ vân, bóng, có vân 3 mặt, công suất
uniform vec3 u_g0; uniform vec3 u_g1; uniform vec3 u_gn;
uniform int u_ln; uniform vec4 u_lp[8]; uniform vec4 u_lc[8]; uniform vec4 u_ld[8];
uniform vec3 u_amb;
uniform vec4 u_room;                      // light_max, gloss, rough, win_z
uniform vec3 u_key; uniform vec3 u_win; uniform vec4 u_wbox; uniform float u_bar; uniform vec3 u_lamp; uniform vec3 u_lamp_p;
uniform int u_bn; uniform vec4 u_b[24];
out vec4 o;

vec3 agx(vec3 c) {
    c = mat3(0.544908, 0.140440, 0.088827, 0.373779, 0.754110, 0.178877, 0.081385, 0.105434, 0.732250) * max(c * u_exp, 0.0);
    c = clamp((log2(max(c, 1e-10)) + 12.47393) / 16.5, 0.0, 1.0);
    vec3 a = c * c, b = a * a;
    c = 0.021 * c + 4.0111 * a - 25.682 * a * c + 70.359 * b - 74.778 * b * c + 27.069 * b * a;
    c = pow(max(c, 0.0), vec3(2.4));
    c = mat3(1.964551, -0.299322, -0.164368, -0.855858, 1.326451, -0.238225, -0.108867, -0.027084, 1.402665) * c;
    c = clamp(c, 0.0, 1.0);
    float n = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))));
    return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(0.0031308, c)) + (n - 0.5) / 255.0;
}
float hh(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yzx + 33.33); return fract((p.x + p.y) * p.z); }
float hn(vec3 p) {
    vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
    return mix(mix(mix(hh(i), hh(i + vec3(1, 0, 0)), f.x), mix(hh(i + vec3(0, 1, 0)), hh(i + vec3(1, 1, 0)), f.x), f.y),
        mix(mix(hh(i + vec3(0, 0, 1)), hh(i + vec3(1, 0, 1)), f.x), mix(hh(i + vec3(0, 1, 1)), hh(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
// nếp vải dài xiên, đậm ở chỗ gập
float fold(vec3 p) {
    vec3 w = p + 0.05 * vec3(hn(p * 7.0), 0.0, hn(p * 7.0 + 9.0));
    return hn(vec3(w.x * 6.0, w.y * 15.0 + w.x * 9.0, w.z * 6.0)) * 0.65 + hn(vec3(w.x * 13.0 + 4.0, w.y * 9.0 - w.z * 11.0, w.z * 13.0)) * 0.35;
}
vec3 cloth(vec3 p, vec3 n, inout vec3 col) {
#ifdef HQ
    float h = fold(p);
    vec3 g = vec3(fold(p + vec3(0.012, 0, 0)), fold(p + vec3(0, 0.012, 0)), fold(p + vec3(0, 0, 0.012))) - h;
    col *= 0.92 + 0.14 * smoothstep(0.25, 0.7, h);
    return normalize(n - (g - n * dot(g, n)) * 3.5);
#else
    return n;
#endif
}
float hair(vec3 p, vec3 n, vec3 v, vec3 l, inout vec3 col) {
    float st = hh(vec3(floor(atan(p.x, p.z) * 90.0), 3.0, 1.0));
    col *= 0.90 + 0.20 * st;
    vec3 t = normalize(vec3(0.0, -1.0, 0.0) + n * (n.y + (st - 0.5) * 0.35));
    float d = dot(t, normalize(l + v));
    return pow(max(1.0 - d * d, 0.0), 42.0) * (0.5 + st) * max(dot(n, l) * 0.6 + 0.4, 0.0);
}
vec3 tri(float s) { vec3 w = abs(v_on); w /= w.x + w.y + w.z; return texture(u_tex, v_op.yz * s).rgb * w.x + texture(u_tex, v_op.xz * s).rgb * w.y + texture(u_tex, v_op.xy * s).rgb * w.z; }
vec3 lights(vec3 n, float wrap) {
    vec3 s = vec3(0.0);
    for (int i = 0; i < u_ln; i++) {
        vec3 d = u_lp[i].xyz - v_wp; float r = length(d); d /= max(r, 1e-4);
        float q = r / u_lp[i].w; q *= q; q *= q; q = max(1.0 - q, 0.0); q *= q;
        float a = q * pow(max(r, 0.05), -u_lc[i].w);
        if (u_ld[i].w > -1.5) { float c = max(dot(-d, u_ld[i].xyz), u_ld[i].w); a *= 1.0 - max(1e-4, (1.0 - c) / (1.0 - u_ld[i].w));
#ifdef LIT
            if (i == 0) { vec3 p = v_sh.xyz / v_sh.w * 0.5 + 0.5; const float t = 1.2 / 1024.0; p.z -= 0.0006;
                a *= (texture(u_smap, p + vec3(-t, -t * 0.4, 0)) + texture(u_smap, p + vec3(t, -t * 0.5, 0)) + texture(u_smap, p + vec3(-t * 0.4, t, 0)) + texture(u_smap, p + vec3(t * 0.5, t, 0))) * 0.25; }
#endif
        }
        s += u_lc[i].rgb * a * max((dot(n, d) + wrap) / (1.0 + wrap), 0.0);
    }
    return s;
}
vec3 band(vec3 c, float b) { return texture(u_probe, vec3(c.xy, (c.z + b) * 0.25)).rgb; }

void main() {
    vec3 n = normalize(v_n), v = normalize(u_cam - u_org - v_wp);
#ifdef ROOM
    vec4 tx = texture(u_tex, v_uv);
    vec3 col = tx.rgb * pow(v_col.rgb, vec3(1.2));
    vec3 e = pow(texture(u_lm, v_uv2).rgb, vec3(2.4)) * u_room.x;
    vec3 k = u_key - v_wp; float kd = length(k); k /= kd;
    float occ = 1.0, sh = 1.0;
    for (int i = 0; i < u_bn; i++) {
        vec3 d = u_b[i].xyz - v_wp; float r = u_b[i].w, l2 = max(dot(d, d), r * r * 0.6);
        if (l2 < r * r * 90.0) occ *= 1.0 - 0.62 * clamp(dot(n, d) * inversesqrt(l2) + 0.15, 0.0, 1.0) * min(r * r / l2, 1.0);
        float t = dot(d, k);
        if (t > 0.0 && t < kd) { float m = length(d - k * t), w = 0.02 + 0.20 * t / kd * (1.0 + kd * 0.3); sh *= 1.0 - 0.55 * smoothstep(r + w, max(r - w, 0.0), m) * min(1.0, r / (w + 0.05)); }
    }
    e *= occ * mix(1.0, sh, 0.75 * smoothstep(-0.05, 0.25, dot(n, k)));
    vec3 lit = col * (e / PI + lights(n, 0.0));
    if (u_room.y > 0.0) {
        vec3 r = reflect(-v, normalize(n + vec3(tx.g - 0.6, 0.0, tx.g - 0.6) * 0.035));
        float f = 0.035 + 0.6 * pow(1.0 - max(dot(v, n), 0.0), 4.0), rough = u_room.z;
        float tz = (u_room.w - v_wp.z) / min(r.z, -0.001);
        vec2 h = v_wp.xy + r.xy * tz; float s = rough * tz * 0.55 + 0.02;
        vec2 a = smoothstep(u_wbox.xy - s, u_wbox.xy + s, h) * (1.0 - smoothstep(u_wbox.zw - s, u_wbox.zw + s, h));
        float bar = 1.0 - 0.45 * u_bar * smoothstep(0.05, 0.0, s - 0.03) * smoothstep(0.03, 0.0, abs(fract((h.x + 0.21) / 0.1275 + 0.5) - 0.5) * 0.1275 - 0.006);
        vec3 sp = r.z < -0.01 ? u_win * a.x * a.y * bar : vec3(0.0);
        sp += u_lamp * pow(max(dot(r, normalize(u_lamp_p - v_wp)), 0.0), 1.2 / (rough * rough)) * 0.8;
        lit += (sp * occ + e * 0.10) * f * u_room.y;
    }
    o = vec4(agx(lit), 1.0);
#endif
#ifdef DYN
    int kind = u_k.x > 0.5 && v_uv.x < 1.5 ? int(v_uv.x * 10.0 + 0.5) : 0;
    vec3 col = u_tint.rgb * mix(vec3(1.0), pow(v_col.rgb, vec3(1.9)) * 1.12, u_k.x);
    if (u_k.z > 0.0 && (u_k.x < 0.5 || kind == 11)) col *= tri(u_k2.x) * 1.12;
#ifdef LEAF
    vec4 tx = texture(u_arr, vec3(v_uv, 14.0));
    float al = clamp((tx.a - 0.42) / max(fwidth(tx.a), 0.001) + 0.5, 0.0, 1.0);
    if (al < 0.05) discard;
    col = tx.rgb * pow(v_col.rgb, vec3(2.0)) * 2.6;
#endif
    if (kind == 11) { vec3 q = normalize(v_on); n = normalize(n + (cloth(v_op, q, col) - q)); }
    vec3 c = (clamp((v_wp + n * 0.12 - u_g0) / (u_g1 - u_g0), 0.0, 1.0) * (u_gn - 1.0) + 0.5) / u_gn;
    vec3 a0 = band(c, 0.0), x = band(c, 1.0), y = band(c, 2.0), z = band(c, 3.0);
    const vec3 lum = vec3(0.3, 0.6, 0.1);
#ifdef LEAF
    vec3 ee = max(a0 + x * n.x + y * n.y + z * n.z, a0 * 0.35);
    o = vec4(agx(col * ee * v_col.a / PI), al);
#else
    float sk = kind == 10 ? 1.0 : u_k.w;
    vec3 dv = vec3(dot(x, lum), dot(y, lum), dot(z, lum)), l = normalize(dv + vec3(0.0, 0.02, 0.01));
    vec3 e = max(a0 + (x * n.x + y * n.y + z * n.z), a0 * 0.12);
    e = mix(e, a0, 0.12 + 0.12 * sk);
    float rim = pow(1.0 - max(dot(n, v), 0.0), 3.0), nl = dot(n, l);
    e += a0 * vec3(0.20, 0.035, 0.0) * sk * smoothstep(-0.4, 0.1, nl) * smoothstep(0.7, 0.1, nl);
    vec3 h = normalize(l + v), sp = vec3(0.0), key = a0 + dv * 1.2; float k = max(dot(n, h), 0.0);
    if (kind == 12) sp = (col * 1.2 + 0.015) * hair(v_op, n, v, l, col) * mix(key, vec3(dot(key, lum)), 0.6) * 0.35;
    else if (kind == 10) sp = key * (pow(k, 26.0) * 0.035 + pow(k, 7.0) * 0.012);
    else if (kind == 11) sp = col * a0 * rim * 0.25;
    else if (kind == 14) { vec3 r = reflect(-v, n); sp = max(a0 + (x * r.x + y * r.y + z * r.z) * 1.4, 0.0) * (0.05 + 0.6 * pow(1.0 - max(dot(n, v), 0.0), 4.0)) + key * pow(k, 90.0) * 0.5; }
    else if (u_k.x > 0.5) sp = key * (pow(k, 60.0) * 0.18 + rim * 0.03);
    vec3 em = (col * e + sp) / PI + max(a0 - (x * v.x + y * v.y + z * v.z), 0.0) / PI * rim * 0.16 + u_tint.rgb * u_k.y + (u_k.x > 0.5 && v_uv.x > 1.5 ? col * v_uv.y : vec3(0.0));
    o = vec4(agx(em + col * lights(n, 0.25)), u_tint.a);
#endif
#endif
#ifdef LIT
    int kind = u_k.x > 0.5 && v_uv.x < 1.5 ? int(v_uv.x * 10.0 + 0.5) : 0;
    vec3 col = u_tint.rgb * mix(vec3(1.0), pow(v_col.rgb, vec3(2.0)), u_k.x);
    float al = u_tint.a, wrap = 0.0;
#ifdef LEAF
    vec4 tx = texture(u_arr, vec3(v_uv, 14.0));
    al = clamp((tx.a - 0.42) / max(fwidth(tx.a), 0.001) + 0.5, 0.0, 1.0);
    if (al < 0.05) discard;
    col = tx.rgb * pow(v_col.rgb, vec3(2.0)) * 1.7; wrap = 0.5;
    if (!gl_FrontFacing) n = -n;
#endif
    if (u_k.z > 0.0 && (u_k.x < 0.5 || kind == 11)) col *= tri(u_k2.x) * 1.12;
    if (kind == 11) { vec3 q = normalize(v_on); n = normalize(n + (cloth(v_op, q, col) - q)); wrap = 0.18; }
    if (kind == 10) wrap = 0.35;
    vec3 d = lights(n, wrap);
    float rim = pow(1.0 - max(dot(n, v), 0.0), 3.0);
    vec3 r = col * (d + u_amb * (0.75 + 0.25 * n.y));
    if (kind == 11) r += col * rim * 0.4 * (d + u_amb);
    if (kind == 12 || kind == 10 || kind == 0 || kind == 14) {
        vec3 l = u_ln > 0 ? normalize(u_lp[0].xyz - v_wp) : vec3(0.0, 1.0, 0.0); float k = max(dot(n, normalize(l + v)), 0.0);
        if (kind == 12) r += (col + 0.02) * hair(v_op, n, v, l, col) * d;
        else r += d * (kind == 10 ? pow(k, 24.0) * 0.05 : (u_k.x > 0.5 ? pow(k, 60.0) * 0.20 : 0.0));
    }
    r += u_tint.rgb * u_k.y + (u_k.x > 0.5 && v_uv.x > 1.5 ? col * v_uv.y : vec3(0.0));
    o = vec4(agx(r), al);
#endif
#ifdef FLAT
    // v_uv2.x: 0 khối sáng đều, 1 đốm tròn mềm, 2 quầng sáng
    if (v_uv2.x < 0.5) o = vec4(agx(pow(v_col.rgb, vec3(2.2)) * u_k2.w), v_col.a);
    else { float r = length(v_uv); o = v_uv2.x < 1.5 ? vec4(v_col.rgb, v_col.a * max(1.0 - r, 0.0)) : vec4(v_col.rgb, v_col.a * (pow(max(1.0 - r, 0.0), 3.0) + 0.5 * pow(max(1.0 - r * 2.6, 0.0), 2.0))); }
#endif
#ifdef FIRE
    vec2 u = vec2(v_uv.x * 2.0 - 1.0, 1.0 - v_uv.y); float t = u_time * 1.35;
    #define N2(p) hn(vec3(p, 0.0))
    float a = N2(vec2(u.x * 5.0 + 20.0, u.y * 2.6 - t * 2.4 + 900.0)) * 0.6 + N2(vec2(u.x * 11.0 + 27.0, u.y * 5.0 - t * 4.1 + 900.0)) * 0.4;
    float f = clamp((1.0 - u.x * u.x) * (0.62 + 0.38 * N2(vec2(u.x * 3.4 + 13.0, t * 0.9))) * 1.25 - u.y * 1.05 - (1.0 - a) * (0.35 + u.y * 0.75), 0.0, 1.0) * smoothstep(0.0, 0.10, u.y);
    vec3 c = mix(mix(vec3(0.9, 0.12, 0.01), vec3(1.0, 0.46, 0.06), smoothstep(0.05, 0.35, f)), vec3(1.0, 0.86, 0.42), smoothstep(0.35, 0.75, f));
    o = vec4(pow(c, vec3(0.6)), smoothstep(0.0, 0.18, f) * 0.85);
#endif
#ifdef TEXT
    o = vec4(agx(u_tint.rgb), u_tint.a * texture(u_tex, v_uv).r);
#endif
}
