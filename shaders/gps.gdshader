shader_type spatial;
// Vệt dẫn đường mờ trên mặt đường, chạy dọc theo hướng đi.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
uniform vec4 tint : source_color = vec4(0.0, 0.62, 0.95, 1.0);
void fragment() {
	float edge = 1.0 - smoothstep(0.55, 1.0, abs(UV.x));
	float chevron = fract(UV.y * 0.18 - TIME * 0.9 - abs(UV.x) * 0.35);
	float pulse = smoothstep(0.0, 0.25, chevron) * (1.0 - smoothstep(0.35, 0.55, chevron));
	ALBEDO = mix(tint.rgb, vec3(0.75, 0.97, 1.0), pulse * 0.6);
	ALPHA = edge * (0.5 + pulse * 0.35);
}
