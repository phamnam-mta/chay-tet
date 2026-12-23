// Không khí chung của phố: ánh nền theo hướng, bóng hẻm, sương theo độ cao ngả màu nắng.
global uniform vec3 g_zen;      // ánh từ đỉnh trời
global uniform vec3 g_hor;      // ánh từ chân trời
global uniform vec3 g_bounce;   // ánh hắt từ mặt đường và nhà đối diện
global uniform vec3 g_haze;
global uniform vec3 g_glow;     // quầng nắng trong sương
global uniform vec3 g_sun;      // hướng tới mặt trời
global uniform vec4 g_air;      // đậm, bắt đầu từ đâu, lớp thấp, phố kín (1) hay thoáng (0)

vec3 air_light(vec3 n, float h) {
	vec3 e = n.y > 0.0 ? mix(g_hor, g_zen, n.y * n.y * 0.6 + n.y * 0.4) : mix(g_hor, g_bounce, -n.y);
	// phố hẹp: càng thấp càng thấy ít trời, bù lại nhận ánh hắt ấm từ mặt đường
	float open = mix(1.0, smoothstep(-5.0, 15.0, h), 0.42 * g_air.w);
	return e * open + g_bounce * (1.0 - open) * 0.75;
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
