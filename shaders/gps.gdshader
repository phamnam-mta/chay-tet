shader_type spatial;
// Vệt dẫn đường mờ trên mặt đường, chạy dọc theo hướng đi.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform vec4 tint : source_color = vec4(0.2, 0.85, 1.0, 1.0);
uniform float strength = 0.55;
void fragment() {
	float edge = 1.0 - smoothstep(0.55, 1.0, abs(UV.x));
	float chevron = fract(UV.y * 0.18 - TIME * 0.9 - abs(UV.x) * 0.35);
	float pulse = smoothstep(0.0, 0.25, chevron) * (1.0 - smoothstep(0.35, 0.55, chevron));
	ALBEDO = tint.rgb * edge * (0.35 + pulse * 0.9) * strength;
}
