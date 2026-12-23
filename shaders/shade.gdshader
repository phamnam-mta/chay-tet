shader_type spatial;
// Bóng mềm ở khe kẽ: chân tường, dưới mái hiên, quanh gốc cây. COLOR.a là độ đậm.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/air.gdshaderinc"
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float a = COLOR.a;
	vec4 f = air_fog(wpos, CAMERA_POSITION_WORLD);
	ALBEDO = vec3(0.022, 0.018, 0.022);
	ALPHA = a * a * (3.0 - 2.0 * a) * (1.0 - f.a);
	FOG = vec4(0.0);
}
