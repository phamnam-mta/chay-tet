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
	kit.box(Transform3D(b, p + Vector3.UP * 0.55), Vector3(0.3, 0.45, 1.25), col)
	kit.box(Transform3D(b, p + b * Vector3(0, 0.86, -0.15)), Vector3(0.28, 0.12, 0.7), Color("#1b1b1b"))
	kit.box(Transform3D(b, p + b * Vector3(0, 0.3, 0.62)), Vector3(0.09, 0.56, 0.56), Color("#151515"))
	kit.box(Transform3D(b, p + b * Vector3(0, 0.3, -0.62)), Vector3(0.09, 0.56, 0.56), Color("#151515"))
	kit.box(Transform3D(b, p + b * Vector3(0, 1.0, 0.62)), Vector3(0.62, 0.05, 0.05), Color("#444444"))

static func person(kit: MeshKit, p: Vector3, yaw: float, rng: RandomNumberGenerator, sitting: bool = false, hat: String = "") -> void:
	var b := Basis(Vector3.UP, yaw)
	var shirt: Color = SHIRT[rng.randi() % SHIRT.size()]
	var pants: Color = PANTS[rng.randi() % PANTS.size()]
	var skin: Color = SKIN[rng.randi() % SKIN.size()]
	var hip := 0.45 if sitting else 0.85
	if sitting:
		kit.box(Transform3D(b, p + b * Vector3(0, 0.38, -0.22)), Vector3(0.34, 0.16, 0.5), pants)
		kit.box(Transform3D(b, p + b * Vector3(0, 0.2, -0.45)), Vector3(0.3, 0.4, 0.14), pants)
	else:
		kit.box(Transform3D(b, p + Vector3.UP * 0.42), Vector3(0.32, 0.84, 0.2), pants)
	kit.box(Transform3D(b, p + Vector3.UP * (hip + 0.32)), Vector3(0.42, 0.62, 0.24), shirt)
	kit.box(Transform3D(b, p + Vector3.UP * (hip + 0.78)), Vector3(0.22, 0.26, 0.22), skin)
	kit.box(Transform3D(b, p + Vector3.UP * (hip + 0.93)), Vector3(0.24, 0.08, 0.24), Color("#1c1c1c"))
	if hat == "non":
		kit.cone(p + Vector3.UP * (hip + 0.92), 0.38, 0.28, Color("#e7d9a8"), 8)

static func tea_stall(kit: MeshKit, p: Vector3, rng: RandomNumberGenerator) -> void:
	var stool := Color("#d6342b") if rng.randf() < 0.6 else Color("#2c7bd6")
	kit.boxp(p + Vector3.UP * 0.2, Vector3(0.55, 0.4, 0.4), Color("#4a6fa5"))
	for k in rng.randi_range(2, 4):
		var a := TAU * k / 4.0 + rng.randf() * 0.3
		var q := p + Vector3(cos(a) * 0.75, 0, sin(a) * 0.75)
		kit.boxp(q + Vector3.UP * 0.14, Vector3(0.3, 0.28, 0.3), stool)
		if rng.randf() < 0.5:
			person(kit, q + Vector3.UP * 0.05, a + PI * 0.5, rng, true)
	kit.cylinder(p + Vector3(0, 0.4, 0), 0.08, 0.2, Color("#d9cfa0"), 5)

static func vendor(kit: MeshKit, p: Vector3, yaw: float, rng: RandomNumberGenerator) -> void:
	person(kit, p, yaw, rng, false, "non")
	var b := Basis(Vector3.UP, yaw)
	kit.box(Transform3D(b, p + Vector3.UP * 1.35), Vector3(0.05, 0.05, 1.9), Color("#8a6a3a"))
	var goods: Color = [Color("#e9c46a"), Color("#f4a261"), Color("#9bc53d"), Color("#e76f51")][rng.randi() % 4]
	for s in [-1.0, 1.0]:
		var q := p + b * Vector3(0, 0, 0.9 * s)
		kit.cylinder(q + Vector3.UP * 0.35, 0.3, 0.32, Color("#b08a4a"), 6)
		kit.blob(q + Vector3.UP * 0.75, 0.26, goods)

static func tet_plant(kit: MeshKit, p: Vector3, rng: RandomNumberGenerator) -> void:
	kit.cylinder(p, 0.28, 0.45, Color("#7a3e22"), 7)
	if rng.randf() < 0.5:
		# cành đào: thân nâu, hoa hồng
		kit.boxp(p + Vector3.UP * 1.0, Vector3(0.08, 1.2, 0.08), Color("#4b3426"))
		for k in 5:
			var q := p + Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(1.2, 1.9), rng.randf_range(-0.5, 0.5))
			kit.blob(q, rng.randf_range(0.22, 0.34), Color("#f28fb0").lerp(Color("#e85d8f"), rng.randf()))
	else:
		# cây quất: tán xanh tròn, quả cam
		kit.blob(p + Vector3.UP * 1.05, 0.6, Color("#3e7d3a"))
		for k in 7:
			var a := rng.randf() * TAU
			kit.blob(p + Vector3(cos(a) * 0.5, 0.9 + rng.randf() * 0.5, sin(a) * 0.5), 0.07, Color("#f39c12"))
		kit.boxp(p + Vector3.UP * 1.0 + Vector3(0.3, 0.2, 0.1), Vector3(0.12, 0.2, 0.02), Color("#d1202a"))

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
