shader_type spatial;
// Vật liệu chung cho nhà, cột điện, đồ vật: màu đỉnh làm màu chính.
// UV.x > 1.5: phần tự phát sáng khi trời tối, UV.y là độ sáng.
// Phần còn lại của UV.x là loại bề mặt (MeshKit.tag): 0 trơn, 0.2 tường, 0.3 tường có cửa sổ, 0.4 kính,
// 0.5 lòng cửa hàng, 0.6 cửa cuốn, 0.7 gạch vỉa hè, 0.8 mái ngói, 0.9 lá cây.
render_mode diffuse_lambert, specular_schlick_ggx;

uniform float night : hint_range(0.0, 1.0) = 0.0;
uniform float wet : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D wall_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float wall_tex_amount = 0.35;

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

#ifdef LITE
// máy yếu: lấy nhiễu từ ảnh vân tường thay vì tự tính
float vnoise(vec2 p) { return clamp(texture(wall_tex, p * 0.055).r * 1.6 - 0.35, 0.0, 1.0); }
#else
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
#endif

void fragment() {
	// màu đỉnh khai báo bằng mã màu web (sRGB), phải đổi sang tuyến tính mới ra đúng màu
	vec3 base = pow(COLOR.rgb, vec3(1.85));
	vec3 col = base;
	float g = step(1.5, UV.x);
	float glow = g * UV.y;
	int kind = int((UV.x - 2.0 * g) * 10.0 + 0.5);
	bool flat_up = abs(wnrm.y) > 0.6;
	// u chạy ngang theo mặt tường, y là độ cao
	vec2 q = flat_up ? wpos.xz : vec2(dot(wpos.xz, vec2(-wnrm.z, wnrm.x)), wpos.y);
	float far = clamp(length(VERTEX) / 90.0, 0.0, 1.0);
	float rough = 0.92;
	float spec = 0.0;
	vec3 emi = base;
	if (kind == 2 || kind == 3) {
		float t = texture(wall_tex, q * 0.17).r;
		float t2 = texture(wall_tex, q * 0.045 + 0.37).r;
		col *= mix(1.0, 0.35 + t * 0.8, 0.8) * mix(1.0, 0.5 + t2 * 0.6, 0.8);
		if (!flat_up) {
			// nước mưa chảy thành vệt, chân tường ố
#ifndef LITE
			float streak = vnoise(vec2(q.x * 3.1, q.y * 0.16)) * vnoise(vec2(q.x * 9.0, q.y * 0.35 + 7.0));
			col *= 1.0 - 0.42 * smoothstep(0.32, 0.75, streak);
#endif
			col *= mix(0.68, 1.0, smoothstep(0.0, 1.5 + vnoise(vec2(q.x * 1.7, 3.0)), q.y));
			if (kind == 3) {
				vec2 c = vec2(q.x / 3.1, q.y / 3.3);
				vec2 f = fract(c);
				float w = step(0.3, f.x) * step(f.x, 0.68) * step(0.32, f.y) * step(f.y, 0.76) * step(0.5, floor(c.y) + 0.6);
				float r = hash(floor(c));
				col = mix(col, vec3(0.05, 0.075, 0.1) + r * 0.05, w * 0.9);
				emi = vec3(1.0, 0.78, 0.48);
				glow = w * step(0.55, r) * 0.6;
			}
		} else {
			col *= 0.8;
		}
	} else if (kind == 4) {
		// cửa kính: khung nhôm, rèm, bóng trời
		vec2 c = vec2(q.x / 0.72, q.y / 1.15);
		vec2 f = abs(fract(c) - 0.5);
		float frame = max(step(0.455, f.x), step(0.47, f.y));
		float curtain = 0.5 + 0.5 * sin(q.x * 38.0 + hash(floor(c.xx)) * 6.0);
		float r = hash(vec2(floor(q.x / 2.2), floor(q.y / 3.2)));
		vec3 sky = mix(vec3(0.05, 0.075, 0.1), vec3(0.3, 0.42, 0.52), vnoise(q * vec2(0.7, 0.5)) * 0.8);
		vec3 day = mix(sky * 0.75, vec3(0.36, 0.3, 0.22) * (0.7 + 0.3 * curtain), step(0.6, r) * 0.7);
		day = mix(day, vec3(0.25, 0.26, 0.27), frame * 0.8);
		col = mix(day, col * 0.8, night * g);
		emi *= (0.7 + 0.3 * curtain) * (1.0 - frame * 0.85);
		rough = 0.2;
		spec = 0.5;
	} else if (kind == 5) {
		// lòng cửa hàng. COLOR.r chọn kiểu: kệ hàng, sạp vải quần áo, quán ăn, kho thùng hộp
		int shop = int(COLOR.r * 4.0);
		vec2 cell = shop == 3 ? vec2(0.55, 0.5) : vec2(0.24, 0.5);
		vec2 c = q / cell;
		vec2 f = fract(c);
		float r = hash(floor(c));
		float r2 = hash(floor(c) + 17.0);
		vec3 item = 0.42 + 0.34 * cos(6.283 * (r + vec3(0.0, 0.3, 0.55)));
		vec3 inner = vec3(0.13, 0.095, 0.07);
		if (shop == 0 || shop == 3) {
			item = mix(item, shop == 3 ? vec3(0.42, 0.29, 0.17) : vec3(0.62, 0.55, 0.44), shop == 3 ? 0.8 : 0.45);
			float has = step(0.16, r2) * step(0.1, f.y) * step(f.y, 0.4 + 0.5 * r2) * step(0.07, f.x) * step(f.x, 0.92);
			inner = mix(inner, item * 0.72, has);
			inner = mix(inner, vec3(0.3, 0.22, 0.15), step(f.y, 0.07));
		} else if (shop == 1) {
			// quần áo treo hai tầng
			float col_i = floor(q.x / 0.13);
			float h2 = hash(vec2(col_i, floor(q.y / 1.25)));
			vec3 cloth = mix(0.4 + 0.36 * cos(6.283 * (h2 + vec3(0.0, 0.3, 0.55))), vec3(0.42, 0.36, 0.32), 0.55);
			float fy = fract(q.y / 1.25);
			float on = step(0.12 + 0.25 * hash(vec2(col_i, 3.0)), fy) * step(fy, 0.86);
			inner = mix(inner, cloth * (0.55 + 0.45 * sin(fract(q.x / 0.13) * 3.14)), on);
		} else {
			// quán: tường sáng, ốp gạch trắng, bàn ghế thấp
			inner = mix(vec3(0.42, 0.45, 0.42), vec3(0.5, 0.38, 0.24), step(1.3, q.y));
			vec2 tl = abs(fract(q / 0.22) - 0.5);
			inner *= 1.0 - 0.18 * step(0.46, max(tl.x, tl.y)) * step(q.y, 1.3);
			float tb = step(q.y, 0.62) * step(0.4, fract(q.x / 1.1));
			inner = mix(inner, step(0.5, hash(vec2(floor(q.x / 1.1), 2.0))) > 0.5 ? vec3(0.5, 0.05, 0.04) : vec3(0.05, 0.2, 0.45), tb * 0.85);
		}
		// một khoang là lối vào, tối
		float door = step(0.7, hash(vec2(floor(q.x / 1.7), 5.0)));
		inner = mix(inner, vec3(0.05, 0.04, 0.032) + vec3(0.08, 0.06, 0.035) * smoothstep(1.0, 2.6, q.y), door);
		inner *= mix(0.5, 1.0, smoothstep(0.1, 1.5, q.y)) * mix(1.0, 0.55, smoothstep(2.1, 2.8, q.y));
		col = mix(inner, vec3(0.17, 0.13, 0.1), far * 0.6);
		emi = (inner * vec3(1.0, 0.86, 0.66) + vec3(0.05, 0.03, 0.01)) * 0.85;
	} else if (kind == 6) {
		float s = fract(q.y / 0.11);
		col *= mix(0.62 + 0.45 * smoothstep(0.0, 0.7, s), 0.88, far);
		col *= 0.8 + 0.25 * vnoise(q * vec2(1.3, 0.5));
	} else if (kind == 7) {
		vec2 c = wpos.xz / 0.42;
		vec2 f = abs(fract(c) - 0.5);
		float seam = smoothstep(0.44, 0.49, max(f.x, f.y)) * (1.0 - far);
		float r = hash(floor(c));
		col *= (0.74 + 0.16 * r) * (1.0 - 0.35 * seam) * (0.78 + 0.3 * vnoise(wpos.xz * 0.6));
		col = mix(col, col * vec3(1.05, 0.86, 0.76), step(0.5, hash(floor(c / 4.0))) * 0.6);
		rough = mix(0.85, 0.3, wet);
#ifdef PLUS
		rough = mix(rough, 0.1, wet * smoothstep(0.5, 0.75, vnoise(wpos.xz * 0.5)));
#endif
		spec = 0.3 * wet;
	} else if (kind == 8) {
		float s = fract(wpos.y / 0.16);
		float k = sin(q.x * 21.0);
		col *= mix((0.6 + 0.5 * s) * (0.86 + 0.14 * k), 0.85, far) * (0.7 + 0.45 * vnoise(wpos.xz * 0.9));
	} else if (kind == 9) {
		float n = vnoise(q * 5.0 + wpos.yz * 1.7);
		float n2 = vnoise(wpos.xz * 1.3 + wpos.y);
		col *= (0.45 + 0.85 * n) * (0.75 + 0.45 * n2);
		col += vec3(0.05, 0.07, 0.0) * smoothstep(0.7, 1.0, n);
#ifndef LITE
		NORMAL = normalize(NORMAL + (vec3(n, vnoise(q * 6.0 + 9.0), n2) - 0.5) * 1.1 * (1.0 - far * 0.6));
#endif
	} else {
		float t = texture(wall_tex, (flat_up ? wpos.xz : (abs(wnrm.x) > 0.5 ? wpos.zy : wpos.xy)) * 0.25).r;
		col *= mix(1.0, 0.6 + t * 0.8, wall_tex_amount);
		rough = mix(0.8, 0.35, wet);
		// xe, người, đồ vật (không có vân tường): sơn hơi bóng
		spec = wall_tex_amount < 0.01 ? 0.25 : 0.0;
	}
#ifdef PLUS
	// vữa sần, gạch và ngói có gờ thật khi đèn chiếu xiên
	if (kind != 4 && kind != 5 && kind != 9 && far < 0.7) {
		float bh = texture(wall_tex, q * (kind == 0 ? 0.25 : 0.4)).r * (kind == 0 ? wall_tex_amount : 1.0) * 0.02;
		if (kind == 6) bh += smoothstep(0.0, 0.7, fract(q.y / 0.11)) * 0.02;
		if (kind == 8) bh += fract(wpos.y / 0.16) * 0.03;
		if (kind == 7) { vec2 sf = abs(fract(wpos.xz / 0.42) - 0.5); bh -= smoothstep(0.44, 0.49, max(sf.x, sf.y)) * 0.008; }
		vec3 dx = dFdx(VERTEX); vec3 dy = dFdy(VERTEX);
		vec3 r1 = cross(dy, NORMAL); vec3 r2 = cross(NORMAL, dx);
		float det = dot(dx, r1);
		vec3 g3 = sign(det) * (dFdx(bh) * r1 + dFdy(bh) * r2);
		NORMAL = normalize(abs(det) * NORMAL - g3 * (1.0 - far) + NORMAL * 1e-6);
	}
	if (kind == 4) { rough = 0.08; spec = 0.7; }
#endif
	ALBEDO = col * (1.0 - glow * night * 0.6);
	ROUGHNESS = rough;
	SPECULAR = spec;
	// trời sáng hơn đất: mặt ngửa lên nhận nhiều ánh sáng nền hơn mặt úp xuống
	AO = 0.78 + 0.22 * wnrm.y;
	AO_LIGHT_AFFECT = 0.0;
	// đèn đường và đèn cửa hàng hắt lên phần thấp của phố
	float lamp = night * exp(-max(wpos.y - 1.2, 0.0) / 3.2);
#ifdef PLUS
	vec3 street = col * vec3(1.0, 0.76, 0.5) * 0.27 * lamp;
#else
	vec3 street = col * vec3(1.0, 0.76, 0.5) * 0.4 * lamp;
#endif
	EMISSION = street * (1.0 - g) + emi * glow * night * (kind == 4 ? 1.3 : 2.2);
}
