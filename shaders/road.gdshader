shader_type spatial;
// Mặt đường: nhựa đường theo tọa độ thế giới, vạch kẻ theo UV
// (UV.x: -1..1 ngang mặt đường, UV.y: mét dọc đường). COLOR.r = loại đường.
render_mode ambient_light_disabled;
#include "res://shaders/air.gdshaderinc"

uniform sampler2D asphalt : filter_linear_mipmap_anisotropic, repeat_enable;      // nhua.jpg: RG độ nghiêng, B sáng tối
uniform float night = 0.0;
uniform float wet = 0.0;

varying vec3 wpos;
varying float v_sun;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec3 rel = texture(asphalt, wpos.xz * 0.25).rgb;
	float gr = clamp(rel.b * 2.0, 0.0, 1.8);
	vec3 base = vec3(0.215, 0.209, 0.205) * gr;
	float kind = COLOR.r; // 0 chính, 0.33 phố, 0.66 ngõ, 1 cầu
	float side = abs(UV.x);
	float line = 0.0;
	if (kind < 0.5) {
		// vạch giữa nét đứt (phố) hoặc vạch đôi (đường chính)
		float dash = step(0.5, fract(UV.y / 6.0));
		float center = 1.0 - smoothstep(0.012, 0.022, abs(UV.x));
		line = kind < 0.15 ? (1.0 - smoothstep(0.01, 0.02, abs(abs(UV.x) - 0.03))) : center * dash;
		line = max(line, 1.0 - smoothstep(0.012, 0.02, abs(side - 0.9)));
	}
	vec3 lc = kind < 0.15 ? vec3(0.95, 0.8, 0.25) : vec3(0.92);
	if (kind > 0.5 && kind < 0.8) { base = mix(base, vec3(0.30, 0.285, 0.265) * gr, 0.6); }
	// sơn vạch mòn theo mặt đá
	vec3 col = mix(base, lc * 0.72, line * smoothstep(0.25, 0.75, gr * 0.55 + vnoise(wpos.xz * 2.3) * 0.5) * 0.9);
	float rough = mix(0.92, 0.3, wet);
#ifndef LITE
	// vũng nước đọng: chỗ trũng ướt trước, mặt nhẵn như gương
	float low = vnoise(wpos.xz * 0.35) * 0.65 + vnoise(wpos.xz * 1.1 + 5.0) * 0.35;
	float pud = smoothstep(1.02 - wet * 0.55, 1.12 - wet * 0.55, low) * step(0.01, wet);
	col *= 1.0 - 0.22 * wet - 0.2 * pud;
	rough = mix(rough, 0.04, pud);
	// vệt vá, vết bánh xe
	col *= 0.86 + 0.22 * vnoise(vec2(wpos.x * 0.22, wpos.z * 0.22) + 3.0);
	// vệt bánh xe miết bóng, mép đường đọng cát bụi, dầu nhỏ giữa làn
	float lane = abs(side - 0.45);
	col *= 1.0 - 0.10 * smoothstep(0.22, 0.05, abs(lane - 0.14)) * (0.6 + 0.6 * vnoise(vec2(UV.y * 0.08, side * 3.0)));
	float dust = smoothstep(0.80, 1.0, side) * step(side, 1.01) * (0.4 + 0.9 * vnoise(wpos.xz * 1.6));
	col = mix(col, vec3(0.23, 0.2, 0.165) * gr, dust * 0.55 * (1.0 - wet));
	vec2 nt = (rel.rg * 2.0 - 1.0) * (1.0 - pud) * clamp(1.0 - length(VERTEX) / 70.0, 0.0, 1.0);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(nt.x, 1.0, -nt.y)), 0.0)).xyz);
#endif
	ALBEDO = col;
	// ban đêm: ánh đèn đường vàng nhẹ để mặt đường không đen kịt
#ifdef PLUS
	EMISSION = (col * vec3(1.0, 0.82, 0.6) * 0.3 +
#else
	EMISSION = (col * vec3(1.0, 0.82, 0.6) * 0.55 +
#endif
	  vec3(0.012, 0.011, 0.014)) * night;
#ifndef LITE
	#ifndef RAY
	// không có phản chiếu thật: vũng nước soi màu trời và ánh cửa hàng hai bên
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float cell = floor(UV.y / 4.5) + sign(UV.x) * 57.0;
	float cr = hash(vec2(cell, 3.0));
	vec3 shop = mix(vec3(1.0, 0.72, 0.4), 0.55 + 0.45 * cos(6.283 * (cr + vec3(0.0, 0.33, 0.67))), 0.3);
	float across = smoothstep(0.05, 0.85, side) * smoothstep(0.0, 0.25, fract(UV.y / 4.5)) * smoothstep(1.0, 0.7, fract(UV.y / 4.5));
	vec3 mirror = mix(vec3(0.62, 0.68, 0.72), vec3(0.05, 0.055, 0.11), night) + shop * across * night * step(0.3, cr) * 0.55;
	EMISSION += mirror * fr * mix(wet * 0.18, 0.75, pud);
	#endif
#endif
	vec2 hs = house_shade(wpos, vec3(0.0), wpos.y < 0.5);
	v_sun = hs.x;
	EMISSION += col * air_light(vec3(0.0, 1.0, 0.0), hs.y);
	FOG = air_fog(wpos, CAMERA_POSITION_WORLD);
	ROUGHNESS = rough;
	METALLIC = 0.0;
	SPECULAR = mix(0.3, 0.8, wet);
}

void light() {
	float att = ATTENUATION * (LIGHT_IS_DIRECTIONAL ? v_sun : 1.0);
	float nl = max(dot(NORMAL, LIGHT), 0.0);
	DIFFUSE_LIGHT += LIGHT_COLOR * att * nl / PI;
	vec3 h = normalize(VIEW + LIGHT);
	float a = max(ROUGHNESS * ROUGHNESS, 0.02);
	float nh = max(dot(NORMAL, h), 0.0);
	float k = nh * nh * (a * a - 1.0) + 1.0;
	SPECULAR_LIGHT += LIGHT_COLOR * att * nl * SPECULAR_AMOUNT * min(a * a / (PI * k * k), 12.0) * 0.08;
}
