// Không khí chung của phố: ánh nền theo hướng, bóng hẻm, sương theo độ cao ngả màu nắng, bóng nhà.
global uniform vec3 g_zen;      // ánh từ đỉnh trời
global uniform vec3 g_hor;      // ánh từ chân trời
global uniform vec3 g_bounce;   // ánh hắt từ mặt đường và nhà đối diện
global uniform vec3 g_haze;
global uniform vec3 g_glow;     // quầng nắng trong sương
global uniform vec3 g_sun;      // hướng tới mặt trời
global uniform vec4 g_air;      // đậm, bắt đầu từ đâu, lớp thấp, phố kín (1) hay thoáng (0)
global uniform vec4 g_shade;    // góc bản đồ bóng, 1 / bề rộng, bật (1)
global uniform sampler2D g_shade_map : filter_linear, repeat_disable;
uniform float in_street = 1.0;     // 0: vật nằm ngoài phố (cảnh dựng riêng), không nhận bóng nhà

// x: nắng tới được (0..1), y: phần trời nhìn thấy. Xem shade_march.gdshader.
vec2 house_shade(vec3 p, vec3 n, bool ground) {
	if (g_shade.w * in_street < 0.5) { return vec2(1.0, mix(1.0, smoothstep(-5.0, 15.0, p.y), 0.42 * g_air.w)); }
	vec2 uv = (p.xz + n.xz * 0.9 - g_shade.xy) * g_shade.z;
	vec2 b = abs(uv - 0.5);
	float inside = 1.0 - smoothstep(0.46, 0.5, max(b.x, b.y));
	vec4 c = texture(g_shade_map, uv);
	float lit = c.a;
	if (!ground) {
#ifdef LITE
		lit = smoothstep(-0.5, 0.5, p.y + 0.2 - (c.r + c.g / 255.0) * 128.0);
#else
		// so từng ô rồi mới pha, mép bóng trên tường không bị răng cưa
		vec2 sz = vec2(textureSize(g_shade_map, 0));
		vec2 q = uv * sz - 0.5;
		vec2 f = fract(q);
		ivec2 i = clamp(ivec2(floor(q)), ivec2(0), ivec2(sz) - 2);
		vec4 s;
		for (int k = 0; k < 4; k++) {
			vec2 t = texelFetch(g_shade_map, i + ivec2(k & 1, k >> 1), 0).rg;
			s[k] = smoothstep(-0.5, 0.5, p.y + 0.2 - (t.r + t.g / 255.0) * 128.0);
		}
		lit = mix(mix(s.x, s.y, f.x), mix(s.z, s.w, f.x), f.y);
#endif
	}
	float open = mix(0.2 + 0.8 * c.b, 1.0, smoothstep(0.0, 17.0, p.y) * 0.9);
	return mix(vec2(1.0), vec2(lit, open), inside);
}

vec3 air_light(vec3 n, float open) {
	vec3 e = n.y > 0.0 ? mix(g_hor, g_zen, n.y * n.y * 0.6 + n.y * 0.4) : mix(g_hor, g_bounce, -n.y);
	// phố hẹp: càng thấp càng thấy ít trời, bù lại nhận ánh hắt ấm từ mặt đường
	return e * open + g_bounce * (1.0 - open) * 0.8;
}

vec4 air_fog(vec3 p, vec3 cam) {
	vec3 d = p - cam;
	float t = length(d);
	d /= max(t, 0.001);
	float low = exp(-max(p.y, 0.0) * 0.035);
	float f = 1.0 - exp(-max(t - g_air.y, 0.0) * g_air.x * (0.45 + g_air.z * low));
	float s = max(dot(d, g_sun), 0.0);
	return vec4(g_haze + g_glow * (0.35 * pow(s, 4.0) + 0.5 * pow(s, 24.0)), min(f, 0.97));
}
