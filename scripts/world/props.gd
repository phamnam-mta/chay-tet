class_name Props
extends RefCounted
## Đồ vật vỉa hè và người: xe máy dựng, ghế nhựa trà đá, gánh hàng rong,
## xe đạp chở hoa, chậu đào chậu quất ngày Tết.

const BIKE_COLS := [Color("#b3202a"), Color("#1d1d1f"), Color("#e8e6e0"), Color("#2a4f9a"), Color("#6d6f73"), Color("#8a1f3c"), Color("#3c6e4f")]
const SHIRT := [Color("#c0392b"), Color("#2c6fbb"), Color("#f1c40f"), Color("#e67e22"), Color("#7f8c8d"), Color("#16a085"), Color("#8e44ad"), Color("#ecf0f1"), Color("#34495e")]
const PANTS := [Color("#2d3436"), Color("#34495e"), Color("#5d4037"), Color("#1e3799"), Color("#636e72")]
const SKIN := [Color("#e0b48f"), Color("#d39f78"), Color("#c68b63"), Color("#e8c3a0")]

static func parked_bike(kit: MeshKit, p: Vector3, yaw: float, rng: RandomNumberGenerator) -> void:
	var b := Basis(Vector3.UP, yaw)
	var col: Color = BIKE_COLS[rng.randi() % BIKE_COLS.size()]
	if kit.mid:
		kit.mid.add_arrays(_parked_low(col), Transform3D(b, p))
	kit.low("near").add_arrays(_parked(col), Transform3D(b, p))

static var _parked_cache := {}
static var _low_cache := {}

static func _parked_low(col: Color) -> ArrayMesh:
	## Xe máy nhìn từ xa: chừng sáu chục mặt.
	if not _low_cache.has(col):
		var k := MeshKit.new()
		var t := Transform3D(Basis(Vector3(0, 0, 1), 0.09), Vector3.ZERO)
		var dk := Color("#1b1b1d")
		for z in [0.6, -0.56]:
			k.limb(t, Vector3(-0.04, 0.25, z), Vector3(0.04, 0.25, z), 0.25, 0.25, dk, 7)
		k.box(t * Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, 0.55, -0.4)), Vector3(0.22, 0.26, 0.8), col)
		k.box(t * Transform3D(Basis(), Vector3(0, 0.74, -0.33)), Vector3(0.2, 0.09, 0.72), Color("#26211f"))
		k.box(t * Transform3D(Basis(Vector3.RIGHT, -0.3), Vector3(0, 0.66, 0.42)), Vector3(0.24, 0.6, 0.09), col)
		k.box(t * Transform3D(Basis(), Vector3(0, 0.98, 0.42)), Vector3(0.54, 0.06, 0.08), dk)
		_low_cache[col] = k.to_mesh()
	return _low_cache[col]

static func _parked(col: Color) -> ArrayMesh:
	## Xe máy dựng vỉa hè: rất nhiều nên giữ ít mặt.
	if not _parked_cache.has(col):
		var k := MeshKit.new()
		var t := Transform3D()
		var hi := Gfx.level >= 2
		var dk := Color("#1b1b1d")
		t = Transform3D(Basis(Vector3(0, 0, 1), 0.09), Vector3.ZERO)      # nghiêng trên chân chống
		for z in [0.6, -0.56]:
			k.wheel(t, Vector3(0, 0.25, z), 0.25, 0.075, dk, 18 if hi else 11, Color("#8d9196"))
		k.sq(t * Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, 0.56, -0.4)), Vector3(0.13, 0.15, 0.45), 0.72, col, 14 if hi else 9, 8 if hi else 5)
		k.sq(t * Transform3D(Basis(), Vector3(0, 0.36, 0.0)), Vector3(0.12, 0.05, 0.3), 0.6, col.darkened(0.45), 8, 4)
		k.sq(t * Transform3D(Basis(Vector3.RIGHT, 0.04), Vector3(0, 0.74, -0.33)), Vector3(0.115, 0.055, 0.4), 0.7, Color("#26211f"), 9, 4)
		k.sq(t * Transform3D(Basis(Vector3.RIGHT, -0.3), Vector3(0, 0.62, 0.4)), Vector3(0.155, 0.3, 0.05), 0.72, col, 9, 5)
		k.sq(t * Transform3D(Basis(), Vector3(0, 0.46, 0.6)), Vector3(0.055, 0.08, 0.2), 0.8, col, 7, 4)
		for s in [-1.0, 1.0]:
			k.limb(t, Vector3(0.05 * s, 0.26, 0.6), Vector3(0.05 * s, 0.82, 0.46), 0.018, 0.02, Color("#9a9da1"), 4)
			k.limb(t, Vector3(0.05 * s, 0.96, 0.44), Vector3(0.29 * s, 0.98, 0.36), 0.016, 0.022, dk, 4)
			k.sq(t * Transform3D(Basis(), Vector3(0.25 * s, 1.17, 0.42)), Vector3(0.05, 0.032, 0.012), 0.8, dk, 5, 3)
		k.sq(t * Transform3D(Basis(), Vector3(0, 0.93, 0.45)), Vector3(0.1, 0.075, 0.09), 0.8, col, 8, 4)
		k.sq(t * Transform3D(Basis(), Vector3(0, 0.93, 0.53)), Vector3(0.06, 0.042, 0.025), 0.8, Color("#eef0ea"), 6, 3)
		k.limb(t, Vector3(0.13, 0.3, -0.2), Vector3(0.15, 0.36, -0.72), 0.03, 0.045, Color("#85888c"), 5)
		k.sq(t * Transform3D(Basis(), Vector3(0, 0.62, -0.84)), Vector3(0.07, 0.035, 0.02), 0.7, Color("#b3262a"), 5, 3)
		_parked_cache[col] = k.to_mesh()
	return _parked_cache[col]

static var _person_cache := {}

static func person(kit: MeshKit, p: Vector3, yaw: float, rng: RandomNumberGenerator, sitting: bool = false, hat: String = "", step: float = -1.0) -> void:
	## Mười sáu người mẫu, nam nữ xen kẽ, dựng một lần rồi chép lại: rẻ khi phố đông.
	var v := rng.randi() % 16
	var key := "%d|%s|%s|%.3f" % [v, sitting, hat, step]
	if not _person_cache.has(key):
		var o := Figure.look(v / 2, v % 2 == 1)
		if hat == "non":        # các bà, các cô bán hàng: áo bà ba hoặc áo len, tóc búi
			o = Figure.look([6, 2, 0, 6][v % 4], true)
			o.merge({"wear": "thun", "cut": "bui", "low": "quan", "pants": Color("#2a2426"), "shirt": [Color("#6b5a78"), Color("#8a4a4a"), Color("#4d6b5a"), Color("#a07a4a")][v % 4], "non": true, "scarf": null}, true)
		o.q = 6
		if step >= 0.0:
			o.pose = "walk"
			o.step = step
		elif sitting:
			o.pose = "stool"
		var pair := []
		for dt in [0.8 if Gfx.level > 0 else 0.5, 0.3]:
			var k := MeshKit.new()
			k.detail = dt
			o.q = 6 if dt > 0.4 else 3
			Figure.add(k, Transform3D(), o)
			pair.append(k.to_mesh())
		_person_cache[key] = pair
	if sitting:
		p.y -= 0.06
		yaw += PI      # chỗ gọi cũ đặt người ngồi quay lưng lại
	var xf := Transform3D(Basis(Vector3.UP, yaw), p)
	if kit.mid:
		kit.mid.add_arrays(_person_cache[key][1], xf)
	kit.low("near").add_arrays(_person_cache[key][0], xf)

static func tea_stall(kit: MeshKit, p: Vector3, rng: RandomNumberGenerator) -> void:
	var stool := Color("#d6342b") if rng.randf() < 0.6 else Color("#2c7bd6")
	stool_at(kit, p, 0.27, 0.42, Color("#4a6fa5"))
	for k in rng.randi_range(2, 4):
		var a := TAU * k / 4.0 + rng.randf() * 0.3
		var q := p + Vector3(cos(a) * 0.75, 0, sin(a) * 0.75)
		stool_at(kit, q, 0.15, 0.3, stool)
		if rng.randf() < 0.5:
			person(kit, q + Vector3.UP * 0.05, a + PI * 0.5, rng, true)
	kit.cylinder(p + Vector3(0, 0.4, 0), 0.08, 0.2, Color("#d9cfa0"), 5)

static func vendor(kit: MeshKit, p: Vector3, yaw: float, rng: RandomNumberGenerator, step: float = -1.0) -> void:
	person(kit, p, yaw, rng, false, "non", step)
	vendor_goods(kit, p, yaw, rng.randi() % 4)

static func vendor_goods(kit: MeshKit, p: Vector3 = Vector3.ZERO, yaw: float = 0.0, v: int = 0) -> void:
	var b := Basis(Vector3.UP, yaw)
	kit.box(Transform3D(b, p + Vector3.UP * 1.35), Vector3(0.05, 0.05, 1.9), Color("#8a6a3a"))
	var goods: Color = [Color("#e9c46a"), Color("#f4a261"), Color("#9bc53d"), Color("#e76f51")][v]
	for s in [-1.0, 1.0]:
		var q := p + b * Vector3(0, 0, 0.9 * s)
		kit.cylinder(q + Vector3.UP * 0.35, 0.3, 0.32, Color("#b08a4a"), 6)
		kit.blob(q + Vector3.UP * 0.75, 0.26, goods)

static func tet_plant(kit: MeshKit, p: Vector3, rng: RandomNumberGenerator) -> void:
	TetPlants.put(kit, ["dao", "quat", "dao", "quat", "cuc", "mai"][rng.randi() % 6], p, rng)

static func flower_bike(kit: MeshKit, p: Vector3, yaw: float, rng: RandomNumberGenerator) -> void:
	var b := Basis(Vector3.UP, yaw)
	var frame := Color("#3a3a3a")
	kit.box(Transform3D(b, p + b * Vector3(0, 0.35, 0.55)), Vector3(0.05, 0.62, 0.62), frame)
	kit.box(Transform3D(b, p + b * Vector3(0, 0.35, -0.55)), Vector3(0.05, 0.62, 0.62), frame)
	kit.box(Transform3D(b, p + b * Vector3(0, 0.7, 0)), Vector3(0.05, 0.05, 1.1), frame)
	kit.box(Transform3D(b, p + b * Vector3(0, 0.85, -0.45)), Vector3(0.7, 0.08, 0.7), Color("#8a6a3a"))
	for k in 14:
		var q := p + b * Vector3(rng.randf_range(-0.45, 0.45), rng.randf_range(0.95, 1.6), rng.randf_range(-0.85, -0.05))
		var c: Color = [Color("#f28fb0"), Color("#f7d046"), Color("#ffffff"), Color("#e2432a"), Color("#c06bd6")][rng.randi() % 5]
		kit.blob(q, 0.13, c)

static func bus(kit: MeshKit, p: Vector3, yaw: float, rng: RandomNumberGenerator) -> void:
	var b := Basis(Vector3.UP, yaw)
	var col: Color = [Color("#f4f1ea"), Color("#e24a33"), Color("#2b6cb0"), Color("#f0b429")][rng.randi() % 4]
	kit.box(Transform3D(b, p + Vector3.UP * 1.75), Vector3(2.5, 3.0, 11.0), col)
	kit.box(Transform3D(b, p + b * Vector3(0, 2.2, 0)), Vector3(2.55, 1.0, 10.0), Color("#2c3e50"), 0.4)
	for z in [-3.8, 3.8]:
		for s in [-1.0, 1.0]:
			kit.box(Transform3D(b, p + b * Vector3(1.2 * s, 0.45, z)), Vector3(0.3, 0.9, 0.9), Color("#151515"))

static func stool_at(kit: MeshKit, p: Vector3, r: float, h: float, col: Color) -> void:
	## Ghế nhựa, bàn nhựa vỉa hè: thân loe, mặt có gờ.
	var t := Transform3D(Basis(), p)
	kit.loft(t, [[0.0, r, r, 0.0], [h * 0.86, r * 0.8, r * 0.8, 0.0], [h * 0.88, r * 0.96, r * 0.96, 0.0], [h * 0.97, r * 0.96, r * 0.96, 0.0], [h, r * 0.86, r * 0.86, 0.0], [h * 0.985, 0.005, 0.005, 0.0]], col, 12)
