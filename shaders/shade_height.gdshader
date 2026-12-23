shader_type canvas_item;
// Bản đồ độ cao mái nhà nhìn từ trên xuống. UV.x là độ cao (mét), ghi vào hai kênh cho đủ mịn.
render_mode blend_disabled, unshaded;
void fragment() {
	float h = clamp(UV.x / 128.0, 0.0, 0.999) * 255.0;
	COLOR = vec4(floor(h) / 255.0, fract(h), 0.0, 1.0);
}
