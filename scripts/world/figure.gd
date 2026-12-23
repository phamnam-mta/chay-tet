class_name Figure
extends RefCounted
## Người dùng chung cho cả thành phố: cùng dáng tròn, có khớp với nhân vật trong các cảnh ở nhà.
## Mặt quay về +Z, chân chạm y = 0.

## o: pose (stand, walk, stool, ride, back), step (0..1, nhịp bước), shirt, pants, skin, hair, shoes,
##    female, older, wear (kiểu áo), low (kiểu quần váy), cut (kiểu tóc), under (áo trong), helmet, non, cap (mũ lưỡi trai),
##    mask, scarf (khăn quàng), glasses, beard, bag, short_sleeve, q (độ mịn)

## wear: thun, somi, khoac (áo khoác mở), phao (áo phao), len (len cổ lọ), aodai, vay (đầm liền)
## low: quan, short, chanvay
## cut nam: ngan, remuc (rẽ ngôi), dinh (húi cua), hoi (hói). cut nữ: dai, duoi (đuôi ngựa), bob, bui (búi)
const MEN := [
	{"wear": "khoac", "shirt": "#3d5a45", "under": "#e8e4da", "pants": "#2d3a52", "cut": "ngan", "shoes": "#e9e6df"},
	{"wear": "somi", "shirt": "#dfe8f2", "pants": "#2b2d33", "cut": "remuc", "glasses": true, "bag": true},
	{"wear": "phao", "shirt": "#1f2a3a", "pants": "#4a4f57", "cut": "dinh", "shoes": "#c94b36"},
	{"wear": "thun", "shirt": "#d9793b", "pants": "#3c4a63", "cut": "ngan", "cap": "#27405e", "short_sleeve": true, "low": "short"},
	{"wear": "len", "shirt": "#8a3b32", "pants": "#5b4a3a", "cut": "remuc", "scarf": "#c9b48a"},
	{"wear": "khoac", "shirt": "#6b5a42", "under": "#8fa3ad", "pants": "#38352f", "cut": "hoi", "older": true, "hair": "#cfcac0", "beard": true},
	{"wear": "somi", "shirt": "#7d8a6a", "pants": "#4d4538", "cut": "ngan", "older": true, "hair": "#a8a39a", "glasses": true},
	{"wear": "phao", "shirt": "#a83a2f", "pants": "#22252b", "cut": "remuc", "mask": true},
]
const WOMEN := [
	{"wear": "khoac", "shirt": "#d9a5a0", "under": "#f6f1e8", "pants": "#34496b", "cut": "dai", "shoes": "#f1ede4"},
	{"wear": "aodai", "shirt": "#c2363b", "pants": "#f3eee2", "cut": "dai", "shoes": "#d8c9a8"},
	{"wear": "len", "shirt": "#e6cf9c", "pants": "#7a4a3a", "cut": "bob", "low": "chanvay", "shoes": "#3a2a26"},
	{"wear": "vay", "shirt": "#4f7f78", "pants": "#e0b48f", "cut": "duoi", "low": "chanvay", "scarf": "#efe3cd"},
	{"wear": "phao", "shirt": "#efe9df", "pants": "#2c2e36", "cut": "duoi", "mask": true},
	{"wear": "somi", "shirt": "#f3efe7", "pants": "#1f2530", "cut": "bui", "low": "chanvay", "bag": true, "glasses": true, "shoes": "#1d1b1c"},
	{"wear": "thun", "shirt": "#7f5a86", "pants": "#2a2426", "cut": "bui", "older": true, "hair": "#c9c5bd", "scarf": "#8a5a4a"},
	{"wear": "aodai", "shirt": "#3f6fa3", "pants": "#f3eee2", "cut": "bui", "shoes": "#e6dcc4"},
]
const SKIN := 1.0      # loại bề mặt trong city.gdshader
const CLOTH := 1.1
const HAIR := 1.2
const SKINS := ["#f0cdb0", "#e3b896", "#d3a27e", "#f4d6bc"]

static func look(v: int, female: bool) -> Dictionary:
	## Một bộ dạng dựng sẵn: quần áo, tóc tai hợp với nhau chứ không bốc từng món.
	var l: Dictionary = (WOMEN if female else MEN)[posmod(v, 8)].duplicate()
	for k in l:
		if l[k] is String and l[k].begins_with("#"):
			l[k] = Color(l[k])
	l.skin = Color(SKINS[posmod(v * 3 + int(female), 4)])
	l.female = female
	return l

static func dress(shirt: Color, female: bool, older: bool = false) -> Dictionary:
	## Bộ dạng chọn theo màu áo đã biết: cùng một người thì lúc đứng đợi, lúc ngồi sau xe vẫn y như nhau.
	var l := look(absi(hash(shirt.to_html(false))) % 5 if not older else 6, female)
	if l.wear == "aodai" and female and not older: l.wear = "len"
	l.shirt = shirt
	if older: l.hair = Color("#c9c5bd")
	return l

static func trunk(female: bool, off: float = 0.0) -> Array:
	## Dáng người theo độ cao tính từ hông: [y, nửa rộng, nửa dày, lệch z]. Nữ thắt eo, hông nở; nam vai rộng, thân thẳng.
	var p: Array = [[-0.10, 0.125, 0.10, -0.01], [-0.03, 0.168, 0.128, -0.012], [0.05, 0.158, 0.118, -0.008], [0.15, 0.122, 0.094, 0.0], [0.24, 0.136, 0.104, 0.008],
		[0.31, 0.150, 0.124, 0.018], [0.37, 0.156, 0.106, 0.008], [0.41, 0.146, 0.086, -0.002], [0.435, 0.122, 0.074, -0.004], [0.46, 0.085, 0.062, -0.006], [0.48, 0.05, 0.05, -0.002]] if female else [
		[-0.10, 0.125, 0.105, 0.0], [-0.03, 0.156, 0.122, 0.0], [0.05, 0.156, 0.118, 0.0], [0.15, 0.156, 0.112, 0.002], [0.24, 0.174, 0.120, 0.004],
		[0.32, 0.192, 0.126, 0.004], [0.38, 0.193, 0.110, 0.0], [0.42, 0.178, 0.090, -0.003], [0.447, 0.146, 0.076, -0.005], [0.472, 0.1, 0.064, -0.006], [0.495, 0.056, 0.054, -0.002]]
	for r in p:
		r[1] += off
		r[2] += off
	return p

static func _cut(p: Array, lo: float, hi: float) -> Array:
	## Lấy đoạn thân từ lo tới hi.
	var out: Array = []
	for i in p.size():
		if p[i][0] >= lo and p[i][0] <= hi: out.append(p[i])
		if i + 1 < p.size():
			for y in [lo, hi]:
				if p[i][0] < y and p[i + 1][0] > y:
					var t: float = (y - p[i][0]) / (p[i + 1][0] - p[i][0])
					var m: Array = []
					for c in 4: m.append(lerpf(p[i][c], p[i + 1][c], t))
					out.append(m)
	return out

static func _swell(r: Array, d: float) -> Array:
	return [r[0], r[1] + d, r[2] + d, r[3]]

static func body(k: MeshKit, xf: Transform3D, o: Dictionary, stand: bool = true) -> void:
	## Thân người và áo, gốc ở hông. Quần áo là chính dáng người nới ra một chút.
	var fe: bool = o.get("female", false)
	var q: int = o.get("q", 7) + 3
	var shirt: Color = o.get("shirt", Color("#2c6fbb"))
	var pants: Color = o.get("pants", Color("#39404d"))
	var skin: Color = o.get("skin", Color("#e3b896"))
	var wear: String = o.get("wear", "thun")
	var under: Color = o.get("under", Color("#ece7dc"))
	var low: String = o.get("low", "quan")
	k.tag = SKIN
	k.limb(xf, Vector3(0, 0.40, 0.0), Vector3(0, 0.56, 0.012), 0.047 if fe else 0.058, 0.043 if fe else 0.054, skin, q - 2)
	k.tag = CLOTH
	if wear != "vay":
		k.sq(xf * Transform3D(Basis(), Vector3(0, -0.02, 0)), Vector3(0.166, 0.105, 0.126) if fe else Vector3(0.155, 0.105, 0.122), 0.9, pants, q, 5)
	var hem := -0.02
	match wear:
		"khoac", "phao":
			var fat := 0.034 if wear == "phao" else 0.02
			k.loft(xf, _cut(trunk(fe, 0.004), 0.0, 0.5 if q < 10 else 0.452), under, q)
			if q >= 10: k.loft(xf, [[0.445, 0.088, 0.066, -0.002], [0.470, 0.066, 0.061, 0.002], [0.482, 0.062, 0.058, 0.004]], under, q)
			var c := _cut(trunk(fe, fat), -0.07 if wear == "khoac" else -0.02, 0.47)
			if wear == "phao":        # áo phao chần từng múi
				var c2: Array = []
				for i in 13:
					var y := lerpf(-0.04, 0.46, i / 12.0)
					c2.append(_swell(_at(trunk(fe, fat), y), 0.0 if i % 3 == 0 else 0.012))
				c = c2
			k.loft(xf, c, shirt, q + 2, 0.34 if wear == "khoac" else 0.0)
			if q >= 10:       # cổ áo đứng, gập nhẹ
				k.loft(xf, [[0.435, 0.108, 0.082, -0.006], [0.470, 0.080, 0.072, -0.002], [0.508, 0.074, 0.070, 0.002], [0.520, 0.079, 0.075, 0.002], [0.500, 0.085, 0.080, 0.001]], shirt.darkened(0.12), q + 6, 0.55)
				k.loft(xf, [[0.440, 0.100, 0.076, -0.006], [0.470, 0.076, 0.068, -0.002], [0.508, 0.071, 0.067, 0.002]], shirt.darkened(0.4), q + 6, 0.55, 0.9, true)
			else: k.loft(xf, [[0.44, 0.088, 0.078, -0.01], [0.475, 0.082, 0.074, -0.008], [0.51, 0.09, 0.08, -0.008]], shirt.darkened(0.12), q, 0.7)
			hem = -0.07
		"somi":
			k.loft(xf, _cut(trunk(fe, 0.012), 0.0, 0.5), shirt, q)
			if q >= 10:       # chân cổ và hai ve
				k.loft(xf, [[0.448, 0.078, 0.068, -0.002], [0.482, 0.066, 0.062, 0.003], [0.492, 0.067, 0.063, 0.004]], shirt.lightened(0.06), q + 4, 0.18)
				for s: float in [-1.0, 1.0]:
					var A := [Vector3(0.010 * s, 0.488, 0.071), Vector3(0.058 * s, 0.492, 0.044), Vector3(0.080 * s, 0.452, 0.056), Vector3(0.046 * s, 0.408, _front(fe, 0.02, 0.046, 0.408).z), Vector3(0.012 * s, 0.462, 0.083)]
					for t in [[0, 1, 2], [0, 2, 4], [4, 2, 3]]:
						var nn: Vector3 = (A[t[1]] - A[t[0]]).cross(A[t[2]] - A[t[0]]).normalized()
						if nn.z < 0.0: nn = -nn
						k._smooth(xf * A[t[0]], xf * A[t[1]], xf * A[t[2]], xf.basis * nn, xf.basis * nn, xf.basis * nn, shirt.lightened(0.10), 0.0)
			for s: float in ([] if q >= 10 else [-1.0, 1.0]):      # cổ áo
				k.sq(xf * Transform3D(Basis(Vector3(0, 0, 1), -0.7 * s), Vector3(0.035 * s, 0.47, 0.055)), Vector3(0.036, 0.014, 0.018), 0.7, shirt.lightened(0.2), 6, 3)
			for by: float in [0.40, 0.33, 0.26, 0.19, 0.12, 0.05]:      # hàng cúc bám theo ngực áo
				var br := _at(trunk(fe, 0.012), by)
				k.sq(xf * Transform3D(Basis(), Vector3(0, by, br[3] + br[2])), Vector3(0.0075, 0.0075, 0.004), 1.0, shirt.darkened(0.35), 6, 3)
			k.loft(xf, [[-0.012, 0.178 if fe else 0.176, 0.142, -0.010], [0.022, 0.174 if fe else 0.173, 0.137, -0.008]], Color("#2a211c"), q)   # thắt lưng
		"len":
			k.loft(xf, _cut(trunk(fe, 0.018), -0.05, 0.5), shirt, q)
			k.loft(xf, [[-0.06, 0.18, 0.14, -0.006], [-0.02, 0.188, 0.146, -0.006]], shirt.darkened(0.15), q)
			k.loft(xf, [[0.45, 0.075, 0.07, -0.004], [0.49, 0.066, 0.064, 0.0], [0.535, 0.062, 0.06, 0.006]], shirt.darkened(0.1), q)
		"aodai":
			k.loft(xf, _cut(trunk(fe, 0.012), -0.06, 0.5), shirt, q)
			k.loft(xf, [[0.46, 0.066, 0.062, -0.004], [0.515, 0.055, 0.053, 0.004]], shirt.lightened(0.08), q)
			if stand:        # tà trước, tà sau
				# mỗi tà là một dải cong ôm hông rồi xòe nhẹ, xẻ cao hai bên
				for z: float in [1.0, -1.0]:
					var pt := []
					for j in 6:
						var t := j / 5.0
						var rw := lerpf(0.178, 0.20 + 0.012 * sin(t * 5.0), t)
						var rd := lerpf(0.138, 0.205, t)
						var row := []
						for i in 9:
							var an := lerpf(-1.32, 1.32, i / 8.0)
							var fold := 0.008 * t * sin(an * 7.0 + z)
							row.append([Vector3(sin(an) * (rw + fold), -0.02 - 0.72 * t, z * (cos(an) * (rd + fold)) - 0.008), Vector3(sin(an) / rw, 0.15, z * cos(an) / rd).normalized()])
						pt.append(row)
					for j in 5:
						for i in 8:
							var a0: Array = pt[j][i]
							var a1: Array = pt[j][i + 1]
							var b0: Array = pt[j + 1][i]
							var b1: Array = pt[j + 1][i + 1]
							for sd: float in [1.0, -1.0]:
								var cl := shirt if sd > 0.0 else shirt.darkened(0.25)
								var nb: Basis = xf.basis.scaled(Vector3.ONE * float(sd))
								k._smooth(xf * a0[0], xf * a1[0], xf * b1[0], nb * a0[1], nb * a1[1], nb * b1[1], cl, 0.0)
								k._smooth(xf * a0[0], xf * b1[0], xf * b0[0], nb * a0[1], nb * b1[1], nb * b0[1], cl, 0.0)
				for i in 5:            # hoa thêu trước ngực và trên tà
					k.sq(xf * Transform3D(Basis(), Vector3(-0.05 + 0.035 * (i % 3), 0.3 - 0.17 * i, 0.145 if i == 0 else (0.112 if i == 1 else 0.128 + 0.093 * (0.17 * i - 0.32)))), Vector3(0.016, 0.016, 0.006), 1.0, Color("#f3d37a"), 6, 3)
		"vay":
			k.loft(xf, _cut(trunk(fe, 0.012), 0.12, 0.49), shirt, q)
			k.loft(xf, [[0.12, 0.128, 0.1, 0.0], [0.15, 0.13, 0.102, 0.0]], shirt.darkened(0.35), q)
			if not stand: k.sq(xf, Vector3(0.18, 0.13, 0.14), 0.9, shirt, q, 5)
		_:
			k.loft(xf, _cut(trunk(fe, 0.014), -0.05, 0.495), shirt, q)
			k.loft(xf, [[0.465, 0.082, 0.07, -0.004], [0.49, 0.062, 0.06, 0.0]], shirt.darkened(0.18), q)
	if stand and (low == "chanvay" or wear == "vay"):      # chân váy xòe
		var sc: Color = shirt if wear == "vay" else pants
		var sk := [[-0.40, 0.235, 0.215, 0.0], [-0.25, 0.212, 0.186, 0.0], [-0.1, 0.188, 0.152, -0.006], [0.02, 0.166, 0.128, -0.008], [0.13, 0.13, 0.1, 0.0]]
		k.loft(xf, sk, sc, q + 2)
		k.loft(xf, [[-0.40, 0.23, 0.21, 0.0], [-0.2, 0.19, 0.16, 0.0]], sc.darkened(0.4), q, 0.0, 0.9, true)
	if q >= 10: _trim(k, xf, wear, low, fe, shirt, pants, under)
	k.tag = CLOTH
	if o.get("scarf") is Color:
		var sc2: Color = o.scarf
		k.loft(xf, [[0.44, 0.095, 0.09, 0.0], [0.465, 0.108, 0.104, 0.004], [0.5, 0.104, 0.1, 0.006], [0.53, 0.078, 0.076, 0.006]], sc2, q)
		k.sq(xf * Transform3D(Basis(Vector3(0, 0, 1), 0.08), Vector3(0.05, 0.33, 0.145 if fe else 0.14)), Vector3(0.036, 0.13, 0.014), 0.5, sc2.darkened(0.06), 6, 4)
	k.tag = 0.0
	if o.get("bag", false):
		var bc := Color("#6b4630") if fe else Color("#2f3238")
		k.sq(xf * Transform3D(Basis(), Vector3(-0.23, -0.06, 0.02)), Vector3(0.045, 0.11, 0.14), 0.5, bc, 8, 4)
		k.limb(xf, Vector3(-0.23, 0.03, 0.06), Vector3(0.09, 0.45, 0.075), 0.011, 0.011, bc.darkened(0.2), 4)
		k.limb(xf, Vector3(-0.23, 0.03, -0.04), Vector3(0.09, 0.45, -0.08), 0.011, 0.011, bc.darkened(0.2), 4)

static func _front(fe: bool, off: float, x: float, y: float) -> Vector3:
	## Điểm trên mặt trước thân áo.
	var r := _at(trunk(fe, off), y)
	return Vector3(x, y, r[3] + r[2] * pow(maxf(0.0, 1.0 - pow(absf(x) / r[1], 2.0 / 0.9)), 0.45))

static func _seam(k: MeshKit, xf: Transform3D, fe: bool, off: float, a: Vector2, b: Vector2, r: float, c: Color, n: int = 6) -> void:
	var prev := _front(fe, off, a.x, a.y)
	for i in range(1, n + 1):
		var q := a.lerp(b, float(i) / n)
		var p := _front(fe, off, q.x, q.y)
		k.limb(xf, prev, p, r, r, c, 5)
		prev = p

static func _trim(k: MeshKit, xf: Transform3D, wear: String, low: String, fe: bool, shirt: Color, pants: Color, _under: Color) -> void:
	## Khóa kéo, túi, đường chỉ, bo gấu: thấy khi nhìn gần.
	var dk := shirt.darkened(0.30)
	k.tag = CLOTH
	match wear:
		"khoac":
			for s: float in [-1.0, 1.0]:
				var prev := Vector3.ZERO
				for i in 15:      # nẹp khóa chạy đúng mép áo
					var r := _at(trunk(fe, 0.0215), 0.452 - i * 0.037)
					var p := Vector3(r[1] * MeshKit._pw(sin(0.335), 0.9) * s, r[0], r[3] + r[2] * MeshKit._pw(cos(0.335), 0.9))
					k.tag = CLOTH
					if i > 0: k.limb(xf, prev, p, 0.0068, 0.0068, dk, 6)
					k.tag = 0.0
					if i > 0 and s > 0.0:
						for j in 2: k.sq(xf * Transform3D(Basis(), prev.lerp(p, j * 0.5) + Vector3(-0.0065, 0, 0.001)), Vector3(0.0035, 0.0055, 0.0032), 0.7, Color("#c9ccce"), 6, 3)
					prev = p
				k.tag = CLOTH
				_seam(k, xf, fe, 0.021, Vector2(0.100 * s, 0.11), Vector2(0.134 * s, 0.015), 0.0042, dk, 5)       # túi xéo
		"phao":
			_seam(k, xf, fe, 0.046, Vector2(0, 0.44), Vector2(0, -0.03), 0.0050, dk, 14)
			k.tag = 0.0
			for i in 22: k.sq(xf * Transform3D(Basis(), _front(fe, 0.050, 0.0, 0.43 - i * 0.021)), Vector3(0.0045, 0.0045, 0.0030), 0.7, Color("#c9ccce"), 6, 3)
		"somi":
			_seam(k, xf, fe, 0.0125, Vector2(0.017, 0.45), Vector2(0.017, 0.03), 0.0022, dk, 12)
			var c := Vector2(-0.082, 0.33)
			for e in [[-0.033, 0.0, 0.033, 0.0, 0.0046], [-0.033, 0.0, -0.033, -0.062, 0.0020], [0.033, 0.0, 0.033, -0.062, 0.0020], [-0.033, -0.062, 0.033, -0.062, 0.0020]]:
				if not fe: _seam(k, xf, fe, 0.0125, c + Vector2(e[0], e[1]), c + Vector2(e[2], e[3]), e[4], shirt.darkened(0.2), 4)
			k.tag = 0.0
			k.sq(xf * Transform3D(Basis(), Vector3(0, 0.005, 0.131)), Vector3(0.017, 0.013, 0.004), 0.5, Color("#c9a24a"), 10, 4)      # khóa thắt lưng
		"thun":
			_seam(k, xf, fe, 0.0145, Vector2(-0.16, -0.028), Vector2(0.16, -0.028), 0.0024, dk, 14)
		"len":
			for i in 9:      # sọc len nổi
				var x := (i - 4) * 0.030
				_seam(k, xf, fe, 0.0165, Vector2(x, 0.42 - absf(x) * 0.5), Vector2(x, -0.02), 0.0042, shirt.lightened(0.05), 10)

static func _at(p: Array, y: float) -> Array:
	for i in p.size() - 1:
		if y <= p[i + 1][0]:
			var t: float = clampf((y - p[i][0]) / (p[i + 1][0] - p[i][0]), 0.0, 1.0)
			var m: Array = []
			for c in 4: m.append(lerpf(p[i][c], p[i + 1][c], t))
			return m
	return p[-1]

static func skull(a: float, f: float, off: float, r: Vector3) -> Vector3:
	## Điểm trên sọ: a là góc quanh đầu (0 trước trán), f tính từ đỉnh đầu xuống.
	return Vector3(sin(f) * sin(a) * (r.x + off), cos(f) * (r.y + off), sin(f) * cos(a) * (r.z + off))

static func head(k: MeshKit, hd: Transform3D, o: Dictionary, eyes: bool = true) -> void:
	## Đầu, gốc ở giữa sọ, mặt quay về +Z.
	var fe: bool = o.get("female", false)
	var q: int = o.get("q", 7)
	var near := q >= 8
	var skin: Color = o.get("skin", Color("#e3b896"))
	var hair: Color = o.get("hair", Color("#1f1a18"))
	var old: bool = o.get("older", false)
	var R := Vector3(0.108, 0.136, 0.122) if fe else Vector3(0.114, 0.14, 0.126)
	var fine := q >= 10      # nhìn gần: mặt nặn liền khối
	var fv := int(o.get("face", 0)) % 4
	if fine:
		Face.skin(k, hd, o)
		var bc := hair.lerp(Color("#3a2c26"), 0.35)
		for s: float in [-1.0, 1.0]:
			if not (fe and _covers(o)): Face.ear(k, hd, s, skin, fe)
			Face.brow(k, hd, s, bc, fe, old, fv)
			if eyes:
				var ex := hd * Face.eye_xf(s, fe, fv)
				Face.eye(k, ex)
				Face.lid(k, ex, s, skin, fe, 1.0)
	else:
		_plain_face(k, hd, o, eyes, R, q, near, skin, hair, fe, old)
	k.tag = 0.0
	if o.get("mask", false):
		# khẩu trang vải ôm nửa dưới mặt, quai vòng sau tai
		var mk := hd * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
		var mc := Color("#cfe0ea")
		k.loft(mk, [[-0.142, 0.05, 0.05, -0.036], [-0.128, 0.072, 0.072, -0.034], [-0.1, 0.094, 0.094, -0.026], [-0.066, 0.106, 0.112, -0.015], [-0.036, 0.113, 0.123, -0.009], [-0.022, 0.112, 0.122, -0.008]], mc, q + 8, 1.5)
		for s: float in [-1.0, 1.0]:
			k.limb(hd, Vector3(R.x * 0.99 * s, -0.034, 0.02), Vector3((R.x + 0.006) * s, 0.006, -0.012), 0.0025, 0.0025, mc, 4)
	else:
		var lip := Color("#c2474a") if fe and not old else skin.lerp(Color("#9a4a42"), 0.55)
		var ly := -0.07
		var lz := 0.113 if fe else 0.115
		for s: float in ([] if fine else [-1.0, 1.0]):      # khóe miệng hơi nhếch lên
			k.limb(hd, Vector3(0, ly, lz), Vector3(0.024 * s, ly + 0.006, lz - 0.008), 0.0052 if fe else 0.0038, 0.0022, lip, 4)
		if o.get("beard", false):
			if fine: _whiskers(k, hd, hair, fe)
			else: k.sq(hd * Transform3D(Basis(), Vector3(0, -0.052, lz + 0.002)), Vector3(0.032, 0.008, 0.008), 0.9, hair, 7, 3)
			if not fine: k.sq(hd * Transform3D(Basis(), Vector3(0, -0.128, 0.07)), Vector3(0.034, 0.045, 0.026), 0.9, hair, 7, 4)
	if o.get("glasses", false):
		var gc := Color("#241f1e")
		for s: float in [-1.0, 1.0]:
			for i in 8:
				var a0 := TAU * i / 8.0
				var a1 := TAU * (i + 1) / 8.0
				k.limb(hd, Vector3(0.045 * s + cos(a0) * 0.028, 0.006 + sin(a0) * 0.022, R.z + 0.004), Vector3(0.045 * s + cos(a1) * 0.028, 0.006 + sin(a1) * 0.022, R.z + 0.004), 0.0028, 0.0028, gc, 4)
			k.limb(hd, Vector3(0.073 * s, 0.01, R.z), Vector3(R.x * 1.03 * s, 0.01, 0.0), 0.0026, 0.0026, gc, 4)
		k.limb(hd, Vector3(-0.017, 0.01, R.z + 0.006), Vector3(0.017, 0.01, R.z + 0.006), 0.0028, 0.0028, gc, 4)
	k.tag = HAIR
	_hair(k, hd, o, R, hair, q, fe)
	k.tag = 0.0
	if o.has("helmet"):
		var hc: Color = o.helmet
		# nửa quả cầu, trước cao hơn sau một chút để không sụp xuống mắt
		k.cap(hd * Transform3D(Basis(), Vector3(0, 0.034, -0.012)), Vector3(0.153, 0.148, 0.171), func(_a: float, _side: float) -> float: return 1.56, hc, q + 6, 6)
		k.sq(hd * Transform3D(Basis(Vector3.RIGHT, 0.15), Vector3(0, 0.045, 0.16)), Vector3(0.112, 0.014, 0.07), 0.7, hc.darkened(0.35), q + 1, 4)
		k.loft(hd, [[0.028, 0.1535, 0.171, -0.012], [0.05, 0.1545, 0.172, -0.012]], hc.lightened(0.35) if hc.v < 0.7 else hc.darkened(0.45), q + 3)
		for s: float in [-1.0, 1.0]:
			k.limb(hd, Vector3(0.115 * s, 0.0, 0.02), Vector3(0.0, -0.142, 0.05), 0.008, 0.008, Color("#22201f"), 4)
	if o.get("cap") is Color:
		var cc: Color = o.cap
		k.cap(hd * Transform3D(Basis(), Vector3(0, 0.012, -0.004)), R + Vector3(0.022, 0.022, 0.022), func(_a: float, _side: float) -> float: return 1.5, cc, q + 4, 4)
		k.sq(hd * Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, 0.022, 0.165)), Vector3(0.088, 0.009, 0.078), 0.8, cc.darkened(0.15), q + 2, 3)
	if o.get("non", false):
		k.cone(hd * Vector3(0, 0.07, 0), 0.30, 0.2, Color("#e7d9a8"), 16)
		var up := hd.basis.y
		for i in 16:       # lòng nón
			var a0 := TAU * i / 16.0
			var a1 := TAU * (i + 1) / 16.0
			k._smooth(hd * Vector3(0, 0.2, 0), hd * Vector3(cos(a0) * 0.3, 0.07, sin(a0) * 0.3), hd * Vector3(cos(a1) * 0.3, 0.07, sin(a1) * 0.3), -up, -up, -up, Color("#bfae78"), 0.0)

static func _covers(o: Dictionary) -> bool:
	return o.get("cut", "dai") in ["dai", "bob"]

static func _plain_face(k: MeshKit, hd: Transform3D, o: Dictionary, eyes: bool, R: Vector3, q: int, near: bool, skin: Color, hair: Color, fe: bool, old: bool) -> void:
	## Mặt đơn giản cho người ngoài phố.
	k.tag = SKIN
	# sọ và hàm liền một khối: nam hàm vuông, nữ cằm thon
	k.loft(hd, [[-0.138, 0.012, 0.015, 0.046], [-0.13, 0.036, 0.04, 0.041], [-0.108, 0.06, 0.068, 0.034], [-0.075, 0.081, 0.092, 0.021], [-0.035, 0.099, 0.112, 0.007], [0.005, 0.107, 0.121, 0.0], [0.05, 0.105, 0.12, 0.0], [0.095, 0.083, 0.095, 0.0], [0.124, 0.05, 0.058, 0.0], [0.136, 0.008, 0.008, 0.0]] if fe else [
		[-0.146, 0.022, 0.02, 0.038], [-0.137, 0.054, 0.048, 0.036], [-0.112, 0.081, 0.076, 0.027], [-0.072, 0.098, 0.101, 0.014], [-0.03, 0.109, 0.119, 0.004], [0.01, 0.114, 0.126, 0.0], [0.055, 0.109, 0.123, 0.0], [0.1, 0.084, 0.096, 0.0], [0.129, 0.05, 0.058, 0.0], [0.141, 0.008, 0.008, 0.0]], skin, q + 4, 0.0, 0.96)
	for s: float in [-1.0, 1.0]:
		k.tag = SKIN
		k.sq(hd * Transform3D(Basis(), Vector3((R.x + 0.004) * s, -0.012, -0.004)), Vector3(0.014, 0.031, 0.022), 1.0, skin.darkened(0.05), 6, 4)
		var ex := 0.044 * s
		var brow := hair.lerp(Color("#3a2c26"), 0.35)
		k.tag = 0.0
		if eyes:
			# mắt to đen láy, hai đốm sáng làm mắt có hồn
			var eb := hd * Transform3D(Basis(Vector3.UP, 0.33 * s), Vector3(ex, -0.004, R.z * 0.928))
			var eh := 0.0195 if fe else 0.0165
			k.sq(eb, Vector3(0.0145 if fe else 0.0128, eh, 0.0065), 1.0, Color("#20130f"), 12 if near else 7, 6 if near else 4)
			if near:
				k.sq(eb * Transform3D(Basis(), Vector3(0, -0.0055, 0.0032)), Vector3(0.0088, 0.0092, 0.004), 1.0, Color("#6b4128"), 9, 5)
				k.sq(eb * Transform3D(Basis(), Vector3(-0.0045, 0.0075, 0.0052)), Vector3(0.0044, 0.0052, 0.0024), 1.0, Color.WHITE, 7, 4, 0.02)
				k.sq(eb * Transform3D(Basis(), Vector3(0.005, -0.0065, 0.0056)), Vector3(0.0021, 0.0024, 0.0014), 1.0, Color.WHITE, 5, 3, 0.02)
				# mi trên cong
				for w in [[-0.016, 0.012, -0.004, 0.0205], [-0.004, 0.0205, 0.008, 0.0195], [0.008, 0.0195, 0.0195 if fe else 0.016, 0.0145 if fe else 0.0125]]:
					k.limb(eb, Vector3(w[0] * s, w[1] * eh / 0.0195, 0.003), Vector3(w[2] * s, w[3] * eh / 0.0195, 0.003), 0.0026 if fe else 0.0018, 0.0026 if fe else 0.0018, Color("#20130f"), 5)
		# lông mày cong nhẹ
		var y0 := 0.042 if fe else 0.036
		var th := 0.0030 if fe else 0.0056
		k.limb(hd, Vector3(0.024 * s, y0, R.z * 0.955), Vector3(0.046 * s, y0 + 0.006, R.z * 0.925), th, th, brow, 5)
		k.limb(hd, Vector3(0.046 * s, y0 + 0.006, R.z * 0.925), Vector3(0.068 * s, y0 + 0.001, R.z * 0.845), th, th * 0.5, brow, 5)
		k.tag = SKIN
		if near and (fe or not old):     # má ửng
			k.sq(hd * Transform3D(Basis(Vector3.UP, 0.62 * s) * Basis(Vector3.RIGHT, 0.12), Vector3(0.067 * s, -0.043, R.z * (0.775 if fe else 0.79))), Vector3(0.02, 0.0125, 0.0045), 1.0, skin.lerp(Color("#e8776a"), 0.6 if fe else 0.3), 10, 5)
	k.sq(hd * Transform3D(Basis(Vector3.RIGHT, -0.25), Vector3(0, -0.032, R.z * 0.975)), Vector3(0.0095, 0.0125, 0.0105) if fe else Vector3(0.0125, 0.018, 0.0145), 1.0, skin.darkened(0.03), 9, 5)

static func _hair(k: MeshKit, hd: Transform3D, o: Dictionary, R: Vector3, c: Color, q: int, fe: bool) -> void:
	var cut: String = o.get("cut", "dai" if fe else "ngan")
	var hat: bool = o.has("helmet") or o.get("non", false) or o.get("cap") is Color
	var thick := 0.012 if hat else (0.02 if cut != "dinh" else 0.007)
	var RR := R + Vector3.ONE * thick
	var c2 := c.lightened(0.07)
	if cut == "hoi":      # hói đỉnh, còn vành tóc quanh tai
		k.loft(hd, [[-0.05, R.x + 0.004, R.z + 0.004, -0.004], [0.0, R.x + 0.012, R.z + 0.012, -0.006], [0.045, R.x * 0.96 + 0.006, R.z * 0.96 + 0.006, -0.008]], c, q + 3, 1.25)
		return
	if q >= 10 and not hat:
		_hair_fine(k, hd, cut, R, c, q, fe)
		return
	var back := 2.25 if fe else (2.32 if cut != "dinh" else 2.1)
	var near := q >= 8
	k.cap(hd * Transform3D(Basis(), Vector3(0, 0.002, -0.006)), RR, func(a: float, side: float) -> float:
		var f := 0.86
		if not hat:
			var u := clampf(a * side / 0.95, -1.0, 1.0)      # -1..1 từ thái dương này sang thái dương kia
			var lock := absf(sin(u * 6.2)) * 0.055
			match cut:
				"ngan": f = lerpf(1.0, 1.24, 0.5 + 0.5 * u) - lock
				"remuc": f = 0.80 + 0.10 * absf(u) - lock * 0.5
				"bob": f = 1.27 - lock * 0.35
				"dai", "duoi", "bui": f = 0.60 + 0.52 * sqrt(absf(u - 0.12))
		f = lerpf(f, 1.5, smoothstep(0.78, 1.2, a))
		return lerpf(f, back, smoothstep(1.45, 2.3, a)), c, q + (26 if near else 10), 10 if near else 8)
	if not hat and cut == "remuc":      # mái chải phồng
		k.sq(hd * Transform3D(Basis(Vector3.RIGHT, 0.55) * Basis(Vector3.BACK, 0.12), Vector3(0.012, 0.112, 0.058)), Vector3(0.082, 0.036, 0.062), 0.95, c2, q + 6, 7)
	match cut:
		"dai", "bob":
			var lo := -0.31 if cut == "dai" else -0.135
			var w := 1.0 if cut == "dai" else 1.08
			var p: Array = [[lo, RR.x * 0.86 * w, RR.z * 0.62, -0.055 if cut == "dai" else -0.018], [lo * 0.6, RR.x * 1.02 * w, RR.z * 0.86, -0.03 if cut == "dai" else -0.012], [-0.05, RR.x * 1.02, RR.z * 0.99, -0.008], [0.03, RR.x * 0.98, RR.z * 0.97, -0.006]]
			var g := 1.12
			k.loft(hd, p, c, q + 5, g)
			k.loft(hd, p, c.darkened(0.3), q + 2, g, 0.9, true)
		"duoi":
			var z := -0.12 if not hat else -0.1
			var y := 0.06 if not hat else -0.06
			k.sq(hd * Transform3D(Basis(), Vector3(0, y, z - 0.012)), Vector3(0.026, 0.026, 0.018), 1.0, Color("#d9583f"), 7, 4)
			k.limb(hd, Vector3(0, y, z - 0.03), Vector3(0, y - 0.12, z - 0.075), 0.034, 0.042, c, q)
			k.limb(hd, Vector3(0, y - 0.12, z - 0.075), Vector3(0.01, y - 0.31, z - 0.05), 0.042, 0.012, c, q)
		"bui":
			k.sq(hd * Transform3D(Basis(), Vector3(0, 0.055 if not hat else -0.07, -0.135)), Vector3(0.054, 0.05, 0.046), 1.0, c2, q + 1, 5)

static func _whiskers(k: MeshKit, hd: Transform3D, c: Color, fe: bool) -> void:
	## Ria mép và chòm râu.
	k.tag = HAIR
	for s: float in [-1.0, 1.0]:
		var pts: Array[Vector3] = []
		for u: float in [0.0, 0.4, 0.75, 1.0]: pts.append(Face.on(lerpf(0.001, 0.034, u) * s, -0.0585 - 0.0130 * u * u, fe) + Vector3(0, 0, 0.0012))
		Face.ribbon(k, hd, pts, 0.0050, 0.0030, c, 0.25)
	for i in 7:
		var x := (i - 3) * 0.0062
		var a := Face.on(x, -0.106, fe)
		var pts: Array[Vector3] = [a, a + Vector3(0, -0.018, 0.003), a + Vector3(-x * 0.35, -0.040 + absf(x) * 0.6, -0.002)]
		Face.ribbon(k, hd, pts, 0.0052, 0.0032, c, 0.15)
	k.tag = 0.0

static func _hair_fine(k: MeshKit, hd: Transform3D, cut: String, R: Vector3, c: Color, q: int, fe: bool) -> void:
	## Tóc nhìn gần: một lớp nền ôm sọ rồi phủ từng lọn.
	var g := RandomNumberGenerator.new()
	g.seed = hash(cut) + int(fe)
	var base := c.darkened(0.12)
	var tone := func() -> Color: return c.lightened(g.randf() * 0.07).darkened(g.randf() * 0.10)
	var line := func(a: float) -> float:      # chân tóc: 0 trước trán
		var f := 0.0
		match cut:
			"ngan", "remuc": f = 0.95
			"dinh": f = 1.02
			"bob": f = 0.95
			_: f = 0.80 + 0.13 * smoothstep(0.0, 0.7, a)
		f = lerpf(f, 1.50 if not fe else 1.55, smoothstep(0.78, 1.16, a))
		return lerpf(f, 2.25 if fe else 2.22, smoothstep(1.62, 2.15, a))
	var RB := R + Vector3.ONE * (0.0065 if cut != "dinh" else 0.0050)
	k.cap(hd * Transform3D(Basis(), Vector3(0, 0.001, -0.003)), RB, func(a: float, _s: float) -> float: return line.call(a), base if cut != "dinh" else c, 44, 12)
	match cut:
		"dinh": return
		"khan": return
		"ngan", "remuc":
			var part := -0.62 if cut == "remuc" else 0.0      # rẽ ngôi lệch
			var N := 40
			for i in N:      # hai bên và gáy: lọn chải xuôi xuống
				var a := lerpf(0.98, TAU - 0.98, (i + g.randf_range(-0.2, 0.2)) / (N - 1.0))
				var aa := absf(wrapf(a, -PI, PI))
				var end: float = line.call(aa) + 0.02
				var f0 := lerpf(0.55, 0.9, float(i % 2))
				Face.lock(k, hd, R, [[a + 0.12 * sin(a), f0, 0.013], [a, lerpf(f0, end, 0.5), 0.0155], [a - 0.05 * sin(a), end, 0.0075]], 0.0165, 0.0050, tone.call())
			for i in 26:     # đỉnh đầu
				var a := TAU * i / 26.0 + g.randf_range(-0.1, 0.1)
				Face.lock(k, hd, R, [[PI, 0.30, 0.014], [a * 1.0, 0.18 + 0.05 * (i % 3), 0.0185], [a, 0.62, 0.0185], [a, 0.98 if absf(wrapf(a, -PI, PI)) > 0.9 else 0.70, 0.0120]], 0.0235, 0.0065, tone.call(), 0.3)
			if cut == "ngan":      # mái xõa lệch xuống trán
				for i in 15:
					var u := i / 14.0
					var a := lerpf(-0.98, 0.98, u)
					var tipf := 1.08 + 0.10 * sin(u * 9.0) + g.randf_range(-0.04, 0.05)
					Face.lock(k, hd, R, [[a * 0.8 - 0.25, 0.34, 0.017], [a * 0.92 - 0.14, 0.66, 0.0235], [a - 0.02, 0.92, 0.0180], [a + 0.15 + g.randf_range(-0.05, 0.05), tipf, 0.0070]], 0.0190, 0.0060, tone.call(), 0.06)
			else:                  # mái vuốt ngược sang bên
				for i in 17:
					var u := i / 16.0
					var a := lerpf(part, 1.05, u)
					Face.lock(k, hd, R, [[lerpf(part, a, 0.75), 0.93 - 0.05 * u, 0.0065], [lerpf(part, a, 0.9) + 0.10, 0.76, 0.0270 - 0.008 * u], [a + 0.42, 0.52, 0.0270 - 0.005 * u], [a + 0.95, 0.42, 0.0150]], 0.0205, 0.0068, tone.call(), 0.3)
				for i in 7:
					var a := lerpf(part, -1.08, i / 6.0)
					Face.lock(k, hd, R, [[lerpf(part, a, 0.8), 0.92, 0.0065], [a - 0.12, 0.78, 0.0165], [a - 0.40, 0.62, 0.0175], [a - 0.75, 0.62, 0.0130]], 0.0185, 0.0058, tone.call(), 0.3)
		"dai", "bob":
			var part := 0.16 if cut == "dai" else 0.0
			var len := 0.335 if cut == "dai" else 0.150
			var pin := func(a: float, f: float, out: float) -> Vector3: return skull(a, f, out, R)
			for i in 46:     # suối tóc phủ từ đường ngôi xuống
				var u := (i + 0.5) / 46.0
				var a := lerpf(0.62 if cut == "dai" else 0.72, TAU - (0.62 if cut == "dai" else 0.72), u) + g.randf_range(-0.03, 0.03)
				var aw := wrapf(a, -PI, PI)
				var side := signf(aw)
				var p0: Vector3 = pin.call(part + side * 0.25 if absf(aw) < 1.9 else PI, 0.10 if absf(aw) < 1.9 else 0.28, 0.0125)
				var p1: Vector3 = pin.call(aw, 0.72, 0.0190)
				var p2: Vector3 = pin.call(aw, 1.42, 0.0195)
				var e := -len * (1.0 + 0.05 * g.randf_range(-1, 1)) + (0.05 * smoothstep(1.3, 0.7, absf(aw)) if cut == "dai" else 0.0)
				var ox := sin(aw) * (R.x + (0.014 if cut == "dai" else 0.016))
				var oz := cos(aw) * (R.z + 0.008)
				var p3 := Vector3(ox * 1.03, lerpf(0.0, e, 0.45), oz * (1.0 if absf(aw) > 1.2 else 0.92) - (0.012 if cut == "dai" else 0.0))
				var p4 := Vector3(ox * (0.92 if cut == "dai" else 0.93), e, oz * (0.80 if cut == "dai" else 0.90) - (0.026 if cut == "dai" else 0.0))
				if absf(aw) < 1.35: p3.z = minf(p3.z, 0.060)
				if absf(aw) < 1.35: p4.z = minf(p4.z, 0.048)
				var pts: Array[Vector3] = [p0, p1, p2, p3, p4]
				Face.ribbon(k, hd, pts, 0.0200, 0.0062, tone.call(), 0.35 if cut == "dai" else 0.55)
			if cut == "dai":       # hai lọn ôm má từ đường ngôi
				for side: float in [-1.0, 1.0]:
					for i in 6:
						var a := part + side * (0.06 + i * 0.03)
						Face.lock(k, hd, R, [[a, 0.30, 0.013], [part + side * (0.30 + i * 0.06), 0.62, 0.0210], [side * (0.72 + i * 0.06), 0.92, 0.0195], [side * (1.12 + i * 0.05), 1.30, 0.0170]], 0.0180, 0.0056, tone.call(), 0.35)
			else:                  # mái ngang
				for i in 17:
					var a := lerpf(-0.86, 0.86, i / 16.0)
					Face.lock(k, hd, R, [[a * 0.5, 0.25, 0.015], [a * 0.9, 0.68, 0.0225], [a, 0.98, 0.0175], [a * 0.98, 1.19 + g.randf_range(-0.02, 0.02) + 0.05 * absf(a), 0.0100]], 0.0165, 0.0052, tone.call(), 0.45)
		_:      # duoi, bui: chải ngược ra sau, vài sợi tơ bên thái dương
			var knot := Vector3(0, 0.040, -0.128) if cut == "duoi" else Vector3(0, 0.030, -0.130)
			for i in 40:
				var a := lerpf(-2.5, 2.5, (i + 0.5) / 40.0)
				var f: float = line.call(absf(a)) - 0.02
				var s0 := skull(a, f, 0.0045, R)
				var s1 := skull(a * 1.08 + signf(a) * 0.12, lerpf(f, 0.75, 0.45) if absf(a) < 1.4 else lerpf(f, 1.5, 0.5), 0.0150, R)
				var s2 := skull(PI * 0.80 * signf(a) if absf(a) > 0.02 else 2.6, 0.70 if absf(a) < 1.4 else 1.45, 0.0145, R)
				var pts: Array[Vector3] = [s0, s1, s2, knot + Vector3(signf(a) * 0.010, 0, 0.004)]
				Face.ribbon(k, hd, pts, 0.0185, 0.0052, tone.call(), 0.45)
			for s: float in [-1.0, 1.0]:
				for i in 3: Face.lock(k, hd, R, [[s * (1.02 + i * 0.05), 0.95, 0.008], [s * (1.12 + i * 0.05), 1.25, 0.0125], [s * (1.13 + i * 0.05), 1.62 - i * 0.12, 0.0080]], 0.0060, 0.0028, tone.call(), 0.1)
			if cut == "duoi":
				k.tag = CLOTH
				k.sq(hd * Transform3D(Basis(Vector3.RIGHT, 0.5), knot + Vector3(0, 0, -0.012)), Vector3(0.024, 0.024, 0.013), 0.9, Color("#d9583f"), 14, 7)
				k.tag = HAIR
				for i in 15:
					var a := TAU * i / 15.0
					var o := Vector3(cos(a) * 0.026, 0, sin(a) * 0.020)
					var pts: Array[Vector3] = [knot + o * 0.4 + Vector3(0, 0, -0.018), knot + o + Vector3(0, -0.045, -0.052), knot + o * 1.25 + Vector3(0, -0.170, -0.045), knot + o * 0.5 + Vector3(0, -0.300 - 0.02 * (i % 3), -0.020)]
					Face.ribbon(k, hd, pts, 0.0210, 0.0100, tone.call(), 0.25)
			else:
				k.sq(hd * Transform3D(Basis(), knot + Vector3(0, 0, -0.022)), Vector3(0.036, 0.036, 0.024), 1.0, base, 12, 7)
				for i in 11:      # búi quấn xoắn
					var a := TAU * i / 11.0
					var pts: Array[Vector3] = []
					for j in 5:
						var b := a + j * 0.55
						var rr := 0.042 - 0.0075 * j
						pts.append(knot + Vector3(cos(b) * rr, sin(b) * rr, -0.012 - 0.008 * j))
					var S := MeshKit.new()
					Face.ribbon(S, Transform3D(), pts, 0.0110, 0.0085, tone.call(), 0.5)
					for t in range(0, S.v.size(), 3): k._smooth(hd * S.v[t], hd * S.v[t + 1], hd * S.v[t + 2], _bun(S.v[t], knot, hd), _bun(S.v[t + 1], knot, hd), _bun(S.v[t + 2], knot, hd), S.c[t], 0.0)

static func _bun(p: Vector3, knot: Vector3, hd: Transform3D) -> Vector3:
	return (hd.basis * (p - knot + Vector3(0, 0, 0.012))).normalized()

static func add(k: MeshKit, xf: Transform3D, o: Dictionary) -> void:
	var fe: bool = o.get("female", false)
	var q: int = o.get("q", 7)
	var skin: Color = o.get("skin", Color("#e3b896"))
	var shirt: Color = o.get("shirt", Color("#2c6fbb"))
	var pants: Color = o.get("pants", Color("#39404d"))
	var shoes: Color = o.get("shoes", Color("#2a2523"))
	var pose: String = o.get("pose", "stand")
	var wear: String = o.get("wear", "thun")
	var sleeve: Color = skin if o.get("short_sleeve", false) else shirt
	if wear == "vay": pants = shirt.darkened(0.1) if not pose in ["stand", "walk"] else skin.darkened(0.12)
	if fe and pose in ["stand", "walk"]: xf = xf * Transform3D(Basis().scaled(Vector3.ONE * 0.95), Vector3.ZERO)
	var hip := Vector3(0, 0.86, 0)
	var lean := 0.0
	var leg: Array = []            # [gối, cổ chân] cho chân trái, phải
	var arm: Array = []            # [khuỷu, bàn tay]
	match pose:
		"walk":
			var w := sin(TAU * float(o.get("step", 0.0)))
			hip.y = 0.84 + 0.02 * absf(cos(TAU * float(o.get("step", 0.0))))
			lean = 0.05
			for s: float in [-1.0, 1.0]:
				var f: float = w * s
				leg.append([Vector3(0.1 * s, 0.46, 0.05 + f * 0.2), Vector3(0.1 * s, 0.08 + maxf(0.0, -f) * 0.14, f * 0.36 - 0.03)])
				arm.append([Vector3(0.24 * s, 1.03, -0.03 - f * 0.12), Vector3(0.235 * s, 0.83, 0.07 - f * 0.24)])
		"stool":
			hip.y = 0.4
			for s: float in [-1.0, 1.0]:
				leg.append([Vector3(0.14 * s, 0.44, 0.4), Vector3(0.15 * s, 0.07, 0.42)])
				arm.append([Vector3(0.27 * s, 0.6, 0.1), Vector3(0.1 * s, 0.58, 0.34)])
		"ride":
			hip = Vector3(0, 0.93, -0.12)
			lean = 0.12
			for s: float in [-1.0, 1.0]:
				leg.append([Vector3(0.21 * s, 0.86, 0.32), Vector3(0.15 * s, 0.47, 0.22)])
				arm.append([Vector3(0.31 * s, 1.14, 0.2), Vector3(0.29 * s, 1.13, 0.56)])
		"back":
			hip = Vector3(0, 0.97, -0.6)
			lean = 0.06
			for s: float in [-1.0, 1.0]:
				leg.append([Vector3(0.24 * s, 0.88, -0.16), Vector3(0.23 * s, 0.5, -0.28)])
				arm.append([Vector3(0.29 * s, 1.2, -0.5), Vector3(0.2 * s, 1.06, -0.26)])
		_:
			for s: float in [-1.0, 1.0]:
				leg.append([Vector3(0.1 * s, 0.45, 0.02), Vector3(0.11 * s, 0.08, -0.01)])
				arm.append([Vector3(0.245 * s, 1.03, -0.035), Vector3(0.25 * s, 0.80, 0.05)])
	if o.get("older", false): lean += 0.09
	var up := Vector3(0, cos(lean), sin(lean))
	var bd := xf * Transform3D(Basis(Vector3.RIGHT, lean), hip)
	var tall: bool = pose in ["stand", "walk"]
	var low: String = o.get("low", "quan")
	var bare: bool = low == "short" or ((low == "chanvay" or wear == "vay") and tall)
	var fat := 0.012 if wear == "phao" else (0.005 if wear in ["khoac", "len"] else 0.0)
	var sw := 0.86 if fe else 1.0            # tay chân nữ thon hơn
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var shin: Color = skin.darkened(0.12) if bare else pants
		var wide := 0.02 if wear == "aodai" else 0.0
		k.tag = CLOTH
		k.limb(xf, hip + Vector3(0.082 * s, -0.02, 0), leg[i][0], 0.089 * (0.96 if fe else 1.0), 0.066 * sw + wide, pants, q)
		k.tag = SKIN if bare else CLOTH
		k.limb(xf, leg[i][0], leg[i][1] + (Vector3(0, 0.03, 0) if not bare else Vector3.ZERO), (0.058 if bare else 0.063) * sw + wide, (0.038 if bare else 0.05) * sw + wide * 1.6, shin, q)
		k.tag = 0.0
		k.sq(xf * Transform3D(Basis(), leg[i][1] + Vector3(0, -0.028, 0.055)), Vector3(0.05 * sw, 0.043, 0.12 * sw), 0.8, shoes, q, 4)
		k.sq(xf * Transform3D(Basis(), leg[i][1] + Vector3(0, -0.062, 0.055)), Vector3(0.053 * sw, 0.014, 0.125 * sw), 0.7, Color("#e8e4da") if shoes.v < 0.75 else Color("#8a8278"), q, 3)
		var sh := hip + up * 0.372 + Vector3((0.132 if fe else 0.162) * s, 0, 0)
		if not (o.get("wave", false) and i == 1):
			k.tag = CLOTH
			k.limb(xf, sh, arm[i][0], (0.054 if fe else 0.067) + fat, (0.040 if fe else 0.050) + fat, shirt, q)
			k.tag = CLOTH if sleeve == shirt else SKIN
			k.limb(xf, arm[i][0], arm[i][1], (0.040 if fe else 0.050) + (fat if sleeve == shirt else 0.0), (0.03 if fe else 0.036) + (fat if sleeve == shirt else 0.0), sleeve, q)
			k.tag = SKIN
			_hand(k, xf, arm[i][0], arm[i][1], s, 0.86 if fe else 1.0, skin, q)
	body(k, bd, o, tall)
	head(k, bd * Transform3D(Basis(Vector3.RIGHT, -lean * 0.8).scaled(Vector3.ONE * 1.13), Vector3(0, 0.672 if fe else 0.686, 0.02)), o)
	k.tag = 0.0

static func _hand(k: MeshKit, xf: Transform3D, elbow: Vector3, wrist: Vector3, s: float, w: float, skin: Color, q: int) -> void:
	## Bàn tay theo hướng cẳng tay, nhìn gần thì có ngón hơi khum.
	var d := (wrist - elbow).normalized()
	var x := Vector3(1, 0, 0)
	var z := x.cross(d).normalized()
	x = d.cross(z)
	var b := xf * Transform3D(Basis(x, -d, -z), wrist + d * 0.018)
	if q < 10:
		k.sq(b, Vector3(0.026, 0.05, 0.036) * w, 1.0, skin, 6, 4)
		return
	palm(k, b, s, w, skin, 0.25)

static func palm(k: MeshKit, b: Transform3D, s: float, w: float, skin: Color, curl: float) -> void:
	## Bàn tay: gốc giữa lòng bàn, ngón chỉ xuống -Y, ngón cái phía +Z, lòng bàn quay về -s X. curl 0 duỗi, 1 nắm.
	k.tag = SKIN
	k.sq(b * Transform3D(Basis(), Vector3(0, 0.002, 0)), Vector3(0.0165, 0.040, 0.0345) * w, 0.85, skin, 14, 8)
	k.sq(b * Transform3D(Basis(), Vector3(0.001 * s, 0.034 * w, 0)), Vector3(0.0170, 0.030, 0.0240) * w, 1.0, skin, 12, 7)
	var warm := skin.lerp(Color("#d8705c"), 0.13)
	for i in 4:
		var z := (i - 1.5) * 0.0162 * w
		var l: float = [0.031, 0.034, 0.032, 0.026][3 - i] * w
		var p := Vector3(0.002 * s, -0.030 * w - 0.003 * w * [0.0, 1.0, 1.0, 0.4][i], z)
		var pts: Array[Vector3] = [p + Vector3(0, 0.012 * w, 0), p]
		var an := 0.10 + curl * 0.55
		for j in 3:
			p += Vector3(-s * sin(an), -cos(an), -z * 0.10 / (0.04 * w) * 0.1) * l * [1.0, 0.74, 0.60][j]
			pts.append(p)
			an += 0.22 + curl * 1.05
		k.tube(b, pts, [0.0092 * w, 0.0092 * w, 0.0086 * w, 0.0080 * w, 0.0066 * w], warm, 8, 2)
	var t: Array[Vector3] = [Vector3(-0.002 * s, 0.020, 0.018) * w, Vector3(-0.007 * s, 0.002, 0.036) * w, Vector3((-0.012 - 0.012 * curl) * s, -0.020, 0.044 - 0.010 * curl) * w, Vector3((-0.018 - 0.022 * curl) * s, -0.040 + 0.006 * curl, 0.043 - 0.022 * curl) * w]
	k.tube(b, t, [0.0125 * w, 0.0120 * w, 0.0098 * w, 0.0076 * w], warm, 9, 3)

static func shoe(k: MeshKit, xf: Transform3D, c: Color, w: float = 1.0) -> void:
	## Giày vải: đế, thân, mũi, lưỡi gà và dây. Gốc ở cổ chân cách đất 7 cm.
	var sole := Color("#ece7dc") if c.v < 0.8 else Color("#b9a68c")
	k.tag = 0.0
	k.sq(xf * Transform3D(Basis(), Vector3(0, -0.060, 0.052)), Vector3(0.047 * w, 0.013, 0.130), 0.55, sole, 22, 5)
	k.sq(xf * Transform3D(Basis(), Vector3(0, -0.049, 0.052)), Vector3(0.0465 * w, 0.004, 0.129), 0.6, sole.darkened(0.25), 22, 3)
	k.tag = CLOTH
	k.sq(xf * Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(0, -0.028, 0.045)), Vector3(0.0425 * w, 0.036, 0.116), 0.82, c, 20, 9)
	k.sq(xf * Transform3D(Basis(), Vector3(0, -0.012, -0.012)), Vector3(0.041 * w, 0.040, 0.050), 0.85, c, 16, 8)
	k.tag = 0.0
	k.sq(xf * Transform3D(Basis(Vector3.RIGHT, 0.1), Vector3(0, -0.041, 0.137)), Vector3(0.0385 * w, 0.021, 0.042), 0.9, sole, 16, 6)
	for i in 4: k.limb(xf, Vector3(-0.022 * w, 0.0085 - i * 0.0075, 0.040 + i * 0.019), Vector3(0.022 * w, 0.0085 - i * 0.0075, 0.046 + i * 0.019), 0.0036, 0.0036, Color("#f4f0e6") if c.v < 0.8 else Color("#7d766a"), 6)

static func bare_foot(k: MeshKit, xf: Transform3D, skin: Color, s: float, w: float = 1.0) -> void:
	k.tag = SKIN
	k.sq(xf * Transform3D(Basis(), Vector3(0, -0.026, -0.006)), Vector3(0.034 * w, 0.040, 0.042), 0.95, skin, 14, 8)
	k.sq(xf * Transform3D(Basis(Vector3.RIGHT, 0.17), Vector3(0, -0.040, 0.050)), Vector3(0.040 * w, 0.026, 0.085), 0.9, skin, 16, 8)
	for t in 5:
		var x: float = (-0.027 + t * 0.0142) * s * w
		var r: float = [0.0125, 0.0095, 0.0088, 0.0080, 0.0074][t]
		k.limb(xf, Vector3(x, -0.050, 0.105), Vector3(x, -0.053, 0.139 - t * t * 0.0021), r, r * 0.95, skin.lerp(Color("#d8705c"), 0.16), 8)
