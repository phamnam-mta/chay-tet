shader_type canvas_item;
// Từ bản đồ độ cao tính một lần cho cả khu: RG là độ cao mà bóng nhà phủ tới tại mỗi điểm,
// B là phần trời nhìn thấy từ mặt đất, A là nắng tới mặt đất (mép bóng mềm dần theo khoảng cách).
render_mode blend_disabled, unshaded;
uniform sampler2D hmap : filter_linear, repeat_disable;
uniform vec2 to_sun = vec2(1.0, 0.0);
uniform float slope = 1.0;       // tan góc mặt trời
uniform float span = 512.0;

float high(vec2 uv) {
	vec2 c = texture(hmap, uv).rg;
	return (c.r + c.g / 255.0) * 128.0;
}
void fragment() {
	float vis = 0.0;
	float top = 0.0;
	for (int s = 0; s < 3; s++) {
		float a = float(s - 1) * 0.022;
		vec2 dir = vec2(to_sun.x - to_sun.y * a, to_sun.y + to_sun.x * a) / span;
		float k = slope * (1.0 + a * 0.8);
		float up = 0.0;
		float soft = 0.0;
		for (int i = 0; i < 52; i++) {
			float f = float(i);
			float d = 1.1 + f * 0.8 + f * f * 0.085;
			float h = high(UV + dir * d) - d * k;
			up = max(up, h);
			soft = max(soft, clamp(h / (0.35 + d * 0.035) * 0.5 + 0.5, 0.0, 1.0) * step(0.5, h + d * k));
		}
		vis += (1.0 - soft) / 3.0;
		top += up / 3.0;
	}
	float sky = 0.0;
	for (int j = 0; j < 10; j++) {
		float a = 0.31 + 0.6283 * float(j);
		vec2 dir = vec2(cos(a), sin(a)) / span;
		float hz = 0.0;
		hz = max(hz, high(UV + dir * 1.2) / 1.6);
		hz = max(hz, high(UV + dir * 2.8) / 2.8);
		hz = max(hz, high(UV + dir * 6.0) / 6.0);
		hz = max(hz, high(UV + dir * 11.0) / 11.0);
		hz = max(hz, high(UV + dir * 19.0) / 19.0);
		sky += 1.0 / (1.0 + hz * hz);      // phần trời còn lại trên góc che
	}
	float t = clamp(top / 128.0, 0.0, 0.999) * 255.0;
	COLOR = vec4(floor(t) / 255.0, fract(t), sky / 10.0, vis);
}
