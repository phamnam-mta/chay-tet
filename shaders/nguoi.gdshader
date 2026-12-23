shader_type spatial;
// Người nhìn gần dưới đèn thường (cảnh ngoài phòng). Màu nằm ở đỉnh, khai kiểu web.
#include "res://shaders/nguoi.gdshaderinc"
uniform sampler2D tex : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
varying vec3 op;
varying vec3 on;
varying float v_kind;
varying float v_sheen;

void vertex() {
	op = VERTEX; on = NORMAL;
	v_kind = UV.x > 1.5 ? 0.0 : UV.x * 10.0;
}

void fragment() {
	vec3 col = pow(COLOR.rgb, vec3(2.0));
	int kind = int(v_kind + 0.5);
	vec3 n = normalize(on);
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	ROUGHNESS = 0.8; SPECULAR = 0.25;
	v_sheen = 0.0;
	if (kind == 11) {
		vec3 w = abs(n); w /= w.x + w.y + w.z;
		col *= (texture(tex, op.yz * 5.0).rgb * w.x + texture(tex, op.xz * 5.0).rgb * w.y + texture(tex, op.xy * 5.0).rgb * w.z) * 1.12;
		vec3 m = ng_cloth(op, n, col);
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * MODEL_MATRIX * vec4(m - n, 0.0)).xyz);
		float rim = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 3.0);
		col += col * rim * 0.5;
		ROUGHNESS = 0.95; SPECULAR = 0.1;
	} else if (kind == 10) {
		ROUGHNESS = 0.55; SPECULAR = 0.35;
		col *= vec3(1.03, 1.0, 0.98);
	} else if (kind == 12) {
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		float s = ng_hair(op, wn, v, normalize(vec3(0.3, 1.0, 0.45)), col);
		v_sheen = s;
		ROUGHNESS = 0.6; SPECULAR = 0.2;
	} else {
		ROUGHNESS = 0.35; SPECULAR = 0.5;
	}
	ALBEDO = col;
	if (UV.x > 1.5) EMISSION = col * UV.y;
}

void light() {
	float wrap = v_kind > 9.5 && v_kind < 10.5 ? 0.35 : (v_kind > 10.5 ? 0.18 : 0.0);
	float nl = dot(NORMAL, LIGHT);
	float d = max((nl + wrap) / (1.0 + wrap), 0.0);
	vec3 bleed = v_kind > 9.5 && v_kind < 10.5 ? vec3(0.16, 0.03, 0.01) * smoothstep(-0.35, 0.15, nl) * smoothstep(0.6, 0.0, nl) : vec3(0.0);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * (d + bleed) / PI;
	vec3 h = normalize(VIEW + LIGHT);
	float a = max(ROUGHNESS * ROUGHNESS, 0.02);
	float nh = max(dot(NORMAL, h), 0.0);
	float k = nh * nh * (a * a - 1.0) + 1.0;
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * v_sheen * 0.22 * max(nl, 0.0);
	SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * max(nl, 0.0) * SPECULAR_AMOUNT * min(a * a / (PI * k * k), 12.0) * 0.08;
}
