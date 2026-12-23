shader_type sky;
// Trời Hà Nội tháng Chạp: chuyển màu êm, quầng nắng, mây mỏng có viền sáng, đêm có sao lác đác.
uniform vec3 zen;
uniform vec3 hor;
uniform vec3 glow;
uniform vec3 cloud_lit;
uniform vec3 cloud_dark;
uniform vec3 sun_dir;
uniform float cover = 0.5;
uniform float stars = 0.0;
uniform float drift = 0.0;

float h2(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	float a = 0.5, s = 0.0;
	for (int i = 0; i < 4; i++) { s += a * n2(p); p = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * p + 7.3; a *= 0.5; }
	return s;
}
void sky() {
	vec3 d = EYEDIR;
	float y = max(d.y, 0.0);
	vec3 c = mix(hor, zen, pow(y, 0.55));
	float s = max(dot(d, sun_dir), 0.0);
	c += glow * (0.3 * pow(s, 5.0) + 0.55 * pow(s, 40.0) + 3.0 * smoothstep(0.9994, 0.9998, s) * (1.0 - stars));
	if (d.y > 0.02) {
		vec2 q = d.xz / (d.y + 0.22) * 1.5 + drift;
		float n = fbm(q);
		float m = smoothstep(1.0 - cover * 0.9 - 0.1, 1.25 - cover * 0.7, n * 1.35 + 0.12);
		float n3 = fbm(q + sun_dir.xz * 0.22);           // dày hơn về phía nắng thì tối hơn
		vec3 cc = mix(cloud_lit, cloud_dark, smoothstep(-0.10, 0.16, n3 - n + 0.03 + n * 0.12));
		cc += glow * 0.35 * pow(s, 6.0) * (1.0 - m * 0.5);
		c = mix(c, cc, m * smoothstep(0.02, 0.22, d.y) * 0.85);
		if (stars > 0.01) {
			vec2 g = d.xz / (d.y + 0.4) * 90.0;
			float r = h2(floor(g));
			vec2 f = fract(g) - 0.5;
			c += vec3(0.8, 0.85, 1.0) * step(0.985, r) * smoothstep(0.2, 0.0, length(f)) * stars * (1.0 - m) * 0.8;
		}
	}
	COLOR = c;
}
