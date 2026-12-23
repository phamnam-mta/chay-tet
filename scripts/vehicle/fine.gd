class_name FineModels
extends RefCounted
## Xe nhìn gần: xe tay ga của mình, xe dựng trong các cảnh, ô tô. Kiểu dáng tự vẽ, không theo mẫu xe thật nào.
## Trục: X phải, Y lên, Z về phía trước.

const PAINT := 1.4      # sơn bóng, kim loại mạ: phản chiếu trời (city.gdshader, room_dyn.gdshader)
const RUBBER := Color("#1b1b1d")
const PLASTIC := Color("#26272a")
const CHROME := Color("#c3c7cb")
const LOCAL_UP := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))      # vỏ dựng theo chiều cao

static func hull(k: MeshKit, xf: Transform3D, secs: Array, e: float, col: Color, seg: int = 26, sub: int = 4) -> void:
	## Vỏ trơn qua các mặt cắt [vị trí dọc trục Z, lệch Y, nửa rộng, nửa cao]; e nhỏ thì vuông vai hơn.
	seg = maxi(8, roundi(seg * k.detail))
	sub = maxi(1, roundi(sub * k.detail))
	var rows := []
	var S := (secs.size() - 1) * sub
	for i in S + 1:
		var f := float(i) / sub
		var a := mini(int(f), secs.size() - 2)
		var p := []
		for c in 4: p.append(cubic_interpolate(secs[a][c], secs[a + 1][c], secs[maxi(a - 1, 0)][c], secs[mini(a + 2, secs.size() - 1)][c], f - a))
		var r := PackedVector3Array()
		for j in seg:
			var an := TAU * j / seg
			r.append(Vector3(maxf(p[2], 0.0) * MeshKit._pw(cos(an), e), p[1] + maxf(p[3], 0.0) * MeshKit._pw(sin(an), e), p[0]))
		rows.append(r)
	var nr := []
	for i in S + 1:
		var q := PackedVector3Array()
		for j in seg:
			var du: Vector3 = rows[i][(j + 1) % seg] - rows[i][(j + seg - 1) % seg]
			var dv: Vector3 = rows[mini(i + 1, S)][j] - rows[maxi(i - 1, 0)][j]
			var o: Vector3 = du.cross(dv)
			q.append((xf.basis * (o.normalized() if o.length() > 1e-9 else Vector3(0, 0, -1.0 if i == 0 else 1.0))).normalized())
		nr.append(q)
	var flip: bool = secs[-1][0] < secs[0][0]
	for i in S:
		for j in seg:
			var j2 := (j + 1) % seg
			var A: Vector3 = xf * rows[i][j]
			var B: Vector3 = xf * rows[i][j2]
			var C: Vector3 = xf * rows[i + 1][j2]
			var D: Vector3 = xf * rows[i + 1][j]
			var s := -1.0 if flip else 1.0
			k._smooth(A, B, C, nr[i][j] * s, nr[i][j2] * s, nr[i + 1][j2] * s, col, 0.0)
			k._smooth(A, C, D, nr[i][j] * s, nr[i + 1][j2] * s, nr[i + 1][j] * s, col, 0.0)
	for w in [[0, -1.0], [S, 1.0]]:      # bịt hai đầu
		var n := (xf.basis * Vector3(0, 0, w[1] * (-1.0 if flip else 1.0))).normalized()
		var m := Vector3.ZERO
		for p in rows[w[0]]: m += p / seg
		for j in seg: k._smooth(xf * m, xf * rows[w[0]][j], xf * rows[w[0]][(j + 1) % seg], n, n, n, col, 0.0)

static func lathe(k: MeshKit, xf: Transform3D, pr: Array, col: Color, seg: int = 28) -> void:
	var a := []
	for p in pr: a.append([p[0], p[1], p[1], 0.0])
	k.khuon = true
	k.loft(xf, a, col, seg, 0.0, 1.0)
	k.khuon = false

static func wheel(k: MeshKit, o: Vector3, r: float, w: float, spokes: int, rim: Color, disc: float, face: float = 0.0) -> void:
	## Lốp có vai, vành đúc, nan, moay-ơ; disc: phía gắn đĩa phanh (0: không).
	var xf := Transform3D(Basis(Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, -1, 0)), o)
	var h := w * 0.5
	var ri := r * 0.70
	k.tag = 0.0
	lathe(k, xf, [[-h * 0.72, ri], [-h * 0.98, r * 0.80], [-h * 0.92, r * 0.92], [-h * 0.55, r * 0.985], [0.0, r], [h * 0.55, r * 0.985], [h * 0.92, r * 0.92], [h * 0.98, r * 0.80], [h * 0.72, ri]], RUBBER, 34)
	k.tag = PAINT
	lathe(k, xf, [[h * 0.74, ri * 1.02], [h * 0.70, ri * 0.93], [h * 0.35, ri * 0.90], [-h * 0.35, ri * 0.90], [-h * 0.70, ri * 0.93], [-h * 0.74, ri * 1.02]], rim, 34)
	lathe(k, xf, [[-h * 0.95, 0.001], [-h * 0.95, r * 0.13], [-h * 0.6, r * 0.18], [h * 0.6, r * 0.18], [h * 0.95, r * 0.13], [h * 0.95, 0.001]], rim.darkened(0.15), 16)
	for i in spokes:
		var a := TAU * i / spokes
		for d: float in [-0.13, 0.13]:
			k.limb(Transform3D(Basis(), o + Vector3(face, 0, 0)), Vector3(0, cos(a) * r * 0.15, sin(a) * r * 0.15), Vector3(0, cos(a + d) * ri * 0.93, sin(a + d) * ri * 0.93), r * 0.036, r * 0.030, rim, 6)
	if disc != 0.0:
		var x := (h * 1.05) * disc
		lathe(k, xf, [[x - 0.003, 0.001], [x - 0.003, r * 0.42], [x + 0.003, r * 0.42], [x + 0.003, 0.001]], Color("#9da2a7"), 24)
		k.tag = 0.0
		k.sq(Transform3D(Basis(), o + Vector3(x, r * 0.36, -r * 0.22)), Vector3(0.018, r * 0.13, r * 0.10), 0.5, Color("#3a3c40"), 9, 5)
	k.tag = 0.0

static func fender(k: MeshKit, o: Vector3, r: float, w: float, a0: float, a1: float, col: Color, tag: float) -> void:
	## Chắn bùn ôm bánh, góc tính từ thẳng đứng, dương là về trước.
	k.tag = tag
	var nu := 8
	var nv := 14
	var P := func(i: int, j: int, out: float) -> Vector3:
		var u := -1.0 + 2.0 * i / nu
		var a := lerpf(a0, a1, float(j) / nv)
		var rr := r + 0.030 * sqrt(maxf(0.0, 1.0 - u * u * 0.92)) + out
		return o + Vector3(u * w * (1.0 - 0.25 * pow(absf(float(j) / nv * 2.0 - 1.0), 4.0)), cos(a) * rr, sin(a) * rr)
	for sd: float in [1.0, -1.0]:
		var out := 0.0 if sd > 0.0 else -0.005
		for i in nu:
			for j in nv:
				var q := []
				for g in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
					var p: Vector3 = P.call(g[0], g[1], out)
					var u: float = -1.0 + 2.0 * g[0] / nu
					var d := (p - o) * Vector3(0, 1, 1)
					q.append([p, (d.normalized() + Vector3(u * 1.1, 0, 0)).normalized() * sd])
				k._smooth(q[0][0], q[1][0], q[2][0], q[0][1], q[1][1], q[2][1], col if sd > 0.0 else col.darkened(0.6), 0.0)
				k._smooth(q[0][0], q[2][0], q[3][0], q[0][1], q[2][1], q[3][1], col if sd > 0.0 else col.darkened(0.6), 0.0)
	k.tag = 0.0

static func plate(k: MeshKit, xf: Transform3D, w: float, h: float, seed_: int, two: bool) -> void:
	## Biển số trắng, chữ là các vạch nhỏ, không phải số thật.
	k.sq(xf, Vector3(w, h, 0.004), 0.25, Color("#f4f4ee"), 14, 5)
	var g := RandomNumberGenerator.new()
	g.seed = seed_
	for r in (2 if two else 1):
		var n := 4 if two and r == 0 else 5
		var cy := (h * 0.42 if r == 0 else -h * 0.36) if two else 0.0
		var ch := h * (0.26 if two else 0.52)
		for i in n:
			var c := xf * Transform3D(Basis(), Vector3((i - (n - 1) * 0.5) * w * 0.34 * (1.0 if two else 1.05), cy, 0.0052))
			var cw := w * 0.105
			var on: int = [0x77, 0x12, 0x5d, 0x5b, 0x3a, 0x6b, 0x6f, 0x52, 0x7f, 0x7b][g.randi() % 10]
			for b in [[0x40, 0, 1, 1], [0x20, -1, 0.5, 0], [0x10, 1, 0.5, 0], [0x08, 0, 0, 1], [0x04, -1, -0.5, 0], [0x02, 1, -0.5, 0], [0x01, 0, -1, 1]]:
				if on & b[0] == 0: continue
				k.box(c * Transform3D(Basis(), Vector3(b[1] * cw * 0.8, b[2] * ch * 0.85, 0)), Vector3(cw * 1.9 if b[3] else cw * 0.42, ch * 0.24 if b[3] else ch * 1.0, 0.0012), Color("#1c1c20"))

static var _xe := {}
static var bo_banh := false      # tools/rust/xuat.gd: thân xe không bánh, để bản Rust tự quay bánh

static func scooter(k: MeshKit, body: Color) -> void:
	## Thân xe dựng một lần rồi giữ lại: khách lên xuống chỉ phải dựng lại người.
	var key := "%.2f|%s" % [k.detail, body.to_html()]
	if not _xe.has(key):
		var b := MeshKit.new()
		b.detail = k.detail
		_scooter(b, body)
		_xe[key] = b.to_mesh()
	k.add_arrays(_xe[key])

static func _scooter(k: MeshKit, body: Color) -> void:
	var keep := k.detail
	k.detail = 0.8 if keep > 1.0 else keep      # xe của mình cách máy quay mấy mét: đỡ một phần ba số mặt
	var t := Transform3D()
	var F := Vector3(0, 0.29, 0.68)
	var R := Vector3(0, 0.29, -0.62)
	var alloy := Color("#8f959b") if body.v > 0.3 else Color("#b9a26a")
	if not bo_banh:
		wheel(k, F, 0.29, 0.095, 5, alloy, 1.0)
		wheel(k, R, 0.29, 0.115, 5, alloy, 0.0)
	fender(k, F, 0.305, 0.072, -0.95, 0.95, body, PAINT)
	fender(k, R, 0.315, 0.070, -1.35, 0.35, PLASTIC, 0.0)
	# phuộc trước, giảm xóc sau có lò xo
	k.tag = PAINT
	for s: float in [-1.0, 1.0]:
		k.limb(t, Vector3(0.074 * s, 0.29, 0.68), Vector3(0.074 * s, 0.50, 0.615), 0.024, 0.022, Color("#5b5f64"), 10)
		k.limb(t, Vector3(0.074 * s, 0.50, 0.615), Vector3(0.066 * s, 0.80, 0.52), 0.016, 0.016, CHROME, 10)
		k.limb(t, Vector3(0.108 * s, 0.31, -0.66), Vector3(0.118 * s, 0.62, -0.58), 0.011, 0.011, CHROME, 8)
		for i in 8:
			var c := Vector3(0.110 * s, 0.36, -0.648).lerp(Vector3(0.117 * s, 0.57, -0.592), i / 7.0)
			lathe(k, Transform3D(Basis(Vector3.RIGHT, 0.25), c), [[-0.008, 0.012], [-0.004, 0.025], [0.004, 0.025], [0.008, 0.012]], Color("#c23a2c") if body.h > 0.1 or body.s < 0.3 else Color("#d8dadc"), 12)
	# thân dưới, lốc máy, sàn để chân có gân cao su
	k.tag = 0.0
	hull(k, t, [[-0.72, 0.36, 0.055, 0.05], [-0.50, 0.36, 0.105, 0.085], [-0.22, 0.37, 0.120, 0.095], [0.05, 0.36, 0.115, 0.06], [0.34, 0.37, 0.10, 0.045]], 0.7, Color("#3c3e42"), 20)
	for i in 5: k.sq(Transform3D(Basis(), Vector3(-0.122, 0.33 + i * 0.022, -0.32)), Vector3(0.012, 0.005, 0.085), 0.5, Color("#6b6f74"), 8, 3)
	k.sq(Transform3D(Basis(), Vector3(-0.135, 0.33, -0.55)), Vector3(0.030, 0.075, 0.17), 0.6, Color("#5a5e63"), 16, 7)
	k.tag = PAINT
	hull(k, t, [[-0.02, 0.45, 0.16, 0.035], [0.10, 0.435, 0.175, 0.035], [0.26, 0.435, 0.175, 0.035], [0.40, 0.46, 0.165, 0.045]], 0.55, body.darkened(0.28), 24)
	k.tag = 0.0
	k.sq(Transform3D(Basis(), Vector3(0, 0.472, 0.17)), Vector3(0.150, 0.006, 0.145), 0.3, PLASTIC, 18, 4)
	for i in 7: k.sq(Transform3D(Basis(), Vector3(0, 0.479, 0.06 + i * 0.037)), Vector3(0.130, 0.004, 0.006), 0.6, Color("#3a3b3f"), 8, 3)
	# yếm trước: vỏ cong, mảng tối giữa, viền sáng
	k.tag = PAINT
	var up := Transform3D(LOCAL_UP, Vector3.ZERO)
	hull(k, up, [[0.42, -0.425, 0.10, 0.030], [0.50, -0.455, 0.165, 0.050], [0.66, -0.500, 0.205, 0.062], [0.82, -0.520, 0.200, 0.066], [0.95, -0.540, 0.150, 0.070], [1.02, -0.550, 0.10, 0.060]], 0.72, body, 30)
	hull(k, up, [[0.56, -0.543, 0.030, 0.014], [0.68, -0.558, 0.070, 0.016], [0.82, -0.580, 0.082, 0.018], [0.92, -0.596, 0.050, 0.016]], 0.8, body.darkened(0.55), 18)
	k.sq(Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0, 0.755, 0.590)), Vector3(0.022, 0.022, 0.006), 1.0, CHROME, 14, 5)
	k.tag = 0.0
	hull(k, up, [[0.52, -0.402, 0.12, 0.012], [0.70, -0.432, 0.165, 0.014], [0.90, -0.462, 0.135, 0.014]], 0.6, PLASTIC, 18)      # lòng yếm, hốc để đồ
	k.sq(Transform3D(Basis(), Vector3(0, 0.80, 0.428)), Vector3(0.020, 0.012, 0.018), 0.7, CHROME, 8, 4)      # móc treo
	for s: float in [-1.0, 1.0]:      # xi nhan trước
		k.sq(Transform3D(Basis(Vector3.UP, 0.55 * s) * Basis(Vector3.BACK, -0.35 * s), Vector3(0.150 * s, 0.86, 0.565)), Vector3(0.036, 0.016, 0.014), 0.8, Color("#ff9a2a"), 12, 5, 0.35)
	# thân sau: hai mảng vỏ, đường gân, khe tối dưới yên
	k.tag = PAINT
	hull(k, t, [[-0.98, 0.775, 0.045, 0.030], [-0.86, 0.745, 0.095, 0.070], [-0.66, 0.690, 0.150, 0.120], [-0.40, 0.630, 0.172, 0.155], [-0.16, 0.590, 0.150, 0.160], [-0.02, 0.560, 0.105, 0.130], [0.05, 0.530, 0.060, 0.080]], 0.74, body, 32)
	for s: float in [-1.0, 1.0]:
		k.tube(t, [Vector3(0.150 * s, 0.560, -0.10), Vector3(0.176 * s, 0.640, -0.36), Vector3(0.150 * s, 0.745, -0.68), Vector3(0.085 * s, 0.800, -0.90)] as Array[Vector3], [0.004, 0.0065, 0.0065, 0.004], CHROME, 7, 6)
		hull(k, Transform3D(Basis(Vector3.UP, 0.05 * s), Vector3(0.142 * s, 0, 0)), [[-0.62, 0.590, 0.012, 0.018], [-0.45, 0.545, 0.036, 0.045], [-0.25, 0.520, 0.036, 0.050], [-0.12, 0.500, 0.014, 0.024]], 0.8, body.darkened(0.45), 14)
	# yên hai tầng, đường chỉ viền
	k.tag = 0.0
	var ys := Color("#2a2524")
	hull(k, t, [[-0.90, 0.875, 0.060, 0.020], [-0.82, 0.872, 0.115, 0.045], [-0.62, 0.868, 0.140, 0.058], [-0.47, 0.850, 0.146, 0.056], [-0.30, 0.822, 0.148, 0.054], [-0.10, 0.818, 0.120, 0.052], [0.04, 0.808, 0.070, 0.040], [0.08, 0.80, 0.040, 0.022]], 0.72, ys, 28)
	for s: float in [-1.0, 1.0]: k.tube(t, [Vector3(0.030 * s, 0.822, 0.070), Vector3(0.108 * s, 0.846, -0.08), Vector3(0.137 * s, 0.852, -0.30), Vector3(0.134 * s, 0.884, -0.52), Vector3(0.122 * s, 0.900, -0.70), Vector3(0.060 * s, 0.892, -0.885)] as Array[Vector3], [0.0035, 0.0035, 0.0035, 0.0035, 0.0035, 0.0035], Color("#8a7768"), 5, 4)
	# tay dắt sau, cụm đèn hậu, xi nhan, biển số
	k.tag = PAINT
	k.tube(t, [Vector3(-0.120, 0.835, -0.70), Vector3(-0.142, 0.880, -0.90), Vector3(-0.075, 0.905, -1.00), Vector3(0.075, 0.905, -1.00), Vector3(0.142, 0.880, -0.90), Vector3(0.120, 0.835, -0.70)] as Array[Vector3], [0.011, 0.012, 0.012, 0.012, 0.012, 0.011], Color("#7d8287"), 9, 5)
	k.tag = 0.0
	k.sq(Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3(0, 0.762, -0.955)), Vector3(0.108, 0.040, 0.030), 0.7, Color("#4a1013"), 20, 6)
	k.sq(Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3(0, 0.768, -0.968)), Vector3(0.092, 0.018, 0.024), 0.8, Color("#ff2c2c"), 18, 5, 1.0)
	for s: float in [-1.0, 1.0]: k.sq(Transform3D(Basis(Vector3.UP, 0.5 * s), Vector3(0.128 * s, 0.742, -0.915)), Vector3(0.026, 0.018, 0.028), 0.8, Color("#ff9a2a"), 12, 5, 0.35)
	k.limb(t, Vector3(0, 0.70, -0.90), Vector3(0, 0.50, -1.005), 0.030, 0.018, PLASTIC, 8)
	var bx := Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -0.22), Vector3(0, 0.575, -1.005))
	k.sq(bx * Transform3D(Basis(), Vector3(0, 0, -0.008)), Vector3(0.098, 0.076, 0.005), 0.3, PLASTIC, 14, 4)
	plate(k, bx, 0.092, 0.070, hash(body.to_html()), true)
	k.sq(Transform3D(Basis(), Vector3(0, 0.475, -1.02)), Vector3(0.022, 0.016, 0.008), 0.8, Color("#c22a22"), 10, 4)
	# ống xả: cổ, bầu, tấm che nhiệt, đuôi
	k.tag = PAINT
	k.tube(t, [Vector3(0.06, 0.33, 0.02), Vector3(0.145, 0.285, -0.12), Vector3(0.165, 0.30, -0.32)] as Array[Vector3], [0.018, 0.018, 0.022], Color("#8d8a86"), 10, 4)
	var ex := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5 + 0.20), Vector3(0.170, 0.300, -0.30))
	lathe(k, ex, [[0.0, 0.022], [0.05, 0.046], [0.14, 0.056], [0.42, 0.056], [0.50, 0.047], [0.52, 0.030], [0.55, 0.030], [0.55, 0.022], [0.50, 0.020], [0.50, 0.001]], Color("#3b3d41"), 22)
	hull(k, ex * Transform3D(LOCAL_UP, Vector3(0.046, 0, 0)), [[0.13, 0.0, 0.014, 0.024], [0.20, 0.0, 0.017, 0.036], [0.36, 0.0, 0.017, 0.036], [0.43, 0.0, 0.014, 0.024]], 0.8, CHROME, 14)
	# đầu xe: mặt nạ, đèn pha, đồng hồ, tay lái, tay phanh, gương
	hull(k, t, [[0.40, 1.055, 0.085, 0.040], [0.47, 1.060, 0.140, 0.075], [0.56, 1.055, 0.160, 0.092], [0.64, 1.045, 0.135, 0.078], [0.685, 1.040, 0.085, 0.052]], 0.76, body, 28)
	k.tag = 0.0
	k.sq(Transform3D(Basis(Vector3.RIGHT, 0.15), Vector3(0, 1.040, 0.668)), Vector3(0.098, 0.050, 0.034), 0.72, Color("#2a2c30"), 20, 7)
	k.sq(Transform3D(Basis(Vector3.RIGHT, 0.15), Vector3(0, 1.034, 0.683)), Vector3(0.070, 0.032, 0.026), 0.85, Color("#fff4d2"), 18, 7, 1.0)
	for s: float in [-1.0, 1.0]: k.sq(Transform3D(Basis(Vector3.BACK, 0.35 * s), Vector3(0.082 * s, 1.066, 0.676)), Vector3(0.030, 0.006, 0.018), 0.8, Color("#eaf2ff"), 10, 4, 0.8)
	k.sq(Transform3D(Basis(Vector3.RIGHT, 0.55), Vector3(0, 1.128, 0.470)), Vector3(0.088, 0.010, 0.048), 0.6, Color("#15171a"), 18, 5)
	k.sq(Transform3D(Basis(Vector3.RIGHT, 0.55), Vector3(0, 1.137, 0.466)), Vector3(0.058, 0.004, 0.030), 0.5, Color("#7fd0e6"), 12, 4, 0.5)
	for s: float in [-1.0, 1.0]:
		k.tag = PAINT
		k.limb(t, Vector3(0.10 * s, 1.095, 0.52), Vector3(0.23 * s, 1.118, 0.495), 0.013, 0.013, Color("#6d7176"), 9)
		k.limb(t, Vector3(0.368 * s, 1.121, 0.474), Vector3(0.378 * s, 1.121, 0.472), 0.017, 0.017, CHROME, 10)
		k.tube(t, [Vector3(0.205 * s, 1.118, 0.535), Vector3(0.265 * s, 1.120, 0.548), Vector3(0.350 * s, 1.112, 0.528)] as Array[Vector3], [0.007, 0.006, 0.0075], CHROME, 7, 4)
		k.tag = 0.0
		k.limb(t, Vector3(0.235 * s, 1.118, 0.494), Vector3(0.355 * s, 1.121, 0.476), 0.0205, 0.0205, RUBBER, 12)
		k.sq(Transform3D(Basis(), Vector3(0.205 * s, 1.118, 0.502)), Vector3(0.030, 0.026, 0.026), 0.6, PLASTIC, 12, 6)
		k.tube(t, [Vector3(0.215 * s, 1.135, 0.515), Vector3(0.240 * s, 1.235, 0.545), Vector3(0.290 * s, 1.335, 0.540)] as Array[Vector3], [0.008, 0.0065, 0.007], RUBBER, 8, 5)
		var gx := Transform3D(Basis(Vector3.UP, -0.12 * s) * Basis(Vector3.BACK, 0.18 * s), Vector3(0.312 * s, 1.375, 0.542))
		k.sq(gx, Vector3(0.074, 0.048, 0.017), 0.75, RUBBER, 20, 7)
		k.tag = PAINT
		k.sq(gx * Transform3D(Basis(), Vector3(0, 0, -0.0145)), Vector3(0.064, 0.039, 0.005), 0.75, Color("#aebfcc"), 18, 4)
		k.tag = 0.0
		k.sq(Transform3D(Basis(), Vector3(0.175 * s, 0.375, -0.33)), Vector3(0.045, 0.012, 0.022), 0.6, RUBBER, 10, 4)      # gác chân sau
	k.limb(t, Vector3(-0.10, 0.30, -0.18), Vector3(-0.17, 0.27, -0.42), 0.010, 0.012, Color("#55595e"), 7)
	k.detail = keep

static func car(k: MeshKit, body: Color) -> void:
	## Xe con bốn chỗ: thân có gờ vai, khoang kính, hốc bánh, đèn, lưới tản nhiệt, tay nắm cửa.
	var t := Transform3D()
	var gan := k.detail >= 0.9      # trên đường thì bỏ chi tiết vụn, bánh xe đơn giản
	var ds := 3 if gan else 1
	k.tag = PAINT
	hull(k, t, [[-2.14, 0.66, 0.66, 0.24], [-2.04, 0.68, 0.80, 0.32], [-1.70, 0.68, 0.865, 0.36], [-1.0, 0.67, 0.885, 0.365], [0.0, 0.655, 0.89, 0.355], [1.0, 0.640, 0.88, 0.34], [1.70, 0.615, 0.85, 0.31], [2.02, 0.585, 0.78, 0.26], [2.13, 0.56, 0.66, 0.19]], 0.42, body, 34, ds)
	k.tag = PAINT
	hull(k, t, [[-1.60, 0.98, 0.60, 0.03], [-1.25, 1.12, 0.690, 0.20], [-0.80, 1.20, 0.715, 0.265], [-0.10, 1.215, 0.720, 0.265], [0.35, 1.16, 0.712, 0.215], [0.98, 0.97, 0.66, 0.03]], 0.50, Color("#26313b"), 28, ds)
	k.tag = PAINT
	hull(k, t, [[-1.12, 1.375, 0.50, 0.015], [-0.80, 1.455, 0.585, 0.030], [-0.30, 1.480, 0.600, 0.032], [0.12, 1.445, 0.575, 0.026], [0.30, 1.405, 0.50, 0.012]], 0.45, body, 22, ds)
	for s: float in [-1.0, 1.0]:
		k.tube(t, [Vector3(0.690 * s, 0.965, 0.97), Vector3(0.655 * s, 1.21, 0.52), Vector3(0.575 * s, 1.445, 0.14)] as Array[Vector3], [0.030, 0.028, 0.026], body, 7, 4)
		k.tube(t, [Vector3(0.575 * s, 1.45, -0.85), Vector3(0.650 * s, 1.24, -1.20), Vector3(0.665 * s, 0.98, -1.60)] as Array[Vector3], [0.030, 0.045, 0.040], body, 7, 4)
		k.limb(t, Vector3(0.745 * s, 0.98, -0.32), Vector3(0.605 * s, 1.45, -0.36), 0.026, 0.024, Color("#1c1e21"), 7)
		k.tag = 0.0
		for z: float in [0.72, -0.30, -1.16]:      # khe cửa
			k.box(Transform3D(Basis(), Vector3(0.886 * s, 0.66, z)), Vector3(0.012, 0.50, 0.009), body.darkened(0.7))
		k.box(Transform3D(Basis(), Vector3(0.868 * s, 0.385, -0.02)), Vector3(0.05, 0.075, 1.95), Color("#25272a"))
		k.tag = PAINT
		for z: float in ([-0.14, -1.0] if gan else []): k.sq(Transform3D(Basis(), Vector3(0.893 * s, 0.80, z)), Vector3(0.014, 0.014, 0.075), 0.6, CHROME, 10, 4)
		k.box(Transform3D(Basis(), Vector3(0.752 * s, 0.988, -0.28)), Vector3(0.022, 0.014, 2.2), CHROME)
		k.sq(Transform3D(Basis(Vector3.UP, -0.2 * s), Vector3(0.93 * s, 1.03, 0.66)), Vector3(0.11, 0.075, 0.055), 0.65, body, 14, 6)
		k.tag = 0.0
		k.limb(t, Vector3(0.76 * s, 0.97, 0.66), Vector3(0.88 * s, 1.0, 0.66), 0.018, 0.018, Color("#1c1e21"), 6)
		for z: float in [1.32, -1.32]:
			var cx := Transform3D(Basis(Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, -1, 0)), Vector3(0.80 * s, 0.35, z))      # hốc bánh
			if not gan:
				k.tag = 0.0
				lathe(k, cx, [[-0.105, 0.24], [-0.105, 0.325], [0.105, 0.325], [0.105, 0.24]], RUBBER, 20)
				k.tag = PAINT
				lathe(k, cx, [[0.085 * s, 0.24], [0.085 * s + 0.001, 0.07]] if s > 0.0 else [[-0.086, 0.07], [-0.085, 0.24]], Color("#8d9297"), 20)
				k.tag = 0.0
				continue
			lathe(k, cx, [[-0.092, 0.001], [-0.092, 0.415], [0.092, 0.415], [0.092, 0.001]], Color("#101113"), 26)
			wheel(k, Vector3(0.815 * s, 0.335, z), 0.335, 0.21, 5, Color("#a9aeb3"), 0.0, 0.088 * s)
		k.sq(Transform3D(Basis(Vector3.UP, 0.42 * s), Vector3(0.62 * s, 0.70, 2.03)), Vector3(0.205, 0.075, 0.07), 0.6, Color("#1d2126"), 16, 6)
		k.sq(Transform3D(Basis(Vector3.UP, 0.42 * s), Vector3(0.62 * s, 0.705, 2.055)), Vector3(0.165, 0.045, 0.062), 0.7, Color("#fff6d8"), 14, 5, 1.0)
		k.sq(Transform3D(Basis(Vector3.UP, -0.35 * s), Vector3(0.63 * s, 0.80, -2.055)), Vector3(0.195, 0.070, 0.06), 0.6, Color("#5a1216"), 16, 6)
		k.sq(Transform3D(Basis(Vector3.UP, -0.35 * s), Vector3(0.64 * s, 0.81, -2.075)), Vector3(0.160, 0.034, 0.052), 0.7, Color("#ff2a2a"), 12, 5, 1.0)
	k.sq(Transform3D(Basis(), Vector3(0, 0.62, 2.10)), Vector3(0.40, 0.085, 0.05), 0.4, Color("#17191c"), 18, 6)
	k.sq(Transform3D(Basis(), Vector3(0, 0.43, 2.09)), Vector3(0.62, 0.065, 0.05), 0.4, Color("#17191c"), 18, 5)
	k.sq(Transform3D(Basis(), Vector3(0, 0.44, -2.10)), Vector3(0.62, 0.075, 0.05), 0.4, Color("#1f2225"), 18, 5)
	k.tag = PAINT
	for i in (3 if gan else 1): k.box(Transform3D(Basis(), Vector3(0, 0.575 + i * 0.045, 2.152)), Vector3(0.70 - i * 0.03, 0.012, 0.012), CHROME)
	k.tag = 0.0
	if not gan: return
	plate(k, Transform3D(Basis(), Vector3(0, 0.47, 2.150)), 0.235, 0.055, 11, false)
	plate(k, Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.70, -2.150)), 0.235, 0.055, 12, false)
