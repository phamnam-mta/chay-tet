shader_type spatial;
// Biển hiệu: chữ vẽ sẵn trong một tấm ảnh lớn, ban đêm tự phát sáng.
render_mode diffuse_lambert, specular_disabled, cull_disabled;
uniform sampler2D atlas : source_color, filter_linear_mipmap;
uniform float night = 0.0;
void fragment() {
	vec3 c = texture(atlas, UV).rgb;
	ALBEDO = c * (1.0 - night * 0.5);
	EMISSION = c * night * 1.6 * COLOR.a;
}
