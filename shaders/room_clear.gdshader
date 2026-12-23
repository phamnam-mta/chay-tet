shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
// Đồ trong suốt. Người và đồ rời trong phòng: lấy sáng từ lưới cảm sáng đã tính sẵn.
uniform vec4 tint : source_color = vec4(1.0);
uniform float by_vertex = 0.0;
uniform float glow = 0.0;
uniform float weave = 0.0;
uniform float skin = 0.0;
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

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - origin;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	op = VERTEX; on = NORMAL;
	COLOR.rgb = pow(COLOR.rgb, vec3(1.25));
}

vec3 band(vec3 c, float b) { return texture(probe, vec3(c.xy, (c.z + b) * 0.25)).rgb; }

void fragment() {
	vec3 n = normalize(wn);
	vec3 c = (clamp((wp + n * 0.12 - g0) / (g1 - g0), 0.0, 1.0) * (gn - 1.0) + 0.5) / gn;
	vec3 a0 = band(c, 0.0), x = band(c, 1.0), y = band(c, 2.0), z = band(c, 3.0);
	vec3 e = max(a0 + (x * n.x + y * n.y + z * n.z), a0 * 0.12);
	e = mix(e, a0, 0.12 + 0.12 * skin);
	vec3 col = tint.rgb * mix(vec3(1.0), COLOR.rgb, by_vertex);
	if (weave > 0.0) {
		vec3 w = abs(on); w /= w.x + w.y + w.z;
		col *= (texture(tex, op.yz * weave_scale).rgb * w.x + texture(tex, op.xz * weave_scale).rgb * w.y + texture(tex, op.xy * weave_scale).rgb * w.z) * 1.12;
	}
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float rim = pow(1.0 - max(dot(n, v), 0.0), 3.0);
	ALBEDO = col;
	EMISSION = col * e / PI * (1.0 + vec3(0.10, 0.02, -0.02) * skin) + max(a0 - (x * v.x + y * v.y + z * v.z), 0.0) / PI * rim * 0.16 + tint.rgb * glow;
	ALPHA = tint.a;
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT) * 0.8 + 0.2, 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
}
