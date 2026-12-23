shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
// Người và đồ rời trong phòng: lấy sáng từ lưới cảm sáng đã tính sẵn.
#include "res://shaders/nguoi.gdshaderinc"
uniform vec4 tint : source_color = vec4(1.0);
uniform float by_vertex = 0.0;
uniform float glow = 0.0;
uniform float weave = 0.0;
uniform float skin = 0.0;
uniform float shine = 0.0;
uniform float weave_scale = 5.0;
uniform sampler2D tex : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler3D probe : filter_linear, repeat_disable;
uniform vec3 g0;
uniform vec3 g1;
uniform vec3 gn;
uniform vec3 origin;
varying vec3 wp;
varying vec3 wn;
varying vec3 op;
varying vec3 on;
varying float v_kind;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - origin;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	op = VERTEX; on = NORMAL;
	v_kind = by_vertex > 0.5 && UV.x < 1.5 ? UV.x * 10.0 : 0.0;
	COLOR.rgb = pow(COLOR.rgb, vec3(1.25));
}

vec3 band(vec3 c, float b) { return texture(probe, vec3(c.xy, (c.z + b) * 0.25)).rgb; }

void fragment() {
	vec3 n = normalize(wn);
	int kind = int(v_kind + 0.5);
	vec3 col = tint.rgb * mix(vec3(1.0), COLOR.rgb, by_vertex);
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	if (weave > 0.0 && (by_vertex < 0.5 || kind == 11)) {
		vec3 w = abs(on); w /= w.x + w.y + w.z;
		col *= (texture(tex, op.yz * weave_scale).rgb * w.x + texture(tex, op.xz * weave_scale).rgb * w.y + texture(tex, op.xy * weave_scale).rgb * w.z) * 1.12;
	}
	if (kind == 11) {
		vec3 o = normalize(on);
		n = normalize(n + mat3(MODEL_MATRIX) * (ng_cloth(op, o, col) - o) / length(MODEL_MATRIX[0].xyz));
	}
	vec3 c = (clamp((wp + n * 0.12 - g0) / (g1 - g0), 0.0, 1.0) * (gn - 1.0) + 0.5) / gn;
	vec3 a0 = band(c, 0.0), x = band(c, 1.0), y = band(c, 2.0), z = band(c, 3.0);
	const vec3 lum = vec3(0.3, 0.6, 0.1);
	float sk = kind == 10 ? 1.0 : skin;
	vec3 dirv = vec3(dot(x, lum), dot(y, lum), dot(z, lum));
	vec3 l = normalize(dirv + vec3(0.0, 0.02, 0.01));
	vec3 e = max(a0 + (x * n.x + y * n.y + z * n.z), a0 * 0.12);
	e = mix(e, a0, 0.12 + 0.12 * sk);
	float rim = pow(1.0 - max(dot(n, v), 0.0), 3.0);
	// da: máu ửng ở ranh sáng tối
	float nl = dot(n, l);
	e += a0 * vec3(0.20, 0.035, 0.0) * sk * smoothstep(-0.4, 0.1, nl) * smoothstep(0.7, 0.1, nl);
	vec3 spec = vec3(0.0);
	vec3 h = normalize(l + v);
	float k = max(dot(n, h), 0.0);
	vec3 key = a0 + dirv * 1.2;
	if (kind == 12) spec = (col * 1.2 + 0.015) * ng_hair(op, n, v, l, col) * mix(key, vec3(dot(key, lum)), 0.6) * 0.35;
	else if (kind == 10) spec = key * (pow(k, 26.0) * 0.035 + pow(k, 7.0) * 0.012);
	else if (kind == 11) spec = col * a0 * rim * 0.25;
	else if (kind == 14) {      // sơn xe, kim loại: soi lại ánh sáng quanh
		vec3 r = reflect(-v, n);
		vec3 er = max(a0 + (x * r.x + y * r.y + z * r.z) * 1.4, vec3(0.0));
		spec = er * (0.05 + 0.6 * pow(1.0 - max(dot(n, v), 0.0), 4.0)) + key * pow(k, 90.0) * 0.5;
	}
	else if (by_vertex > 0.5) spec = key * (pow(k, 60.0) * 0.18 + rim * 0.03);
	else spec = key * pow(k, 40.0) * shine;
	ALBEDO = col;
	EMISSION = (col * e + spec) / PI + max(a0 - (x * v.x + y * v.y + z * v.z), 0.0) / PI * rim * 0.16 + tint.rgb * glow + (by_vertex > 0.5 && UV.x > 1.5 ? col * UV.y : vec3(0.0));
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT) * 0.8 + 0.2, 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
}
