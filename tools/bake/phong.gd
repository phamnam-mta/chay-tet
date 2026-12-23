extends SceneTree
## Dựng phòng 204 thành một lưới có sẵn bản đồ sáng.
## godot --headless -s tools/bake/phong.gd -- <thư mục nháp> xuat     : lưới + canh.bin + đèn từng buổi
## (chạy bake cho từng buổi)
## godot --headless -s tools/bake/phong.gd -- <thư mục nháp> goi      : gói ánh sáng thành ảnh trong assets/room

const Room := preload("res://scripts/world/room_data.gd")
const MATS := {      # tên: [lặp mỗi mét, màu trung bình của ảnh]
	"son": [0.0, Color(1, 1, 1)], "go": [1.1, Color("#c48d58")], "gach": [2.5, Color("#c49a78")], "vai": [5.0, Color("#d8d8d8")],
	"chieu": [1.25, Color("#b39655")], "hoa": [1.7, Color("#cfc0b6")], "voi": [0.55, Color("#eae9e3")], "men": [1.9, Color("#e4e4de")], "tranh": [0.0, Color("#b89a78")],
	"via": [0.62, Color("#a99c90")], "do": [1.0, Color("#a0583c")], "rom": [0.8, Color("#a07c46")], "nen": [0.45, Color("#d6d2c8")], "bien": [0.0, Color("#c08a60")]}
const W := 2.5
const D := 1.8
const F := 3.1

var bo := {"ten": "phong", "luoi": "luoi_", "TIMES": Room.TIMES, "GN": Room.GN, "G0": Room.G0, "G1": Room.G1, "hat": 0.0115}      # bộ đang dựng; canh.gd thay cái này
var kits := {}
var M := "son"
var bake_only: Array = []
var rng := RandomNumberGenerator.new()
var dir := ""

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	dir = a[0]
	rng.seed = 204
	if a[1] == "xuat":
		build()
		export_all()
	else:
		pack()
	quit()

# ---------------------------------------------------------------- dụng cụ
func K(m: String = "") -> MeshKit:
	if m != "": M = m
	if not kits.has(M):
		kits[M] = MeshKit.new()
	return kits[M]

func _uv(p: Vector3, n: Vector3, turn: bool = false) -> Vector2:
	var a := n.abs()
	var u := Vector2(p.x, p.z) if a.y >= a.x and a.y >= a.z else (Vector2(p.z, -p.y) if a.x > a.z else Vector2(p.x, -p.y))
	return (Vector2(u.y, u.x) if turn else u) * MATS[M][0]

func tri(p: Array, n: Array, u: Array, c: Color) -> void:
	var k := K()
	for i in [0, 2, 1]:
		k.v.append(p[i]); k.n.append(n[i]); k.uv.append(u[i]); k.c.append(c)

func quad(a: Vector3, b: Vector3, cc: Vector3, d: Vector3, c: Color, uvs: Array = []) -> void:
	## Ngược chiều kim đồng hồ khi nhìn từ phía mặt trước.
	var n := (b - a).cross(d - a).normalized()
	var u := uvs if uvs.size() == 4 else [_uv(a, n), _uv(b, n), _uv(cc, n), _uv(d, n)]
	tri([a, b, cc], [n, n, n], [u[0], u[1], u[2]], c)
	tri([a, cc, d], [n, n, n], [u[0], u[2], u[3]], c)

func box(xf: Transform3D, s: Vector3, c: Color, r: float = 0.006, skip: String = "") -> void:
	## Hộp vát cạnh bắt sáng. Vân gỗ chạy dọc cạnh dài nhất. skip: mặt khuất khỏi vẽ (x X y Y z Z).
	var h := s * 0.5
	r = minf(r, minf(h.x, minf(h.y, h.z)) * 0.6)
	var i := h - Vector3.ONE * r
	var long := 0 if s.x >= s.y and s.x >= s.z else (1 if s.y >= s.z else 2)
	var off := Vector2(rng.randf(), rng.randf()) if M == "go" else Vector2.ZERO
	var P := func(sx: float, sy: float, sz: float, ax: int) -> Vector3:
		var q := Vector3(i.x * sx, i.y * sy, i.z * sz)
		q[ax] = h[ax] * [sx, sy, sz][ax]
		return q
	var U := func(q: Vector3, ax: int) -> Vector2:
		var e := [0, 1, 2]
		e.erase(ax)
		if e[1] == long: e.reverse()
		return Vector2(q[e[0]], q[e[1]]) * MATS[M][0] + off
	for ax in 3:
		var b1 := (ax + 1) % 3
		var b2 := (ax + 2) % 3
		for sg: float in [-1.0, 1.0]:
			if skip.contains(["x", "y", "z"][ax] if sg < 0.0 else ["X", "Y", "Z"][ax]): continue
			var n := Vector3.ZERO
			n[ax] = sg
			var q := []
			for w in [[-1.0, -1.0], [1.0, -1.0], [1.0, 1.0], [-1.0, 1.0]]:
				var t := [0.0, 0.0, 0.0]
				t[ax] = sg; t[b1] = w[0]; t[b2] = w[1]
				q.append(P.call(t[0], t[1], t[2], ax))
			if sg < 0.0: q.reverse()
			var wn := (xf.basis * n).normalized()
			tri([xf * q[0], xf * q[1], xf * q[2]], [wn, wn, wn], [U.call(q[0], ax), U.call(q[1], ax), U.call(q[2], ax)], c)
			tri([xf * q[0], xf * q[2], xf * q[3]], [wn, wn, wn], [U.call(q[0], ax), U.call(q[2], ax), U.call(q[3], ax)], c)
	if r < 0.002: return
	for ax in 3:       # dải vát dọc mỗi cạnh
		var b1 := (ax + 1) % 3
		var b2 := (ax + 2) % 3
		for s1: float in [-1.0, 1.0]:
			for s2: float in [-1.0, 1.0]:
				if skip.contains(["x", "y", "z"][b1] if s1 < 0.0 else ["X", "Y", "Z"][b1]) or skip.contains(["x", "y", "z"][b2] if s2 < 0.0 else ["X", "Y", "Z"][b2]): continue
				var q := []
				var nn := []
				for w in [[-1.0, b1], [1.0, b1], [1.0, b2], [-1.0, b2]]:
					var t := [0.0, 0.0, 0.0]
					t[ax] = w[0]; t[b1] = s1; t[b2] = s2
					q.append(P.call(t[0], t[1], t[2], w[1]))
					var n := Vector3.ZERO
					n[w[1]] = t[w[1]]
					nn.append((xf.basis * n).normalized())
				if (q[1] - q[0]).cross(q[3] - q[0]).dot(q[0]) < 0.0:
					q.reverse(); nn.reverse()
				var e: Array = q.map(func(z: Vector3) -> Vector2: return U.call(z, b1))
				var cl := c.lightened(0.06)
				tri([xf * q[0], xf * q[1], xf * q[2]], [nn[0], nn[1], nn[2]], [e[0], e[1], e[2]], cl)
				tri([xf * q[0], xf * q[2], xf * q[3]], [nn[0], nn[2], nn[3]], [e[0], e[2], e[3]], cl)

func bx(p: Vector3, s: Vector3, c: Color, yaw: float = 0.0, r: float = 0.006, skip: String = "") -> void:
	box(Transform3D(Basis(Vector3.UP, yaw), p), s, c, r, skip)

func pic(xf: Transform3D, s: Vector2, cell: Vector2i, c: Color = Color.WHITE) -> void:
	## Tranh quay mặt về +Z của xf.
	var keep := M
	M = "tranh"
	var a := Vector2(cell) / 4.0 + Vector2.ONE * 0.002
	var e := 0.246
	quad(xf * Vector3(-s.x, -s.y, 0) + Vector3.ZERO, xf * Vector3(s.x, -s.y, 0), xf * Vector3(s.x, s.y, 0), xf * Vector3(-s.x, s.y, 0), c,
		[a + Vector2(0, e), a + Vector2(e, e), a + Vector2(e, 0), a])
	M = keep

func add(m: String, fn: Callable) -> void:
	## Dựng bằng MeshKit rồi tự trải vân theo hướng mặt.
	var t := MeshKit.new()
	fn.call(t)
	var k := K(m)
	for i in t.v.size():
		k.v.append(t.v[i]); k.n.append(t.n[i]); k.c.append(t.c[i])
	for i in range(0, t.v.size(), 3):
		var n := t.n[i] + t.n[i + 1] + t.n[i + 2]
		for j in 3: k.uv.append(_uv(t.v[i + j], n))

func cyl(m: String, p: Vector3, r0: float, r1: float, h: float, c: Color, seg: int = 20, lip: float = 0.0) -> void:
	## Thân tròn có mép bo và nắp trên. lip > 0: rỗng lòng, sâu bằng lip.
	add(m, func(t: MeshKit) -> void:
		var e := minf(0.006, h * 0.2)
		var pr := [[0.0, r0, r0, 0.0], [h - e, r1, r1, 0.0], [h, r1 - e, r1 - e, 0.0]]
		if lip > 0.0: pr.append_array([[h - e, r1 - e * 2.0, r1 - e * 2.0, 0.0], [h - lip, r1 * 0.75, r1 * 0.75, 0.0], [h - lip, 0.004, 0.004, 0.0]])
		else: pr.append([h + 0.0005, 0.004, 0.004, 0.0])
		t.loft(Transform3D(Basis(), p), pr, c, seg, 0.0, 1.0))

func rod(m: String, a: Vector3, b: Vector3, r: float, c: Color, seg: int = 8) -> void:
	add(m, func(t: MeshKit) -> void: t.limb(Transform3D(), a, b, r, r, c, seg))

func soft(m: String, xf: Transform3D, s: Vector3, c: Color, e: float = 0.3, seg: int = 28, rings: int = 12) -> void:
	add(m, func(t: MeshKit) -> void: t.sq(xf, s * 0.5, e, c, seg, rings))

func sheet(m: String, nu: int, nv: int, fn: Callable, c: Callable, both: bool = true, uvf: Callable = Callable()) -> void:
	## Tấm vải cong: fn(u, v) -> vị trí.
	K(m)
	var P := []
	var N := []
	for j in nv + 1:
		for i in nu + 1:
			var u := float(i) / nu
			var w := float(j) / nv
			P.append(fn.call(u, w))
			var du: Vector3 = fn.call(minf(u + 0.01, 1.0), w) - fn.call(maxf(u - 0.01, 0.0), w)
			var dv: Vector3 = fn.call(u, minf(w + 0.01, 1.0)) - fn.call(u, maxf(w - 0.01, 0.0))
			N.append(du.cross(dv).normalized())
	for j in nv:
		for i in nu:
			var q := [j * (nu + 1) + i, j * (nu + 1) + i + 1, (j + 1) * (nu + 1) + i + 1, (j + 1) * (nu + 1) + i]
			var u := q.map(func(z: int) -> Vector2:
				var g := Vector2(float(z % (nu + 1)) / nu, floorf(float(z) / (nu + 1)) / nv)
				return uvf.call(g.x, g.y) if uvf.is_valid() else _uv(P[z], N[q[0]]))
			var cc: Color = c.call((i + 0.5) / nu, (j + 0.5) / nv)
			for side in ([1.0, -1.0] if both else [1.0]):
				var o := q if side > 0.0 else [q[1], q[0], q[3], q[2]]
				var ou := u if side > 0.0 else [u[1], u[0], u[3], u[2]]
				var off := func(z: int) -> Vector3: return P[z] + N[z] * 0.003 * side
				tri([off.call(o[0]), off.call(o[1]), off.call(o[2])], [N[o[0]] * side, N[o[1]] * side, N[o[2]] * side], [ou[0], ou[1], ou[2]], cc)
				tri([off.call(o[0]), off.call(o[2]), off.call(o[3])], [N[o[0]] * side, N[o[2]] * side, N[o[3]] * side], [ou[0], ou[2], ou[3]], cc)

# ---------------------------------------------------------------- căn phòng
const WX := Vector2(-0.34, 0.94)
const WY := Vector2(1.08, 2.2)
const ZO := -2.0

func build() -> void:
	shell()
	window()
	beds()
	kitchen()
	shelf()
	door_side()
	left_side()
	hangings()

func shell() -> void:
	var cream := Color("#f0dcb4")
	var teal := Color("#6fa394")
	M = "gach"
	quad(Vector3(-W, 0, F), Vector3(W, 0, F), Vector3(W, 0, -D), Vector3(-W, 0, -D), Color(1.0, 0.98, 0.95))
	M = "voi"
	quad(Vector3(-W, 2.8, -D), Vector3(W, 2.8, -D), Vector3(W, 2.8, F), Vector3(-W, 2.8, F), Color("#efe7d8"))
	bx(Vector3(0, 2.72, 0.75), Vector3(5.0, 0.18, 0.2), Color("#e9dfcc"), 0.0, 0.006, "YxX")
	# tường: nửa dưới sơn xanh, nửa trên quét vôi vàng kem
	var split := 0.96
	for b in [[0.0, split, teal], [split, 2.8, cream]]:
		quad(Vector3(-W, b[0], F), Vector3(-W, b[0], -D), Vector3(-W, b[1], -D), Vector3(-W, b[1], F), b[2])
		quad(Vector3(W, b[0], -D), Vector3(W, b[0], F), Vector3(W, b[1], F), Vector3(W, b[1], -D), b[2])
	quad(Vector3(-W, 0, -D), Vector3(W, 0, -D), Vector3(W, split, -D), Vector3(-W, split, -D), teal)
	for b in [[-W, WX.x, split, 2.8], [WX.y, W, split, 2.8], [WX.x, WX.y, split, WY.x], [WX.x, WX.y, WY.y, 2.8]]:
		quad(Vector3(b[0], b[2], -D), Vector3(b[1], b[2], -D), Vector3(b[1], b[3], -D), Vector3(b[0], b[3], -D), cream)
	# má cửa sổ
	quad(Vector3(WX.x, WY.x, -D), Vector3(WX.y, WY.x, -D), Vector3(WX.y, WY.x, ZO), Vector3(WX.x, WY.x, ZO), cream)
	quad(Vector3(WX.x, WY.y, ZO), Vector3(WX.y, WY.y, ZO), Vector3(WX.y, WY.y, -D), Vector3(WX.x, WY.y, -D), cream)
	quad(Vector3(WX.x, WY.x, -D), Vector3(WX.x, WY.x, ZO), Vector3(WX.x, WY.y, ZO), Vector3(WX.x, WY.y, -D), cream)
	quad(Vector3(WX.y, WY.x, ZO), Vector3(WX.y, WY.x, -D), Vector3(WX.y, WY.y, -D), Vector3(WX.y, WY.y, ZO), cream)
	M = "son"
	var line := Color("#c9654a")
	bx(Vector3(0, split, -D + 0.004), Vector3(5.0, 0.022, 0.008), line, 0, 0.0, "zxX")
	for s: float in [-1.0, 1.0]: bx(Vector3((W - 0.004) * s, split, 0.65), Vector3(0.008, 0.022, 4.9), line, 0, 0.0, "zZ")
	M = "go"
	var dk := Color("#a8765a")
	bx(Vector3(0, 0.05, -D + 0.01), Vector3(5.0, 0.1, 0.02), dk, 0, 0.004, "yzxX")
	for s: float in [-1.0, 1.0]: bx(Vector3((W - 0.01) * s, 0.05, 0.65 if s < 0.0 else -0.4), Vector3(0.02, 0.1, 4.9 if s < 0.0 else 2.8), dk, 0, 0.004, "yZz")
	# bức tường sau lưng máy quay: chỉ để giữ ánh sáng, không vẽ
	for q in [[Vector3(W, 0, F), Vector3(-W, 0, F), Vector3(-W, 2.8, F)], [Vector3(W, 0, F), Vector3(-W, 2.8, F), Vector3(W, 2.8, F)]]:
		bake_only.append([q, Vector3(0, 0, -1), Color(0.6, 0.52, 0.42)])

func window() -> void:
	M = "go"
	var w := Color("#7f9c86")
	var cx := (WX.x + WX.y) * 0.5
	var ww := WX.y - WX.x
	M = "son"
	for s: float in [0.0, 1.0]:
		bx(Vector3(lerpf(WX.x + 0.025, WX.y - 0.025, s), 1.64, -1.93), Vector3(0.05, 1.12, 0.06), w)
		bx(Vector3(cx, lerpf(WY.x + 0.025, WY.y - 0.025, s), -1.93), Vector3(ww - 0.1, 0.05, 0.06), w)
		# cánh cửa chớp mở ra ngoài
		var sg := -1.0 if s == 0.0 else 1.0
		var hx := Transform3D(Basis(Vector3.UP, sg), Vector3(WX.x if s == 0.0 else WX.y, 1.64, -2.04))
		for k in 13: box(hx * Transform3D(Basis(Vector3.RIGHT, 0.6), Vector3(-0.3 * sg * -1.0, -0.48 + k * 0.08, 0)), Vector3(0.5, 0.07, 0.01), w.darkened(0.08), 0.0)
	bx(Vector3(cx, 1.64, -1.93), Vector3(0.04, 1.02, 0.045), w)
	for k in 9: rod("son", Vector3(WX.x + 0.13 + k * 0.1275, WY.x + 0.02, -1.885), Vector3(WX.x + 0.13 + k * 0.1275, WY.y - 0.02, -1.885), 0.008, Color("#5a5f5c"), 8)
	M = "son"
	bx(Vector3(cx, 1.36, -1.885), Vector3(ww, 0.02, 0.012), Color("#5a5f5c"), 0, 0.0)
	bx(Vector3(cx, 1.92, -1.885), Vector3(ww, 0.02, 0.012), Color("#5a5f5c"), 0, 0.0)
	M = "go"
	bx(Vector3(cx, WY.x - 0.012, -D + 0.02), Vector3(ww + 0.12, 0.035, 0.24), Color("#d9a877"))
	# thanh rèm và rèm vải buông hai bên
	rod("go", Vector3(-0.72, 2.36, -1.7), Vector3(1.16, 2.36, -1.7), 0.013, Color("#b07c50"), 10)
	for e in [[-0.66, -0.3], [0.93, 1.12]]:
		var n := int((e[1] - e[0]) / 0.052)
		sheet("vai", n * 6, 10, func(u: float, v: float) -> Vector3:
			var pinch := 1.0 - 0.22 * sin(v * PI) 
			var x := lerpf(e[0], e[1], 0.5 + (u - 0.5) * pinch)
			return Vector3(x, lerpf(0.98, 2.35, v), -1.7 + sin(u * n * TAU) * lerpf(0.032, 0.016, v) + sin(u * 5.0 + v * 2.0) * 0.008),
			func(u: float, _v: float) -> Color: return Color("#eab35f") if int(u * n * 2.0) % 4 else Color("#f3dcae"))
	# bậu cửa: chậu cây, cốc bút, gương nhỏ
	pot(Vector3(0.74, WY.x + 0.006, -1.82), 0.062, Color("#c9684a"), "la")
	pot(Vector3(-0.2, WY.x + 0.006, -1.82), 0.045, Color("#e9e2d0"), "gai")

func pot(p: Vector3, r: float, c: Color, kind: String) -> void:
	cyl("son", p, r * 0.72, r, r * 1.7, c, 18, 0.02)
	cyl("son", p + Vector3.UP * r * 1.3, r * 0.8, r * 0.85, 0.01, Color("#4a3426"), 14)
	var top := p + Vector3.UP * r * 1.45
	if kind == "gai":        # lưỡi hổ
		for k in 9:
			var a := k * 2.4
			var h := r * rng.randf_range(2.6, 4.6)
			leaf(top + Vector3(cos(a), 0, sin(a)) * r * 0.35, Vector3(cos(a) * 0.22, 1, sin(a) * 0.22).normalized() * h, r * 0.24, Color("#4f8a55").lerp(Color("#9dbb62"), rng.randf() * 0.4), 0.04)
	else:
		for k in 26:
			var a := k * 2.4
			var o := Vector3(cos(a), rng.randf_range(0.25, 1.5), sin(a)).normalized() * r * rng.randf_range(1.0, 2.2)
			leaf(top + o * 0.45, o * 1.05 + Vector3.UP * r * 0.2, r * 0.42, Color("#3f7f4a").lerp(Color("#8fbf5a"), rng.randf() * 0.7), 0.35)

func leaf(p: Vector3, d: Vector3, w: float, c: Color, sag: float) -> void:
	## Lá cong ba đoạn, hai mặt.
	var side := d.cross(Vector3.UP).normalized() if absf(d.normalized().y) < 0.98 else Vector3(cos(p.x * 90.0), 0, sin(p.x * 90.0))
	var L := d.length()
	sheet("son", 2, 5, func(u: float, v: float) -> Vector3:
		var ww := w * sin(minf(v * 1.25 + 0.12, 1.0) * PI * 0.5) * (1.0 - v * v) + 0.0008
		return p + d * v + side * (u - 0.5) * 2.0 * ww + Vector3.UP * (absf(u - 0.5) * ww * 0.7 - sag * L * v * v),
		func(u: float, v: float) -> Color: return c.darkened(0.12 if u > 0.5 else 0.0).lightened(v * 0.12))

func beds() -> void:
	var q := [[Vector3(-1.45, 0, -1.18), Color("#5f7fb0"), -1.0], [Vector3(-1.45, 0, -0.05), Color("#c47a5c"), -1.0], [Vector3(1.4, 0, -1.18), Color("#6c9a78"), 1.0]]
	for b in q:
		var p: Vector3 = b[0]
		var s: float = b[2]
		soft("vai", Transform3D(Basis(), p + Vector3(0, 0.062, 0)), Vector3(1.95, 0.124, 0.9), b[1], 0.16, 44, 14)
		# chiếu trải trên đệm, mép hơi vênh
		sheet("chieu", 24, 12, func(u: float, v: float) -> Vector3: return p + Vector3((u - 0.5) * 1.86, 0.128 + 0.004 * sin(u * 9.0 + v * 3.0), (0.5 - v) * 0.82), func(_u: float, _v: float) -> Color: return Color(1, 1, 1), false)
		for z: float in [-1.0, 1.0]: soft("vai", Transform3D(Basis(), p + Vector3(0, 0.131, z * 0.405)), Vector3(1.86, 0.014, 0.03), Color("#b8433a"), 0.5, 10, 6)
		soft("hoa" if p.x < 0.0 else "vai", Transform3D(Basis(Vector3.UP, 0.08 * s), p + Vector3(0.74 * s, 0.205, 0)), Vector3(0.36, 0.15, 0.56), Color("#fff3e2") if p.x < 0.0 else Color("#e8c98f"), 0.42, 32, 14)
	# chăn gấp trên đệm của Đạt
	for k in 4: soft("hoa", Transform3D(Basis(Vector3.UP, 0.04 * k - 0.05), Vector3(0.78 + 0.004 * k, 0.17 + k * 0.058, -1.18)), Vector3(0.5, 0.075, 0.62), Color("#e98b7c") if k % 2 == 0 else Color("#f0a595"), 0.34, 28, 10)
	# chiếu giữa phòng để ngồi ăn
	sheet("chieu", 30, 30, func(u: float, v: float) -> Vector3:
		var e := maxf(absf(u - 0.5), absf(v - 0.5)) * 2.0
		return Vector3(lerpf(-0.44, 1.4, u), 0.006 + 0.006 * smoothstep(0.93, 1.0, e) * (1.0 + sin(u * 17.0) * sin(v * 13.0)), lerpf(1.12, -0.66, v)), func(_u: float, _v: float) -> Color: return Color("#fff6e4"), false,
		func(u: float, v: float) -> Vector2: return Vector2(u * 2.2, v * 2.1))
	for z in [-0.655, 1.115]: soft("vai", Transform3D(Basis(), Vector3(0.48, 0.009, z)), Vector3(1.85, 0.014, 0.035), Color("#b8433a"), 0.5, 10, 6)

func kitchen() -> void:
	# mảng gạch men ốp sau bếp
	M = "men"
	quad(Vector3(W - 0.012, 0.36, -0.72), Vector3(W - 0.012, 0.36, 0.78), Vector3(W - 0.012, 1.24, 0.78), Vector3(W - 0.012, 1.24, -0.72), Color("#fdfcf6"))
	M = "son"
	bx(Vector3(W - 0.008, 1.247, 0.03), Vector3(0.016, 0.014, 1.52), Color("#4d7672"), 0, 0.0, "X")
	for z in [-0.727, 0.787]: bx(Vector3(W - 0.008, 0.8, z), Vector3(0.016, 0.9, 0.014), Color("#4d7672"), 0, 0.0, "X")
	# bàn bếp
	M = "go"
	var c := Color("#ffe3bd")
	for k in 4: bx(Vector3(1.885 + k * 0.158, 0.385, 0.05), Vector3(0.155, 0.03, 0.94), c.darkened(rng.randf() * 0.1))
	for q in [Vector2(1.86, -0.36), Vector2(1.86, 0.46), Vector2(2.39, -0.36), Vector2(2.39, 0.46)]: bx(Vector3(q.x, 0.185, q.y), Vector3(0.05, 0.37, 0.05), c.darkened(0.12))
	for z in [-0.36, 0.46]: bx(Vector3(2.125, 0.33, z), Vector3(0.48, 0.06, 0.022), c.darkened(0.08))
	bx(Vector3(1.86, 0.33, 0.05), Vector3(0.022, 0.06, 0.77), c.darkened(0.08))
	bx(Vector3(2.125, 0.11, 0.05), Vector3(0.56, 0.02, 0.86), c.darkened(0.1))
	carton(Transform3D(Basis(Vector3.UP, -PI * 0.5 + 0.06), Vector3(2.1, 0.205, 0.27)), Vector3(0.36, 0.17, 0.28))
	# nồi cơm điện ở tầng dưới
	cyl("son", Vector3(2.12, 0.125, -0.16), 0.115, 0.125, 0.13, Color("#f1e9da"), 28)
	soft("son", Transform3D(Basis(), Vector3(2.12, 0.258, -0.16)), Vector3(0.24, 0.06, 0.24), Color("#d5594a"), 1.0, 24, 10)
	M = "son"
	bx(Vector3(1.995, 0.175, -0.16), Vector3(0.012, 0.05, 0.05), Color("#3a3a3c"))
	# bếp ga mini
	bx(Vector3(2.12, 0.44, 0.2), Vector3(0.36, 0.08, 0.31), Color("#cf4a36"), 0, 0.018)
	bx(Vector3(2.12, 0.483, 0.2), Vector3(0.28, 0.006, 0.26), Color("#c9ccca"), 0, 0.002)
	cyl("son", Vector3(2.12, 0.484, 0.2), 0.05, 0.045, 0.014, Color("#3b3b3d"), 20)
	for k in 4: box(Transform3D(Basis(Vector3.UP, k * PI * 0.5 + 0.78), Vector3(2.12, 0.5, 0.2)) * Transform3D(Basis(), Vector3(0.085, 0, 0)), Vector3(0.09, 0.026, 0.012), Color("#2d2d30"), 0.003)
	rod("son", Vector3(1.945, 0.44, 0.28), Vector3(1.92, 0.44, 0.28), 0.022, Color("#28282a"), 14)
	# nồi nhôm có vung
	add("son", func(t: MeshKit) -> void: t.loft(Transform3D(Basis(), Vector3(2.12, 0.514, 0.2)), [[0.0, 0.12, 0.12, 0.0], [0.012, 0.142, 0.142, 0.0], [0.15, 0.15, 0.15, 0.0], [0.158, 0.158, 0.158, 0.0], [0.163, 0.158, 0.158, 0.0], [0.166, 0.15, 0.15, 0.0], [0.19, 0.11, 0.11, 0.0], [0.2, 0.05, 0.05, 0.0], [0.2, 0.004, 0.004, 0.0]], Color("#c2c4c2"), 36, 0.0, 1.0))
	soft("son", Transform3D(Basis(), Vector3(2.12, 0.726, 0.2)), Vector3(0.045, 0.036, 0.045), Color("#26262a"), 0.8, 14, 8)
	for s: float in [-1.0, 1.0]:
		rod("son", Vector3(2.08, 0.635, 0.2 + 0.18 * s), Vector3(2.16, 0.635, 0.2 + 0.18 * s), 0.01, Color("#26262a"))
		for x in [2.08, 2.16]: rod("son", Vector3(x, 0.635, 0.2 + 0.145 * s), Vector3(x, 0.635, 0.2 + 0.18 * s), 0.008, Color("#26262a"))
	# thớt, dao, chồng bát, ống đũa, chai mắm
	M = "go"
	box(Transform3D(Basis(Vector3.BACK, 0.16), Vector3(2.42, 0.55, -0.3)), Vector3(0.022, 0.3, 0.22), Color("#fff0d4"), 0.008)
	for k in 4: bowl(Vector3(2.12, 0.402 + k * 0.022, -0.27), 0.075)
	bottle(Vector3(2.33, 0.4, -0.08), 0.032, 0.24, Color("#7d3412"), Color("#e9b23c"))
	bottle(Vector3(2.4, 0.4, -0.04), 0.028, 0.2, Color("#2e2320"), Color("#c4342c"))
	cyl("son", Vector3(2.33, 0.4, 0.44), 0.035, 0.04, 0.11, Color("#5d8f9e"), 16, 0.03)
	for k in 8: rod("go", Vector3(2.33, 0.42, 0.44), Vector3(2.33 + rng.randf_range(-0.04, 0.04), 0.62 + rng.randf() * 0.03, 0.44 + rng.randf_range(-0.04, 0.04)), 0.0035, Color("#f0c088"), 5)
	# kệ treo trên bếp: hũ gia vị, bát, cây trầu bà rủ
	M = "go"
	bx(Vector3(2.38, 1.5, 0.03), Vector3(0.24, 0.028, 1.4), Color("#f2c894"), 0, 0.006, "X")
	for z in [-0.5, 0.56]:
		bx(Vector3(2.485, 1.42, z), Vector3(0.024, 0.16, 0.024), Color("#d9a877"))
		rod("go", Vector3(2.48, 1.36, z), Vector3(2.31, 1.485, z), 0.009, Color("#d9a877"))
	var jars := [Color("#d9a441"), Color("#8a3f22"), Color("#f0ead8"), Color("#b8432f"), Color("#5e7f45")]
	for k in 5:
		var z := -0.12 + k * 0.105
		cyl("son", Vector3(2.4, 1.515, z), 0.04, 0.04, 0.1, jars[k], 18)
		cyl("go", Vector3(2.4, 1.612, z), 0.042, 0.042, 0.022, Color("#d99a62"), 18)
	for k in 3: bowl(Vector3(2.38, 1.515 + k * 0.024, 0.5), 0.07)
	bottle(Vector3(2.42, 1.515, 0.62), 0.036, 0.27, Color("#d9b04a"), Color("#c4342c"))
	pot(Vector3(2.37, 1.515, -0.42), 0.07, Color("#e7c26a"), "la")
	for v in 4:
		var z0 := -0.5 + v * 0.055
		var l := 0.32 + 0.13 * (v % 3)
		var pr := Vector3(2.33, 1.62, z0)
		for k in 9:
			var t := (k + 1) / 9.0
			var nx := Vector3(2.33 - 0.09 * sin(minf(t * 3.0, 1.0) * PI * 0.5) + 0.012 * sin(k * 2.0 + v), 1.63 - l * t * t - 0.05 * t, z0 + 0.025 * sin(k * 1.4 + v))
			rod("son", pr, nx, 0.003, Color("#5d8a4a"), 4)
			leaf(nx, Vector3(-0.045, -0.03, 0.05 * (1.0 if k % 2 else -1.0)), 0.026, Color("#4c8f4e").lerp(Color("#b4cc6a"), rng.randf() * 0.6), 0.3)
			pr = nx
	# chảo, muôi, rổ treo dưới kệ
	rod("son", Vector3(2.47, 1.33, -0.3), Vector3(2.47, 1.33, 0.7), 0.006, Color("#8d9294"))
	add("son", func(t: MeshKit) -> void: t.loft(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(2.475, 1.08, 0.4)), [[0.0, 0.10, 0.10, 0.0], [0.035, 0.125, 0.125, 0.0], [0.037, 0.12, 0.12, 0.0], [0.008, 0.095, 0.095, 0.0], [0.008, 0.004, 0.004, 0.0]], Color("#35353a"), 28, 0.0, 1.0))
	rod("go", Vector3(2.465, 1.2, 0.4), Vector3(2.465, 1.33, 0.4), 0.011, Color("#8a5a3c"))
	for k in 3:
		var z := -0.05 + k * 0.1
		rod("go", Vector3(2.465, 1.12, z), Vector3(2.465, 1.33, z), 0.006, Color("#e0aa70"))
		soft("go" if k else "son", Transform3D(Basis(), Vector3(2.462, 1.1, z)), Vector3(0.02, 0.08, 0.055), Color("#e0aa70") if k else Color("#c4c8c8"), 0.9, 12, 8)
	add("go", func(t: MeshKit) -> void: t.loft(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(2.49, 1.12, -0.24)), [[0.0, 0.06, 0.06, 0.0], [0.05, 0.12, 0.12, 0.0], [0.06, 0.125, 0.125, 0.0], [0.06, 0.112, 0.112, 0.0], [0.01, 0.055, 0.055, 0.0], [0.01, 0.004, 0.004, 0.0]], Color("#f4cf92"), 24, 0.0, 1.0))
	# bình nước 20 lít
	add("son", func(t: MeshKit) -> void: t.loft(Transform3D(Basis(), Vector3(2.29, 0, 0.8)), [[0.0, 0.12, 0.12, 0.0], [0.02, 0.135, 0.135, 0.0], [0.13, 0.135, 0.135, 0.0], [0.15, 0.126, 0.126, 0.0], [0.17, 0.135, 0.135, 0.0], [0.3, 0.135, 0.135, 0.0], [0.38, 0.06, 0.06, 0.0], [0.4, 0.034, 0.034, 0.0], [0.43, 0.034, 0.034, 0.0]], Color("#7fb6d9"), 28, 0.0, 1.0))
	cyl("son", Vector3(2.29, 0.42, 0.8), 0.038, 0.038, 0.035, Color("#2f6fb5"), 18)

func bowl(p: Vector3, r: float) -> void:
	add("son", func(t: MeshKit) -> void: t.loft(Transform3D(Basis(), p), [[0.0, r * 0.45, r * 0.45, 0.0], [r * 0.12, r * 0.45, r * 0.45, 0.0], [r * 0.45, r * 0.85, r * 0.85, 0.0], [r * 0.8, r, r, 0.0], [r * 0.8, r * 0.95, r * 0.95, 0.0], [r * 0.4, r * 0.75, r * 0.75, 0.0], [r * 0.2, 0.004, 0.004, 0.0]], Color("#f4efe4"), 22, 0.0, 1.0))
	add("son", func(t: MeshKit) -> void: t.loft(Transform3D(Basis(), p), [[r * 0.66, r * 0.955, r * 0.955, 0.0], [r * 0.74, r * 0.985, r * 0.985, 0.0]], Color("#3f6f9e"), 22, 0.0, 1.0))

func bottle(p: Vector3, r: float, h: float, c: Color, cap: Color) -> void:
	add("son", func(t: MeshKit) -> void: t.loft(Transform3D(Basis(), p), [[0.0, r * 0.9, r * 0.9, 0.0], [h * 0.04, r, r, 0.0], [h * 0.58, r, r, 0.0], [h * 0.76, r * 0.42, r * 0.42, 0.0], [h * 0.92, r * 0.38, r * 0.38, 0.0]], c, 18, 0.0, 1.0))
	cyl("son", p + Vector3.UP * h * 0.91, r * 0.48, r * 0.48, h * 0.09, cap, 14)
	add("son", func(t: MeshKit) -> void: t.loft(Transform3D(Basis(), p), [[h * 0.2, r * 1.02, r * 1.02, 0.0], [h * 0.46, r * 1.02, r * 1.02, 0.0]], Color("#f3e6c0"), 18, 0.0, 1.0))

func carton(xf: Transform3D, s: Vector3) -> void:
	M = "son"
	box(xf, s, Color("#c98a4c"), 0.003)
	pic(xf * Transform3D(Basis(), Vector3(0, 0, s.z * 0.5 + 0.002)), Vector2(s.x, s.y) * 0.47, Vector2i(3, 1))

func shelf() -> void:
	# kệ sách thấp dưới cửa sổ
	M = "go"
	var c := Color("#ffdcae")
	var x0 := -0.42
	var x1 := 0.38
	var z := -1.665
	for x in [x0, x1, -0.02]: bx(Vector3(x, 0.39, z), Vector3(0.024, 0.78, 0.26), c, 0, 0.004, "z")
	for y in [0.04, 0.4, 0.78]: bx(Vector3(-0.02, y, z), Vector3(0.86 if y > 0.7 else 0.8, 0.024, 0.28 if y > 0.7 else 0.26), c.darkened(0.04), 0, 0.004, "z")
	M = "go"
	quad(Vector3(x0, 0.04, -D + 0.012), Vector3(x1, 0.04, -D + 0.012), Vector3(x1, 0.78, -D + 0.012), Vector3(x0, 0.78, -D + 0.012), c.darkened(0.35))
	var pal := [Color("#b5432f"), Color("#2f5f8f"), Color("#e8dcc0"), Color("#3f7a5a"), Color("#d99a3a"), Color("#7a4a78"), Color("#d9705a"), Color("#33424f"), Color("#8fb0a4")]
	for cell in [[x0 + 0.02, -0.04, 0.053, 0.30], [-0.0, x1 - 0.02, 0.053, 0.2], [x0 + 0.02, -0.04, 0.413, 0.22], [0.0, x1 - 0.02, 0.413, 0.33]]:
		var x: float = cell[0]
		var end: float = minf(cell[1], cell[0] + cell[3])
		while x < end:
			var w := rng.randf_range(0.016, 0.036)
			var h := rng.randf_range(0.2, 0.3)
			var d := rng.randf_range(0.15, 0.19)
			var col: Color = pal[rng.randi() % pal.size()]
			var lean := 0.12 if x + w > end - 0.02 and rng.randf() < 0.7 else 0.0
			M = "son"
			var xf := Transform3D(Basis(Vector3.BACK, lean), Vector3(x + w * 0.5 + lean * 0.12, cell[2] + h * 0.5, -1.64))
			box(xf, Vector3(w, h, d), col, 0.004)
			for yy in [-0.36, 0.34]: box(xf * Transform3D(Basis(), Vector3(0, h * yy, 0.0006)), Vector3(w * 1.002, 0.008, d * 1.001), col.lightened(0.45), 0.0)
			x += w + 0.0025
	# giỏ mây, hộp thiếc ở ô trống
	soft("go", Transform3D(Basis(), Vector3(0.28, 0.13, -1.64)), Vector3(0.14, 0.15, 0.19), Color("#ffe0ac"), 0.4, 24, 10)
	cyl("son", Vector3(-0.1, 0.413, -1.63), 0.05, 0.05, 0.12, Color("#c94f3d"), 20)
	# trên mặt kệ: loa nhỏ, khung ảnh gia đình, đồng hồ, mũ bảo hiểm
	M = "go"
	box(Transform3D(Basis(Vector3.UP, 0.2) * Basis(Vector3.RIGHT, -0.16), Vector3(-0.3, 0.875, -1.62)), Vector3(0.17, 0.17, 0.014), Color("#c98a5c"), 0.004)
	pic(Transform3D(Basis(Vector3.UP, 0.2) * Basis(Vector3.RIGHT, -0.16), Vector3(-0.3, 0.875, -1.62)) * Transform3D(Basis(), Vector3(0, 0, 0.0085)), Vector2(0.072, 0.072), Vector2i(3, 0))
	add("son", func(t: MeshKit) -> void:
		var hx := Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.24, 0.79, -1.63))
		t.loft(hx, [[0.0, 0.118, 0.135, 0.0], [0.05, 0.128, 0.145, 0.0], [0.1, 0.118, 0.135, 0.0], [0.14, 0.09, 0.103, 0.0], [0.165, 0.045, 0.05, 0.0], [0.17, 0.004, 0.004, 0.0]], Color("#ee7a1e"), 30, 0.0, 1.0)
		t.loft(hx, [[0.028, 0.1285, 0.1455, 0.0], [0.045, 0.1295, 0.1465, 0.0]], Color("#fff0d8"), 30, 0.0, 1.0)
		t.sq(hx * Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(0, 0.035, 0.15)), Vector3(0.085, 0.006, 0.055), 0.8, Color("#33343a"), 18, 6))

func door_side() -> void:
	M = "go"
	var wd := Color("#d59a6c")
	bx(Vector3(W - 0.02, 1.03, 1.0), Vector3(0.06, 2.08, 0.07), wd)
	bx(Vector3(W - 0.02, 1.03, 2.0), Vector3(0.06, 2.08, 0.07), wd)
	bx(Vector3(W - 0.02, 2.09, 1.5), Vector3(0.06, 0.07, 1.07), wd)
	M = "son"
	var dc := Color("#86aca0")
	bx(Vector3(W - 0.012, 1.02, 1.5), Vector3(0.03, 2.04, 0.93), dc.darkened(0.08))
	for q in [[1.5, 0.93, 0.11], [1.5, 0.93, 0.95], [1.5, 0.93, 1.98]]: bx(Vector3(W - 0.035, q[2], q[0]), Vector3(0.025, 0.2, q[1]), dc)
	for z in [1.085, 1.915]: bx(Vector3(W - 0.036, 1.02, z), Vector3(0.026, 2.04, 0.1), dc)
	for y in [0.53, 1.46]: bx(Vector3(W - 0.03, y, 1.5), Vector3(0.02, 0.5 if y < 1.0 else 0.62, 0.56), dc.lightened(0.08), 0, 0.012)
	rod("son", Vector3(W - 0.05, 0.98, 1.1), Vector3(W - 0.09, 0.98, 1.1), 0.01, Color("#c9a24c"))
	rod("son", Vector3(W - 0.09, 0.98, 1.1), Vector3(W - 0.09, 0.98, 1.2), 0.011, Color("#c9a24c"), 10)
	pic(Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(W - 0.052, 1.76, 1.5)), Vector2(0.09, 0.05), Vector2i(1, 2))
	M = "son"
	bx(Vector3(W - 0.008, 1.34, 0.9), Vector3(0.016, 0.12, 0.08), Color("#f6f3ea"))
	bx(Vector3(W - 0.018, 1.355, 0.9), Vector3(0.01, 0.04, 0.026), Color("#ffffff"), 0, 0.003)
	# đôi giày, dép tổ ong trên thảm chùi chân
	soft("vai", Transform3D(Basis(Vector3.UP, 0.05), Vector3(1.86, 0.01, 1.45)), Vector3(0.5, 0.02, 0.72), Color("#8d5f77"), 0.3, 20, 6)
	for k in 2:
		shoe(Vector3(1.74, 0.02, 1.2 + k * 0.12), PI * 0.5 + 0.1 - k * 0.16, Color("#6b5240"))
		slipper(Vector3(1.92, 0.02, 1.52 + k * 0.13), PI * 0.5 + 0.2 - k * 0.3, Color("#e9b84e"))
	# chổi chít dựng góc
	rod("go", Vector3(2.4, 0.3, 2.2), Vector3(2.46, 1.25, 2.24), 0.011, Color("#ffd89c"))
	add("go", func(t: MeshKit) -> void: t.loft(Transform3D(Basis(Vector3.BACK, -0.06), Vector3(2.38, 0.0, 2.2)), [[0.0, 0.03, 0.15, 0.0], [0.12, 0.034, 0.12, 0.0], [0.3, 0.02, 0.03, 0.0], [0.36, 0.014, 0.014, 0.0]], Color("#ffe6a8"), 18, 0.0, 0.8))

func shoe(p: Vector3, yaw: float, c: Color) -> void:
	add("vai", func(t: MeshKit) -> void:
		var xf := Transform3D(Basis(Vector3.UP, yaw), p)
		t.sq(xf * Transform3D(Basis(), Vector3(0, 0.012, 0)), Vector3(0.045, 0.013, 0.135), 0.6, Color("#efe9dc"), 20, 6)
		t.sq(xf * Transform3D(Basis(), Vector3(0, 0.045, 0.02)), Vector3(0.042, 0.035, 0.11), 0.8, c, 20, 8)
		t.loft(xf * Transform3D(Basis(), Vector3(0, 0.03, -0.055)), [[0.0, 0.04, 0.066, 0.0], [0.05, 0.036, 0.056, 0.0], [0.065, 0.033, 0.052, 0.0], [0.06, 0.027, 0.045, 0.0], [0.01, 0.025, 0.04, 0.0]], c.darkened(0.12), 18, 0.0, 1.0))

func slipper(p: Vector3, yaw: float, c: Color) -> void:
	add("son", func(t: MeshKit) -> void:
		var xf := Transform3D(Basis(Vector3.UP, yaw), p)
		t.sq(xf * Transform3D(Basis(), Vector3(0, 0.013, 0)), Vector3(0.046, 0.014, 0.13), 0.7, c, 20, 6)
		for k in 7:
			var a := PI * k / 7.0
			var b := PI * (k + 1) / 7.0
			t.limb(xf, Vector3(cos(a) * 0.045, 0.02 + sin(a) * 0.045, 0.03), Vector3(cos(b) * 0.045, 0.02 + sin(b) * 0.045, 0.03), 0.012, 0.012, c.darkened(0.06), 7))

func left_side() -> void:
	var X := -W
	# thùng giao hàng của Sơn
	M = "son"
	var bp := Transform3D(Basis(Vector3.UP, 0.12), Vector3(-2.2, 0.225, 0.86))
	box(bp, Vector3(0.44, 0.43, 0.44), Color("#1f8a5a"), 0.02)
	box(bp * Transform3D(Basis(), Vector3(0, 0.205, 0)), Vector3(0.455, 0.05, 0.455), Color("#19754b"), 0.014)
	pic(bp * Transform3D(Basis(), Vector3(0, -0.02, 0.2215)), Vector2(0.17, 0.15), Vector2i(0, 2))
	pic(bp * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.2215, -0.02, 0)), Vector2(0.17, 0.15), Vector2i(0, 2))
	# tủ nhựa ngăn kéo màu
	M = "son"
	bx(Vector3(-2.22, 0.5, 1.72), Vector3(0.5, 1.0, 0.56), Color("#f0ead9"), 0, 0.014, "x")
	pic(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-1.967, 0.5, 1.72)), Vector2(0.25, 0.46), Vector2i(2, 2))
	for k in 4:
		bx(Vector3(-1.96, 0.232 + k * 0.23, 1.72), Vector3(0.022, 0.018, 0.12), Color("#fbf6ea"), 0, 0.004)
		bx(Vector3(-1.966, 0.27 + k * 0.23, 1.72), Vector3(0.006, 0.01, 0.5), Color("#f0ead9"), 0, 0.0)
	pot(Vector3(-2.28, 1.0, 1.86), 0.085, Color("#4f8a8a"), "la")
	# phích nước hoa đỏ
	add("son", func(t: MeshKit) -> void: t.loft(Transform3D(Basis(), Vector3(-2.2, 1.0, 1.58)), [[0.0, 0.066, 0.066, 0.0], [0.015, 0.07, 0.07, 0.0], [0.23, 0.07, 0.07, 0.0], [0.27, 0.048, 0.048, 0.0], [0.29, 0.036, 0.036, 0.0]], Color("#c93f38"), 26, 0.0, 1.0))
	for y in [1.01, 1.215]: add("son", func(t: MeshKit) -> void: t.loft(Transform3D(Basis(), Vector3(-2.2, y, 1.58)), [[0.0, 0.0715, 0.0715, 0.0], [0.014, 0.0715, 0.0715, 0.0]], Color("#d9d9d4"), 26, 0.0, 1.0))
	cyl("son", Vector3(-2.2, 1.285, 1.58), 0.04, 0.034, 0.05, Color("#d9d9d4"), 20)
	# quả bóng
	add("son", func(t: MeshKit) -> void: t.sq(Transform3D(Basis(), Vector3(-1.86, 0.11, 1.28)), Vector3.ONE * 0.11, 1.0, Color("#f2ede0"), 24, 14))
	for q in [Vector3(0.3, 0.75, 0.6), Vector3(-0.5, 0.2, 0.85), Vector3(0.85, 0.05, 0.5), Vector3(0.75, 0.65, -0.1), Vector3(-0.4, 0.9, -0.1)]:
		var n: Vector3 = q.normalized()
		add("son", func(t: MeshKit) -> void: t.sq(Transform3D(Basis(Quaternion(Vector3.UP, n)), Vector3(-1.86, 0.11, 1.28) + n * 0.106), Vector3(0.036, 0.005, 0.036), 1.0, Color("#26282e"), 10, 5))
	# móc treo: ba lô, áo khoác, nón lá
	M = "go"
	bx(Vector3(X + 0.012, 1.62, 0.85), Vector3(0.024, 0.09, 1.1), Color("#e0aa78"), 0, 0.006, "x")
	for k in 4: rod("son", Vector3(X + 0.02, 1.61, 0.42 + k * 0.29), Vector3(X + 0.07, 1.63, 0.42 + k * 0.29), 0.009, Color("#b99a52"))
	soft("vai", Transform3D(Basis(), Vector3(X + 0.13, 1.31, 0.72)), Vector3(0.2, 0.46, 0.34), Color("#48617f"), 0.4, 28, 14)
	soft("vai", Transform3D(Basis(), Vector3(X + 0.235, 1.22, 0.72)), Vector3(0.07, 0.22, 0.26), Color("#3b5069"), 0.45, 22, 10)
	soft("son", Transform3D(Basis(), Vector3(X + 0.272, 1.27, 0.72)), Vector3(0.008, 0.012, 0.2), Color("#e9c25a"), 0.5, 8, 4)
	for z in [0.64, 0.8]: rod("vai", Vector3(X + 0.1, 1.5, z), Vector3(X + 0.06, 1.63, 0.72), 0.012, Color("#33465c"))
	sheet("vai", 36, 14, func(u: float, v: float) -> Vector3:
		var a := lerpf(-PI * 0.5, PI * 0.5, u)
		var w := lerpf(0.19, 0.055, smoothstep(0.55, 1.0, v))
		return Vector3(X + 0.015 + cos(a) * lerpf(0.13, 0.05, v) * (1.0 + 0.16 * sin(u * 34.0) * (1.0 - v)), lerpf(0.86, 1.6, v), 1.29 - sin(a) * w), func(u: float, _v: float) -> Color: return Color("#a9604a") if absf(u - 0.5) > 0.03 else Color("#5f3428"))
	add("go", func(t: MeshKit) -> void: t.loft(Transform3D(Basis(Vector3.BACK, -PI * 0.5 + 0.12), Vector3(X + 0.03, 1.98, 0.42)), [[0.0, 0.2, 0.2, 0.0], [0.006, 0.2, 0.2, 0.0], [0.07, 0.1, 0.1, 0.0], [0.135, 0.004, 0.004, 0.0]], Color("#ffeabf"), 36, 0.0, 1.0))
	# bản đồ, bằng khen, giấy nhớ trên vách trái
	for q in [[Vector3(X + 0.012, 1.5, -0.62), Vector2(0.36, 0.36), Vector2i(2, 1)], [Vector3(X + 0.012, 1.42, -1.32), Vector2(0.2, 0.2), Vector2i(1, 1)], [Vector3(X + 0.012, 1.9, -1.32), Vector2(0.17, 0.17), Vector2i(2, 0)]]:
		M = "go"
		var xf := Transform3D(Basis(Vector3.UP, PI * 0.5), q[0])
		box(xf, Vector3(q[1].x * 2.0 + 0.036, q[1].y * 2.0 + 0.036, 0.022), Color("#dba06c"), 0.005, "z")
		pic(xf * Transform3D(Basis(), Vector3(0, 0, 0.0118)), q[1], q[2])
	# quạt treo tường
	M = "son"
	var fc := Color("#e7ebe6")
	var fx := Transform3D(Basis(Vector3.UP, 1.05) * Basis(Vector3.RIGHT, 0.2), Vector3(X + 0.24, 2.22, 0.1))
	box(Transform3D(Basis(), Vector3(X + 0.03, 2.14, 0.1)), Vector3(0.06, 0.2, 0.12), fc, 0.012)
	rod("son", Vector3(X + 0.05, 2.18, 0.1), fx * Vector3(0, 0, -0.07), 0.018, fc)
	soft("son", fx * Transform3D(Basis(), Vector3(0, 0, -0.05)), Vector3(0.13, 0.13, 0.13), Color("#5c9aa8"), 0.8, 18, 10)
	for k in 3:
		var t2 := fx * Transform3D(Basis(Vector3.BACK, k * TAU / 3.0), Vector3(0, 0, 0.025))
		sheet("son", 6, 5, func(u: float, v: float) -> Vector3: return t2 * Vector3((u - 0.5) * 0.15 * sin(0.5 + v * 2.2), 0.02 + v * 0.155, (u - 0.5) * 0.05), func(_u: float, _v: float) -> Color: return Color("#8cc3cc"))
	for r in [0.07, 0.13, 0.2]:
		for zz in [-0.012, 0.062]: ring(fx * Transform3D(Basis(), Vector3(0, 0, zz)), r, 0.0035 if r < 0.2 else 0.006, fc)
	for k in 14:
		var a := TAU * k / 14.0
		rod("son", fx * Vector3(cos(a) * 0.03, sin(a) * 0.03, 0.07), fx * Vector3(cos(a) * 0.2, sin(a) * 0.2, 0.05), 0.0022, fc, 4)
	soft("son", fx * Transform3D(Basis(), Vector3(0, 0, 0.068)), Vector3(0.07, 0.07, 0.014), Color("#5c9aa8"), 0.8, 14, 6)

func ring(xf: Transform3D, r: float, w: float, c: Color) -> void:
	for k in 28:
		var a := TAU * k / 28.0
		var b := TAU * (k + 1) / 28.0
		rod("son", xf * Vector3(cos(a) * r, sin(a) * r, 0), xf * Vector3(cos(b) * r, sin(b) * r, 0), w, c, 5)

func hangings() -> void:
	# áp phích, bảng ghim, nền tờ lịch trên tường sau
	pic(Transform3D(Basis(Vector3.BACK, 0.02), Vector3(-1.78, 1.68, -D + 0.006)), Vector2(0.27, 0.34), Vector2i(0, 0))
	M = "go"
	bx(Vector3(-1.12, 1.72, -D + 0.012), Vector3(0.37, 0.53, 0.02), Color("#d59a6c"), 0, 0.004, "z")
	pic(Transform3D(Basis(), Vector3(-1.12, 1.72, -D + 0.0235)), Vector2(0.168, 0.248), Vector2i(3, 2))
	# dây phơi
	rod("son", Vector3(1.16, 2.3, -D + 0.24), Vector3(W, 2.34, -D + 0.24), 0.004, Color("#4d6fa8"), 6)
	var cols := [Color("#ee7a1e"), Color("#efe7d2"), Color("#3f74b4"), Color("#56636f")]
	for k in 4:
		var cx := 1.36 + k * 0.29
		var cl: Color = cols[k]
		rod("go", Vector3(cx - 0.12, 2.19, -D + 0.24), Vector3(cx, 2.25, -D + 0.24), 0.006, Color("#e0aa78"), 6)
		rod("go", Vector3(cx + 0.12, 2.19, -D + 0.24), Vector3(cx, 2.25, -D + 0.24), 0.006, Color("#e0aa78"), 6)
		rod("son", Vector3(cx, 2.25, -D + 0.24), Vector3(cx, 2.32, -D + 0.24), 0.004, Color("#8d9294"), 5)
		add("vai", func(t: MeshKit) -> void:
			var xf := Transform3D(Basis(Vector3.UP, 0.12 * sin(k * 2.0)), Vector3(cx, 1.68, -D + 0.24))
			t.loft(xf, [[0.0, 0.125, 0.036, 0.0], [0.02, 0.128, 0.04, 0.0], [0.25, 0.12, 0.036, 0.0], [0.42, 0.128, 0.032, 0.0], [0.5, 0.1, 0.026, 0.0], [0.535, 0.045, 0.022, 0.0], [0.53, 0.036, 0.014, 0.0]], cl, 30, 0.0, 0.8)
			for s: float in [-1.0, 1.0]:
				t.limb(xf, Vector3(0.1 * s, 0.46, 0), Vector3(0.165 * s, 0.26 if k % 2 else 0.05, 0.004), 0.042, 0.036, cl.darkened(0.05), 14)
			if k == 0:      # vạch phản quang của áo xe ôm
				t.loft(xf, [[0.2, 0.123, 0.039, 0.0], [0.235, 0.122, 0.039, 0.0]], Color("#f4f0dc"), 30, 0.0, 0.8))
	# đèn chùm hạt treo dọc tường sau và bóng đèn giữa phòng
	var pts := Room.fairy()
	for i in pts.size() - 1: rod("son", pts[i], pts[i + 1], 0.0025, Color("#3d4a3c"), 4)
	rod("son", Vector3(0.12, 2.8, 0.05), Vector3(0.12, 2.2, 0.05), 0.005, Color("#2c2a2a"), 6)
	add("son", func(t: MeshKit) -> void: t.loft(Transform3D(Basis(), Room.LAMP + Vector3(0, 0.03, 0)), [[0.0, 0.17, 0.17, 0.0], [0.004, 0.172, 0.172, 0.0], [0.05, 0.11, 0.11, 0.0], [0.1, 0.045, 0.045, 0.0], [0.14, 0.03, 0.03, 0.0]], Color("#4d8278"), 32, 0.0, 1.0))
	add("son", func(t: MeshKit) -> void: t.loft(Transform3D(Basis(), Room.LAMP + Vector3(0, 0.028, 0)), [[0.0, 0.169, 0.169, 0.0], [0.05, 0.106, 0.106, 0.0], [0.09, 0.04, 0.04, 0.0]], Color("#fff4dc"), 32, 0.0, 1.0, true))

# ---------------------------------------------------------------- xuất
func export_all() -> void:
	var mesh := ArrayMesh.new()
	var names := kits.keys()
	for k in names:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = kits[k].v
		arr[Mesh.ARRAY_NORMAL] = kits[k].n
		arr[Mesh.ARRAY_COLOR] = kits[k].c
		arr[Mesh.ARRAY_TEX_UV] = kits[k].uv
		var st := SurfaceTool.new()
		st.create_from_arrays(arr)
		st.index()
		st.commit(mesh)
		mesh.surface_set_name(mesh.get_surface_count() - 1, k)
	print("mặt: ", mesh.surface_get_array_len(0), " trải bản đồ sáng…")
	var err := mesh.lightmap_unwrap(Transform3D(), bo.hat)
	for s in names.size(): mesh.surface_set_name(s, names[s])
	var hint := mesh.get_lightmap_size_hint()
	var out := StreamPeerBuffer.new()
	var n := 0
	var body := PackedFloat32Array()
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		var tint: Color = MATS[mesh.surface_get_name(s)][1]
		var ii: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for t in range(0, ii.size(), 3):
			var id := [ii[t], ii[t + 1], ii[t + 2]]
			for q in id: body.append_array(_f3(a[Mesh.ARRAY_VERTEX][q]))
			for q in id: body.append_array(_f3(a[Mesh.ARRAY_NORMAL][q]))
			for q in id: body.append_array([a[Mesh.ARRAY_TEX_UV2][q].x, a[Mesh.ARRAY_TEX_UV2][q].y])
			var c: Color = (a[Mesh.ARRAY_COLOR][id[0]].srgb_to_linear() * tint.srgb_to_linear())
			# dội sáng mạnh và nhạt màu hơn thật một chút để góc phòng khỏi tối bệt
			var g := c.get_luminance()
			body.append_array([0.36 + 0.5 * lerpf(c.r, g, 0.35), 0.36 + 0.5 * lerpf(c.g, g, 0.35), 0.35 + 0.5 * lerpf(c.b, g, 0.35), 1.0])
			n += 1
	for b in bake_only:
		for q in b[0]: body.append_array(_f3(q))
		for q in 3: body.append_array(_f3(b[1]))
		body.append_array([0, 0, 0, 0, 0, 0, b[2].r, b[2].g, b[2].b, 0])
		n += 1
	var f := FileAccess.open(dir + "/canh.bin", FileAccess.WRITE)
	f.store_32(n)
	f.store_buffer(body.to_byte_array())
	f.close()
	ResourceSaver.save(mesh, "res://assets/room/%s.res" % bo.ten, ResourceSaver.FLAG_COMPRESS)
	for k in bo.TIMES:
		var g := FileAccess.open(dir + "/den_%s.txt" % k, FileAccess.WRITE)
		g.store_string(lights(k))
		g.close()
	var h := FileAccess.open(dir + "/co.txt", FileAccess.WRITE)
	h.store_string("%d %d" % [hint.x, hint.y])
	h.close()
	print("lỗi trải: ", err, "; tam giác ", n, "; bản đồ ", hint)

func _f3(p: Vector3) -> PackedFloat32Array:
	return PackedFloat32Array([p.x, p.y, p.z])

func lights(time: String) -> String:
	var L := "grid %d %d %d %s %s\n" % [bo.GN.x, bo.GN.y, bo.GN.z, _s(bo.G0), _s(bo.G1)]
	var win := func(lo: Vector3, hi: Vector3) -> String: return "rect %s %s %s %s %s\n" % [_s(Vector3(WX.x, WY.x, ZO)), _s(Vector3(WX.y - WX.x, 0, 0)), _s(Vector3(0, WY.y - WY.x, 0)), _s(lo), _s(hi)]
	# ánh hắt từ phía hành lang, sau lưng máy quay
	var hall := func(c: Vector3) -> String: return "rect %s %s %s %s %s\n" % [_s(Vector3(1.6, 0.4, F - 0.05)), _s(Vector3(-2.6, 0, 0)), _s(Vector3(0, 1.8, 0)), _s(c), _s(c)]
	match time:
		"sang":
			var sd := Room.SUN.normalized()
			L += "sun %s 10 7.9 5.6 0.016\n" % _s(sd)
			L += win.call(Vector3(26, 23, 18), Vector3(25, 26, 27)) + hall.call(Vector3(2.9, 2.85, 2.8))
		"toi":
			L += "ball %s 8.3 7.0 5.2 0.05\n" % _s(Room.LAMP)
			L += win.call(Vector3(0.5, 0.6, 1.1), Vector3(0.6, 0.9, 2.1)) + hall.call(Vector3(0.36, 0.28, 0.2))
			for p in Room.fairy_bulbs(): L += "pt %s 0.07 0.045 0.022\n" % _s(p + Vector3(0, -0.012, 0.035))
		"dem":
			L += "sun %s 4.0 5.0 7.4 0.04\n" % _s(Room.MOON.normalized())
			L += win.call(Vector3(2.0, 2.6, 4.2), Vector3(2.1, 3.0, 5.4)) + hall.call(Vector3(0.8, 0.85, 1.05))
			for p in Room.fairy_bulbs(): L += "pt %s 0.06 0.036 0.015\n" % _s(p + Vector3(0, -0.012, 0.035))
	return L

func _s(p: Vector3) -> String:
	return "%.5f %.5f %.5f" % [p.x, p.y, p.z]

func pack() -> void:
	var wh := FileAccess.get_file_as_string(dir + "/co.txt").split(" ")
	var w := int(wh[0])
	var h := int(wh[1])
	for k in bo.TIMES:
		var raw := FileAccess.get_file_as_bytes(dir + "/sang_%s.f32" % k).to_float32_array()
		var img := Image.create(w, h, false, Image.FORMAT_RGB8)
		var mx: float = bo.TIMES[k].max
		var data := PackedByteArray()
		data.resize(w * h * 3)
		for i in range(0, w * h * 3, 3):
			var top := maxf(raw[i], maxf(raw[i + 1], raw[i + 2])) / mx      # chỗ quá sáng thì hạ đều ba màu, giữ đúng sắc
			var s := 1.0 / (mx * maxf(top, 1.0))
			for j in 3: data[i + j] = int(clampf(pow(maxf(raw[i + j], 0.0) * s, 1.0 / 2.4) * 255.0 + 0.5, 0.0, 255.0))
		img = Image.create_from_data(w, h, false, Image.FORMAT_RGB8, data)
		img.save_png("res://assets/room/%s_%s.png" % [bo.ten, k])
		var pb := FileAccess.get_file_as_bytes(dir + "/luoi_%s.f32" % k).to_float32_array()
		var g: Vector3i = bo.GN
		var b := PackedFloat32Array()      # mọi lát xếp dọc: 4 hệ số × chiều sâu
		for c in 4:
			for i in g.x * g.y * g.z: b.append_array([pb[i * 12 + c * 3], pb[i * 12 + c * 3 + 1], pb[i * 12 + c * 3 + 2], 1.0])
		var im := Image.create_from_data(g.x, g.y * g.z * 4, false, Image.FORMAT_RGBAF, b.to_byte_array())
		im.convert(Image.FORMAT_RGBAH)
		ResourceSaver.save(im, "res://assets/room/%s%s.res" % [bo.luoi, k], ResourceSaver.FLAG_COMPRESS)
	print("đã gói")
