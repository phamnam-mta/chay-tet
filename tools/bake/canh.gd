extends "res://tools/bake/phong.gd"
## Dựng các cảnh quán cơm, phở, lẩu, trà đá và bếp quê thành lưới có bản đồ sáng (chạy qua lam_canh.sh).
## Chỗ đứng của người theo đúng scripts/world/stage.gd.

const Sets := preload("res://scripts/world/set_data.gd")
var ten := ""

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	dir = a[0]
	ten = a[2]
	var d: Dictionary = Sets.SETS[ten]
	bo = {"ten": "canh_" + ten, "luoi": "luoi_%s_" % ten, "TIMES": {"a": d}, "GN": d.GN, "G0": d.G0, "G1": d.G1, "hat": d.hat}
	rng.seed = hash(ten)
	if a[1] == "xuat":
		call("_" + ten)
		export_all()
	else:
		pack()
	quit()

func lights(_t: String) -> String:
	return "grid %d %d %d %s %s\n" % [bo.GN.x, bo.GN.y, bo.GN.z, _s(bo.G0), _s(bo.G1)] + call("_den_" + ten)

# ---------------------------------------------------------------- dụng cụ
const BIEN := {"pho": Rect2(0, 0, 2048, 320), "lau": Rect2(0, 320, 2048, 320), "com": Rect2(0, 640, 2048, 320), "gia_pho": Rect2(0, 960, 512, 560), "gia_com": Rect2(512, 960, 512, 560), "gia_lau": Rect2(1024, 960, 512, 560),
	"tet": Rect2(1536, 960, 512, 560), "cung_chuc": Rect2(0, 1520, 1024, 264), "tra_da": Rect2(1024, 1520, 512, 264), "bia": Rect2(1536, 1520, 512, 264), "nui": Rect2(512, 1784, 512, 264), "nha": Rect2(1024, 1784, 512, 264), "cam_do": Rect2(1536, 1784, 512, 264)}

func bien(xf: Transform3D, w: float, what: String, h: float = -1.0) -> void:
	## Tấm biển rộng w, quay mặt về +Z của xf.
	var r: Rect2 = BIEN[what]
	if h < 0.0: h = w * r.size.y / r.size.x
	var keep := M
	M = "bien"
	var a := (r.position + Vector2.ONE * 3.0) / 2048.0
	var b := (r.end - Vector2.ONE * 3.0) / 2048.0
	quad(xf * Vector3(-w * 0.5, -h * 0.5, 0), xf * Vector3(w * 0.5, -h * 0.5, 0), xf * Vector3(w * 0.5, h * 0.5, 0), xf * Vector3(-w * 0.5, h * 0.5, 0), Color.WHITE,
		[Vector2(a.x, b.y), b, Vector2(b.x, a.y), a])
	M = keep

func at(p: Vector3, yaw: float = 0.0, s: float = 1.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), p)

func an(kind: String, p: Vector3, yaw: float = 0.0, s: float = 1.0) -> void:
	add("son", func(t: MeshKit) -> void: Food.put(t, kind, at(p, yaw, s)))

func ghe(p: Vector3, c: Color, yaw: float = 0.0, h: float = 0.32) -> void:
	add("son", func(t: MeshKit) -> void: Food.stool(t, at(p, yaw), c, h))

func ban(p: Vector3, s: Vector2, h: float, c: Color, metal: bool = true, yaw: float = 0.0) -> void:
	add("son" if metal else "go", func(t: MeshKit) -> void: Food.table(t, at(p, yaw), s, h, c, metal))

func xe(p: Vector3, yaw: float, c: Color) -> void:
	Models.detail = 0.7
	var m := Models.scooter(c, false)
	add("son", func(t: MeshKit) -> void: t.add_arrays(m, at(p, yaw)))
	Models.detail = 1.0

func lon(m: String, p: Vector3, pr: Array, c: Color, seg: int = 28, trong: bool = false) -> void:
	## Vật tròn xoay: pr = [[cao, bán kính], …]
	var a := []
	for q in pr: a.append([q[0], q[1], q[1], 0.0])
	add(m, func(t: MeshKit) -> void:
		t.khuon = true
		t.loft(at(p), a, c, seg, 0.0, 1.0, trong)
		t.khuon = false)

func nen_dat(x0: float, x1: float, z0: float, z1: float, m: String, c: Color, y: float = 0.0) -> void:
	## Nền chia ô để cong vênh một chút, chỗ mòn chỗ bẩn.
	M = m
	var nx := int((x1 - x0) / 0.6)
	var nz := int((z1 - z0) / 0.6)
	for j in nz:
		for i in nx:
			var q := []
			for w in [[0, 1], [1, 1], [1, 0], [0, 0]]:
				q.append(Vector3(lerpf(x0, x1, float(i + w[0]) / nx), y, lerpf(z0, z1, float(j + w[1]) / nz)))
			var s := 0.93 + 0.07 * sin(i * 1.7 + j * 0.9) * sin(j * 1.3)
			quad(q[0], q[1], q[2], q[3], Color(c.r * s, c.g * s, c.b * s))

func bat(x0: float, x1: float, a: Vector2, b: Vector2, c1: Color, c2: Color, soc: int) -> void:
	## Mái bạt sọc căng từ (y, z) a ra b, mép rủ riềm.
	sheet("vai", soc * 3, 10, func(u: float, v: float) -> Vector3:
		return Vector3(lerpf(x0, x1, u), lerpf(a.x, b.x, v) - 0.07 * sin(v * PI) - 0.018 * absf(sin(u * PI * 4.0)) * v, lerpf(a.y, b.y, v)),
		func(u: float, _v: float) -> Color: return c1 if int(u * soc) % 2 == 0 else c2)
	sheet("vai", soc * 6, 2, func(u: float, v: float) -> Vector3:
		return Vector3(lerpf(x0, x1, u), b.x - 0.018 * absf(sin(u * PI * 4.0)) - v * (0.11 + 0.035 * absf(sin(u * soc * PI))), b.y + 0.004 + 0.012 * sin(u * 40.0) * v),
		func(u: float, _v: float) -> Color: return c1 if int(u * soc) % 2 == 0 else c2)

func bong(p: Vector3, y1: float, c: Color = Color("#3f6f66")) -> void:
	## Bóng đèn treo có chao, p là tâm bóng.
	rod("son", p + Vector3(0, 0.06, 0), Vector3(p.x, y1, p.z), 0.004, Color("#242424"), 5)
	lon("son", p + Vector3(0, 0.02, 0), [[0.0, 0.135], [0.004, 0.137], [0.045, 0.085], [0.080, 0.036], [0.110, 0.022], [0.112, 0.001]], c, 26)
	lon("son", p + Vector3(0, 0.018, 0), [[0.0, 0.134], [0.043, 0.081], [0.074, 0.030]], Color("#fff4dc"), 26, true)

func long_den(p: Vector3, r: float, c: Color) -> void:
	add("son", func(t: MeshKit) -> void: t.lantern(p, r, c))
	rod("son", p + Vector3(0, r * 0.8, 0), p + Vector3(0, r * 0.8 + 0.25, 0), 0.003, Color("#3a2a20"), 4)

func ket_bia(p: Vector3, yaw: float, c: Color) -> void:
	M = "son"
	var xf := at(p, yaw)
	box(xf * Transform3D(Basis(), Vector3(0, 0.02, 0)), Vector3(0.42, 0.03, 0.30), c.darkened(0.2))
	for s: float in [-1.0, 1.0]:
		box(xf * Transform3D(Basis(), Vector3(0.205 * s, 0.13, 0)), Vector3(0.018, 0.25, 0.30), c)
		box(xf * Transform3D(Basis(), Vector3(0, 0.07, 0.145 * s)), Vector3(0.40, 0.12, 0.016), c)
		box(xf * Transform3D(Basis(), Vector3(0, 0.235, 0.145 * s)), Vector3(0.40, 0.045, 0.016), c)
	for i in 12: add("son", func(t: MeshKit) -> void: Food.put(t, "chai_bia", xf * Transform3D(Basis().scaled(Vector3.ONE * 0.98), Vector3((i % 4 - 1.5) * 0.095, 0.03, (i / 4 - 1) * 0.088))))

func chau(p: Vector3, r: float, c: Color, kind: String = "la") -> void:
	pot(p, r, c, kind)

func cot_den(p: Vector3, tay: Vector3) -> void:
	lon("son", p, [[0.0, 0.13], [0.30, 0.12], [0.34, 0.075], [3.9, 0.052], [3.9, 0.001]], Color("#5f6a6c"), 18)
	var pts: Array[Vector3] = [p + Vector3(0, 3.8, 0), p + Vector3(0, 4.0, 0) + tay * 0.25, p + Vector3(0, 4.05, 0) + tay * 0.75, p + tay + Vector3(0, 3.95, 0)]
	add("son", func(t: MeshKit) -> void: t.tube(Transform3D(), pts, [0.045, 0.035, 0.030, 0.028], Color("#5f6a6c"), 10, 4))
	lon("son", p + tay + Vector3(0, 3.74, 0), [[0.0, 0.19], [0.006, 0.192], [0.07, 0.12], [0.16, 0.04], [0.20, 0.001]], Color("#3f4a4c"), 24)

func goc_cay(p: Vector3, r: float, h: float, lean: Vector3) -> void:
	## Gốc cây già có bạnh, bồn gạch quanh gốc.
	var c := Color("#8a7560")
	add("nen", func(t: MeshKit) -> void:
		t.tube(at(p), [Vector3(0, -0.05, 0), Vector3(0, 0.35, 0), lean * 0.4 + Vector3(0, h * 0.4, 0), lean + Vector3(0, h, 0)] as Array[Vector3], [r * 1.55, r * 1.05, r * 0.86, r * 0.62], c, 26, 6)
		for i in 7:
			var a := i * 0.898 + 0.3
			var d := Vector3(cos(a), 0, sin(a))
			t.tube(at(p), [d * r * 0.5 + Vector3(0, r * 1.7, 0), d * r * 1.15 + Vector3(0, r * 0.75, 0), d * r * 1.9 + Vector3(0, 0.03, 0), d * r * 2.5 + Vector3(0, -0.06, 0)] as Array[Vector3], [r * 0.20, r * 0.34, r * 0.26, r * 0.16], c.darkened(0.06 * (i % 3)), 10, 4)
		for i in 9:
			var a := i * 0.7
			t.tube(at(p), [Vector3(cos(a) * r * 0.97, 0.25, sin(a) * r * 0.97), lean * 0.4 + Vector3(cos(a + 0.3) * r * 0.80, h * 0.42, sin(a + 0.3) * r * 0.80), lean + Vector3(cos(a + 0.5) * r * 0.55, h, sin(a + 0.5) * r * 0.55)] as Array[Vector3], [r * 0.15, r * 0.12, r * 0.08], c.lightened(0.04 * (i % 2)), 7, 5))
	M = "do"
	var s := r * 2.9
	for q in [[Vector3(0, 0.09, s), Vector3(s * 2.0 + 0.12, 0.18, 0.12)], [Vector3(0, 0.09, -s), Vector3(s * 2.0 + 0.12, 0.18, 0.12)], [Vector3(s, 0.09, 0), Vector3(0.12, 0.18, s * 2.0 - 0.12)], [Vector3(-s, 0.09, 0), Vector3(0.12, 0.18, s * 2.0 - 0.12)]]:
		bx(p + q[0], q[1], Color(1, 0.95, 0.9))
	M = "nen"
	quad(p + Vector3(-s, 0.10, s), p + Vector3(s, 0.10, s), p + Vector3(s, 0.10, -s), p + Vector3(-s, 0.10, -s), Color("#6b5138"))
	for i in 14:
		var a := rng.randf() * TAU
		leaf(p + Vector3(cos(a) * s * 0.75, 0.10, sin(a) * s * 0.75), Vector3(cos(a * 3.0) * 0.05, 0.10 + rng.randf() * 0.08, sin(a * 3.0) * 0.05), 0.010, Color("#5f8a3f"), 0.3)

func quang(p: Vector3, n: int = 7) -> void:
	## Rác nhỏ dưới đất cho thật: giấy ăn, vỏ lạc, lá khô.
	for i in n:
		var q := p + Vector3(rng.randf_range(-1, 1), 0.006, rng.randf_range(-1, 1)) * Vector3(1.1, 1, 0.8)
		if i % 3 == 0: soft("vai", Transform3D(Basis.from_euler(Vector3(rng.randf(), rng.randf() * TAU, rng.randf())), q + Vector3(0, 0.012, 0)), Vector3(0.055, 0.030, 0.045), Color("#f2eee4"), 0.8, 9, 5)
		else: leaf(q, Vector3(rng.randf_range(-1, 1), 0.12, rng.randf_range(-1, 1)).normalized() * 0.075, 0.022, Color("#a8682c").lerp(Color("#c9a040"), rng.randf()), 0.4)

func via_he(x0: float, x1: float, z1: float) -> void:
	nen_dat(x0, x1, -4.0, z1, "via", Color(1, 0.98, 0.95))
	M = "nen"
	for i in int(x1 - x0): bx(Vector3(x0 + i + 0.5, -0.075, -4.08), Vector3(0.985, 0.17, 0.17), Color("#b5afa4"), 0, 0.02, "yz")

# ---------------------------------------------------------------- quán cơm bụi dưới gầm cầu vượt, trưa
func _com() -> void:
	nen_dat(-5.4, 4.8, -4.2, 3.6, "nen", Color("#b4b3ae"))
	# trụ cầu, mặt cầu che trên đầu
	for x in [-4.7, 4.4]:
		lon("nen", Vector3(x, 0, -2.9), [[0.0, 0.70], [0.30, 0.70], [0.34, 0.60], [4.7, 0.60]], Color("#c2bcb0"), 30)
		lon("son", Vector3(x, 0, -2.9), [[0.34, 0.604], [0.62, 0.604]], Color("#e0b83a"), 30)
		lon("son", Vector3(x, 0, -2.9), [[0.62, 0.604], [0.90, 0.604]], Color("#2d2d2f"), 30)
	for q in [[Vector3(-14, 4.75, -4.9), Vector3(14, 4.75, -4.9), Vector3(14, 4.75, 1.9)], [Vector3(-14, 4.75, -4.9), Vector3(14, 4.75, 1.9), Vector3(-14, 4.75, 1.9)]]: bake_only.append([q, Vector3(0, -1, 0), Color(0.48, 0.5, 0.5)])
	bien(at(Vector3(-4.28, 1.55, -2.43), 0.72), 0.5, "cam_do")
	# quầy cơm
	var K0 := Vector3(1.7, 0, -1.5)
	M = "men"
	bx(K0 + Vector3(0, 0.44, 0), Vector3(1.9, 0.88, 0.66), Color("#9fc4d6"), 0, 0.01)
	M = "son"
	bx(K0 + Vector3(0, 0.90, 0), Vector3(2.04, 0.04, 0.80), Color("#cdd2d4"), 0, 0.01)
	bx(K0 + Vector3(0, 0.70, 0.336), Vector3(1.9, 0.05, 0.012), Color("#c4342c"))
	var mon := ["thit", "dau", "rau", "ca", "trung", "canh"]
	for i in 6:
		var p := K0 + Vector3(-0.66 + (i % 3) * 0.50, 0.92, -0.16 + (i / 3) * 0.32)
		bx(p + Vector3(0, 0.024, 0), Vector3(0.46, 0.048, 0.29), Color("#dfe3e6"), 0, 0.008)
		bx(p + Vector3(0, 0.0495, 0), Vector3(0.43, 0.004, 0.26), Color("#8f979b"), 0, 0.0)
		add("son", _khay.bind(p, i, mon))
		if i % 2 == 0: rod("son", p + Vector3(0.10, 0.07, 0.02), p + Vector3(0.22, 0.20, 0.10), 0.006, Color("#c9cdd0"), 7)
	# tủ kính chắn phía trước, khay đũa, chồng đĩa, nồi cơm to
	for x in [-0.98, 0.98]:
		for z in [-0.34, 0.36]: rod("son", K0 + Vector3(x, 0.92, z), K0 + Vector3(x, 1.30, z), 0.010, Color("#aeb5b8"))
		rod("son", K0 + Vector3(x, 1.30, -0.34), K0 + Vector3(x, 1.30, 0.36), 0.010, Color("#aeb5b8"))
	for z in [-0.34, 0.36]: rod("son", K0 + Vector3(-0.98, 1.30, z), K0 + Vector3(0.98, 1.30, z), 0.010, Color("#aeb5b8"))
	for i in 9: lon("son", K0 + Vector3(0.82, 0.92 + i * 0.009, 0.16), [[0.0, 0.062], [0.014, 0.106], [0.016, 0.106], [0.010, 0.07], [0.009, 0.001]], Color("#f4efe4"), 22)
	an("tang", K0 + Vector3(0.84, 0.92, -0.14))
	lon("son", Vector3(3.05, 0, -1.55), [[0.0, 0.27], [0.02, 0.29], [0.40, 0.30], [0.42, 0.315], [0.44, 0.30], [0.47, 0.22], [0.49, 0.08], [0.53, 0.05], [0.535, 0.001]], Color("#c9cdcf"), 32)
	bx(Vector3(3.05, -0.0 + 0.0, -1.55) + Vector3(0, 0.0, 0), Vector3(0.7, 0.03, 0.7), Color("#8a5a34"))
	# khung biển
	for x in [0.66, 2.74]: rod("son", Vector3(x, 0, -1.90), Vector3(x, 2.35, -1.90), 0.022, Color("#6f7a80"), 10)
	bien(at(Vector3(1.7, 2.02, -1.872)), 2.06, "com", 0.40)
	M = "son"
	bx(Vector3(1.7, 2.02, -1.89), Vector3(2.12, 0.46, 0.03), Color("#8a1f18"), 0, 0.006, "Z")
	bien(at(Vector3(0.46, 0.60, -1.02), -0.35) * Transform3D(Basis(Vector3.RIGHT, -0.16), Vector3.ZERO), 0.46, "gia_com")
	M = "go"
	box(at(Vector3(0.455, 0.60, -1.045), -0.35) * Transform3D(Basis(Vector3.RIGHT, -0.16), Vector3.ZERO), Vector3(0.52, 0.56, 0.025), Color("#b98a5c"))
	for s in [-0.2, 0.2]: rod("go", Vector3(0.46 + s * 0.94, 0.0, -0.92 + s * 0.34), Vector3(0.46 + s * 0.94, 0.75, -1.06 + s * 0.34), 0.014, Color("#b98a5c"))
	# bàn ghế
	var xanh := Color("#2f7ed0")
	var dok := Color("#d8382e")
	ban(Vector3(-0.35, 0, 0.35), Vector2(0.9, 0.6), 0.56, xanh)
	ghe(Vector3(-0.35, 0, -0.3), dok)
	ghe(Vector3(0.55, 0, 0.35), dok, 0.4)
	ban(Vector3(-2.0, 0, -0.3), Vector2(0.8, 0.55), 0.56, xanh)
	ghe(Vector3(-2.0, 0, -0.95), xanh, 0.2)
	ghe(Vector3(-2.75, 0, -0.25), dok, 0.7)
	ban(Vector3(-0.75, 0, -2.25), Vector2(0.8, 0.55), 0.56, xanh, true, 0.12)
	for q in [Vector3(-1.45, 0, -2.2), Vector3(-0.05, 0, -2.35), Vector3(-0.7, 0, -2.95)]: ghe(q, dok if q.x < -0.5 else Color("#e8b43a"), q.x)
	for i in 5: ghe(Vector3(3.55, i * 0.055, -0.75), [dok, xanh][i % 2], i * 0.1)
	for q in [Vector3(-0.68, 0.574, 0.55), Vector3(-2.30, 0.574, -0.12), Vector3(-1.02, 0.574, -2.08)]:
		an("tang", q)
		an("tuong", q + Vector3(0.0, 0, -0.10))
		an("giay", q + Vector3(0.14, 0, 0.02), 0.2)
	# thùng đá, xô chậu, rổ rau, két nước ngọt
	M = "son"
	bx(Vector3(0.30, 0.20, -2.75), Vector3(0.62, 0.40, 0.40), Color("#3f7fb5"), 0.08, 0.03)
	bx(Vector3(0.30, 0.425, -2.75), Vector3(0.65, 0.06, 0.43), Color("#eef2f4"), 0.08, 0.02)
	lon("son", Vector3(2.55, 0, -0.62), [[0.0, 0.17], [0.20, 0.24], [0.215, 0.25], [0.21, 0.235], [0.05, 0.165], [0.05, 0.001]], Color("#d9574a"), 26)
	add("son", func(t: MeshKit) -> void:
		var g := RandomNumberGenerator.new()
		Food._greens(t, at(Vector3(2.55, 0.10, -0.62), 0.0, 2.2), g, 0.085, 60, 0.045))
	ket_bia(Vector3(3.55, 0, -1.55), 0.1, Color("#c4342c"))
	ket_bia(Vector3(3.55, 0.26, -1.55), 0.0, Color("#c4342c"))
	xe(Vector3(-3.35, 0, -1.9), 1.9, Color("#c83a2c"))
	xe(Vector3(-2.75, 0, -3.25), 1.75, Color("#2a4f9a"))
	quang(Vector3(-0.6, 0, -0.6), 14)
	chau(Vector3(-4.35, 0, -1.75), 0.15, Color("#b5573a"))

func _khay(t: MeshKit, p: Vector3, i: int, mon: Array) -> void:
	## Một khay thức ăn trong quầy cơm.
	var g := RandomNumberGenerator.new()
	g.seed = i
	var xf := at(p + Vector3(0, 0.046, 0))
	for h in [-0.115, 0.0, 0.115]:
		var x2 := xf * Transform3D(Basis(), Vector3(h, 0, 0))
		match mon[i]:
			"thit": Food._chunks(t, x2, g, 0.075, 16, Vector3(0.022, 0.014, 0.017), [Color("#a4521f"), Color("#8a3d18"), Color("#c47a3a")], 0.018)
			"dau": Food._chunks(t, x2, g, 0.075, 12, Vector3(0.024, 0.015, 0.020), [Color("#e2a94a"), Color("#d6602a"), Color("#d99a3c")], 0.014)
			"rau": Food._greens(t, x2, g, 0.080, 44, 0.022)
			"canh": Food._greens(t, x2, g, 0.075, 26, 0.012); Food._chunks(t, x2, g, 0.07, 6, Vector3(0.016, 0.008, 0.012), [Color("#d8452c")], 0.006)
			"trung": Food._egg(t, x2 * Transform3D(Basis(), Vector3(0, 0, 0.02)), g); Food._egg(t, x2 * Transform3D(Basis(), Vector3(0.03, 0.01, -0.05)), g)
			"ca":
				for f in 3: t.sq(x2 * Transform3D(Basis(Vector3.UP, 0.2 * f - 0.2), Vector3(0, 0.018 + 0.006 * f, (f - 1) * 0.066)), Vector3(0.052, 0.014, 0.024), 0.9, Color("#b06a2a").lerp(Color("#d99a4a"), 0.3 * f), 16, 7)

func _den_com() -> String:
	return "sun %s 11 10.2 8.8 0.012\n" % _s(Vector3(-0.50, -1.0, 0.62).normalized()) \
		+ "rect %s %s %s %s %s\n" % [_s(Vector3(-14, 9, 2.2)), _s(Vector3(28, 0, 0)), _s(Vector3(0, 0, 12)), _s(Vector3(3.3, 3.9, 4.5)), _s(Vector3(3.3, 3.9, 4.5))] \
		+ "rect %s %s %s %s %s\n" % [_s(Vector3(-13, 0.2, -9)), _s(Vector3(26, 0, 0)), _s(Vector3(0, 5.0, 0)), _s(Vector3(3.6, 3.7, 3.6)), _s(Vector3(3.8, 4.3, 4.8))]

# ---------------------------------------------------------------- quán phở vỉa hè, chập tối
func _pho() -> void:
	via_he(-5.4, 4.6, 3.4)
	# mặt nhà phía sau quầy: chân ốp men, trên quét vôi
	var z := -2.30
	M = "men"
	quad(Vector3(-0.05, 0.0, z), Vector3(4.4, 0.0, z), Vector3(4.4, 1.25, z), Vector3(-0.05, 1.25, z), Color("#dfeee6"))
	M = "voi"
	quad(Vector3(-0.05, 1.25, z), Vector3(4.4, 1.25, z), Vector3(4.4, 3.4, z), Vector3(-0.05, 3.4, z), Color("#e9c983"))
	quad(Vector3(-0.05, 0, z - 1.4), Vector3(-0.05, 0, z), Vector3(-0.05, 3.4, z), Vector3(-0.05, 3.4, z - 1.4), Color("#d9b56e"))
	M = "go"
	bx(Vector3(2.2, 1.255, z + 0.012), Vector3(4.5, 0.03, 0.025), Color("#a8643c"))
	bien(at(Vector3(1.75, 2.78, z + 0.075)), 3.3, "pho", 0.52)
	M = "son"
	bx(Vector3(1.75, 2.78, z + 0.035), Vector3(3.36, 0.58, 0.07), Color("#8a1f18"), 0, 0.006, "Z")
	bien(at(Vector3(0.62, 1.72, z + 0.012)), 0.62, "gia_pho")
	bien(at(Vector3(3.35, 1.78, z + 0.012)), 0.50, "tet")
	bat(-0.15, 3.75, Vector2(2.46, z + 0.02), Vector2(2.20, -0.42), Color("#c9483a"), Color("#f0e2c2"), 11)
	for x in [-0.08, 3.68]: rod("son", Vector3(x, 0, -0.46), Vector3(x, 2.22, -0.46), 0.020, Color("#8d9498"), 10)
	rod("son", Vector3(-0.15, 2.20, -0.46), Vector3(3.75, 2.20, -0.46), 0.014, Color("#8d9498"), 8)
	# quầy inox ốp gạch
	var K0 := Vector3(1.9, 0, -1.35)
	M = "men"
	bx(K0 + Vector3(0, 0.42, 0), Vector3(1.86, 0.84, 0.66), Color("#f2efe4"), 0, 0.01)
	M = "son"
	bx(K0 + Vector3(0, 0.865, 0), Vector3(1.98, 0.05, 0.78), Color("#c3c9cc"), 0, 0.012)
	bx(K0 + Vector3(0, 0.63, 0.336), Vector3(1.86, 0.035, 0.012), Color("#b8232a"))
	# nồi nước dùng to, muôi, bếp
	var N0 := Vector3(1.38, 0.89, -1.35)
	lon("son", N0, [[0.0, 0.27], [0.02, 0.29], [0.40, 0.295], [0.415, 0.310], [0.43, 0.305], [0.42, 0.285], [0.33, 0.283], [0.33, 0.001]], Color("#d0d4d6"), 40)
	lon("son", N0 + Vector3(0, 0.335, 0), [[0.0, 0.282], [0.002, 0.15], [0.003, 0.001]], Color("#b98a4a"), 34)
	for i in 6: soft("son", at(N0 + Vector3(cos(i * 1.1) * 0.15, 0.338, sin(i * 1.1) * 0.15), i), Vector3(0.10, 0.045, 0.045), Color("#e6d2ae") if i % 2 else Color("#b5764a"), 0.9, 12, 7)
	for s: float in [-1.0, 1.0]: add("son", func(t: MeshKit) -> void: t.tube(at(N0), [Vector3(0.295 * s, 0.30, -0.06), Vector3(0.345 * s, 0.31, -0.04), Vector3(0.345 * s, 0.31, 0.04), Vector3(0.295 * s, 0.30, 0.06)] as Array[Vector3], [0.010, 0.011, 0.011, 0.010], Color("#a9b0b3"), 8, 4))
	rod("son", N0 + Vector3(0.10, 0.34, 0.08), N0 + Vector3(0.26, 0.66, 0.16), 0.008, Color("#c9cdd0"))
	# tủ kính bày thịt, bánh phở, hành
	var T0 := Vector3(2.42, 0.89, -1.35)
	M = "son"
	bx(T0 + Vector3(0, 0.015, 0), Vector3(0.80, 0.03, 0.46), Color("#e9ecec"))
	bx(T0 + Vector3(0, 0.47, 0), Vector3(0.82, 0.025, 0.48), Color("#c4342c"), 0, 0.008)
	for x in [-0.39, 0.39]:
		for zz in [-0.22, 0.22]: rod("son", T0 + Vector3(x, 0.03, zz), T0 + Vector3(x, 0.46, zz), 0.011, Color("#aeb5b8"))
	rod("son", T0 + Vector3(-0.38, 0.42, 0.0), T0 + Vector3(0.38, 0.42, 0.0), 0.007, Color("#aeb5b8"))
	for i in 4:      # tảng thịt chín treo móc
		var x := -0.27 + i * 0.18
		rod("son", T0 + Vector3(x, 0.42, 0), T0 + Vector3(x, 0.375, 0), 0.004, Color("#d9dcde"), 5)
		soft("son", Transform3D(Basis(Vector3.UP, i * 0.7), T0 + Vector3(x, 0.275, 0)), Vector3(0.115, 0.215, 0.085), [Color("#8f4a34"), Color("#b5694c"), Color("#7f3f2c"), Color("#c28a66")][i], 0.75, 18, 10)
	add("son", func(t: MeshKit) -> void:
		var g := RandomNumberGenerator.new()
		g.seed = 4
		for i in 3: Food._noodles(t, at(T0 + Vector3(-0.24 + i * 0.22, 0.03, 0.09), i, 1.1), g, 0.085, 44, Color("#f6efdf"), 0.050))
	for i in 7: lon("son", K0 + Vector3(0.0, 0.89 + i * 0.030, 0.23), [[0.0, 0.055], [0.05, 0.110], [0.085, 0.122], [0.088, 0.118], [0.05, 0.10], [0.02, 0.05], [0.02, 0.001]], Color("#f4efe4") if i % 2 else Color("#eee6d4"), 26)
	an("tang", K0 + Vector3(0.24, 0.89, 0.26))
	an("rau_song", K0 + Vector3(-0.90, 0.89, 0.24))
	an("chanh", K0 + Vector3(-0.68, 0.89, 0.30))
	# kệ sau quầy
	M = "go"
	bx(Vector3(2.35, 1.52, z + 0.11), Vector3(1.25, 0.03, 0.22), Color("#c48d58"))
	for i in 9: an(["tuong", "giam", "chai_bia"][i % 3], Vector3(1.82 + i * 0.13, 1.535, z + 0.11))
	# bàn ghế khách
	var inox := Color("#c6cccf")
	ban(Vector3(-0.4, 0, 0.3), Vector2(0.9, 0.6), 0.56, inox)
	ghe(Vector3(-0.4, 0, -0.35), Color("#2c7bd6"), 0.2)
	ghe(Vector3(0.42, 0, 0.42), Color("#d6342b"), 0.5)
	ban(Vector3(-2.1, 0, -0.5), Vector2(0.8, 0.55), 0.56, inox)
	for q in [Vector3(-2.1, 0, -1.1), Vector3(-2.75, 0, -0.45), Vector3(-1.62, 0, 0.02)]: ghe(q, Color("#d6342b") if q.x < -1.7 else Color("#2c7bd6"), q.x)
	ban(Vector3(-1.15, 0, -2.45), Vector2(0.8, 0.55), 0.56, inox, true, -0.1)
	for q in [Vector3(-1.75, 0, -2.4), Vector3(-0.55, 0, -2.6), Vector3(-1.1, 0, -3.0)]: ghe(q, Color("#d6342b"), q.x)
	for i in 6: ghe(Vector3(3.95, i * 0.055, -0.95), [Color("#d6342b"), Color("#2c7bd6")][i % 2], i * 0.1)
	for q in [Vector3(-0.74, 0.574, 0.48), Vector3(-2.38, 0.574, -0.34), Vector3(-1.42, 0.574, -2.30)]:
		an("tang", q)
		an("tuong", q + Vector3(0.0, 0, -0.10))
		an("giam", q + Vector3(0.085, 0, -0.055))
		an("chanh", q + Vector3(0.15, 0, 0.03))
	an("pho", Vector3(-2.02, 0.574, -0.72), 1.0)
	an("pho", Vector3(-2.30, 0.574, -0.56), 2.0)
	bong(Vector3(0.6, 2.05, -0.75), 2.3)
	bong(Vector3(-1.4, 2.20, -0.55), 3.4)
	bong(Vector3(2.5, 2.02, -1.1), 2.3)
	rod("son", Vector3(-3.95, 3.35, -2.8), Vector3(-0.05, 3.3, -2.3), 0.005, Color("#26262a"), 5)
	rod("son", Vector3(-1.4, 3.32, -2.47), Vector3(-1.4, 3.3, -0.55), 0.005, Color("#26262a"), 5)
	for x in [0.35, 1.65, 3.0]: long_den(Vector3(x, 1.92, -0.40), 0.10, Color("#d8262e"))
	# bên trái: gốc cây, xe dựng, chậu quất nhỏ
	goc_cay(Vector3(-4.25, 0, -2.9), 0.20, 3.6, Vector3(0.25, 0, 0.1))
	xe(Vector3(-3.25, 0, -2.15), 1.8, Color("#c83a2c"))
	xe(Vector3(-2.55, 0, -3.35), 1.7, Color("#3f5a6e"))
	lon("son", Vector3(0.72, 0, -1.95), [[0.0, 0.14], [0.02, 0.155], [0.42, 0.155], [0.48, 0.12], [0.50, 0.05], [0.56, 0.05], [0.565, 0.001]], Color("#3f6f9e"), 24)
	lon("son", Vector3(3.35, 0, -0.75), [[0.0, 0.19], [0.24, 0.26], [0.255, 0.27], [0.25, 0.25], [0.12, 0.215], [0.12, 0.001]], Color("#c9d0d3"), 26)
	for i in 5: lon("son", Vector3(3.30 + 0.03 * i, 0.13 + i * 0.022, -0.75), [[0.0, 0.05], [0.05, 0.11], [0.085, 0.12], [0.05, 0.10], [0.02, 0.001]], Color("#f4efe4"), 22)
	quang(Vector3(-0.8, 0, -0.5), 15)

func _den_pho() -> String:
	return "ball %s 5.4 4.25 2.80 0.05\n" % _s(Vector3(0.6, 2.05, -0.75)) + "ball %s 5.2 4.05 2.65 0.05\n" % _s(Vector3(-1.4, 2.20, -0.55)) + "ball %s 4.2 3.25 2.1 0.05\n" % _s(Vector3(2.5, 2.02, -1.1)) \
		+ "ball %s 9.0 5.6 2.6 0.10\n" % _s(Vector3(-4.6, 4.6, -4.6)) \
		+ "rect %s %s %s %s %s\n" % [_s(Vector3(-9, 7, -9)), _s(Vector3(18, 0, 0)), _s(Vector3(0, 0, 16)), _s(Vector3(0.20, 0.25, 0.44)), _s(Vector3(0.20, 0.25, 0.44))] \
		+ "rect %s %s %s %s %s\n" % [_s(Vector3(7, 0.3, 6)), _s(Vector3(-14, 0, 0)), _s(Vector3(0, 3.0, 0)), _s(Vector3(1.75, 1.38, 1.02)), _s(Vector3(1.05, 0.90, 0.82))]

# ---------------------------------------------------------------- quán lẩu dê đầu ngõ
func _lau() -> void:
	M = "gach"
	quad(Vector3(-3.6, 0, 3.2), Vector3(3.8, 0, 3.2), Vector3(3.8, 0, -2.55), Vector3(-3.6, 0, -2.55), Color(1.0, 0.97, 0.92))
	var z := -2.55
	var kem := Color("#edcf92")
	var xanh := Color("#4f8a72")
	M = "voi"
	quad(Vector3(-3.6, 0, z), Vector3(3.8, 0, z), Vector3(3.8, 1.0, z), Vector3(-3.6, 1.0, z), xanh)
	quad(Vector3(-3.6, 1.0, z), Vector3(3.8, 1.0, z), Vector3(3.8, 3.5, z), Vector3(-3.6, 3.5, z), kem)
	quad(Vector3(-3.6, 0, 3.2), Vector3(-3.6, 0, z), Vector3(-3.6, 1.0, z), Vector3(-3.6, 1.0, 3.2), xanh)
	quad(Vector3(-3.6, 1.0, 3.2), Vector3(-3.6, 1.0, z), Vector3(-3.6, 3.5, z), Vector3(-3.6, 3.5, 3.2), kem)
	M = "go"
	bx(Vector3(0.1, 1.01, z + 0.012), Vector3(7.4, 0.045, 0.024), Color("#b06a42"))
	bx(Vector3(-3.588, 1.01, 0.3), Vector3(0.024, 0.045, 5.7), Color("#b06a42"))
	bx(Vector3(0.1, 0.06, z + 0.012), Vector3(7.4, 0.12, 0.024), Color("#8a5236"))
	bien(at(Vector3(0, 2.62, z + 0.075)), 3.9, "lau", 0.56)
	M = "son"
	bx(Vector3(0, 2.62, z + 0.035), Vector3(3.98, 0.62, 0.07), Color("#143f2a"), 0, 0.006, "Z")
	bien(at(Vector3(1.35, 1.68, z + 0.014)), 0.70, "gia_lau")
	bien(at(Vector3(-0.72, 1.78, z + 0.014), 0, 1), 1.30, "cung_chuc")
	bien(at(Vector3(2.55, 1.75, z + 0.014)), 0.80, "bia")
	bien(at(Vector3(-3.586, 1.85, -0.3), PI * 0.5), 0.95, "nui")
	bien(at(Vector3(-3.586, 1.80, 1.2), PI * 0.5), 0.5, "tet")
	# tủ mát đựng bia ở góc
	var F0 := Vector3(-3.15, 0, -2.14)
	M = "son"
	bx(F0 + Vector3(0, 0.95, -0.02), Vector3(0.74, 1.9, 0.60), Color("#d7dedd"), 0, 0.02)
	bx(F0 + Vector3(0, 0.98, 0.285), Vector3(0.62, 1.45, 0.012), Color("#3f6a7a"), 0, 0.004)
	bx(F0 + Vector3(0, 1.80, 0.285), Vector3(0.70, 0.16, 0.02), Color("#c4342c"), 0, 0.006)
	for j in 4:
		bx(F0 + Vector3(0, 0.33 + j * 0.34, 0.296), Vector3(0.60, 0.012, 0.012), Color("#e9ecec"), 0, 0.0)
		for i in 7: an("chai_bia", F0 + Vector3(-0.25 + i * 0.083, 0.337 + j * 0.34, 0.300), 0, 0.98)
	rod("son", F0 + Vector3(0.29, 0.7, 0.32), F0 + Vector3(0.29, 1.25, 0.32), 0.012, Color("#b9c0c2"))
	# quầy nhỏ có bom bia
	M = "go"
	bx(Vector3(-1.95, 0.45, -2.28), Vector3(1.0, 0.90, 0.42), Color("#b98052"), 0, 0.01)
	bx(Vector3(-1.95, 0.915, -2.28), Vector3(1.08, 0.04, 0.50), Color("#e0ac76"), 0, 0.01)
	lon("son", Vector3(-1.65, 0.935, -2.28), [[0.0, 0.14], [0.02, 0.155], [0.10, 0.155], [0.12, 0.165], [0.14, 0.155], [0.30, 0.155], [0.32, 0.165], [0.34, 0.155], [0.42, 0.15], [0.44, 0.12], [0.44, 0.001]], Color("#b9bfc2"), 28)
	for i in 6: an("bia", Vector3(-2.35 + (i % 3) * 0.10, 0.935, -2.36 + (i / 3) * 0.11))
	for q in [Vector3(3.15, 0, -2.18), Vector3(3.15, 0.265, -2.18), Vector3(3.15, 0.53, -2.18), Vector3(2.68, 0, -2.2)]: ket_bia(q, 0.03, Color("#2f7a4a") if q.y < 0.3 else Color("#c4342c"))
	# bàn của ba đứa
	ban(Vector3.ZERO, Vector2(1.15, 1.0), 0.5, Color("#c6cccf"))
	var y := 0.514
	an("noi_lau", Vector3(0, y, 0))
	an("thit_de", Vector3(0.36, y, 0.26))
	an("rau_song", Vector3(-0.33, y, 0.30), 0.4, 1.15)
	an("bun", Vector3(0.02, y, 0.36), 1.0)
	an("lac", Vector3(-0.40, y, -0.36))
	an("chanh", Vector3(0.22, y, 0.44))
	an("tang", Vector3(0.44, y, -0.38))
	an("tuong", Vector3(0.33, y, -0.42))
	for q in [Vector3(-0.42, y, -0.06), Vector3(0.0, y, -0.38), Vector3(0.42, y, -0.06)]:
		an("bat", q)
		an("muoi" if q.x < 0.0 else "mam", q + Vector3(0.0, 0, 0.12) if absf(q.x) > 0.1 else q + Vector3(0.13, 0, 0.0))
	for q in [[Vector3(-0.95, 0, -0.1), Color("#d6342b")], [Vector3(0, 0, -0.95), Color("#d6342b")], [Vector3(0.95, 0, -0.1), Color("#d6342b")], [Vector3(0.1, 0, 0.98), Color("#2c7bd6")]]: ghe(q[0], q[1], q[0].x)
	# bàn bên trong đã dọn
	ban(Vector3(-2.35, 0, 0.75), Vector2(0.9, 0.7), 0.5, Color("#c6cccf"), true, 0.1)
	for q in [Vector3(-3.05, 0, 0.7), Vector3(-2.3, 0, 0.05), Vector3(-2.35, 0, 1.45)]: ghe(q, Color("#2c7bd6"), q.z)
	an("tang", Vector3(-2.55, y, 0.75))
	an("giay", Vector3(-2.35, y, 0.80), 0.4)
	an("tuong", Vector3(-2.62, y, 0.62))
	ban(Vector3(2.55, 0, -0.55), Vector2(0.9, 0.7), 0.5, Color("#c6cccf"), true, -0.1)
	for q in [Vector3(3.2, 0, -0.5), Vector3(2.5, 0, 0.12)]: ghe(q, Color("#d6342b"), q.z)
	an("tang", Vector3(2.75, y, -0.55))
	an("giay", Vector3(2.45, y, -0.68), 0.4)
	bong(Vector3(-0.8, 2.12, -0.5), 3.4)
	bong(Vector3(1.0, 2.17, -0.6), 3.4)
	for i in 5: long_den(Vector3(-2.6 + i * 1.3, 2.18 - 0.05 * sin(i * 2.0), z + 0.32), 0.115, Color("#d8262e") if i % 2 == 0 else Color("#e8a52c"))
	chau(Vector3(2.15, 0, -2.25), 0.14, Color("#b5573a"))
	quang(Vector3(0.2, 0, 0.3), 8)
	for q in [[Vector3(3.8, 0, 3.2), Vector3(-3.6, 0, 3.2), Vector3(-3.6, 3.5, 3.2)], [Vector3(3.8, 0, 3.2), Vector3(-3.6, 3.5, 3.2), Vector3(3.8, 3.5, 3.2)]]: bake_only.append([q, Vector3(0, 0, -1), Color(0.6, 0.5, 0.38)])
	for q in [[Vector3(-3.6, 3.5, -2.55), Vector3(3.8, 3.5, -2.55), Vector3(3.8, 3.5, 3.2)], [Vector3(-3.6, 3.5, -2.55), Vector3(3.8, 3.5, 3.2), Vector3(-3.6, 3.5, 3.2)]]: bake_only.append([q, Vector3(0, -1, 0), Color(0.75, 0.68, 0.55)])

func _den_lau() -> String:
	return "ball %s 5.8 4.6 3.05 0.05\n" % _s(Vector3(-0.8, 2.12, -0.5)) + "ball %s 5.8 4.6 3.05 0.05\n" % _s(Vector3(1.0, 2.17, -0.6)) \
		+ "rect %s %s %s %s %s\n" % [_s(Vector3(2.8, 0.4, 3.1)), _s(Vector3(-5.6, 0, 0)), _s(Vector3(0, 2.4, 0)), _s(Vector3(1.7, 1.42, 1.08)), _s(Vector3(1.7, 1.42, 1.08))] \
		+ "rect %s %s %s %s %s\n" % [_s(Vector3(3.78, 0.2, -2.4)), _s(Vector3(0, 0, 5.4)), _s(Vector3(0, 2.6, 0)), _s(Vector3(0.20, 0.24, 0.42)), _s(Vector3(0.20, 0.24, 0.42))]

# ---------------------------------------------------------------- trà đá đầu ngõ, đêm
func _tra_da() -> void:
	via_he(-4.6, 4.0, 3.2)
	# tường rào cũ và cột cổng bên phải
	var z := -2.55
	M = "do"
	bx(Vector3(3.0, 0.45, z), Vector3(2.6, 0.9, 0.18), Color("#f0e0d0"), 0, 0.0)
	M = "voi"
	bx(Vector3(3.0, 1.45, z), Vector3(2.6, 1.1, 0.20), Color("#dcb76a"), 0, 0.004)
	M = "do"
	bx(Vector3(3.0, 2.04, z), Vector3(2.7, 0.08, 0.28), Color("#e6c4a4"), 0, 0.004)
	bien(at(Vector3(3.15, 1.45, z + 0.105)), 0.62, "cam_do")
	goc_cay(Vector3(2.35, 0, -1.75), 0.26, 3.8, Vector3(-0.45, 0, 0.25))
	cot_den(Vector3(-2.3, 0, -2.0), Vector3(0.68, 0, 0.70))
	# bàn nước
	ban(Vector3.ZERO, Vector2(0.62, 0.48), 0.36, Color("#b98052"), false)
	var y := 0.374
	an("tra", Vector3(-0.19, y, 0.10))
	an("tra", Vector3(0.21, y, 0.13))
	an("lo_keo", Vector3(0.03, y, -0.12))
	lon("son", Vector3(-0.17, y, -0.12), [[0.0, 0.055], [0.010, 0.066], [0.060, 0.072], [0.100, 0.056], [0.112, 0.034], [0.118, 0.034], [0.128, 0.012], [0.134, 0.012], [0.135, 0.001]], Color("#6a3f28"), 24)      # ấm đất
	add("son", func(t: MeshKit) -> void:
		t.tube(at(Vector3(-0.17, y, -0.12)), [Vector3(0.06, 0.045, 0), Vector3(0.10, 0.065, 0), Vector3(0.125, 0.105, 0)] as Array[Vector3], [0.013, 0.010, 0.007], Color("#6a3f28"), 9, 4)
		t.tube(at(Vector3(-0.17, y, -0.12)), [Vector3(-0.055, 0.095, 0), Vector3(-0.105, 0.090, 0), Vector3(-0.105, 0.040, 0), Vector3(-0.062, 0.030, 0)] as Array[Vector3], [0.006, 0.007, 0.007, 0.006], Color("#6a3f28"), 8, 4))
	an("lac", Vector3(0.24, y, -0.05))
	# ghế khách
	ghe(Vector3(-0.62, 0, -0.12), Color("#2c7bd6"), 0.3)
	ghe(Vector3(0.62, 0, -0.12), Color("#2c7bd6"), 0.8)
	ghe(Vector3(-0.15, 0, -0.92), Color("#d6342b"), 0.5)
	for i in 4: ghe(Vector3(0.35, i * 0.055, -1.75), Color("#2c7bd6") if i % 2 else Color("#d6342b"), i * 0.15)
	# chỗ cụ chủ quán: thùng đá, tủ thuốc nhỏ, bếp than, ấm nước
	M = "son"
	bx(Vector3(1.0, 0.24, -1.45), Vector3(0.62, 0.46, 0.42), Color("#d2453a"), 0.1, 0.03)
	bx(Vector3(1.0, 0.50, -1.45), Vector3(0.65, 0.07, 0.45), Color("#f2efe6"), 0.1, 0.02)
	bien(at(Vector3(1.0, 0.27, -1.45), 0.1) * Transform3D(Basis(), Vector3(0, 0, 0.2125)), 0.52, "tra_da")
	M = "go"
	bx(Vector3(1.03, 0.63, -1.45), Vector3(0.44, 0.19, 0.26), Color("#d59a5e"), 0.16, 0.006)
	for i in 6: bx(Vector3(0.88 + i * 0.062, 0.645, -1.31 - i * 0.008), Vector3(0.046, 0.10, 0.03), [Color("#c9483a"), Color("#e9e2cc"), Color("#4d7f9a"), Color("#e2b04a")][i % 4], 0.16, 0.002)
	an("lo_keo", Vector3(0.95, 0.725, -1.45), 0, 0.85)
	an("lo_keo", Vector3(1.13, 0.725, -1.48), 1.0, 0.85)
	lon("nen", Vector3(1.02, 0, -0.62), [[0.0, 0.115], [0.02, 0.125], [0.19, 0.145], [0.215, 0.150], [0.21, 0.125], [0.14, 0.11], [0.14, 0.001]], Color("#b5704a"), 24)      # bếp than tổ ong
	for i in 7: soft("son", at(Vector3(1.02 + cos(i * 0.9) * 0.055, 0.165, -0.62 + sin(i * 0.9) * 0.055), i), Vector3(0.06, 0.05, 0.05), Color("#ff7a30") if i % 2 else Color("#3a2420"), 0.8, 8, 5)
	lon("son", Vector3(1.02, 0.225, -0.62), [[0.0, 0.10], [0.012, 0.118], [0.10, 0.112], [0.15, 0.07], [0.162, 0.05], [0.175, 0.015], [0.195, 0.015], [0.196, 0.001]], Color("#8f979b"), 28)
	add("son", func(t: MeshKit) -> void:
		t.tube(at(Vector3(1.02, 0.225, -0.62)), [Vector3(-0.09, 0.06, 0), Vector3(-0.15, 0.10, 0), Vector3(-0.175, 0.16, 0)] as Array[Vector3], [0.020, 0.014, 0.010], Color("#8f979b"), 10, 4)
		t.tube(at(Vector3(1.02, 0.225, -0.62)), [Vector3(-0.08, 0.13, 0), Vector3(-0.05, 0.235, 0), Vector3(0.05, 0.235, 0), Vector3(0.08, 0.13, 0)] as Array[Vector3], [0.006, 0.008, 0.008, 0.006], Color("#2c2c2e"), 8, 4))
	ghe(Vector3(1.5, 0, -1.10), Color("#8a5a34"), 0.0, 0.18)
	# dây điện vắt sang cành cây có bóng đèn nhỏ
	bong(Vector3(1.25, 1.85, -0.75), 2.6, Color("#c4342c"))
	rod("nen", Vector3(2.02, 2.55, -1.60), Vector3(1.15, 2.72, -0.70), 0.035, Color("#8a7560"), 9)
	xe(Vector3(-2.75, 0, -1.15), 0.9, Color("#c83a2c"))
	xe(Vector3(-3.55, 0, -1.55), 0.95, Color("#c9ccd0"))
	chau(Vector3(3.55, 0, -2.15), 0.14, Color("#8c2a22"))
	quang(Vector3(0.0, 0, -0.4), 16)

func _den_tra_da() -> String:
	return "ball %s 19.0 13.8 8.2 0.10\n" % _s(Vector3(-1.62, 3.72, -1.3)) + "ball %s 2.9 2.0 1.1 0.04\n" % _s(Vector3(1.25, 1.85, -0.75)) + "ball %s 0.30 0.10 0.02 0.05\n" % _s(Vector3(1.02, 0.235, -0.44)) \
		+ "rect %s %s %s %s %s\n" % [_s(Vector3(-9, 7, -9)), _s(Vector3(18, 0, 0)), _s(Vector3(0, 0, 16)), _s(Vector3(0.24, 0.30, 0.52)), _s(Vector3(0.24, 0.30, 0.52))] \
		+ "rect %s %s %s %s %s\n" % [_s(Vector3(7, 0.3, 6)), _s(Vector3(-14, 0, 0)), _s(Vector3(0, 3.0, 0)), _s(Vector3(1.55, 1.25, 1.0)), _s(Vector3(1.0, 0.92, 0.95))]

# ---------------------------------------------------------------- bếp củi ở quê
func _que() -> void:
	var W2 := 3.0
	var zb := -1.88
	nen_dat(-W2, W2, zb, 3.2, "nen", Color("#b0967a"))
	# tường: chân gạch mộc, trên trát vôi rơm đã ngả vàng ám khói
	M = "do"
	quad(Vector3(-W2, 0, zb), Vector3(W2, 0, zb), Vector3(W2, 0.72, zb), Vector3(-W2, 0.72, zb), Color("#eadfd2"))
	quad(Vector3(-W2, 0, 3.2), Vector3(-W2, 0, zb), Vector3(-W2, 0.72, zb), Vector3(-W2, 0.72, 3.2), Color("#eadfd2"))
	quad(Vector3(W2, 0, zb), Vector3(W2, 0, 3.2), Vector3(W2, 0.72, 3.2), Vector3(W2, 0.72, zb), Color("#eadfd2"))
	M = "voi"
	var voi := Color("#efdcb8")
	var cs := Vector2(-2.35, -1.45)      # cửa sổ con ở tường sau
	var cy := Vector2(1.15, 1.85)
	for q in [[-W2, cs.x, 0.72, 2.6], [cs.y, W2, 0.72, 2.6], [cs.x, cs.y, 0.72, cy.x], [cs.x, cs.y, cy.y, 2.6]]: quad(Vector3(q[0], q[2], zb), Vector3(q[1], q[2], zb), Vector3(q[1], q[3], zb), Vector3(q[0], q[3], zb), voi)
	quad(Vector3(-W2, 0.72, 3.2), Vector3(-W2, 0.72, zb), Vector3(-W2, 2.6, zb), Vector3(-W2, 2.6, 3.2), voi)
	quad(Vector3(W2, 0.72, zb), Vector3(W2, 0.72, 3.2), Vector3(W2, 2.6, 3.2), Vector3(W2, 2.6, zb), voi)
	M = "go"
	var nau := Color("#a67c58")
	for x in [cs.x, cs.y]: bx(Vector3(x, 1.5, zb + 0.01), Vector3(0.05, 0.78, 0.12), nau)
	for yy in [cy.x, cy.y]: bx(Vector3(-1.9, yy, zb + 0.01), Vector3(0.98, 0.05, 0.14), nau)
	for i in 6: rod("go", Vector3(cs.x + 0.13 + i * 0.128, cy.x, zb - 0.02), Vector3(cs.x + 0.13 + i * 0.128, cy.y, zb - 0.02), 0.016, Color("#c49a5e"), 8)
	M = "do"
	for x: float in [-2.86, -1.15, 0.28, 1.72, 2.86]:      # cột tre, cột gỗ
		rod("go", Vector3(x, 0, zb + 0.07), Vector3(x, 2.55, zb + 0.07), 0.062, nau.lightened(0.05), 14)
	rod("go", Vector3(-W2, 2.10, zb + 0.10), Vector3(W2, 2.10, zb + 0.10), 0.050, nau, 12)
	# mái: rui mè tre, lợp rạ, dốc lên phía máy quay
	M = "rom"
	var my := func(z: float) -> float: return 2.42 + (z - zb) * 0.30
	quad(Vector3(-W2, my.call(zb) + 0.08, zb), Vector3(W2, my.call(zb) + 0.08, zb), Vector3(W2, my.call(3.2) + 0.08, 3.2), Vector3(-W2, my.call(3.2) + 0.08, 3.2), Color("#f2d9a8"))
	for i in 8:
		var x := -2.75 + i * 0.785
		rod("go", Vector3(x, my.call(zb), zb), Vector3(x, my.call(3.2), 3.2), 0.034, Color("#c49a5e"), 10)
	for i in 7:
		var z := zb + 0.25 + i * 0.62
		rod("go", Vector3(-W2, my.call(z) + 0.045, z), Vector3(W2, my.call(z) + 0.045, z), 0.020, Color("#b0854c"), 8)
	# bếp ba ông đầu rau, củi, tro, nồi bánh chưng
	var B := Vector3(0.95, 0, -1.0)
	lon("nen", B, [[0.0, 0.56], [0.012, 0.52], [0.020, 0.30], [0.022, 0.001]], Color("#6e655c"), 30)
	for i in 3:
		var a := i * TAU / 3.0 + 0.52
		soft("do", Transform3D(Basis(Vector3.UP, -a), B + Vector3(cos(a) * 0.25, 0.10, sin(a) * 0.25)), Vector3(0.15, 0.20, 0.13), Color("#d8b8a0"), 0.4, 14, 8)
	for i in 7:
		var a := 1.15 + (i - 3) * 0.23
		var d := Vector3(cos(a), 0, sin(a))
		var l := 0.44 + 0.10 * (i % 3)
		rod("go", B + d * 0.09 + Vector3(0, 0.055 + 0.02 * (i % 2), 0), B + d * l + Vector3(0, 0.032, 0), 0.026 - 0.003 * (i % 3), Color("#8a5c38"), 9)
		soft("son", at(B + d * 0.12 + Vector3(0, 0.062, 0), i), Vector3(0.075, 0.055, 0.060), Color("#2a1c18") if i % 2 else Color("#ff7a2a"), 0.8, 9, 6)
	lon("son", B + Vector3(0, 0.20, 0), [[0.0, 0.26], [0.03, 0.315], [0.10, 0.335], [0.40, 0.335], [0.42, 0.352], [0.44, 0.352], [0.45, 0.335], [0.47, 0.30], [0.50, 0.17], [0.51, 0.06], [0.54, 0.05], [0.56, 0.035], [0.562, 0.001]], Color("#77706b"), 40)
	lon("son", B + Vector3(0, 0.20, 0), [[0.422, 0.354], [0.438, 0.354]], Color("#8d8580"), 40)
	for s: float in [-1.0, 1.0]: add("son", func(t: MeshKit) -> void: t.tube(at(B + Vector3(0, 0.50, 0)), [Vector3(0.335 * s, 0, -0.07), Vector3(0.395 * s, 0.01, -0.05), Vector3(0.395 * s, 0.01, 0.05), Vector3(0.335 * s, 0, 0.07)] as Array[Vector3], [0.013, 0.014, 0.014, 0.013], Color("#3a3634"), 9, 4))
	# đống củi, bó rơm bên phải
	for j in 5:
		for i in 7 - j % 2:
			var c := Color("#9a6a42").lerp(Color("#c49468"), rng.randf())
			var p := Vector3(2.12 + i * 0.115 + (j % 2) * 0.057, 0.065 + j * 0.10, -1.42)
			rod("go", p, p + Vector3(rng.randf_range(-0.02, 0.02), rng.randf_range(-0.01, 0.01), 0.62 + rng.randf() * 0.12), 0.050, c, 9)
	# chum nước, gáo dừa
	lon("nen", Vector3(2.45, 0, -0.10), [[0.0, 0.17], [0.05, 0.21], [0.25, 0.29], [0.42, 0.28], [0.54, 0.21], [0.58, 0.215], [0.60, 0.235], [0.61, 0.225], [0.58, 0.19], [0.50, 0.19], [0.50, 0.001]], Color("#9a6244"), 34)
	soft("go", at(Vector3(2.40, 0.63, -0.06), 0.4), Vector3(0.13, 0.08, 0.13), Color("#8a5a34"), 1.0, 16, 8)
	rod("go", Vector3(2.44, 0.64, -0.04), Vector3(2.68, 0.75, 0.10), 0.011, Color("#c49a5e"), 7)
	# chạn bát bên trái
	var C := Vector3(-2.62, 0, -0.75)
	M = "go"
	for q in [Vector2(-0.24, -0.42), Vector2(0.24, -0.42), Vector2(-0.24, 0.42), Vector2(0.24, 0.42)]: bx(C + Vector3(q.x, 0.68, q.y), Vector3(0.045, 1.36, 0.045), nau)
	for yy in [0.36, 0.74, 1.06, 1.36]: bx(C + Vector3(0, yy, 0), Vector3(0.56, 0.028, 0.92), Color("#b9804e"))
	for j in 3:
		for i in 5: bowl(C + Vector3(0.05 + 0.10 * (j % 2), 0.755 + (i % 3) * 0.024 + j * 0.0, -0.30 + j * 0.28), 0.075)
	for i in 3: lon("son", C + Vector3(0.05, 1.075 + i * 0.012, -0.2), [[0.0, 0.08], [0.016, 0.125], [0.018, 0.125], [0.010, 0.08], [0.009, 0.001]], Color("#f4efe4"), 24)
	bottle(C + Vector3(0.08, 1.075, 0.12), 0.035, 0.26, Color("#7d3412"), Color("#e9b23c"))
	bottle(C + Vector3(0.10, 1.075, 0.26), 0.032, 0.22, Color("#2e2320"), Color("#c4342c"))
	lon("nen", C + Vector3(0.02, 0.375, 0.18), [[0.0, 0.08], [0.06, 0.115], [0.15, 0.10], [0.18, 0.075], [0.19, 0.085], [0.19, 0.001]], Color("#6f4a34"), 24)
	lon("son", C + Vector3(0.0, 0.375, -0.18), [[0.0, 0.11], [0.02, 0.13], [0.12, 0.135], [0.13, 0.142], [0.16, 0.09], [0.18, 0.03], [0.19, 0.001]], Color("#b9bec0"), 26)
	lon("go", C + Vector3(0, 1.374, 0.05), [[0.0, 0.17], [0.09, 0.25], [0.10, 0.255], [0.095, 0.24], [0.01, 0.16], [0.01, 0.001]], Color("#e0b878"), 28)
	# rổ rá, nia treo tường; tỏi, ngô; lịch, ảnh gia đình
	for q in [[Vector3(-0.42, 1.62, zb + 0.05), 0.30], [Vector3(2.28, 1.55, zb + 0.05), 0.25]]:
		add("go", func(t: MeshKit) -> void: t.loft(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), q[0]), [[0.0, q[1] * 0.92, q[1] * 0.92, 0.0], [0.045, q[1], q[1], 0.0], [0.05, q[1] * 0.98, q[1] * 0.98, 0.0], [0.012, q[1] * 0.88, q[1] * 0.88, 0.0], [0.010, 0.002, 0.002, 0.0]], Color("#f0cf92"), 34, 0.0, 1.0))
		for i in 9:
			var h: float = sqrt(maxf(0.0, 1.0 - pow((i - 4) / 4.7, 2.0))) * float(q[1]) * 0.88
			rod("go", q[0] + Vector3((i - 4) * q[1] * 0.19, -h, 0.016), q[0] + Vector3((i - 4) * q[1] * 0.19, h, 0.016), 0.005, Color("#d9ae68"), 5)
			rod("go", q[0] + Vector3(-h, (i - 4) * q[1] * 0.19, 0.020), q[0] + Vector3(h, (i - 4) * q[1] * 0.19, 0.020), 0.005, Color("#e6c07a"), 5)
	bien(at(Vector3(0.78, 1.72, zb + 0.012)), 0.34, "tet")
	bien(at(Vector3(1.28, 1.70, zb + 0.022)), 0.46, "nha")
	M = "go"
	bx(Vector3(1.28, 1.70, zb + 0.009), Vector3(0.50, 0.275, 0.02), Color("#8a5a34"), 0, 0.004, "Z")
	for k in 4:
		var x := -0.98 + k * 0.10
		for i in 9:
			soft("son", at(Vector3(x + 0.022 * sin(i * 2.1), 1.93 - i * 0.052, zb + 0.125 + 0.018 * cos(i * 2.1)), i), Vector3(0.055, 0.050, 0.055), Color("#f0e4d2").lerp(Color("#c9a0a8"), rng.randf() * 0.5), 1.0, 9, 6)
		rod("go", Vector3(x, 2.10, zb + 0.12), Vector3(x, 1.45, zb + 0.12), 0.009, Color("#c9ae78"), 6)
	for k in 6:
		var p := Vector3(2.02 + k * 0.062, 1.98 - 0.04 * (k % 2), zb + 0.15)
		soft("son", Transform3D(Basis(Vector3.BACK, 0.12 * (k - 2.5)), p), Vector3(0.055, 0.21, 0.055), Color("#e8b43a").lerp(Color("#d98a2c"), rng.randf()), 0.85, 11, 9)
		for s in 2: leaf(p + Vector3(0, 0.08, 0), Vector3(0.04 * (s * 2 - 1), 0.12, 0.02), 0.018, Color("#d9c48a"), 0.2)
	# mâm bánh chưng, lá dong, nồi gạo nếp trên chõng thấp
	var S := Vector3(-1.32, 0, -1.42)
	M = "go"
	for i in 7: bx(S + Vector3(0, 0.235, -0.30 + i * 0.098), Vector3(1.10, 0.022, 0.088), Color("#d0a264").darkened(0.06 * (i % 2)))
	for q in [Vector2(-0.48, -0.26), Vector2(0.48, -0.26), Vector2(-0.48, 0.26), Vector2(0.48, 0.26)]: bx(S + Vector3(q.x, 0.115, q.y), Vector3(0.05, 0.23, 0.05), nau)
	for i in 6: an("banh_chung", S + Vector3(-0.32 + (i % 3) * 0.178, 0.246 + (i / 3) * 0.072, -0.10 + 0.012 * (i / 3)), 0.05 * (i % 3))
	for i in 9: leaf(S + Vector3(0.22 + 0.01 * i, 0.250 + i * 0.005, -0.16 + 0.03 * (i % 4)), Vector3(0.10, 0.01, 0.34 - 0.02 * i), 0.085, Color("#3f7a35").lerp(Color("#6fa84a"), rng.randf()), 0.05)
	lon("son", S + Vector3(-0.30, 0.246, 0.18), [[0.0, 0.07], [0.05, 0.115], [0.055, 0.12], [0.050, 0.11], [0.035, 0.09], [0.035, 0.001]], Color("#c9cfd2"), 26)
	soft("son", at(S + Vector3(-0.30, 0.285, 0.18)), Vector3(0.19, 0.05, 0.19), Color("#f6f1e4"), 1.0, 18, 8)
	# mèo khoang nằm sưởi cạnh bếp
	var mx := Transform3D(Basis(Vector3.UP, 0.5), Vector3(1.62, 0, -0.42))
	for q in [[Vector3(0, 0.075, 0), Vector3(0.34, 0.15, 0.22), Color("#e0a050")], [Vector3(0.05, 0.10, 0.0), Vector3(0.18, 0.115, 0.20), Color("#f3ead8")], [Vector3(-0.155, 0.085, 0.055), Vector3(0.125, 0.110, 0.115), Color("#e0a050")], [Vector3(-0.185, 0.068, 0.095), Vector3(0.060, 0.045, 0.045), Color("#f7f0e2")]]:
		soft("son", mx * Transform3D(Basis(), q[0]), q[1], q[2], 1.0, 20, 12)
	for s: float in [-1.0, 1.0]: add("son", func(t: MeshKit) -> void: t.cone(mx * Vector3(-0.155 + 0.036 * s, 0.125, 0.045), 0.020, 0.042, Color("#c98438"), 8))
	add("son", func(t: MeshKit) -> void: t.tube(mx, [Vector3(0.15, 0.045, 0.02), Vector3(0.17, 0.035, 0.11), Vector3(0.06, 0.030, 0.155), Vector3(-0.07, 0.030, 0.145)] as Array[Vector3], [0.022, 0.021, 0.019, 0.014], Color("#d9953f"), 10, 5))
	# chổi rơm, dép, ghế con
	rod("go", Vector3(-2.72, 0.35, 0.35), Vector3(-2.90, 1.25, 0.38), 0.012, Color("#d9b06a"))
	add("rom", func(t: MeshKit) -> void: t.loft(Transform3D(Basis(Vector3.BACK, 0.2), Vector3(-2.64, 0.0, 0.35)), [[0.0, 0.05, 0.17, 0.0], [0.15, 0.045, 0.12, 0.0], [0.34, 0.022, 0.035, 0.0], [0.42, 0.016, 0.016, 0.0]], Color("#ffe6a8"), 18, 0.0, 0.8))
	quang(Vector3(1.3, 0, -0.4), 5)
	bong(Vector3(-0.35, 2.18, 0.75), 3.2, Color("#5f8a7a"))
	for q in [[Vector3(W2, 0, 3.2), Vector3(-W2, 0, 3.2), Vector3(-W2, 3.9, 3.2)], [Vector3(W2, 0, 3.2), Vector3(-W2, 3.9, 3.2), Vector3(W2, 3.9, 3.2)]]: bake_only.append([q, Vector3(0, 0, -1), Color(0.55, 0.45, 0.33)])

func _den_que() -> String:
	return "ball %s 5.8 4.6 3.1 0.05\n" % _s(Vector3(-0.35, 2.18, 0.75)) + "ball %s 1.3 0.62 0.20 0.09\n" % _s(Vector3(1.05, 0.20, -0.64)) + "ball %s 0.5 0.24 0.08 0.08\n" % _s(Vector3(0.55, 0.16, -0.95)) \
		+ "rect %s %s %s %s %s\n" % [_s(Vector3(-2.33, 1.17, -2.0)), _s(Vector3(0.86, 0, 0)), _s(Vector3(0, 0.66, 0)), _s(Vector3(1.6, 2.2, 4.6)), _s(Vector3(1.4, 2.1, 5.0))] \
		+ "rect %s %s %s %s %s\n" % [_s(Vector3(2.2, 0.4, 3.1)), _s(Vector3(-4.4, 0, 0)), _s(Vector3(0, 2.4, 0)), _s(Vector3(1.9, 1.6, 1.25)), _s(Vector3(1.9, 1.6, 1.25))]
