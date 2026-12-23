class_name Models
extends RefCounted
## Mô hình xe máy và người ngồi xe, kiểu dáng tự thiết kế (không giống mẫu xe thật nào).

static var _cache := {}
static var detail := 1.0          # xe trong dòng xe dựng ít mặt hơn xe của mình

static func scooter(body: Color, with_rider: bool = true, rider_shirt: Color = Color("#2c6fbb"), helmet: Color = Color("#d9d9d9"), passenger: bool = false, pass_shirt: Color = Color("#c0392b"), pass_female: bool = false, rider_female: bool = false) -> ArrayMesh:
	var key := str(detail) + str(pass_female) + str(rider_female) + "%s|%s|%s|%s|%s|%s" % [body.to_html(), with_rider, rider_shirt.to_html(), helmet.to_html(), passenger, pass_shirt.to_html()]
	if _cache.has(key):
		return _cache[key]
	var k := MeshKit.new()
	k.detail = detail
	var dark := Color("#1a1a1a")
	var chrome := Color("#b9bcc0")
	var t := Transform3D()
	for z in [0.68, -0.62]:
		k.wheel(t, Vector3(0, 0.29, z), 0.29, 0.1, dark, 18, chrome)
	# phuộc trước, giá để chân, ống xả
	for s in [-1.0, 1.0]:
		k.limb(t, Vector3(0.075 * s, 0.3, 0.68), Vector3(0.075 * s, 0.86, 0.5), 0.024, 0.028, chrome, 6)
		k.sq(Transform3D(Basis(), Vector3(0.2 * s, 0.4, 0.22)), Vector3(0.09, 0.022, 0.13), 0.6, dark, 6, 4)
	k.limb(t, Vector3(0.17, 0.36, -0.2), Vector3(0.19, 0.42, -0.85), 0.045, 0.062, Color("#77797d"), 9)
	# chắn bùn, thân sau thuôn đuôi, yếm trước
	k.sq(Transform3D(Basis(), Vector3(0, 0.47, 0.7)), Vector3(0.075, 0.14, 0.26), 0.8, body, 9, 5)
	k.sq(Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, 0.62, -0.38)), Vector3(0.18, 0.2, 0.52), 0.68, body, 14, 7)
	k.sq(Transform3D(Basis(), Vector3(0, 0.43, -0.12)), Vector3(0.13, 0.13, 0.3), 0.7, Color("#4a4c50"), 9, 5)
	k.sq(Transform3D(Basis(), Vector3(0, 0.44, 0.24)), Vector3(0.15, 0.06, 0.32), 0.6, body.darkened(0.3), 10, 4)
	k.sq(Transform3D(Basis(Vector3.RIGHT, -0.3), Vector3(0, 0.74, 0.5)), Vector3(0.19, 0.36, 0.08), 0.72, body, 14, 7)
	k.sq(Transform3D(Basis(Vector3.RIGHT, 0.05), Vector3(0, 0.85, -0.34)), Vector3(0.145, 0.075, 0.5), 0.7, Color("#231e1c"), 12, 5)
	k.limb(t, Vector3(-0.1, 0.88, -0.86), Vector3(0.1, 0.88, -0.86), 0.022, 0.022, chrome, 6)
	# đầu xe, đèn, tay lái, gương
	k.sq(Transform3D(Basis(), Vector3(0, 1.05, 0.56)), Vector3(0.15, 0.1, 0.13), 0.75, body, 12, 6)
	k.sq(Transform3D(Basis(), Vector3(0, 1.04, 0.665)), Vector3(0.09, 0.055, 0.04), 0.75, Color("#fff6d8"), 10, 5, 1.0)
	for s in [-1.0, 1.0]:
		k.limb(t, Vector3(0.06 * s, 1.1, 0.54), Vector3(0.33 * s, 1.12, 0.48), 0.02, 0.026, dark, 6)
		k.limb(t, Vector3(0.22 * s, 1.12, 0.52), Vector3(0.29 * s, 1.34, 0.54), 0.01, 0.01, dark, 5)
		k.sq(Transform3D(Basis(), Vector3(0.31 * s, 1.38, 0.54)), Vector3(0.065, 0.045, 0.016), 0.8, dark, 8, 4)
		k.sq(Transform3D(Basis(), Vector3(0.31 * s, 1.38, 0.526)), Vector3(0.053, 0.034, 0.008), 0.8, Color("#c9d8e4"), 8, 4)
	k.sq(Transform3D(Basis(), Vector3(0, 0.71, -0.88)), Vector3(0.1, 0.045, 0.03), 0.7, Color("#ff3030"), 8, 4, 1.0)
	k.sq(Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(0, 0.52, -0.92)), Vector3(0.09, 0.07, 0.01), 0.4, Color("#f4f4ee"), 6, 4)
	if with_rider:
		var rd := Figure.dress(rider_shirt, rider_female)
		rd.merge({"pose": "ride", "helmet": helmet, "mask": helmet.v < 0.5 or rider_female, "q": 8, "low": "quan"}, true)
		if not rider_female: rd.merge({"wear": "khoac" if rider_shirt.v > 0.75 else rd.wear, "under": Color("#2a2d33"), "pants": Color("#2d3440"), "cut": "ngan"}, true)
		Figure.add(k, t, rd)
	if passenger:
		var ps := Figure.dress(pass_shirt, pass_female)
		ps.merge({"pose": "back", "helmet": Color("#f0f0f0"), "q": 8}, true)
		Figure.add(k, t, ps)
	var m := k.to_mesh()
	_cache[key] = m
	return m

static func car(body: Color) -> ArrayMesh:
	var key := "car|" + body.to_html()
	if _cache.has(key):
		return _cache[key]
	var k := MeshKit.new()
	k.detail = detail
	var t := Transform3D()
	var glass := Color("#2f3b46")
	k.sq(Transform3D(Basis(), Vector3(0, 0.66, 0)), Vector3(0.88, 0.36, 2.12), 0.42, body, 24, 8)
	k.sq(Transform3D(Basis(), Vector3(0, 1.1, -0.2)), Vector3(0.76, 0.42, 1.28), 0.55, glass, 20, 8)
	k.sq(Transform3D(Basis(), Vector3(0, 1.46, -0.25)), Vector3(0.62, 0.07, 0.86), 0.5, body, 16, 5)
	for s in [-1.0, 1.0]:
		for z in [0.62, -0.25, -1.12]:      # trụ cửa
			k.limb(t, Vector3(0.77 * s, 0.96, z + 0.12), Vector3(0.6 * s, 1.46, z - 0.02 if z > 0.0 else z + 0.1), 0.028, 0.024, body, 5)
		k.sq(Transform3D(Basis(), Vector3(0.93 * s, 1.0, 0.72)), Vector3(0.1, 0.07, 0.06), 0.7, body, 8, 4)
		for z in [1.32, -1.32]:
			k.wheel(t, Vector3(0.79 * s, 0.33, z), 0.33, 0.22, Color("#151515"), 18)
		k.sq(Transform3D(Basis(), Vector3(0.6 * s, 0.76, 2.03)), Vector3(0.2, 0.08, 0.08), 0.7, Color("#fff6d8"), 10, 5, 1.0)
		k.sq(Transform3D(Basis(), Vector3(0.62 * s, 0.8, -2.05)), Vector3(0.18, 0.08, 0.06), 0.7, Color("#ff2a2a"), 10, 5, 1.0)
	k.sq(Transform3D(Basis(), Vector3(0, 0.5, 2.08)), Vector3(0.55, 0.1, 0.05), 0.5, Color("#22262a"), 10, 4)
	for z in [2.13, -2.13]:
		k.sq(Transform3D(Basis(), Vector3(0, 0.56 if z > 0.0 else 0.66, z)), Vector3(0.24, 0.06, 0.015), 0.4, Color("#f4f4ee"), 6, 4)
	var m := k.to_mesh()
	_cache[key] = m
	return m

static func bus_mesh() -> ArrayMesh:
	if _cache.has("bus"):
		return _cache["bus"]
	var k := MeshKit.new()
	k.detail = detail
	k.sq(Transform3D(Basis(), Vector3(0, 1.72, 0)), Vector3(1.25, 1.46, 5.25), 0.16, Color("#2e8b57"), 24, 12)
	k.boxp(Vector3(0, 2.2, 0), Vector3(2.53, 0.95, 9.3), Color("#2c3e50"), 0.0, 0.4)
	for i in 7:
		k.boxp(Vector3(0, 2.2, -4.0 + i * 1.33), Vector3(2.56, 0.98, 0.09), Color("#2e8b57"))
	k.boxp(Vector3(0, 0.75, 0), Vector3(2.53, 0.24, 10.0), Color("#f2c14e"))
	k.boxp(Vector3(0, 2.1, 5.24), Vector3(2.1, 1.2, 0.04), Color("#2c3e50"), 0.0, 0.4)
	for z in [3.6, -3.6]:
		for s in [-1.0, 1.0]:
			k.wheel(Transform3D(), Vector3(1.13 * s, 0.46, z), 0.46, 0.28, Color("#151515"), 18)
	var m := k.to_mesh()
	_cache["bus"] = m
	return m

static func tet_bike(dao: bool) -> ArrayMesh:
	## Xe máy chở cành đào hoặc cây quất cao quá đầu.
	var key := "tet|" + str(dao)
	if _cache.has(key):
		return _cache[key]
	var k := MeshKit.new()
	k.detail = detail
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var base := scooter(Color("#6d6f73"), true, Color("#7f5a3a"), Color("#d8c27a"))
	var a := base.surface_get_arrays(0)
	k.v = a[Mesh.ARRAY_VERTEX]
	k.n = a[Mesh.ARRAY_NORMAL]
	k.c = a[Mesh.ARRAY_COLOR]
	k.uv = a[Mesh.ARRAY_TEX_UV]
	k.boxp(Vector3(0, 0.95, -0.85), Vector3(0.9, 0.08, 0.7), Color("#8a6a3a"))
	if dao:
		k.boxp(Vector3(0, 1.8, -0.85), Vector3(0.09, 1.7, 0.09), Color("#4b3426"))
		for i in 16:
			k.blob(Vector3(rng.randf_range(-0.85, 0.85), rng.randf_range(1.6, 3.0), -0.85 + rng.randf_range(-0.6, 0.6)), rng.randf_range(0.2, 0.32), Color("#f28fb0").lerp(Color("#e85d8f"), rng.randf()))
	else:
		k.cylinder(Vector3(0, 0.98, -0.85), 0.32, 0.45, Color("#7a3e22"), 7)
		k.blob(Vector3(0, 2.1, -0.85), 0.85, Color("#3e7d3a"))
		for i in 18:
			var an := rng.randf() * TAU
			k.blob(Vector3(cos(an) * 0.68, 1.6 + rng.randf() * 0.95, -0.85 + sin(an) * 0.68), 0.09, Color("#f39c12"))
	var m := k.to_mesh()
	_cache[key] = m
	return m

static func tricycle() -> ArrayMesh:
	## Xe ba gác chở tủ lạnh và bàn ghế.
	if _cache.has("bagac"):
		return _cache["bagac"]
	var k := MeshKit.new()
	k.detail = detail
	var a := scooter(Color("#2a4f9a"), true, Color("#5b6b4a"), Color("#e8e8e8")).surface_get_arrays(0)
	k.v = a[Mesh.ARRAY_VERTEX]
	k.n = a[Mesh.ARRAY_NORMAL]
	k.c = a[Mesh.ARRAY_COLOR]
	k.uv = a[Mesh.ARRAY_TEX_UV]
	k.boxp(Vector3(0, 0.62, -1.75), Vector3(1.5, 0.12, 1.9), Color("#6e7a86"))
	for s in [-1.0, 1.0]:
		k.wheel(Transform3D(), Vector3(0.82 * s, 0.34, -1.75), 0.34, 0.12, Color("#151515"))
		k.boxp(Vector3(0.74 * s, 0.85, -1.75), Vector3(0.05, 0.35, 1.9), Color("#3f6e9a"))
	k.boxp(Vector3(-0.3, 1.5, -2.1), Vector3(0.7, 1.65, 0.65), Color("#eef1f2"))
	k.boxp(Vector3(0.35, 1.0, -1.4), Vector3(0.6, 0.6, 0.6), Color("#b5793f"))
	k.boxp(Vector3(0.35, 1.45, -1.9), Vector3(0.5, 0.3, 0.8), Color("#c0392b"))
	var m := k.to_mesh()
	_cache["bagac"] = m
	return m
