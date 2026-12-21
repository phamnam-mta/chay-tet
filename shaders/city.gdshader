shader_type spatial;
// Vật liệu chung cho nhà, cột điện, đồ vật: màu đỉnh làm màu chính,
// UV.x > 1.5 đánh dấu phần tự phát sáng (biển hiệu, cửa sổ, đèn lồng) khi trời tối.
render_mode diffuse_lambert, specular_disabled;

uniform float night : hint_range(0.0, 1.0) = 0.0;
uniform float wet : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D wall_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float wall_tex_amount = 0.35;

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 col = COLOR.rgb;
	// vân tường nhẹ theo tọa độ thế giới, giúp mặt nhà bớt phẳng
	vec2 tuv = abs(wnrm.x) > 0.5 ? wpos.zy : (abs(wnrm.y) > 0.5 ? wpos.xz : wpos.xy);
	float t = texture(wall_tex, tuv * 0.25).r;
	col *= mix(1.0, 0.6 + t * 0.8, wall_tex_amount);
	float glow = UV.x > 1.5 ? UV.y : 0.0;
	ALBEDO = col * (1.0 - glow * night * 0.6);
	ROUGHNESS = mix(0.9, 0.35, wet);
	EMISSION = COLOR.rgb * glow * night * 2.2;
}
