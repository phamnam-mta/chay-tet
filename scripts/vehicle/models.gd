class_name Models
extends RefCounted
## Mô hình xe máy và người ngồi xe, kiểu dáng tự thiết kế (không giống mẫu xe thật nào).

static var _cache := {}

static func scooter(body: Color, with_rider: bool = true, rider_shirt: Color = Color("#2c6fbb"), helmet: Color = Color("#d9d9d9"), passenger: bool = false, pass_shirt: Color = Color("#c0392b")) -> ArrayMesh:
	var key := "%s|%s|%s|%s|%s|%s" % [body.to_html(), with_rider, rider_shirt.to_html(), helmet.to_html(), passenger, pass_shirt.to_html()]
	if _cache.has(key):
		return _cache[key]
	var k := MeshKit.new()
	var dark := Color("#1a1a1a")
	var chrome := Color("#b9bcc0")
	# bánh xe
	for z in [0.68, -0.62]:
		k.box(Transform3D(Basis(), Vector3(0, 0.29, z)), Vector3(0.11, 0.58, 0.58), dark)
		k.box(Transform3D(Basis(), Vector3(0, 0.29, z)), Vector3(0.12, 0.22, 0.22), chrome)
	# thân
	k.box(Transform3D(Basis(), Vector3(0, 0.55, -0.25)), Vector3(0.36, 0.42, 0.95), body)
	k.box(Transform3D(Basis(), Vector3(0, 0.36, 0.2)), Vector3(0.3, 0.12, 0.6), body.darkened(0.2))
	k.box(Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(0, 0.78, 0.55)), Vector3(0.34, 0.75, 0.16), body)
	k.box(Transform3D(Basis(), Vector3(0, 0.84, -0.3)), Vector3(0.32, 0.12, 0.85), Color("#2a2420"))
	# tay lái, đèn pha, gương
	k.box(Transform3D(Basis(), Vector3(0, 1.12, 0.62)), Vector3(0.66, 0.06, 0.06), dark)
	k.box(Transform3D(Basis(), Vector3(0, 1.05, 0.7)), Vector3(0.22, 0.14, 0.08), Color("#fff6d8"), 1.0)
	for s in [-1.0, 1.0]:
		k.box(Transform3D(Basis(), Vector3(0.28 * s, 1.32, 0.6)), Vector3(0.02, 0.28, 0.02), dark)
		k.box(Transform3D(Basis(), Vector3(0.3 * s, 1.47, 0.6)), Vector3(0.11, 0.08, 0.02), chrome)
	k.box(Transform3D(Basis(), Vector3(0, 0.72, -0.78)), Vector3(0.24, 0.08, 0.04), Color("#ff3030"), 1.0)
	if with_rider:
		_rider(k, Vector3(0, 0, -0.12), rider_shirt, helmet, true)
	if passenger:
		_rider(k, Vector3(0, 0.04, -0.62), pass_shirt, Color("#f0f0f0"), false)
	var m := k.to_mesh()
	_cache[key] = m
	return m

static func _rider(k: MeshKit, o: Vector3, shirt: Color, helmet: Color, driver: bool) -> void:
	var pants := Color("#2d3436")
	var skin := Color("#d39f78")
	# đùi, cẳng chân
	for s in [-1.0, 1.0]:
		k.box(Transform3D(Basis(), o + Vector3(0.14 * s, 0.95, 0.12)), Vector3(0.15, 0.15, 0.48), pants)
		k.box(Transform3D(Basis(), o + Vector3(0.16 * s, 0.62, 0.36)), Vector3(0.13, 0.5, 0.14), pants)
	k.box(Transform3D(Basis(Vector3.RIGHT, 0.15 if driver else 0.05), o + Vector3(0, 1.32, -0.02)), Vector3(0.44, 0.62, 0.26), shirt)
	k.box(Transform3D(Basis(), o + Vector3(0, 1.72, 0.02)), Vector3(0.2, 0.18, 0.2), skin)
	k.box(Transform3D(Basis(), o + Vector3(0, 1.84, 0.0)), Vector3(0.3, 0.26, 0.32), helmet)
	if driver:
		for s in [-1.0, 1.0]:
			k.box(Transform3D(Basis(Vector3.RIGHT, -0.9), o + Vector3(0.24 * s, 1.28, 0.36)), Vector3(0.11, 0.5, 0.11), shirt)
	else:
		for s in [-1.0, 1.0]:
			k.box(Transform3D(Basis(), o + Vector3(0.25 * s, 1.2, 0.05)), Vector3(0.1, 0.42, 0.1), shirt)

static func car(body: Color) -> ArrayMesh:
	var key := "car|" + body.to_html()
	if _cache.has(key):
		return _cache[key]
	var k := MeshKit.new()
	k.box(Transform3D(Basis(), Vector3(0, 0.62, 0)), Vector3(1.75, 0.7, 4.2), body)
	k.box(Transform3D(Basis(), Vector3(0, 1.22, -0.2)), Vector3(1.55, 0.55, 2.2), Color("#3c4a56"))
	k.box(Transform3D(Basis(), Vector3(0, 1.5, -0.2)), Vector3(1.5, 0.05, 2.0), body)
	for z in [1.35, -1.35]:
		for s in [-1.0, 1.0]:
			k.box(Transform3D(Basis(), Vector3(0.82 * s, 0.33, z)), Vector3(0.25, 0.66, 0.66), Color("#151515"))
	for s in [-1.0, 1.0]:
		k.box(Transform3D(Basis(), Vector3(0.6 * s, 0.72, 2.11)), Vector3(0.3, 0.14, 0.04), Color("#fff6d8"), 1.0)
		k.box(Transform3D(Basis(), Vector3(0.65 * s, 0.75, -2.11)), Vector3(0.3, 0.14, 0.04), Color("#ff2a2a"), 1.0)
	var m := k.to_mesh()
	_cache[key] = m
	return m

static func bus_mesh() -> ArrayMesh:
	if _cache.has("bus"):
		return _cache["bus"]
	var k := MeshKit.new()
	k.box(Transform3D(Basis(), Vector3(0, 1.7, 0)), Vector3(2.5, 2.9, 10.5), Color("#2e8b57"))
	k.box(Transform3D(Basis(), Vector3(0, 2.2, 0)), Vector3(2.55, 1.0, 9.5), Color("#2c3e50"), 0.4)
	k.box(Transform3D(Basis(), Vector3(0, 0.55, 0)), Vector3(2.52, 0.3, 10.52), Color("#f2c14e"))
	for z in [3.6, -3.6]:
		for s in [-1.0, 1.0]:
			k.box(Transform3D(Basis(), Vector3(1.2 * s, 0.45, z)), Vector3(0.3, 0.9, 0.9), Color("#151515"))
	var m := k.to_mesh()
	_cache["bus"] = m
	return m
