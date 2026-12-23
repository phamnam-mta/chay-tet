class_name Food
extends RefCounted
## Đồ ăn, bát đĩa, chai lọ nhìn gần cho các cảnh quán xá và nhà quê. Màu ở đỉnh, dựng một lần rồi dùng lại.

static var _cache := {}

static func mesh(kind: String) -> ArrayMesh:
	if not _cache.has(kind):
		var k := MeshKit.new()
		put(k, kind, Transform3D())
		_cache[kind] = k.to_mesh()
	return _cache[kind]

static func put(k: MeshKit, kind: String, xf: Transform3D) -> void:
	var g := RandomNumberGenerator.new()
	g.seed = hash(kind)
	match kind:
		"pho": _pho(k, xf, g, true)
		"mi": _pho(k, xf, g, false)
		"com": _rice(k, xf, g, 0.066)
		"canh": _soup(k, xf, g)
		"thit": _plate(k, xf, 0.115); _chunks(k, xf, g, 0.075, 13, Vector3(0.022, 0.014, 0.017), [Color("#a4521f"), Color("#8a3d18"), Color("#c47a3a")], 0.018)
		"dau": _plate(k, xf, 0.115); _tofu(k, xf, g)
		"rau": _plate(k, xf, 0.115); _greens(k, xf, g, 0.082, 46, 0.020)
		"rau_song": _basket(k, xf, 0.105); _greens(k, xf * Transform3D(Basis(), Vector3(0, 0.030, 0)), g, 0.080, 40, 0.022)
		"trung": _plate(k, xf, 0.105); _egg(k, xf, g)
		"mam": _dip(k, xf, g, Color("#7a3212"))
		"muoi": _dip(k, xf, g, Color("#d9cfc0"))
		"chanh": _limes(k, xf, g)
		"banh_mi": _bread(k, xf)
		"noi_lau": _hotpot(k, xf, g)
		"noi_oc": _hotpot(k, xf, g)
		"thit_de": _plate(k, xf, 0.135); _slices(k, xf, g)
		"bun": _plate(k, xf, 0.125); _noodles(k, xf * Transform3D(Basis(), Vector3(0, 0.018, 0)), g, 0.080, 60, Color("#f7f2e8"), 0.022)
		"lac": _plate(k, xf, 0.075); _chunks(k, xf, g, 0.050, 40, Vector3(0.0075, 0.0055, 0.0055), [Color("#b9743c"), Color("#c98a4c"), Color("#a45f30")], 0.010)
		"tra": _tea(k, xf)
		"bia": _beer(k, xf, g)
		"dua": _sticks(k, xf, g)
		"tuong": _bottle(k, xf, 0.028, 0.17, Color("#b3271c"), Color("#2f7a3a"), Color("#f3e6c0"))
		"giam": _bottle(k, xf, 0.030, 0.19, Color("#e6dcae"), Color("#c4342c"), Color("#c9d8a0"))
		"chai_bia": _bottle(k, xf, 0.030, 0.235, Color("#6b3a14"), Color("#d8b23a"), Color("#f0e2b8"))
		"giay": _tissue(k, xf)
		"tang": _spoons(k, xf, g)
		"bat": _bowl(k, xf, 0.066)
		"banh_chung": _banh(k, xf)
		"banh_tet": _tet(k, xf)
		"lo_keo": _jar(k, xf, g)
		"giuong": pass

# ------------------------------------------------------------------ đồ đựng
static func _l(k: MeshKit, xf: Transform3D, pr: Array, c: Color, seg: int = 26, inside: bool = false) -> void:
	var a := []
	for p in pr: a.append([p[0], p[1], p[1], 0.0])
	k.khuon = true
	k.loft(xf, a, c, seg, 0.0, 1.0, inside)
	k.khuon = false

static func _bowl(k: MeshKit, xf: Transform3D, r: float, c: Color = Color("#f6f1e6"), line: Color = Color("#3f6f9e")) -> void:
	var h := r * 0.86
	_l(k, xf, [[0.0, r * 0.46], [h * 0.12, r * 0.46], [h * 0.13, r * 0.52], [h * 0.40, r * 0.80], [h * 0.72, r * 0.94], [h * 0.97, r], [h, r * 0.985], [h * 0.97, r * 0.955], [h * 0.70, r * 0.895], [h * 0.38, r * 0.74], [h * 0.22, r * 0.40], [h * 0.20, 0.001]], c, 30)
	_l(k, xf, [[h * 0.80, r * 0.972], [h * 0.90, r * 0.998]], line, 30)
	for i in 10:      # hoa văn men lam
		var a := TAU * i / 10.0
		k.sq(xf * Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.42), Vector3(sin(a), 0, cos(a)) * r * 0.885 + Vector3.UP * h * 0.56), Vector3(r * 0.10, r * 0.085, r * 0.012), 1.0, line, 7, 4)

static func _plate(k: MeshKit, xf: Transform3D, r: float, c: Color = Color("#f4efe4")) -> void:
	_l(k, xf, [[0.0, r * 0.60], [0.004, r * 0.62], [0.016, r * 0.97], [0.0185, r], [0.0195, r * 0.99], [0.0175, r * 0.95], [0.0085, r * 0.62], [0.0075, 0.001]], c, 32)
	_l(k, xf, [[0.0172, r * 0.925], [0.0190, r * 0.965]], Color("#4d7fa8"), 32)

static func _basket(k: MeshKit, xf: Transform3D, r: float) -> void:
	_l(k, xf, [[0.0, r * 0.62], [0.050, r * 0.97], [0.056, r], [0.058, r * 0.95], [0.052, r * 0.90], [0.010, r * 0.58], [0.010, 0.001]], Color("#d9574a"), 26)
	for i in 22:
		var a := TAU * i / 22.0
		k.limb(xf, Vector3(cos(a) * r * 0.65, 0.004, sin(a) * r * 0.65), Vector3(cos(a) * r * 0.99, 0.052, sin(a) * r * 0.99), 0.0022, 0.0022, Color("#f08a78"), 5)

static func _bottle(k: MeshKit, xf: Transform3D, r: float, h: float, c: Color, cap: Color, label: Color) -> void:
	_l(k, xf, [[0.0, r * 0.88], [h * 0.03, r], [h * 0.56, r], [h * 0.66, r * 0.90], [h * 0.76, r * 0.44], [h * 0.90, r * 0.37], [h * 0.91, r * 0.44], [h * 0.93, r * 0.44], [h * 0.93, 0.001]], c, 22)
	_l(k, xf, [[h * 0.915, r * 0.46], [h * 0.99, r * 0.46], [h, r * 0.40], [h, 0.001]], cap, 18)
	_l(k, xf, [[h * 0.16, r * 1.015], [h * 0.47, r * 1.015]], label, 22)
	_l(k, xf, [[h * 0.27, r * 1.022], [h * 0.38, r * 1.022]], cap, 22)

# ------------------------------------------------------------------ món
static func _leaf(k: MeshKit, xf: Transform3D, p: Vector3, d: Vector3, w: float, c: Color) -> void:
	## Lá rau một mảnh gập nhẹ theo gân.
	var L := d.length()
	var f := d / maxf(L, 1e-5)
	var s := f.cross(Vector3.UP)
	s = s.normalized() if s.length() > 0.05 else Vector3.RIGHT
	var u := s.cross(f)
	if u.y < 0.0: u = -u
	var a := p
	var m := p + d * 0.5 + u * L * 0.10
	var b := p + d
	var l := m + s * w + u * w * 0.35
	var r := m - s * w + u * w * 0.35
	var n := (xf.basis * u).normalized()
	for t in [[a, l, m], [m, l, b], [a, m, r], [m, b, r]]:
		k._smooth(xf * t[0], xf * t[1], xf * t[2], n, n, n, c, 0.0)
		k._smooth(xf * t[0] - n * 0.0004, xf * t[1] - n * 0.0004, xf * t[2] - n * 0.0004, -n, -n, -n, c.darkened(0.15), 0.0)

static func _greens(k: MeshKit, xf: Transform3D, g: RandomNumberGenerator, r: float, n: int, h: float) -> void:
	for i in n:
		var a := g.randf() * TAU
		var q := sqrt(g.randf())
		var p := Vector3(cos(a) * r * q, 0.012 + h * (1.0 - q * q) * g.randf_range(0.5, 1.6), sin(a) * r * q)
		var b := g.randf() * TAU
		var d := Vector3(cos(b), g.randf_range(-0.15, 0.55), sin(b)).normalized() * g.randf_range(0.022, 0.046)
		var c := Color("#3f7f2f").lerp(Color("#8fbf4a"), g.randf())
		_leaf(k, xf, p, d, g.randf_range(0.007, 0.012), c)
		if i % 3 == 0: k.limb(xf, p, p - d * 0.9 + Vector3(0, -0.006, 0), 0.0016, 0.0012, Color("#b9d07a"), 5)

static func _noodles(k: MeshKit, xf: Transform3D, g: RandomNumberGenerator, r: float, n: int, c: Color, h: float) -> void:
	for i in n:      # sợi cong nằm chồng lên nhau
		var a := g.randf() * TAU
		var q := sqrt(g.randf()) * 0.72
		var o := Vector3(cos(a) * q * r, 0, sin(a) * q * r)
		var b := g.randf() * TAU
		var d := Vector3(cos(b), 0, sin(b))
		var s := Vector3(-d.z, 0, d.x) * g.randf_range(-0.45, 0.45)
		var L := r * g.randf_range(0.45, 0.8)
		var pts: Array[Vector3] = []
		for j in 4:
			var t := (j / 3.0 - 0.5) * 2.0
			var p := o + d * L * t + s * L * (1.0 - t * t)
			var e := Vector2(p.x, p.z).length() / r
			if e > 0.98: p *= Vector3(0.98 / e, 1, 0.98 / e)
			pts.append(Vector3(p.x, h * (1.0 - minf(e, 1.0) * minf(e, 1.0) * 0.9) * g.randf_range(0.65, 1.1) - (0.006 if j in [0, 3] else 0.0), p.z))
		k.tube(xf, pts, [0.0021, 0.0023, 0.0023, 0.0021], c.darkened(g.randf() * 0.08), 5, 3)

static func _pho(k: MeshKit, xf: Transform3D, g: RandomNumberGenerator, bo: bool) -> void:
	var r := 0.122
	_bowl(k, xf, r)
	var top := xf * Transform3D(Basis(), Vector3(0, r * 0.86 * 0.76, 0))
	_l(k, top, [[0.0, r * 0.905], [0.0008, r * 0.5], [0.001, 0.001]], Color("#b9762e") if bo else Color("#c9852f"), 30)
	for i in 14:     # váng mỡ
		var a := g.randf() * TAU
		var q := sqrt(g.randf()) * r * 0.80
		k.sq(top * Transform3D(Basis(), Vector3(cos(a) * q, 0.0012, sin(a) * q)), Vector3(1, 0.12, 1) * g.randf_range(0.003, 0.008), 1.0, Color("#e2a64c"), 9, 3)
	_noodles(k, top * Transform3D(Basis(), Vector3(-0.01, -0.004, 0.008)), g, r * 0.76, 46, Color("#f6efdf") if bo else Color("#f0cf6a"), 0.020)
	if bo:
		for i in 8:      # thịt bò chín tái xếp nửa bát
			var a := -0.9 + i * 0.30
			var b := Basis(Vector3.UP, -a) * Basis(Vector3.BACK, 0.22) * Basis(Vector3.UP, g.randf_range(-0.3, 0.3))
			var c := Color("#8f4f3a").lerp(Color("#c98670"), g.randf())
			var p := Vector3(cos(a) * r * 0.48, 0.021 + 0.003 * (i % 3), sin(a) * r * 0.48)
			k.sq(top * Transform3D(b, p), Vector3(0.030, 0.0026, 0.019), 0.75, c, 14, 5)
			k.sq(top * Transform3D(b, p + b * Vector3(0.0, 0.0024, 0.014)), Vector3(0.027, 0.0016, 0.0035), 0.8, Color("#f0dcc4"), 10, 4)
	else:
		_egg(k, top * Transform3D(Basis(), Vector3(0.035, 0.012, 0.0)), g)
	for i in 34:     # hành hoa
		var a := g.randf() * TAU
		var q := sqrt(g.randf()) * r * 0.66
		var p := Vector3(cos(a) * q - 0.012, 0.022 * (1.0 - q / r * 0.8) + 0.004, sin(a) * q)
		var d := Vector3(g.randf_range(-1, 1), 0.25, g.randf_range(-1, 1)).normalized() * 0.0030
		k.limb(top, p - d, p + d, 0.0030, 0.0030, Color("#4f9a34").lerp(Color("#d5e8a0"), g.randf() * 0.7), 6)
	_greens(k, top * Transform3D(Basis(), Vector3(-0.035, 0.008, -0.012)), g, 0.028, 11, 0.010)
	for i in 5:
		var a := g.randf() * TAU
		k.sq(top * Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.4), Vector3(cos(a) * 0.035, 0.024, sin(a) * 0.035)), Vector3(0.0045, 0.0012, 0.0045), 1.0, Color("#d42a1c"), 9, 3)

static func _rice(k: MeshKit, xf: Transform3D, g: RandomNumberGenerator, r: float) -> void:
	_bowl(k, xf, r)
	k.sq(xf * Transform3D(Basis(), Vector3(0, r * 0.62, 0)), Vector3(r * 0.93, r * 0.50, r * 0.93), 1.0, Color("#f4efe2"), 22, 10)
	for i in 150:
		var a := g.randf() * TAU
		var e := acos(1.0 - g.randf() * 0.72)
		var n := Vector3(sin(e) * cos(a), cos(e), sin(e) * sin(a))
		var p := Vector3(n.x * r * 0.93, r * 0.62 + n.y * r * 0.50, n.z * r * 0.93)
		var d := n.cross(Vector3(g.randf_range(-1, 1), g.randf_range(-1, 1), g.randf_range(-1, 1))).normalized() * 0.0030
		k.limb(xf, p - d, p + d, 0.0014, 0.0014, Color("#fffaf0"), 4)

static func _soup(k: MeshKit, xf: Transform3D, g: RandomNumberGenerator) -> void:
	_bowl(k, xf, 0.105)
	var top := xf * Transform3D(Basis(), Vector3(0, 0.068, 0))
	_l(k, top, [[0.0, 0.0955], [0.0008, 0.05], [0.001, 0.001]], Color("#a9a24a"), 28)
	_greens(k, top * Transform3D(Basis(), Vector3(0, -0.010, 0)), g, 0.078, 26, 0.006)
	for i in 5:
		var a := i * 1.26
		k.sq(top * Transform3D(Basis(Vector3.UP, a), Vector3(cos(a) * 0.045, 0.001, sin(a) * 0.045)), Vector3(0.018, 0.006, 0.011), 0.9, Color("#d8452c"), 10, 5)

static func _chunks(k: MeshKit, xf: Transform3D, g: RandomNumberGenerator, r: float, n: int, s: Vector3, cols: Array, h: float) -> void:
	for i in n:
		var a := i * 2.4
		var q := sqrt((i + 0.5) / n)
		var p := Vector3(cos(a) * r * q, 0.012 + s.y * 0.6 + h * (1.0 - q) * 1.5, sin(a) * r * q)
		k.sq(xf * Transform3D(Basis.from_euler(Vector3(g.randf_range(-0.5, 0.5), g.randf() * TAU, g.randf_range(-0.5, 0.5))), p), s * g.randf_range(0.85, 1.15), 0.7, cols[g.randi() % cols.size()], 10, 6)

static func _tofu(k: MeshKit, xf: Transform3D, g: RandomNumberGenerator) -> void:
	for i in 9:
		var p := Vector3((i % 3 - 1) * 0.043, 0.026 + 0.004 * g.randf(), (i / 3 - 1) * 0.040)
		k.sq(xf * Transform3D(Basis(Vector3.UP, g.randf_range(-0.25, 0.25)), p), Vector3(0.019, 0.014, 0.017), 0.35, Color("#e2a94a").lerp(Color("#d18a34"), g.randf()), 14, 6)
	k.sq(xf * Transform3D(Basis(), Vector3(0, 0.034, 0)), Vector3(0.062, 0.010, 0.056), 0.9, Color("#c23a20"), 20, 6)
	for i in 24:
		var a := g.randf() * TAU
		var q := sqrt(g.randf()) * 0.055
		k.sq(xf * Transform3D(Basis(), Vector3(cos(a) * q, 0.043 - q * 0.08, sin(a) * q)), Vector3(0.0032, 0.0018, 0.0032), 1.0, Color("#5fa83c"), 6, 3)

static func _egg(k: MeshKit, xf: Transform3D, g: RandomNumberGenerator) -> void:
	for i in 7:
		var a := i * 0.9
		k.sq(xf * Transform3D(Basis(Vector3.UP, a), Vector3(cos(a) * 0.022, 0.0135, sin(a) * 0.022)), Vector3(0.034, 0.0050, 0.026) * g.randf_range(0.9, 1.1), 1.0, Color("#fbf5e8"), 16, 5)
	k.sq(xf * Transform3D(Basis(), Vector3(0, 0.0185, 0)), Vector3(0.021, 0.0125, 0.021), 1.0, Color("#f2a41c"), 18, 8)

static func _dip(k: MeshKit, xf: Transform3D, g: RandomNumberGenerator, c: Color) -> void:
	_bowl(k, xf, 0.038)
	var top := xf * Transform3D(Basis(), Vector3(0, 0.024, 0))
	_l(k, top, [[0.0, 0.034], [0.0008, 0.015], [0.001, 0.001]], c, 20)
	for i in 9:
		var a := g.randf() * TAU
		var q := sqrt(g.randf()) * 0.026
		k.sq(top * Transform3D(Basis(Vector3.UP, a), Vector3(cos(a) * q, 0.0015, sin(a) * q)), Vector3(0.0040, 0.0011, 0.0028), 1.0, Color("#d42a1c") if i % 3 else Color("#f4ead0"), 7, 3)

static func _limes(k: MeshKit, xf: Transform3D, g: RandomNumberGenerator) -> void:
	_plate(k, xf, 0.060)
	for i in 5:
		var a := i * TAU / 5.0
		var p := Vector3(cos(a) * 0.026, 0.020, sin(a) * 0.026)
		var b := Basis(Vector3.UP, g.randf() * TAU) * Basis(Vector3.RIGHT, 0.5)
		k.sq(xf * Transform3D(b, p), Vector3(0.0145, 0.0110, 0.0145), 1.0, Color("#4f8f2c"), 14, 7)
		k.sq(xf * Transform3D(b, p + b * Vector3(0, 0.0065, 0)), Vector3(0.0118, 0.0052, 0.0118), 1.0, Color("#d5e59a"), 14, 5)
	for i in 4:
		var a := 0.5 + i * 1.5
		k.limb(xf, Vector3(cos(a) * 0.012, 0.020, sin(a) * 0.012), Vector3(cos(a) * 0.012 + 0.020, 0.024, sin(a) * 0.012 + 0.010), 0.0042, 0.0014, Color("#d42a1c") if i % 2 else Color("#3f8a2c"), 7)

static func _bread(k: MeshKit, xf: Transform3D) -> void:
	_plate(k, xf, 0.125)
	for i in 9:
		var u := (i - 4) / 4.0
		k.sq(xf * Transform3D(Basis(), Vector3(u * 0.080, 0.032, 0)), Vector3(0.020, 0.026 * (1.0 - 0.45 * u * u), 0.030 * (1.0 - 0.45 * u * u)), 1.0, Color("#d9953f").lerp(Color("#edbb6c"), 0.5 * float(i % 2)), 16, 8)
	for i in 6: k.sq(xf * Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3((i - 2.5) * 0.026, 0.040, 0.020)), Vector3(0.015, 0.006, 0.016), 0.8, [Color("#5a9a34"), Color("#b5553a"), Color("#e8c98a")][i % 3], 10, 5)

static func _slices(k: MeshKit, xf: Transform3D, g: RandomNumberGenerator) -> void:
	for ring in 2:
		var n := 13 if ring == 0 else 7
		for i in n:
			var a := TAU * i / n
			var r := 0.082 if ring == 0 else 0.040
			var b := Basis(Vector3.UP, -a) * Basis(Vector3.BACK, 0.34)
			var p := Vector3(cos(a) * r, 0.022 + ring * 0.010, sin(a) * r)
			k.sq(xf * Transform3D(b, p), Vector3(0.027, 0.0030, 0.020), 0.75, Color("#a83c34").lerp(Color("#c96a5a"), g.randf()), 14, 5)
			k.sq(xf * Transform3D(b, p + b * Vector3(-0.020, 0.0016, 0)), Vector3(0.0060, 0.0026, 0.018), 0.8, Color("#e8b04a"), 9, 4)
	_greens(k, xf * Transform3D(Basis(), Vector3(0, 0.026, 0)), g, 0.022, 10, 0.010)

static func _hotpot(k: MeshKit, xf: Transform3D, g: RandomNumberGenerator) -> void:
	## Bếp ga mini và nồi lẩu đang sôi. Gốc ở mặt bàn, miệng nồi cao 19 cm.
	k.sq(xf * Transform3D(Basis(), Vector3(0, 0.040, 0)), Vector3(0.165, 0.036, 0.135), 0.35, Color("#2f3a44"), 24, 7)
	k.sq(xf * Transform3D(Basis(), Vector3(0, 0.076, 0)), Vector3(0.130, 0.004, 0.115), 0.5, Color("#b9bec0"), 22, 4)
	k.sq(xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.095, 0.040, 0.136)), Vector3(0.018, 0.010, 0.018), 1.0, Color("#d8dadb"), 14, 5)
	for i in 4:
		var a := i * PI * 0.5 + 0.78
		k.limb(xf, Vector3(cos(a) * 0.05, 0.088, sin(a) * 0.05), Vector3(cos(a) * 0.12, 0.092, sin(a) * 0.12), 0.006, 0.006, Color("#26282b"), 6)
	for i in 10:
		var a := TAU * i / 10.0
		k.sq(xf * Transform3D(Basis(), Vector3(cos(a) * 0.050, 0.088, sin(a) * 0.050)), Vector3(0.006, 0.011, 0.006), 1.0, Color("#58a8ff"), 6, 4, 0.9)
	var p := xf * Transform3D(Basis(), Vector3(0, 0.096, 0))
	_l(k, p, [[0.0, 0.150], [0.010, 0.172], [0.090, 0.180], [0.094, 0.190], [0.098, 0.190], [0.096, 0.178], [0.070, 0.172], [0.070, 0.001]], Color("#c9cdcf"), 38)
	for s: float in [-1.0, 1.0]:
		var pts: Array[Vector3] = [Vector3(0.182 * s, 0.070, -0.035), Vector3(0.218 * s, 0.076, -0.024), Vector3(0.218 * s, 0.076, 0.024), Vector3(0.182 * s, 0.070, 0.035)]
		k.tube(p, pts, [0.006, 0.007, 0.007, 0.006], Color("#2a2b2e"), 8, 4)
	var top := p * Transform3D(Basis(), Vector3(0, 0.076, 0))
	_l(k, top, [[0.0, 0.1745], [0.001, 0.09], [0.0015, 0.001]], Color("#b5521c"), 34)
	for i in 26:
		var a := g.randf() * TAU
		var q := sqrt(g.randf()) * 0.155
		k.sq(top * Transform3D(Basis(), Vector3(cos(a) * q, 0.0016, sin(a) * q)), Vector3(1, 0.16, 1) * g.randf_range(0.004, 0.012), 1.0, Color("#e0862c"), 10, 3)
	for i in 13:
		var a := i * 2.4
		var q := 0.030 + 0.105 * sqrt(i / 13.0)
		var c := Transform3D(Basis.from_euler(Vector3(g.randf() * 0.6, g.randf() * TAU, g.randf() * 0.6)), Vector3(cos(a) * q, 0.006, sin(a) * q))
		match i % 4:
			0: k.sq(top * c, Vector3(0.028, 0.014, 0.020), 0.7, Color("#8a4426"), 12, 6)
			1: k.sq(top * c, Vector3(0.022, 0.013, 0.018), 0.4, Color("#f0dfb4"), 12, 6)
			2: k.sq(top * c, Vector3(0.017, 0.006, 0.017), 1.0, Color("#e8842c"), 14, 5)
			3: k.sq(top * c, Vector3(0.016, 0.018, 0.016), 0.9, Color("#c9a878"), 12, 6)
	_greens(k, top * Transform3D(Basis(), Vector3(0.05, -0.004, -0.04)), g, 0.065, 34, 0.016)
	for i in 4: k.limb(top, Vector3(-0.09 + i * 0.012, 0.006, 0.05), Vector3(-0.03 + i * 0.020, 0.008, 0.10), 0.0050, 0.0042, Color("#dfe7b0"), 7)

static func _tea(k: MeshKit, xf: Transform3D) -> void:
	_l(k, xf, [[0.0, 0.027], [0.006, 0.0295], [0.092, 0.036], [0.094, 0.0345], [0.088, 0.0335], [0.078, 0.033], [0.078, 0.001]], Color("#c9964a"), 20)
	_l(k, xf, [[0.080, 0.0357], [0.094, 0.0368], [0.0945, 0.0345]], Color("#e9ecea"), 20)
	for i in 3: k.sq(xf * Transform3D(Basis.from_euler(Vector3(0.4 * i, i * 1.3, 0.3)), Vector3(cos(i * 2.1) * 0.014, 0.080, sin(i * 2.1) * 0.014)), Vector3(0.010, 0.009, 0.010), 0.4, Color("#ecd6a8"), 8, 5)

static func _beer(k: MeshKit, xf: Transform3D, g: RandomNumberGenerator) -> void:
	_l(k, xf, [[0.0, 0.034], [0.006, 0.0365], [0.110, 0.0405], [0.112, 0.001]], Color("#e6a01e"), 24)
	for i in 12: k.limb(xf, Vector3(cos(TAU * i / 12.0) * 0.0365, 0.010, sin(TAU * i / 12.0) * 0.0365), Vector3(cos(TAU * i / 12.0) * 0.0400, 0.092, sin(TAU * i / 12.0) * 0.0400), 0.0022, 0.0022, Color("#f3c25a"), 5)
	k.sq(xf * Transform3D(Basis(), Vector3(0, 0.118, 0)), Vector3(0.0410, 0.0180, 0.0410), 0.8, Color("#fff8ea"), 22, 9)
	for i in 14:
		var a := g.randf() * TAU
		var q := sqrt(g.randf()) * 0.030
		k.sq(xf * Transform3D(Basis(), Vector3(cos(a) * q, 0.131, sin(a) * q)), Vector3.ONE * g.randf_range(0.005, 0.009), 1.0, Color("#fffdf6"), 8, 5)

static func _sticks(k: MeshKit, xf: Transform3D, g: RandomNumberGenerator) -> void:
	_l(k, xf, [[0.0, 0.032], [0.004, 0.034], [0.110, 0.037], [0.113, 0.036], [0.108, 0.033], [0.040, 0.031], [0.040, 0.001]], Color("#5d8f9e"), 20)
	for i in 14:
		var a := g.randf() * TAU
		k.limb(xf, Vector3(cos(a) * 0.012, 0.045, sin(a) * 0.012), Vector3(cos(a) * 0.036, 0.215 + g.randf() * 0.02, sin(a) * 0.036), 0.0030, 0.0036, Color("#c98d52").lerp(Color("#e8bd84"), g.randf()), 5)

static func _spoons(k: MeshKit, xf: Transform3D, g: RandomNumberGenerator) -> void:
	_sticks(k, xf, g)
	for i in 4:
		var a := i * 1.6
		var p := Vector3(cos(a) * 0.040, 0.200, sin(a) * 0.040)
		k.limb(xf, Vector3(cos(a) * 0.012, 0.05, sin(a) * 0.012), p, 0.0028, 0.0028, Color("#c9cdd0"), 5)
		k.sq(xf * Transform3D(Basis(Vector3.UP, -a), p + Vector3(0, 0.018, 0)), Vector3(0.006, 0.024, 0.016), 1.0, Color("#d5d9dc"), 10, 6)

static func _tissue(k: MeshKit, xf: Transform3D) -> void:
	k.sq(xf * Transform3D(Basis(), Vector3(0, 0.040, 0)), Vector3(0.062, 0.040, 0.042), 0.22, Color("#e8b43a"), 20, 7)
	k.sq(xf * Transform3D(Basis(), Vector3(0, 0.081, 0)), Vector3(0.040, 0.002, 0.012), 0.8, Color("#7a4a1c"), 14, 3)
	k.sq(xf * Transform3D(Basis(Vector3.UP, 0.3) * Basis(Vector3.RIGHT, 0.2), Vector3(0, 0.094, 0)), Vector3(0.028, 0.022, 0.005), 0.7, Color("#fbf8f0"), 12, 6)

static func _banh(k: MeshKit, xf: Transform3D) -> void:
	## Bánh chưng gói lá dong, buộc lạt.
	k.sq(xf * Transform3D(Basis(), Vector3(0, 0.034, 0)), Vector3(0.080, 0.034, 0.080), 0.22, Color("#3d6b2c"), 24, 8)
	for s: float in [-1.0, 1.0]:      # nếp lá gấp
		k.sq(xf * Transform3D(Basis(Vector3.UP, 0.04 * s), Vector3(0.026 * s, 0.0685, 0)), Vector3(0.045, 0.0022, 0.074), 0.35, Color("#4f7f38") if s > 0.0 else Color("#46752f"), 16, 3)
	for s: float in [-0.028, 0.028]:
		for ax in 2:
			var b := Basis(Vector3.UP, PI * 0.5 * ax)
			k.sq(xf * Transform3D(b, b * Vector3(s, 0.034, 0)), Vector3(0.0036, 0.0375, 0.0825), 0.16, Color("#e6d79a"), 16, 5)
	k.sq(xf * Transform3D(Basis(Vector3.UP, 0.6), Vector3(0.028, 0.076, 0.028)), Vector3(0.010, 0.006, 0.004), 0.9, Color("#eadca4"), 8, 4)

static func _tet(k: MeshKit, xf: Transform3D) -> void:
	## Bánh tét, nằm dọc trục X.
	k.tube(xf, [Vector3(-0.115, 0.046, 0), Vector3(0, 0.046, 0), Vector3(0.115, 0.046, 0)] as Array[Vector3], [0.044, 0.046, 0.044], Color("#3d6b2c"), 18, 4)
	for i in 8:
		var x := -0.105 + i * 0.030
		for j in 14:
			var a := TAU * j / 14.0
			var b := TAU * (j + 1) / 14.0
			k.limb(xf, Vector3(x, 0.046 + sin(a) * 0.047, cos(a) * 0.047), Vector3(x, 0.046 + sin(b) * 0.047, cos(b) * 0.047), 0.0022, 0.0022, Color("#e6d79a"), 4)

static func _jar(k: MeshKit, xf: Transform3D, g: RandomNumberGenerator) -> void:
	## Lọ thủy tinh đựng kẹo lạc.
	_l(k, xf, [[0.0, 0.066], [0.006, 0.070], [0.125, 0.070], [0.145, 0.060], [0.150, 0.056]], Color("#b98a4e"), 26)
	for i in 26:
		var a := g.randf() * TAU
		k.sq(xf * Transform3D(Basis.from_euler(Vector3(g.randf(), a, g.randf())), Vector3(cos(a) * 0.060, g.randf_range(0.015, 0.120), sin(a) * 0.060)), Vector3(0.017, 0.012, 0.015), 0.5, Color("#c98d45").lerp(Color("#e9c98a"), g.randf()), 8, 4)
	_l(k, xf, [[0.150, 0.062], [0.176, 0.062], [0.180, 0.056], [0.180, 0.001]], Color("#c93f38"), 24)

# ------------------------------------------------------------------ bàn ghế
static func stool(k: MeshKit, xf: Transform3D, c: Color, h: float = 0.32) -> void:
	## Ghế nhựa đẩu: mặt bo tròn có lỗ, bốn chân loe, viền gân.
	_l(k, xf, [[h - 0.055, 0.146], [h - 0.012, 0.140], [h - 0.002, 0.132], [h, 0.122], [h - 0.003, 0.022], [h - 0.012, 0.018]], c, 30)
	_l(k, xf, [[h - 0.055, 0.141], [h - 0.012, 0.135]], c.darkened(0.35), 30, true)
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		var d := Vector3(cos(a), 0, sin(a))
		var s := Vector3(-d.z, 0, d.x)
		var pr := [[h - 0.052, 0.138, 0.074], [h * 0.45, 0.158, 0.043], [0.004, 0.176, 0.034]]
		for j in 2:
			var p: Array = pr[j]
			var q: Array = pr[j + 1]
			var A: Vector3 = d * p[1] + Vector3.UP * p[0]
			var B: Vector3 = d * q[1] + Vector3.UP * q[0]
			var out := (d + Vector3.UP * 0.12).normalized()
			for sd: float in [1.0, -1.0]:
				var n := (xf.basis * out * sd).normalized()
				var n1 := (xf.basis * (out * sd + s * 0.7)).normalized()
				var n2 := (xf.basis * (out * sd - s * 0.7)).normalized()
				var off := out * (0.0 if sd > 0.0 else -0.006)
				var col := c if sd > 0.0 else c.darkened(0.25)
				var wa: float = p[2]
				var wb: float = q[2]
				var bow := out * 0.012
				k._smooth(xf * (A + bow + off), xf * (B + bow + off), xf * (B + s * wb + off), n, n, n1, col, 0.0)
				k._smooth(xf * (A + bow + off), xf * (B + s * wb + off), xf * (A + s * wa + off), n, n1, n1, col, 0.0)
				k._smooth(xf * (A + bow + off), xf * (B + bow + off), xf * (B - s * wb + off), n, n, n2, col, 0.0)
				k._smooth(xf * (A + bow + off), xf * (B - s * wb + off), xf * (A - s * wa + off), n, n2, n2, col, 0.0)
	_l(k, xf, [[h * 0.42, 0.158], [h * 0.42 + 0.012, 0.157]], c.darkened(0.08), 30)
	_l(k, xf, [[h * 0.42, 0.153], [h * 0.42 + 0.012, 0.152]], c.darkened(0.3), 30, true)

static func table(k: MeshKit, xf: Transform3D, s: Vector2, h: float, c: Color, metal: bool = true) -> void:
	k.sq(xf * Transform3D(Basis(), Vector3(0, h, 0)), Vector3(s.x * 0.5, 0.014, s.y * 0.5), 0.12, c, 36, 6)
	k.sq(xf * Transform3D(Basis(), Vector3(0, h - 0.018, 0)), Vector3(s.x * 0.5 - 0.02, 0.016, s.y * 0.5 - 0.02), 0.12, c.darkened(0.25), 28, 5)
	var lc := Color("#b4babd") if metal else c.darkened(0.2)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var a := Vector3(x * (s.x * 0.5 - 0.07), h - 0.02, z * (s.y * 0.5 - 0.06))
			var b := Vector3(x * (s.x * 0.5 - 0.045), 0.012, z * (s.y * 0.5 - 0.035))
			k.limb(xf, a, b, 0.0125 if metal else 0.022, 0.0125 if metal else 0.018, lc, 10)
			if metal: k.limb(xf, b, b + Vector3(0, 0.03, 0), 0.016, 0.015, Color("#2a2b2d"), 8)
		k.limb(xf, Vector3(x * (s.x * 0.5 - 0.055), h * 0.42, -(s.y * 0.5 - 0.05)), Vector3(x * (s.x * 0.5 - 0.055), h * 0.42, s.y * 0.5 - 0.05), 0.009 if metal else 0.014, 0.009 if metal else 0.014, lc, 8)
	k.limb(xf, Vector3(-(s.x * 0.5 - 0.055), h * 0.42, 0), Vector3(s.x * 0.5 - 0.055, h * 0.42, 0), 0.009 if metal else 0.014, 0.009 if metal else 0.014, lc, 8)
