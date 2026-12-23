shader_type spatial;
// Biển hiệu: chữ vẽ sẵn trong một tấm ảnh lớn, ban đêm tự phát sáng.
render_mode cull_disabled, ambient_light_disabled;
#include "res://shaders/air.gdshaderinc"
uniform sampler2D atlas : source_color, filter_linear_mipmap;
uniform float night = 0.0;
varying vec3 wpos;
varying vec3 wnrm;
varying float v_sun;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 c = texture(atlas, UV).rgb;
	ALBEDO = c * (1.0 - night * 0.5);
	vec3 fn = FRONT_FACING ? wnrm : -wnrm;
	vec2 hs = house_shade(wpos, fn, false);
	v_sun = hs.x;
	EMISSION = c * night * 1.6 * COLOR.a + ALBEDO * air_light(fn, hs.y);
	FOG = air_fog(wpos, CAMERA_POSITION_WORLD);
}

void light() {
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? v_sun : 1.0) * max(dot(NORMAL, LIGHT), 0.0) / PI;
}
