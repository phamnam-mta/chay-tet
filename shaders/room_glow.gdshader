shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float power = 1.0;
void vertex() { COLOR.rgb = pow(COLOR.rgb, vec3(2.2)); }
void fragment() { ALBEDO = COLOR.rgb * power; }
