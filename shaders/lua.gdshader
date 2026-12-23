shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Ngọn lửa bếp củi: tấm luôn quay về máy quay, nhiễu trôi lên.
uniform float power = 1.0;
float h2(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 4375.85); }
float n2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	mat4 b = mat4(vec4(normalize(cross(vec3(0, 1, 0), INV_VIEW_MATRIX[2].xyz)), 0.0), vec4(0, 1, 0, 0), vec4(normalize(cross(INV_VIEW_MATRIX[0].xyz, vec3(0, 1, 0))), 0.0), MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * b;
}
void fragment() {
	vec2 u = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float t = TIME * 1.35;
	float a = n2(vec2(u.x * 5.0, u.y * 2.6 - t * 2.4)) * 0.6 + n2(vec2(u.x * 11.0 + 7.0, u.y * 5.0 - t * 4.1)) * 0.4;
	float tong = 0.62 + 0.38 * n2(vec2(u.x * 3.4 + 3.0, t * 0.9));      // từng lưỡi cao thấp
	float body = (1.0 - u.x * u.x) * tong;
	float f = clamp(body * 1.25 - u.y * 1.05 - (1.0 - a) * (0.35 + u.y * 0.75), 0.0, 1.0);
	f *= smoothstep(0.0, 0.10, u.y);
	vec3 c = mix(vec3(0.9, 0.12, 0.01), vec3(1.0, 0.46, 0.06), smoothstep(0.05, 0.35, f));
	c = mix(c, vec3(1.0, 0.86, 0.42), smoothstep(0.35, 0.75, f));
	ALBEDO = c * smoothstep(0.0, 0.18, f) * power * 0.7;
}
