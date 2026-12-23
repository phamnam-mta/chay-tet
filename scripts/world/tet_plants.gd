class_name TetPlants
extends RefCounted
## Cây và hoa Tết: đào, quất, mai, chậu cúc, xô hoa. Dựng sẵn vài mẫu rồi chép ra phố cho rẻ.

const PINK := [Color("#f7a9c4"), Color("#ef7ba6"), Color("#e2558a"), Color("#fbd0de")]
const GOLD := [Color("#ffd32e"), Color("#ffbf1f"), Color("#ffe36b")]
static var _cache := {}
static var _lv := -1
static var near := false      # đặt sát máy quay: hoa quả tròn trịa, chậu mịn

static func mesh(kind: String, v: int, shared: bool = true) -> ArrayMesh:
	## shared: lưới đã gộp đỉnh để nhân bản; false: lưới thường để chép vào MeshKit.
	var lite: bool = Gfx.level == 0
	if mini(Gfx.level, 2) != _lv:
		_cache.clear()
		_lv = mini(Gfx.level, 2)
	var key := kind + str(v) + ("" if shared else "k") + ("g" if near else "")
	if not _cache.has(key):
		var k := MeshKit.new()
		k.leaf = MeshKit.new()
		k.detail = 0.6 if lite else (0.8 if _lv == 1 else 1.0)
		var g := RandomNumberGenerator.new()
		g.seed = hash(kind + str(v))
		match kind:
			"dao": _blossom(k, g, PINK, 1.0, 5)
			"canh": _blossom(k, g, PINK, 1.0, 5, false)
			"dao_to": _blossom(k, g, PINK, 1.75, 7)
			"mai": _blossom(k, g, GOLD, 0.95, 5)
			"quat": _kumquat(k, g)
			"cuc": _mums(k, g)
			"xo_hoa": _buckets(k, g)
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, k.packed() if shared else k.to_mesh().surface_get_arrays(0))
		if not k.leaf.is_empty():      # mặt thứ hai: tán lá dán ảnh, vật liệu riêng
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, k.leaf.packed() if shared else k.leaf.to_mesh().surface_get_arrays(0))
		_cache[key] = am
	return _cache[key]

static func put(kit: MeshKit, kind: String, p: Vector3, rng: RandomNumberGenerator, scale: float = 1.0) -> void:
	var m := mesh(kind, rng.randi() % 3, false)
	var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * scale), p)
	kit.add_arrays(m, xf)
	if m.get_surface_count() > 1 and kit.leaf:
		kit.leaf.add_arrays(m, xf, 1)

static func gem(k: MeshKit, c: Vector3, r: float, col: Color, glow: float = 0.0) -> void:
	## Nụ hoa tám mặt: nhìn gần vẫn ra chùm hoa mà rẻ hơn khối tròn nhiều lần.
	if near:
		var c0 := k.detail
		k.detail = 1.0
		if col.s > 0.75 and col.r > 0.8 and col.h < 0.13 and col.h > 0.05:      # quả quất
			k.sq(Transform3D(Basis(), c), Vector3(0.62, 0.68, 0.62) * r, 1.0, col, 12, 7)
		else:      # bông hoa năm cánh
			var b := Basis.from_euler(Vector3(sin(c.x * 47.0) * 0.8, c.z * 31.0, cos(c.y * 71.0) * 0.8))
			for i in 5:
				var a := TAU * i / 5.0
				k.sq(Transform3D(b * Basis(Vector3.UP, -a) * Basis(Vector3.BACK, 0.35), c + b * Vector3(cos(a), 0.12, sin(a)) * r * 0.45), Vector3(0.40, 0.07, 0.33) * r, 1.0, col.lerp(Color.WHITE, 0.12 * (i % 2)), 7, 3)
			k.sq(Transform3D(b, c + b.y * r * 0.10), Vector3(0.14, 0.12, 0.14) * r, 1.0, Color("#f2c84a"), 6, 3)
		k.detail = c0
		return
	var s := sin(c.x * 91.7 + c.z * 57.3 + c.y * 33.1)      # mỗi nụ nghiêng một kiểu
	var bs := Basis(Vector3(s, 0.6, cos(c.x * 47.0 + c.y * 71.0)).normalized(), s * 3.0).scaled(Vector3.ONE * r)
	var up := bs.y * 0.85
	var ring := [c + bs.x, c + bs.z, c - bs.x, c - bs.z]
	for i in 4:
		var a: Vector3 = ring[i]
		var b: Vector3 = ring[(i + 1) % 4]
		k.tri(a, c + up, b, col, glow)
		k.tri(b, c - up, a, col.darkened(0.12), glow)

static func _pot(k: MeshKit, r: float, h: float, col: Color) -> void:
	if near:
		var a := []
		for q in [[0.0, 0.70], [0.04, 0.74], [0.55, 0.92], [0.80, 0.94], [0.82, 1.02], [0.98, 1.03], [1.0, 0.99], [0.97, 0.90], [0.93, 0.88], [0.93, 0.001]]: a.append([q[0] * h, q[1] * r, q[1] * r, 0.0])
		k.khuon = true
		k.loft(Transform3D(), a, col, 34, 0.0, 1.0)
		k.khuon = false
		k.sq(Transform3D(Basis(), Vector3(0, h * 0.92, 0)), Vector3(r * 0.88, 0.02, r * 0.88), 1.0, Color("#4a3a2c"), 20, 4)
		return
	k.cylinder(Vector3.ZERO, r * 0.86, h * 0.8, col, 10)
	k.cylinder(Vector3.UP * h * 0.8, r, h * 0.2, col.lightened(0.12), 10)
	k.cylinder(Vector3.UP * h, r * 0.85, 0.02, Color("#4a3a2c"), 10)

static func _blossom(k: MeshKit, g: RandomNumberGenerator, cols: Array, s: float, arms: int, pot: bool = true) -> void:
	## Đào thế, mai: gốc uốn, cành chĩa lên, hoa bám dọc cành.
	if pot: _pot(k, 0.3 * sqrt(s), 0.42 * sqrt(s), [Color("#7a3e22"), Color("#2f5f8a"), Color("#8c2a22")][g.randi() % 3])
	var t := Transform3D()
	var bark := Color("#4a3328")
	var y0 := 0.42 * sqrt(s) if pot else 0.0
	var p0 := Vector3(0, y0, 0)
	var p1 := Vector3(g.randf_range(-0.18, 0.18), y0 + 0.42 * s, g.randf_range(-0.18, 0.18)) * Vector3(s, 1, s)
	var p2 := Vector3(-p1.x * 0.7, y0 + 0.85 * s, -p1.z * 0.7)
	k.limb(t, p0, p1, 0.055 * s, 0.045 * s, bark, 6)
	k.limb(t, p1, p2, 0.045 * s, 0.028 * s, bark, 6)
	var per: int = [6, 10, 14][_lv]
	for i in arms:
		var a := TAU * i / arms + g.randf_range(-0.3, 0.3)
		var from := p1.lerp(p2, float(i) / arms)
		var to := from + Vector3(cos(a) * g.randf_range(0.35, 0.6), g.randf_range(0.4, 0.8), sin(a) * g.randf_range(0.35, 0.6)) * s
		k.limb(t, from, to, 0.018 * s, 0.008 * s, bark, 4)
		for j in per:
			var q := from.lerp(to, g.randf_range(0.3, 1.08)) + Vector3(g.randf_range(-0.13, 0.13), g.randf_range(-0.1, 0.13), g.randf_range(-0.13, 0.13)) * s
			gem(k, q, g.randf_range(0.045, 0.085) * s * [1.45, 1.15, 1.0][_lv], cols[g.randi() % cols.size()])
		if g.randf() < 0.6:      # lá non
			gem(k, to + Vector3.UP * 0.05, 0.05 * s, Color("#7fae48"))
	if not pot: return
	k.boxp(p1 + Vector3(0.12 * s, 0.05, 0.06), Vector3(0.07, 0.13, 0.015) * s, Color("#d1202a"), g.randf() * 3.0)     # phong bao lì xì
	for j in 7:              # cánh rụng quanh gốc
		var a := g.randf() * TAU
		var d := g.randf_range(0.35, 0.75) * s
		k.boxp(Vector3(cos(a) * d, 0.012, sin(a) * d), Vector3(0.05, 0.012, 0.04), cols[0], a)

static func _kumquat(k: MeshKit, g: RandomNumberGenerator) -> void:
	_pot(k, 0.3, 0.4, [Color("#8c2a22"), Color("#e8e2d2"), Color("#2f5f8a")][g.randi() % 3])
	var leaf := Color("#2f6b34")
	k.cylinder(Vector3.UP * 0.4, 0.04, 0.3, Color("#5a4332"), 5)
	var h := g.randf_range(0.9, 1.15)
	k.tag = 0.9
	for i in 4:              # tán hình tháp
		var f := i / 3.0
		k.sq(Transform3D(Basis(), Vector3(0, 0.72 + f * h, 0)), Vector3(lerpf(0.36, 0.1, f), 0.22, lerpf(0.36, 0.1, f)), 1.0, Color(leaf.darkened(0.45), 0.5), 8, 4)
	k.tag = 0.0
	for i in [44, 70, 96][_lv]:
		var f: float = (i + g.randf()) / [44.0, 70.0, 96.0][_lv]
		var a: float = i * 2.4 + g.randf()
		var d := Vector3(cos(a), g.randf_range(-0.1, 0.7), sin(a)).normalized()
		var rr := lerpf(0.42, 0.06, pow(f, 1.2))
		k.leaf.card(Vector3(cos(a) * rr, 0.6 + f * (h + 0.22), sin(a) * rr), d, lerpf(0.17, 0.11, f), 1.0, 1.0, Color("#4f7a3c"), 0.6 + f * h, g)
	for i in [14, 24, 34][_lv]:
		var f := g.randf()
		var a := g.randf() * TAU
		var r := lerpf(0.52, 0.17, f)
		gem(k, Vector3(cos(a) * r, 0.66 + f * h, sin(a) * r), 0.052, Color("#f58f14").lerp(Color("#ffb52e"), g.randf()))
	for i in 3:
		var a := g.randf() * TAU
		k.boxp(Vector3(cos(a) * 0.42, 0.9 + i * 0.2, sin(a) * 0.42), Vector3(0.08, 0.15, 0.015), Color("#d1202a"), -a + PI * 0.5)

static func _mums(k: MeshKit, g: RandomNumberGenerator) -> void:
	_pot(k, 0.2, 0.26, Color("#8a4a2a"))
	k.sq(Transform3D(Basis(), Vector3(0, 0.42, 0)), Vector3(0.27, 0.2, 0.27), 1.0, Color("#3f7a35"), 8, 4)
	var cols: Array = [GOLD, [Color("#c8432f"), Color("#e2662f")], [Color("#ffffff"), Color("#fff3c4")]][g.randi() % 3]
	for i in [10, 16, 22][_lv]:
		var a := g.randf() * TAU
		var e := g.randf_range(0.15, 1.35)
		gem(k, Vector3(cos(a) * cos(e) * 0.28, 0.44 + sin(e) * 0.22, sin(a) * cos(e) * 0.28), 0.062, cols[g.randi() % cols.size()])

static func _buckets(k: MeshKit, g: RandomNumberGenerator) -> void:
	## Ba xô hoa cắt cành: lay ơn, thược dược, violet, cúc.
	var kinds := [[Color("#e8344e"), 0.85], [Color("#f7d046"), 0.55], [Color("#9a6bd1"), 0.6], [Color("#ffffff"), 0.55], [Color("#f28fb0"), 0.7], [Color("#e2432a"), 0.5]]
	for b in 3:
		var o := Vector3((b - 1) * 0.42, 0, g.randf_range(-0.08, 0.08))
		k.cylinder(o, 0.16, 0.34, [Color("#2c7bd6"), Color("#3a3a3a"), Color("#c9ced2")][g.randi() % 3], 8)
		var kd: Array = kinds[g.randi() % kinds.size()]
		k.cylinder(o + Vector3.UP * 0.3, 0.12, float(kd[1]) * 0.45, Color("#4d8a3c"), 6)
		for i in [6, 10, 14][_lv]:
			var a := g.randf() * TAU
			var r := g.randf() * 0.2
			gem(k, o + Vector3(cos(a) * r, 0.34 + float(kd[1]) * g.randf_range(0.42, 0.75), sin(a) * r), 0.06, (kd[0] as Color).lerp(Color.WHITE, g.randf() * 0.18))
