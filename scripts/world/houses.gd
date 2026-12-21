class_name Houses
extends RefCounted
## Nhà ống Hà Nội dựng bằng khối: tầng trệt mở cửa hàng, biển hiệu, ban công,
## cục nóng điều hòa, bồn nước inox trên mái, mái ngói ở phố cổ.
## Hệ trục cục bộ: x dọc phố, y lên trên, z đi sâu vào trong (mặt tiền ở z = 0).

const FLOOR_H := 3.2
const GLASS := Color("#34414b")
const LIT := Color("#ffd49a")
const SHOP_IN := Color("#7a5434")
const SHUTTER := Color("#8e9296")
const RAIL_COLS := [Color("#2f4f3f"), Color("#f2f0ea"), Color("#3b3b3b"), Color("#7a2f2a")]
const SIGN_POOL := 28 # các ô đầu của bảng chữ là biển hiệu cửa hàng thường

static func build(kit: MeshKit, signs: MeshKit, xf: Transform3D, w: float, depth: float, dist: String,
		rng: RandomNumberGenerator, road_kind: int, pal: Array) -> void:
	if dist == "donganh" and w > 13.0:
		_factory(kit, xf, w, depth, rng)
		return
	if dist == "caugiay" and w > 9.5:
		_tower(kit, signs, xf, w, depth, rng)
		return
	var floors := rng.randi_range(4, 6)
	match dist:
		"phoco": floors = rng.randi_range(2, 4)
		"thanhxuan": floors = rng.randi_range(4, 7)
		"caugiay": floors = rng.randi_range(4, 8)
		"tayho", "longbien": floors = rng.randi_range(3, 5)
		"donganh": floors = rng.randi_range(1, 3)
	if road_kind == CityMap.Kind.ALLEY:
		floors = max(2, floors - 1)
	var H := floors * FLOOR_H + 0.4
	var col: Color = pal[rng.randi() % pal.size()]
	col = col.lightened(rng.randf_range(-0.06, 0.06))
	var ww := w - 0.04
	# thân nhà
	kit.box(xf * Transform3D(Basis(), Vector3(0, H * 0.5, depth * 0.5)), Vector3(ww, H, depth), col, 0.0, true, false, col.darkened(0.25))
	var front := -0.03
	# tầng trệt: cửa hàng mở, cửa cuốn kéo lên một nửa
	var shop_w := ww * 0.86
	var lit_shop := rng.randf() < 0.75
	_face(kit, xf, Vector2(0, 1.45), Vector2(shop_w, 2.7), front, SHOP_IN, 0.7 if lit_shop else 0.0)
	_face(kit, xf, Vector2(0, 2.95), Vector2(shop_w, 0.35), front - 0.01, SHUTTER)
	# biển hiệu
	if road_kind != CityMap.Kind.ALLEY or rng.randf() < 0.3:
		if rng.randf() < 0.78:
			var idx := rng.randi() % SIGN_POOL
			if dist == "phoco" and rng.randf() < 0.4:
				idx = SignAtlas.index_of("ĐÈN LỒNG - HÀNG MÃ") if rng.randf() < 0.5 else SignAtlas.index_of("MỨT TẾT - BÁNH KẸO")
			_sign(signs, xf, Vector2(0, 3.65), Vector2(ww * 0.94, 0.85), -0.14, idx)
			# viền biển hiệu (khung sắt) trong lưới chính
			_face(kit, xf, Vector2(0, 3.65), Vector2(ww * 0.98, 0.95), -0.1, Color("#2c2c2c"))
		if rng.randf() < 0.18 and floors >= 3:
			# biển dọc treo bên mép nhà
			var idx2 := rng.randi() % SIGN_POOL
			var x := ww * 0.5 - 0.25
			var a := xf * Vector3(x, 4.6, -0.9)
			var b := xf * Vector3(x, 4.6, -0.1)
			var c := xf * Vector3(x, 7.6, -0.1)
			var d := xf * Vector3(x, 7.6, -0.9)
			signs.quad_uv(a, b, c, d, SignAtlas.uv_for(idx2), Color(1, 1, 1, 1))
			signs.quad_uv(b, a, d, c, SignAtlas.uv_for(idx2), Color(1, 1, 1, 1))
	# các tầng trên
	var nwin := 1 if ww < 4.6 else 2
	for f in range(1, floors):
		var y0 := f * FLOOR_H + 0.4
		var balcony := rng.randf() < (0.55 if dist != "phoco" else 0.35)
		var rail: Color = RAIL_COLS[rng.randi() % RAIL_COLS.size()]
		for k in nwin:
			var cx := 0.0 if nwin == 1 else (-ww * 0.22 if k == 0 else ww * 0.22)
			var wwid := ww * (0.55 if nwin == 1 else 0.32)
			var lit := rng.randf() < 0.55
			_face(kit, xf, Vector2(cx, y0 + 1.5), Vector2(wwid, 1.9), front, LIT if lit else GLASS, 0.8 if lit else 0.0)
			# khung cửa
			_face(kit, xf, Vector2(cx, y0 + 1.5), Vector2(wwid + 0.24, 2.14), front + 0.01, col.darkened(0.3))
		if balcony:
			kit.box(xf * Transform3D(Basis(), Vector3(0, y0 + 0.05, -0.55)), Vector3(ww * 0.92, 0.16, 1.1), col.darkened(0.12))
			kit.box(xf * Transform3D(Basis(), Vector3(0, y0 + 0.55, -1.08)), Vector3(ww * 0.92, 0.9, 0.05), rail, 0.0, true)
			if rng.randf() < 0.45:
				kit.blob(xf * Vector3(rng.randf_range(-ww * 0.35, ww * 0.35), y0 + 1.2, -0.9), 0.35, Color("#4f8a3a"))
			if rng.randf() < 0.18:
				# cờ đỏ sao vàng treo ngày Tết
				var pole_a := xf * Vector3(-ww * 0.4, y0 + 1.0, -1.1)
				kit.boxp(pole_a + Vector3.UP * 0.7, Vector3(0.05, 1.6, 0.05), Color("#b8b8b8"))
				var flag_c := xf * Vector3(-ww * 0.4 + 0.55, y0 + 2.0, -1.15)
				kit.box(Transform3D(xf.basis, flag_c), Vector3(1.0, 0.66, 0.04), Color("#da251d"))
				kit.blob(flag_c + xf.basis.z * -0.04, 0.13, Color("#ffde00"))
		if rng.randf() < 0.3:
			kit.box(xf * Transform3D(Basis(), Vector3(ww * 0.32, y0 + 2.6, -0.3)), Vector3(0.8, 0.55, 0.3), Color("#e6e6e2"))
	# mái
	if dist == "phoco" and rng.randf() < 0.7:
		kit.prism_roof(xf * Transform3D(Basis(), Vector3(0, H, depth * 0.5)), Vector3(ww + 0.3, 2.2, depth + 0.4), Color("#9c4a2c"))
	else:
		# tường mái thấp
		kit.box(xf * Transform3D(Basis(), Vector3(0, H + 0.45, 0.1)), Vector3(ww, 0.9, 0.2), col.darkened(0.05))
		if rng.randf() < 0.65:
			kit.cylinder(xf * Vector3(rng.randf_range(-ww * 0.25, ww * 0.25), H, depth * 0.6), 0.6, 1.3, Color("#d0d3d6"), 7)
		if rng.randf() < 0.3:
			kit.box(xf * Transform3D(Basis(), Vector3(-ww * 0.2, H + 1.4, depth * 0.3)), Vector3(ww * 0.5, 2.8, depth * 0.3), col.darkened(0.08))
		if rng.randf() < 0.25:
			kit.boxp(xf * Vector3(ww * 0.3, H + 1.5, depth * 0.4), Vector3(0.05, 3.0, 0.05), Color("#777777"))

static func _face(kit: MeshKit, xf: Transform3D, c: Vector2, s: Vector2, z: float, col: Color, glow: float = 0.0) -> void:
	## Mặt phẳng trên mặt tiền, nhìn ra phía đường (-z cục bộ).
	var a := xf * Vector3(c.x + s.x * 0.5, c.y - s.y * 0.5, z)
	var b := xf * Vector3(c.x - s.x * 0.5, c.y - s.y * 0.5, z)
	var cc := xf * Vector3(c.x - s.x * 0.5, c.y + s.y * 0.5, z)
	var d := xf * Vector3(c.x + s.x * 0.5, c.y + s.y * 0.5, z)
	kit.quad_to(a, b, cc, d, -xf.basis.z, col, glow)

static func _sign(signs: MeshKit, xf: Transform3D, c: Vector2, s: Vector2, z: float, idx: int) -> void:
	var a := xf * Vector3(c.x + s.x * 0.5, c.y - s.y * 0.5, z)
	var b := xf * Vector3(c.x - s.x * 0.5, c.y - s.y * 0.5, z)
	var cc := xf * Vector3(c.x - s.x * 0.5, c.y + s.y * 0.5, z)
	var d := xf * Vector3(c.x + s.x * 0.5, c.y + s.y * 0.5, z)
	signs.quad_uv(a, b, cc, d, SignAtlas.uv_for(idx), Color(1, 1, 1, 1))

static func big_sign(signs: MeshKit, kit: MeshKit, xf: Transform3D, text: String, y: float, width: float, z: float = -0.3) -> void:
	_face(kit, xf, Vector2(0, y), Vector2(width + 0.3, width * 0.25 + 0.3), z + 0.05, Color("#2c2c2c"))
	_sign(signs, xf, Vector2(0, y), Vector2(width, width * 0.25), z, SignAtlas.index_of(text))

static func _factory(kit: MeshKit, xf: Transform3D, w: float, depth: float, rng: RandomNumberGenerator) -> void:
	var H := rng.randf_range(6.0, 9.0)
	var wall := Color("#d8d4cb")
	kit.box(xf * Transform3D(Basis(), Vector3(0, H * 0.5, depth * 0.5 + 4.0)), Vector3(w - 1.0, H, depth + 6.0), wall)
	var roof_xf := xf * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, H, depth * 0.5 + 4.0))
	kit.prism_roof(roof_xf, Vector3(depth + 6.5, 1.8, w - 0.6), Color("#5c8fb5"))
	_face(kit, xf, Vector2(0, 2.0), Vector2(w * 0.4, 4.0), 3.95, Color("#6d7278"))
	# tường rào và cổng
	kit.box(xf * Transform3D(Basis(), Vector3(-w * 0.3, 1.0, 0.3)), Vector3(w * 0.38, 2.0, 0.2), Color("#c9c3b5"))
	kit.box(xf * Transform3D(Basis(), Vector3(w * 0.3, 1.0, 0.3)), Vector3(w * 0.38, 2.0, 0.2), Color("#c9c3b5"))

static func _tower(kit: MeshKit, signs: MeshKit, xf: Transform3D, w: float, depth: float, rng: RandomNumberGenerator) -> void:
	var floors := rng.randi_range(12, 24)
	var H := floors * 3.4
	var glass := Color("#7d97aa").lerp(Color("#9fb3bf"), rng.randf())
	var d := max(depth, 18.0)
	kit.box(xf * Transform3D(Basis(), Vector3(0, H * 0.5, d * 0.5 + 2.0)), Vector3(w, H, d), glass)
	for f in floors:
		var y := f * 3.4 + 1.9
		var lit := rng.randf() < 0.5
		_face(kit, xf, Vector2(0, y), Vector2(w * 0.94, 1.6), 1.96, LIT if lit else Color("#3f5566"), 0.7 if lit else 0.0)
		# trên mặt bên
	kit.box(xf * Transform3D(Basis(), Vector3(0, 2.0, 0.6)), Vector3(w * 0.6, 0.3, 3.0), Color("#5d6870"))
