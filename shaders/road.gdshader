shader_type spatial;
// Mặt đường: nhựa đường theo tọa độ thế giới, vạch kẻ theo UV
// (UV.x: -1..1 ngang mặt đường, UV.y: mét dọc đường). COLOR.r = loại đường.
render_mode diffuse_lambert, specular_schlick_ggx;

uniform sampler2D asphalt : source_color, filter_linear_mipmap, repeat_enable;
uniform float night = 0.0;
uniform float wet = 0.0;

varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec3 a = texture(asphalt, wpos.xz * 0.12).rgb;
	vec3 base = mix(vec3(0.20, 0.20, 0.22), a * 0.75, 0.75);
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
	if (kind > 0.5 && kind < 0.8) { base = mix(base, vec3(0.42, 0.40, 0.38), 0.6); }
	vec3 col = mix(base, lc, line * 0.85);
	ALBEDO = col;
	// ban đêm: ánh đèn đường vàng nhẹ để mặt đường không đen kịt
	EMISSION = (col * vec3(1.0, 0.82, 0.6) * 0.55 + vec3(0.012, 0.011, 0.014)) * night;
	ROUGHNESS = mix(0.92, 0.15, wet);
	METALLIC = 0.0;
	SPECULAR = mix(0.3, 0.8, wet);
}
