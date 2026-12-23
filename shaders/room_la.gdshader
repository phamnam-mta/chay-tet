shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
// Tán lá trong cảnh có sáng tính sẵn: ảnh chùm lá cắt nét, sáng tra trong lưới.
uniform sampler2D leaf_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler3D probe : filter_linear, repeat_disable;
uniform vec3 g0;
uniform vec3 g1;
uniform vec3 gn;
uniform vec3 origin;
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - origin;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
vec3 band(vec3 c, float b) { return texture(probe, vec3(c.xy, (c.z + b) * 0.25)).rgb; }
void fragment() {
	vec4 t = texture(leaf_tex, UV);
	if (t.a < 0.45) { discard; }
	vec3 col = t.rgb * pow(COLOR.rgb, vec3(2.0)) * 5.5;
	vec3 c = (clamp((wp + wn * 0.12 - g0) / (g1 - g0), 0.0, 1.0) * (gn - 1.0) + 0.5) / gn;
	vec3 a0 = band(c, 0.0);
	vec3 e = max(a0 + band(c, 1.0) * wn.x + band(c, 2.0) * wn.y + band(c, 3.0) * wn.z, a0 * 0.35);
	ALBEDO = vec3(0.0);
	EMISSION = col * e * COLOR.a / PI;
	ROUGHNESS = 1.0;
}
