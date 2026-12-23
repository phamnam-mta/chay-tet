class_name Face
extends RefCounted
## Khuôn mặt nặn liền một khối cho người nhìn gần: hốc mắt, sống mũi, gò má, môi, cằm. Gốc ở giữa sọ, mặt quay về +Z.

const PROF_F := [[-0.139, 0.004, 0.004, 0.045], [-0.134, 0.030, 0.034, 0.042], [-0.116, 0.054, 0.061, 0.036], [-0.085, 0.077, 0.087, 0.023], [-0.045, 0.095, 0.108, 0.010], [0.000, 0.106, 0.120, 0.0], [0.045, 0.1015, 0.1148, 0.0], [0.090, 0.0805, 0.0910, 0.0], [0.122, 0.0475, 0.0536, 0.0], [0.137, 0.004, 0.004, 0.0]]
const PROF_M := [[-0.147, 0.004, 0.004, 0.040], [-0.142, 0.040, 0.036, 0.038], [-0.122, 0.069, 0.065, 0.031], [-0.085, 0.091, 0.094, 0.018], [-0.040, 0.106, 0.116, 0.006], [0.005, 0.113, 0.125, 0.0], [0.050, 0.1060, 0.1172, 0.0], [0.095, 0.0834, 0.0921, 0.0], [0.128, 0.0460, 0.0508, 0.0], [0.142, 0.004, 0.004, 0.0]]

static func _prof(P: Array, y: float) -> Vector3:
	## Nửa rộng, nửa dày, lệch z ở độ cao y; nối trơn giữa các vòng.
	var i := 0
	while i < P.size() - 2 and y > P[i + 1][0]: i += 1
	var a: Array = P[maxi(i - 1, 0)]
	var b: Array = P[i]
	var c: Array = P[i + 1]
	var d: Array = P[mini(i + 2, P.size() - 1)]
	var t: float = clampf((y - b[0]) / (c[0] - b[0]), 0.0, 1.0)
	var r := Vector3.ZERO
	for k in 3:
		if i == 0 or i == P.size() - 2:      # chỏm đầu, chỏm cằm: tròn như cung tròn
			var u := sqrt(1.0 - (1.0 - t) * (1.0 - t)) if i == 0 else 1.0 - sqrt(1.0 - (1.0 - t) * (1.0 - t))
			if i == P.size() - 2: u = 1.0 - sqrt(maxf(0.0, 1.0 - t * t))
			r[k] = lerpf(b[k + 1], c[k + 1], u if k < 2 else t)
		else:
			var h: float = c[0] - b[0]
			var m0: float = (c[k + 1] - a[k + 1]) / (c[0] - a[0]) * h
			var m1: float = (d[k + 1] - b[k + 1]) / (d[0] - b[0]) * h
			var t2 := t * t
			var t3 := t2 * t
			r[k] = b[k + 1] * (2.0 * t3 - 3.0 * t2 + 1.0) + m0 * (t3 - 2.0 * t2 + t) + c[k + 1] * (3.0 * t2 - 2.0 * t3) + m1 * (t3 - t2)
	return r

static func _g(d: float, s: float) -> float:
	return exp(-d * d / (s * s))

## o: fe, old, v (0..3 kiểu mặt), smile
static func bump(x: float, y: float, fe: bool, old: bool, v: int, smile: bool) -> Vector4:
	## Độ nổi của nét mặt tại (x, y), và mặt nạ màu: y môi, z má ửng, w chỗ khuất.
	var ax := absf(x)
	var nose: float = [1.0, 1.18, 0.86, 1.08][v] * (0.85 if fe else 1.12)
	var d := 0.0
	d -= 0.0075 * _g(ax - 0.044, 0.027) * _g(y + 0.002, 0.019)
	d += (0.0008 if fe else 0.0022) * _g(ax - 0.036, 0.030) * _g(y - 0.030, 0.012)
	# mũi: sống, đầu mũi, hai cánh
	d += 0.0050 * nose * _g(x, 0.0095) * smoothstep(0.026, -0.012, y) * smoothstep(-0.046, -0.034, y)
	d += 0.0125 * nose * _g(x, 0.0115) * _g(y + 0.0345, 0.0105)
	d += 0.0042 * nose * _g(ax - 0.0115, 0.0066) * _g(y + 0.0375, 0.0072)
	d -= 0.0018 * _g(ax - 0.0065, 0.0040) * _g(y + 0.0470, 0.0035)
	# gò má
	var ck: float = [1.0, 0.7, 1.35, 0.9][v]
	d += 0.0052 * ck * _g(ax - 0.055, 0.024) * _g(y + 0.040, 0.019)
	# miệng
	var mw := (0.0225 if fe else 0.0255) + (0.0055 if smile else 0.0)
	var curl := 0.0100 if smile else 0.0050
	var ym := -0.0725 + curl * (x / mw) * (x / mw)
	var w := maxf(0.0, 1.0 - (x / mw) * (x / mw))
	var dy := y - ym
	var full: float = (0.92 if fe else 0.66) * [1.0, 0.9, 1.15, 1.0][v] * (0.8 if old else 1.0)
	d += 0.0026 * sqrt(w) * full * _g(dy - 0.0038, 0.0036) + 0.0040 * sqrt(w) * full * _g(dy + 0.0060, 0.0050)
	d -= 0.0034 * smoothstep(0.0, 0.25, w) * _g(dy, 0.0017)
	d -= 0.0010 * _g(ax - mw - 0.001, 0.005) * _g(y - (-0.0725 + curl), 0.006)
	d -= 0.0009 * _g(x, 0.0035) * _g(y + 0.0580, 0.006)
	d -= 0.0040 * _g(x, 0.026) * _g(y + 0.0920, 0.0075)
	d += (0.0045 if fe else 0.0060) * _g(x, 0.021) * _g(y + 0.1150, 0.0130)
	# nếp mũi má: tuổi nào cũng có, già thì sâu
	var t := clampf((y + 0.074) / 0.034, 0.0, 1.0)
	var lx := lerpf(0.0385, 0.0190, t)
	var nl := _g(ax - lx, 0.0042) * smoothstep(-0.088, -0.070, y) * smoothstep(-0.030, -0.042, y)
	d -= nl * (0.0020 if old else (0.0007 if smile else 0.0002))
	var shade := nl * (0.30 if old else (0.08 if smile else 0.02))
	if old:
		for yy: float in [0.055, 0.066, 0.077]:
			var l := _g(y - yy - 0.003 * sin(x * 60.0 + yy * 90.0), 0.0022) * smoothstep(0.075, 0.045, ax)
			d -= 0.0007 * l
			shade += l * 0.17
		var bag := _g(ax - 0.044, 0.018) * _g(y + 0.0205, 0.0035)
		d -= 0.0016 * bag
		shade += bag * 0.20
	var lip := smoothstep(0.0, 0.12, w) * smoothstep(0.0100, 0.0082, dy / full + 0.0012 * _g(x, 0.004)) * smoothstep(-0.0135, -0.0112, dy / full)
	shade += lip * _g(dy, 0.0015) * 0.70 + 0.45 * _g(ax - 0.0065, 0.0036) * _g(y + 0.0455, 0.0026) + 0.10 * _g(ax - 0.044, 0.026) * _g(y - 0.014, 0.012)
	var blush := _g(ax - 0.058, 0.021) * _g(y + 0.038, 0.017) + 0.55 * _g(x, 0.012) * _g(y + 0.034, 0.010)
	return Vector4(d, lip, blush, clampf(shade, 0.0, 1.0))

static func on(x: float, y: float, fe: bool, old: bool = false, v: int = 0, smile: bool = false) -> Vector3:
	## Điểm trên mặt ở phía trước, để gắn lông mày, kính, râu.
	var r := _prof(PROF_F if fe else PROF_M, y)
	var s := clampf(x / maxf(r.x, 0.001), -0.98, 0.98)
	return Vector3(x, y, r.z + r.y * sqrt(1.0 - s * s) + bump(x, y, fe, old, v, smile).x)

static var _cache := {}

static func _table(fe: bool, old: bool, v: int, smile: bool) -> Array:
	var key := "%s%s%d%s" % [fe, old, v, smile]
	if _cache.has(key): return _cache[key]
	var P: Array = PROF_F if fe else PROF_M
	var y0: float = P[0][0]
	var y1: float = P[-1][0]
	var ys: Array[float] = []
	for j in 7: ys.append(lerpf(y0, -0.104, pow(j / 7.0, 1.6)))
	for j in 17: ys.append(lerpf(-0.104, -0.052, j / 17.0))
	for j in 14: ys.append(lerpf(-0.052, 0.030, j / 14.0))
	for j in 13: ys.append(lerpf(0.030, y1, 1.0 - pow(1.0 - j / 12.0, 1.5)))
	var an: Array[float] = []
	for i in 11: an.append(i * 0.029)
	for i in 10: an.append(0.319 + (i + 1) * 0.075)
	for i in 9: an.append(1.069 + (i + 1) * (PI - 1.069) / 9.0)
	var full: Array[float] = []
	for i in range(an.size() - 1, 0, -1): full.append(-an[i])
	full.append_array(an)
	var wd: float = [1.0, 0.965, 1.05, 1.0][v]
	var at := func(a: float, y: float) -> Array:
		var r := _prof(P, y)
		var jaw := 1.0 + (wd - 1.0) * smoothstep(0.03, -0.05, y)
		var p := Vector3(r.x * jaw * sin(a), y, r.z + r.y * cos(a))
		var m := Vector4.ZERO
		if absf(a) < 1.35:
			m = bump(p.x, y, fe, old, v, smile) * smoothstep(1.35, 1.0, absf(a))
			p += Vector3(sin(a) * 0.35, 0, cos(a) * 0.65 + 0.35).normalized() * m.x
		return [p, m]
	var pos := []
	var nor := []
	var msk := []
	for y in ys:
		for a in full:
			var q: Array = at.call(a, y)
			var e := 0.0012
			var ya := clampf(y - e, y0 + 1e-5, y1)
			var yb := clampf(y + e, y0, y1 - 1e-5)
			var dy: Vector3 = at.call(a, yb)[0] - at.call(a, ya)[0]
			var da: Vector3 = at.call(a + 0.012, y)[0] - at.call(a - 0.012, y)[0]
			var n := da.cross(dy)
			n = n.normalized() if n.length_squared() > 1e-16 else Vector3(0, signf(y), 0)
			if y <= y0 + 0.0005: n = Vector3(0, -1, 0.2).normalized()
			if y >= y1 - 0.0005: n = Vector3.UP
			pos.append(q[0]); nor.append(n); msk.append(q[1])
	var V := PackedVector3Array()
	var N := PackedVector3Array()
	var K: Array[Vector4] = []
	var c := full.size()
	for j in ys.size() - 1:
		for i in c - 1:
			var a := j * c + i
			for t in [a, a + c, a + 1, a + 1, a + c, a + c + 1]:
				V.append(pos[t]); N.append(nor[t]); K.append(msk[t])
	_cache[key] = [V, N, K]
	return _cache[key]

static func skin(k: MeshKit, hd: Transform3D, o: Dictionary) -> void:
	## Da mặt liền một khối, môi và má lên màu chuyển dần.
	var fe: bool = o.get("female", false)
	var old: bool = o.get("older", false)
	var sk: Color = o.get("skin", Color("#e3b896"))
	var T := _table(fe, old, int(o.get("face", 0)) % 4, o.get("smile", false))
	k.v.append_array(hd * (T[0] as PackedVector3Array))
	k.n.append_array(Transform3D(hd.basis.orthonormalized(), Vector3.ZERO) * (T[1] as PackedVector3Array))
	var lip := Color("#d9666a").lerp(sk, 0.30) if fe and not old else sk.lerp(Color("#b8584e"), 0.42)
	var red := sk.lerp(Color("#e86f62"), 0.36 if fe else 0.20)
	var dk := sk.lerp(Color("#7a3a2c"), 0.55)
	var C := PackedColorArray()
	var U := PackedVector2Array()
	var K: Array = T[2]
	C.resize(K.size())
	U.resize(K.size())
	U.fill(Vector2(Figure.SKIN, 0.0))
	for i in K.size():
		var m: Vector4 = K[i]
		C[i] = sk if m == Vector4.ZERO else sk.lerp(red, clampf(m.z, 0.0, 1.0) * (0.4 if old else 1.0)).lerp(lip, m.y).lerp(dk, m.w)
	k.c.append_array(C)
	k.uv.append_array(U)

# ------------------------------------------------------------------ mắt
const EYE := Vector3(0.0290, 0.0232, 0.0170)

static func eye_xf(s: float, fe: bool, v: int = 0) -> Transform3D:
	var z := on(0.043, -0.002, fe, false, v).z
	return Transform3D(Basis(Vector3.UP, 0.34 * s), Vector3(0.0455 * s, -0.003, z - 0.0082))

static func _dome(x: float, y: float, g: float) -> Vector3:
	var u := 1.0 - (x / EYE.x) * (x / EYE.x) - (y / EYE.y) * (y / EYE.y)
	return Vector3(x, y, EYE.z * sqrt(maxf(u, 0.0)) + g)

static func eye(k: MeshKit, xf: Transform3D, iris: Color = Color("#5a3219")) -> void:
	## Nhãn cầu, tròng, con ngươi, đốm sáng.
	k.tag = 0.0
	k.sq(xf, EYE, 1.0, Color("#f3ece4"), 20, 12)
	var disc := func(cx: float, cy: float, r: float, g: float, cols: Array, glow: float) -> void:
		var N := 18
		for j in cols.size():
			var r0: float = cols[j][0] * r
			var r1: float = (cols[j + 1][0] if j + 1 < cols.size() else 1.0) * r
			for i in N:
				var q := []
				for w in [[r0, i], [r1, i], [r1, i + 1], [r0, i + 1]]:
					var a: float = TAU * w[1] / N
					var p := _dome(cx + cos(a) * w[0], cy + sin(a) * w[0], g)
					q.append(xf * p)
				var n := (xf.basis * Vector3(cx * 12.0, cy * 12.0, 1.0)).normalized()
				var lo := sin(TAU * (i + 0.5) / N)
				var c: Color = cols[j][1]
				if cols[j].size() > 2: c = c.lerp(cols[j][2], smoothstep(0.2, -0.9, lo))
				k._smooth(q[0], q[1], q[2], n, n, n, c, glow)
				k._smooth(q[0], q[2], q[3], n, n, n, c, glow)
	disc.call(0.0, 0.0004, 0.0172, 0.0005, [[0.0, Color("#0d0706")], [0.46, iris.darkened(0.25), iris.lightened(0.28)], [0.72, iris.darkened(0.45), iris], [0.90, Color("#1c0f0a")]], 0.0)
	disc.call(-0.0052, 0.0072, 0.0050, 0.0011, [[0.0, Color.WHITE]], 0.9)
	disc.call(0.0062, -0.0070, 0.0023, 0.0011, [[0.0, Color("#f6e6d8")]], 0.5)

static func lid(k: MeshKit, xf: Transform3D, s: float, sk: Color, fe: bool, open: float) -> void:
	## Mí mắt ôm nhãn cầu, viền mi đậm. open 1 = mở, 0 = nhắm.
	var N := 16
	var E := EYE * 1.075
	var rim := func(u: float) -> float:       # u -1..1 từ khóe trong ra khóe ngoài
		var c := pow(maxf(0.0, 1.0 - u * u), 0.55)
		return lerpf(-0.0095 * c, 0.0142 * c + 0.0012 * u, open) - 0.0008
	var pt := func(u: float, y: float, g: float) -> Vector3:
		var x := u * E.x * 0.965 * s
		var h := 1.0 - (x / E.x) * (x / E.x) - (y / E.y) * (y / E.y)
		return xf * Vector3(x, y, E.z * sqrt(maxf(h, 0.0)) + g)
	k.tag = Figure.SKIN
	var top := sk.darkened(0.06).lerp(Color("#c98a78"), 0.18)
	var M := 5
	for i in N:
		var ua := lerpf(-1.0, 1.0, float(i) / N)
		var ub := lerpf(-1.0, 1.0, float(i + 1) / N)
		var ta := E.y * sqrt(maxf(0.0, 1.0 - ua * ua * 0.931)) * 0.999
		var tb := E.y * sqrt(maxf(0.0, 1.0 - ub * ub * 0.931)) * 0.999
		for j in M:
			var q := []
			for w in [[ua, ta, j], [ub, tb, j], [ub, tb, j + 1], [ua, ta, j + 1]]:
				var y := lerpf(rim.call(w[0]), w[1], float(w[2]) / M)
				var p: Vector3 = pt.call(w[0], y, 0.0)
				var l := xf.affine_inverse() * p
				q.append([p, (xf.basis * Vector3(l.x / (E.x * E.x), l.y / (E.y * E.y), l.z / (E.z * E.z))).normalized()])
			var c := top if j < 3 else sk
			k._smooth(q[0][0], q[1][0], q[2][0], q[0][1], q[1][1], q[2][1], c, 0.0)
			k._smooth(q[0][0], q[2][0], q[3][0], q[0][1], q[2][1], q[3][1], c, 0.0)
	k.tag = 0.0
	var ink := Color("#1a0f0c")
	for i in N:
		var ua := lerpf(-1.0, 1.0, float(i) / N)
		var ub := lerpf(-1.0, 1.0, float(i + 1) / N)
		var th := func(u: float) -> float: return (0.0023 if fe else 0.0015) * (0.35 + 0.65 * smoothstep(-1.0, 0.1, u))
		k.limb(Transform3D(), pt.call(ua, rim.call(ua), 0.0006), pt.call(ub, rim.call(ub), 0.0006), th.call(ua), th.call(ub), ink, 5)
	if fe:      # đuôi mi vểnh
		var a: Vector3 = pt.call(0.93, rim.call(0.93), 0.0008)
		k.limb(Transform3D(), a, a + xf.basis * Vector3(0.0052 * s, 0.0030 if open > 0.5 else -0.0010, -0.0010), 0.0016, 0.0005, ink, 5)
	if open > 0.5:     # nếp mí
		for i in range(2, N - 1):
			var ua := lerpf(-1.0, 1.0, float(i) / N)
			var ub := lerpf(-1.0, 1.0, float(i + 1) / N)
			var up := 0.0036
			k.limb(Transform3D(), pt.call(ua, rim.call(ua) + up * (1.0 - ua * ua), 0.0002), pt.call(ub, rim.call(ub) + up * (1.0 - ub * ub), 0.0002), 0.0006, 0.0006, sk.lerp(Color("#7a4030"), 0.55), 4)

static func brow(k: MeshKit, hd: Transform3D, s: float, c: Color, fe: bool, old: bool, v: int) -> void:
	k.tag = Figure.HAIR
	var y0: float = (0.0345 if fe else 0.0315) + [0.0, 0.002, -0.001, 0.001][v]
	var th: float = (0.0021 if fe else 0.0036) * [1.0, 1.2, 0.9, 1.1][v]
	var prev := Vector3.ZERO
	var pr := 0.0
	for i in 8:
		var u := i / 7.0
		var x := lerpf(0.0185, 0.0670, u)
		var y := y0 + 0.0050 * sin(minf(u * 1.2, 1.0) * PI * 0.60) - 0.0085 * smoothstep(0.55, 1.0, u) + 0.0010
		var p := on(x * s, y, fe, old, v) + Vector3(0, 0, 0.0004)
		var r := th * (0.75 + 0.45 * sin(u * PI)) * (1.0 - 0.75 * smoothstep(0.55, 1.0, u))
		if i > 0: k.limb(hd, prev, p, pr, r, c, 6)
		prev = p
		pr = r

static func ear(k: MeshKit, hd: Transform3D, s: float, sk: Color, fe: bool) -> void:
	k.tag = Figure.SKIN
	var x := 0.1055 if fe else 0.112
	var b := hd * Transform3D(Basis(Vector3.UP, 0.42 * s), Vector3((x + 0.003) * s, -0.014, -0.006))
	k.sq(b, Vector3(0.0085, 0.028, 0.0180), 1.0, sk.lerp(Color("#c87058"), 0.22), 8, 7)
	var prev := Vector3.ZERO
	for i in 11:
		var a := lerpf(-1.35, 2.75, i / 10.0)
		var p := Vector3(0.0070 * s, sin(a) * 0.0265 - 0.0015, -cos(a) * 0.0165 + 0.001)
		if i > 0: k.limb(b, prev, p, 0.0040, 0.0040, sk.lerp(Color("#d8806a"), 0.14), 6)
		prev = p
	k.sq(b * Transform3D(Basis(), Vector3(0.0045 * s, -0.0270, 0.0045)), Vector3(0.0050, 0.0070, 0.0060), 1.0, sk.lerp(Color("#d8806a"), 0.14), 7, 5)

# ------------------------------------------------------------------ tóc từng lọn
static func lock(k: MeshKit, hd: Transform3D, R: Vector3, path: Array, w: float, th: float, col: Color, tip: float = 0.12) -> void:
	## Lọn tóc bẹt theo đường [góc, độ xuống từ đỉnh, nổi khỏi sọ]; giữa phồng, đuôi nhọn.
	var pts: Array[Vector3] = []
	for q in path: pts.append(Figure.skull(q[0], q[1], q[2], R))
	ribbon(k, hd, pts, w, th, col, tip, true)

static func ribbon(k: MeshKit, hd: Transform3D, pts: Array[Vector3], w: float, th: float, col: Color, tip: float, round_c: bool = false) -> void:
	var S := (pts.size() - 1) * 3
	var line: Array[Vector3] = []
	for i in S + 1:
		var f := float(i) / 3.0
		var a := mini(int(f), pts.size() - 2)
		var p0 := pts[maxi(a - 1, 0)]
		var p3 := pts[mini(a + 2, pts.size() - 1)]
		line.append(pts[a].cubic_interpolate(pts[a + 1], p0, p3, f - a))
	var rows := []
	for i in S + 1:
		var u := float(i) / S
		var d := (line[mini(i + 1, S)] - line[maxi(i - 1, 0)]).normalized()
		var out := line[i].normalized() if round_c else Vector3(line[i].x, 0.0, line[i].z).normalized()
		var side := d.cross(out).normalized()
		out = side.cross(d).normalized()
		var ww := w * (0.55 + 0.45 * smoothstep(0.0, 0.25, u)) * lerpf(1.0, tip, smoothstep(0.45, 1.0, u))
		var tt := th * lerpf(1.0, tip, smoothstep(0.55, 1.0, u))
		var r := []
		for q in [[-1.0, -0.35, -0.9, 0.35], [-0.55, 0.65, -0.45, 0.9], [0.0, 1.0, 0.0, 1.0], [0.55, 0.65, 0.45, 0.9], [1.0, -0.35, 0.9, 0.35]]:
			r.append([line[i] + side * ww * q[0] + out * tt * q[1], (side * q[2] + out * q[3]).normalized()])
		rows.append(r)
	var nb := hd.basis.orthonormalized()
	for i in S:
		var c := col.lightened(0.05 * sin(PI * float(i) / S))
		for j in 4:
			var a: Array = rows[i][j]
			var b: Array = rows[i][j + 1]
			var cc: Array = rows[i + 1][j + 1]
			var e: Array = rows[i + 1][j]
			k._smooth(hd * a[0], hd * b[0], hd * cc[0], nb * a[1], nb * b[1], nb * cc[1], c, 0.0)
			k._smooth(hd * a[0], hd * cc[0], hd * e[0], nb * a[1], nb * cc[1], nb * e[1], c, 0.0)
		if tip > 0.2:      # mặt trong, thấy được từ phía bên kia
			var a: Array = rows[i][4]
			var b: Array = rows[i][0]
			var cc: Array = rows[i + 1][0]
			var e: Array = rows[i + 1][4]
			var ni: Vector3 = -(nb * rows[i][2][1])
			k._smooth(hd * a[0], hd * b[0], hd * cc[0], ni, ni, ni, col.darkened(0.25), 0.0)
			k._smooth(hd * a[0], hd * cc[0], hd * e[0], ni, ni, ni, col.darkened(0.25), 0.0)
