shader_type spatial;
// Biển hiệu: chữ vẽ sẵn trong một tấm ảnh lớn, ban đêm tự phát sáng.
render_mode diffuse_lambert, specular_disabled, cull_disabled, ambient_light_disabled;
#include "res://shaders/air.gdshaderinc"
uniform sampler2D atlas : source_color, filter_linear_mipmap;
uniform float night = 0.0;
varying vec3 wpos;
varying vec3 wnrm;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 c = texture(atlas, UV).rgb;
	ALBEDO = c * (1.0 - night * 0.5);
	EMISSION = c * night * 1.6 * COLOR.a + ALBEDO * air_light(FRONT_FACING ? wnrm : -wnrm, wpos.y);
	FOG = air_fog(wpos, CAMERA_POSITION_WORLD);
}
