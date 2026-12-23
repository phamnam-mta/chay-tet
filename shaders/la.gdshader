shader_type spatial;
// Tán lá: tấm ảnh chùm lá cắt theo nét. COLOR.rgb nhuộm màu, COLOR.a là độ khuất trong tán.
render_mode cull_disabled, ambient_light_disabled;
#include "res://shaders/air.gdshaderinc"
uniform sampler2D leaf_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float night = 0.0;
varying vec3 wpos;
varying vec3 wnrm;
varying float v_sun;
varying vec3 v_thin;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float k = smoothstep(1.0, 7.0, wpos.y);
	float ph = dot(wpos.xz, vec2(0.11, 0.07));
	vec3 w = vec3(sin(TIME * 0.9 + ph) * 0.11 + sin(TIME * 2.3 + ph * 5.0) * 0.03, 0.0, cos(TIME * 0.7 + ph * 1.3) * 0.08) * k;
	w += NORMAL * sin(TIME * 3.4 + dot(wpos, vec3(2.1, 1.7, 1.9))) * 0.03 * k;
	VERTEX += w;
	wpos += w;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec4 t = texture(leaf_tex, UV);
	// ảnh thu nhỏ thì lá mỏng dần rồi biến mất: nới ngưỡng theo độ thu
	vec2 px = fwidth(UV) * 512.0;
	float lod = max(0.0, log2(max(px.x, px.y)));
	if (t.a < 0.5 / (1.0 + lod * 0.45)) { discard; }
	vec3 col = t.rgb * pow(COLOR.rgb, vec3(2.0)) * 5.5;
	float occ = COLOR.a;
	vec2 hs = house_shade(wpos, vec3(0.0), false);
	v_sun = hs.x * mix(0.55, 1.0, occ);
	ALBEDO = col;
	ROUGHNESS = 0.7;
	SPECULAR = 0.0;
	v_thin = col * vec3(1.25, 1.25, 0.45) * 0.8 * occ;
	NORMAL = normalize((VIEW_MATRIX * vec4(wnrm, 0.0)).xyz);
	EMISSION = col * air_light(wnrm, hs.y) * occ + col * vec3(1.0, 0.76, 0.5) * 0.3 * night * exp(-max(wpos.y - 3.5, 0.0) / 3.0);
	FOG = air_fog(wpos, CAMERA_POSITION_WORLD);
}
void light() {
	float att = ATTENUATION * (LIGHT_IS_DIRECTIONAL ? v_sun : 1.0);
	float nl = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += LIGHT_COLOR * att * max((nl + 0.35) / 1.35, 0.0) / PI;
	DIFFUSE_LIGHT += v_thin / max(ALBEDO, vec3(0.02)) * LIGHT_COLOR * att * max(-nl, 0.0) / PI;
}
