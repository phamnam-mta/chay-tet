// Bề mặt của người nhìn gần, dùng chung cho cảnh có sáng tính sẵn và cảnh đèn thường.
// kind theo MeshKit.tag * 10: 10 da, 11 vải, 12 tóc.
float ng_h(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yzx + 33.33); return fract((p.x + p.y) * p.z); }
float ng_noise(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(ng_h(i), ng_h(i + vec3(1, 0, 0)), f.x), mix(ng_h(i + vec3(0, 1, 0)), ng_h(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(ng_h(i + vec3(0, 0, 1)), ng_h(i + vec3(1, 0, 1)), f.x), mix(ng_h(i + vec3(0, 1, 1)), ng_h(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
// nếp vải: vài nếp dài xiên, đậm ở chỗ gập
float ng_fold(vec3 p) {
#ifdef LITE
	return 0.5;
#else
	vec3 w = p + 0.05 * vec3(ng_noise(p * 7.0), 0.0, ng_noise(p * 7.0 + 9.0));
	float a = ng_noise(vec3(w.x * 6.0, w.y * 15.0 + w.x * 9.0, w.z * 6.0));
	float b = ng_noise(vec3(w.x * 13.0 + 4.0, w.y * 9.0 - w.z * 11.0, w.z * 13.0));
	return a * 0.65 + b * 0.35;
#endif
}
vec3 ng_cloth(vec3 p, vec3 n, inout vec3 col) {
#ifdef LITE
	return n;
#else
	const float e = 0.012;
	float h = ng_fold(p);
	vec3 g = vec3(ng_fold(p + vec3(e, 0, 0)), ng_fold(p + vec3(0, e, 0)), ng_fold(p + vec3(0, 0, e))) - h;
	col *= 0.92 + 0.14 * smoothstep(0.25, 0.7, h);
	return normalize(n - (g - n * dot(g, n)) / e * 0.042);
#endif
}
// tóc óng thành vòng sáng theo sợi
float ng_hair(vec3 p, vec3 n, vec3 v, vec3 l, inout vec3 col) {
	float st = ng_h(vec3(floor(atan(p.x, p.z) * 90.0), 3.0, 1.0));
	col *= 0.90 + 0.20 * st;
	vec3 t = normalize(vec3(0.0, -1.0, 0.0) + n * (n.y + (st - 0.5) * 0.35));
	vec3 h = normalize(l + v);
	float d = dot(t, h);
	return pow(max(1.0 - d * d, 0.0), 42.0) * (0.5 + st) * max(dot(n, l) * 0.6 + 0.4, 0.0);
}
