shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, cull_back;
// Bề mặt trong phòng: màu × ánh sáng tính sẵn, thêm bóng mềm của người và ánh phản chiếu của cửa sổ, bóng đèn.
uniform sampler2D tex : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D light_map : filter_linear, repeat_disable;
uniform float light_max = 8.0;
uniform float gloss = 0.0;
uniform float rough = 0.12;
uniform vec3 key_pos;
uniform vec3 win;
uniform float win_z = -1.95;      // chỗ sáng lớn soi bóng xuống sàn: hình chữ nhật trên mặt phẳng z
uniform vec4 win_box = vec4(-0.34, 1.08, 0.94, 2.2);
uniform float win_bar = 1.0;
uniform vec3 lamp;
uniform vec3 lamp_pos;
uniform vec3 origin;
uniform int ball_n = 0;
uniform vec4 balls[32];
varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - origin;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	COLOR.rgb = pow(COLOR.rgb, vec3(1.2));
}

void fragment() {
	vec3 n = normalize(wn);
	vec3 col = texture(tex, UV).rgb * COLOR.rgb;
	vec3 e = pow(texture(light_map, UV2).rgb, vec3(2.4)) * light_max;
	// người che ánh sáng: phần tỏa đều và phần từ nguồn chính
	vec3 k = key_pos - wp;
	float kd = length(k);
	k /= kd;
	float occ = 1.0, sh = 1.0;
	for (int i = 0; i < ball_n; i++) {
		vec3 d = balls[i].xyz - wp;
		float r = balls[i].w, l2 = max(dot(d, d), r * r * 0.6), l = sqrt(l2);
		occ *= 1.0 - 0.62 * clamp(dot(n, d) / l + 0.15, 0.0, 1.0) * min(r * r / l2, 1.0);
#ifndef LITE
		float t = dot(d, k);
		if (t > 0.0 && t < kd) {
			float m = length(d - k * t), w = 0.02 + 0.20 * t / kd * (1.0 + kd * 0.3);
			sh *= 1.0 - 0.55 * smoothstep(r + w, max(r - w, 0.0), m) * min(1.0, r / (w + 0.05));
		}
#endif
	}
	e *= occ * mix(1.0, sh, 0.75 * smoothstep(-0.05, 0.25, dot(n, k)));
	vec3 lit = col * e / PI;
	if (gloss > 0.0) {
		vec3 cam = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz - origin;
		vec3 v = normalize(wp - cam);
		float g = texture(tex, UV).g;
		vec3 r = reflect(v, normalize(n + vec3(g - 0.6, 0.0, g - 0.6) * 0.035));
		float f = 0.035 + 0.6 * pow(1.0 - max(dot(-v, n), 0.0), 4.0);
		// cửa sổ là hình chữ nhật trên tường sau
		float tz = (win_z - wp.z) / min(r.z, -0.001);
		vec2 h = wp.xy + r.xy * tz;
		float s = rough * tz * 0.55 + 0.02;
		vec2 a = smoothstep(win_box.xy - s, win_box.xy + s, h) * (1.0 - smoothstep(win_box.zw - s, win_box.zw + s, h));
		float bar = 1.0 - 0.45 * win_bar * smoothstep(0.05, 0.0, s - 0.03) * smoothstep(0.03, 0.0, abs(fract((h.x + 0.21) / 0.1275 + 0.5) - 0.5) * 0.1275 - 0.006);
		vec3 sp = r.z < -0.01 ? win * a.x * a.y * bar : vec3(0.0);
		vec3 ld = normalize(lamp_pos - wp);
		sp += lamp * pow(max(dot(r, ld), 0.0), 1.2 / (rough * rough)) * 0.8;
		lit += (sp * occ + e * 0.10) * f * gloss;
	}
	ALBEDO = col;
	ROUGHNESS = 1.0;
	EMISSION = lit;
}

void light() {
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
}
