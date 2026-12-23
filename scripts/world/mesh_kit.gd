class_name MeshKit
extends RefCounted
## Gom hình khối vào một mảng đỉnh để vẽ bằng một lệnh vẽ.
## Màu đỉnh mang màu vật liệu; UV.x > 1.5 đánh dấu bề mặt tự phát sáng ban đêm,
## UV.y lưu độ sáng (0..1) của phần phát sáng.

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var uv := PackedVector2Array()
var tag := 0.0            # loại bề mặt cho city.gdshader (0.2 tường, 0.4 kính, 0.5 cửa hàng…)
var dark: MeshKit = null    # lớp bóng mềm đi kèm (shade.gdshader), null thì bỏ qua
var solid: MeshKit = null   # phần có đổ bóng thật (ban công, mái hiên, cột); null thì gộp luôn vào đây
var near: MeshKit = null    # chỉ vẽ khi ở gần: song sắt, xe và người đủ chi tiết
var mid: MeshKit = null     # bản đơn giản thay cho near khi ở xa hơn
var khuon := false          # loft tiện đủ vòng trong lòng bát đĩa: pháp tuyến theo đúng chiều đi của biên dạng
var leaf: MeshKit = null    # tán lá dán ảnh (la.gdshader)
var foot = null             # mảng chân nhà cho ShadeMap: khối lớn đứng trên đất tự ghi vào đây
var detail := 1.0        # nhỏ hơn 1: ít mặt hơn, cho xe cộ đông

func clear() -> void:
	v.clear(); n.clear(); c.clear(); uv.clear()

func is_empty() -> bool:
	return v.is_empty()

func tri(a: Vector3, b: Vector3, d: Vector3, col: Color, glow: float = 0.0) -> void:
	# Godot coi mặt trước là chiều kim đồng hồ: phát (a, d, b) với pháp tuyến (b-a)x(d-a).
	var nn := (b - a).cross(d - a).normalized()
	var u := Vector2(2.0 + tag, glow) if glow > 0.0 else Vector2(tag, 0.0)
	v.append(a); v.append(d); v.append(b)
	n.append(nn); n.append(nn); n.append(nn)
	c.append(col); c.append(col); c.append(col)
	uv.append(u); uv.append(u); uv.append(u)

func quad(a: Vector3, b: Vector3, cc: Vector3, d: Vector3, col: Color, glow: float = 0.0) -> void:
	## a-b-c-d theo chiều kim đồng hồ khi nhìn từ phía mặt trước.
	tri(a, b, cc, col, glow)
	tri(a, cc, d, col, glow)

func box(xf: Transform3D, size: Vector3, col: Color, glow: float = 0.0, top: bool = true, bottom: bool = false, col_top: Color = Color(0, 0, 0, 0)) -> void:
	var h := size * 0.5
	var p := [
		xf * Vector3(-h.x, -h.y, -h.z), xf * Vector3(h.x, -h.y, -h.z), xf * Vector3(h.x, h.y, -h.z), xf * Vector3(-h.x, h.y, -h.z),
		xf * Vector3(-h.x, -h.y, h.z), xf * Vector3(h.x, -h.y, h.z), xf * Vector3(h.x, h.y, h.z), xf * Vector3(-h.x, h.y, h.z)]
	quad(p[4], p[5], p[6], p[7], col, glow) # +z
	quad(p[1], p[0], p[3], p[2], col, glow) # -z
	quad(p[5], p[1], p[2], p[6], col, glow) # +x
	quad(p[0], p[4], p[7], p[3], col, glow) # -x
	if top:
		quad(p[7], p[6], p[2], p[3], col_top if col_top.a > 0.0 else col, glow)
	if bottom:
		quad(p[0], p[1], p[5], p[4], col, glow)
	if foot != null and p[0].y < 1.5 and p[3].y > 3.5 and p[0].distance_to(p[1]) > 2.5 and p[0].distance_to(p[4]) > 2.5:
		foot.append([PackedVector2Array([Vector2(p[0].x, p[0].z), Vector2(p[1].x, p[1].z), Vector2(p[5].x, p[5].z), Vector2(p[4].x, p[4].z)]), p[3].y])

func boxp(center: Vector3, size: Vector3, col: Color, yaw: float = 0.0, glow: float = 0.0) -> void:
	box(Transform3D(Basis(Vector3.UP, yaw), center), size, col, glow)

func prism_roof(xf: Transform3D, size: Vector3, col: Color) -> void:
	## Mái dốc hai mái (nhà phố cổ), sống mái chạy theo trục z.
	var h := size * 0.5
	var a := xf * Vector3(-h.x, 0, -h.z)
	var b := xf * Vector3(h.x, 0, -h.z)
	var cc := xf * Vector3(h.x, 0, h.z)
	var d := xf * Vector3(-h.x, 0, h.z)
	var r1 := xf * Vector3(0, size.y, -h.z)
	var r2 := xf * Vector3(0, size.y, h.z)
	quad(a, d, r2, r1, col)
	quad(cc, b, r1, r2, col)
	tri(b, a, r1, col.darkened(0.1))
	tri(d, cc, r2, col.darkened(0.1))

func cylinder(base: Vector3, radius: float, height: float, col: Color, seg: int = 6, glow: float = 0.0) -> void:
	for k in seg:
		var a0 := TAU * k / seg
		var a1 := TAU * (k + 1) / seg
		var p0 := base + Vector3(cos(a0) * radius, 0, sin(a0) * radius)
		var p1 := base + Vector3(cos(a1) * radius, 0, sin(a1) * radius)
		quad(p1, p0, p0 + Vector3.UP * height, p1 + Vector3.UP * height, col, glow)
		tri(base + Vector3.UP * height, p1 + Vector3.UP * height, p0 + Vector3.UP * height, col, glow)

func cone(base: Vector3, radius: float, height: float, col: Color, seg: int = 7) -> void:
	var tip := base + Vector3.UP * height
	for k in seg:
		var a0 := TAU * k / seg
		var a1 := TAU * (k + 1) / seg
		var p0 := base + Vector3(cos(a0) * radius, 0, sin(a0) * radius)
		var p1 := base + Vector3(cos(a1) * radius, 0, sin(a1) * radius)
		tri(p1, p0, tip, col)

func blob(center: Vector3, r: float, col: Color, glow: float = 0.0) -> void:
	## Khối tròn: chùm hoa, quả, đèn lồng, bụi lá. Nhỏ thì ít mặt.
	var fine := r > 0.2
	sq(Transform3D(Basis(), center), Vector3(r, r, r), 1.0, col, 9 if fine else 6, 6 if fine else 4, glow)

static var _lanterns := {}

func lantern(p: Vector3, r: float, col: Color) -> void:
	## Đèn lồng vải: thân bẹt có múi, hai nắp vàng, tua rủ.
	var key := col.to_html() + str(detail)
	if not _lanterns.has(key):
		var k := MeshKit.new()
		var seg := 16 if detail >= 1.0 else 10
		var pr := [[-0.78, 0.42], [-0.6, 0.78], [-0.25, 1.0], [0.25, 1.0], [0.6, 0.78], [0.78, 0.42]]
		for j in pr.size() - 1:
			for i in seg:
				var q := []
				for w in [[j, i], [j, i + 1], [j + 1, i + 1], [j + 1, i]]:
					var an: float = TAU * w[1] / seg
					var rr: float = pr[w[0]][1] * (1.0 if int(w[1]) % 2 == 0 else 0.93)
					var o := Vector3(cos(an), 0, sin(an))
					q.append([o * rr + Vector3.UP * pr[w[0]][0], (o + Vector3.UP * pr[w[0]][0]).normalized()])
				var sh := col.darkened(0.14) if i % 2 == 0 else col
				k._smooth(q[0][0], q[1][0], q[2][0], q[0][1], q[1][1], q[2][1], sh, 0.9)
				k._smooth(q[0][0], q[2][0], q[3][0], q[0][1], q[2][1], q[3][1], sh, 0.9)
		var gold := Color("#d9a63a")
		k.cylinder(Vector3(0, 0.76, 0), 0.42, 0.14, gold, 8)
		k.cylinder(Vector3(0, -0.92, 0), 0.4, 0.16, gold, 8)
		k.cylinder(Vector3(0, -1.75, 0), 0.09, 0.85, Color("#c3202a"), 4)
		_lanterns[key] = k.to_mesh()
	add_arrays(_lanterns[key], Transform3D(Basis(Vector3.UP, p.x * 3.0).scaled(Vector3.ONE * r), p))

static var _trees: Array = []
static var _trees_detail := -1.0

func tree(p: Vector3, h: float, r: float, rng: RandomNumberGenerator) -> void:
	## Cây vỉa hè: thân cong có chạc, tán là những tấm ảnh chùm lá quay ra ngoài. Sáu mẫu dựng sẵn rồi chép.
	if _trees.is_empty() or _trees_detail != detail:
		_trees.clear()
		_trees_detail = detail
		for i in 6:
			var g := RandomNumberGenerator.new()
			g.seed = 31 + i
			var k := MeshKit.new()
			var lf := MeshKit.new()
			k.detail = detail
			var bark := Color("#7d6a57")
			var t := Transform3D()
			var bend := Vector3(g.randf_range(-0.05, 0.05), 0.5, g.randf_range(-0.05, 0.05))
			k.limb(t, Vector3(0, -0.01, 0), Vector3(bend.x * 0.15, 0.08, bend.z * 0.15), 0.036, 0.025, bark, 8)
			k.limb(t, Vector3(bend.x * 0.15, 0.08, bend.z * 0.15), bend, 0.025, 0.019, bark, 7)
			k.limb(t, bend, Vector3(bend.x * 0.5, 0.92, bend.z * 0.5), 0.019, 0.010, bark, 6)
			var tint := Color("#5f7f45").lerp(Color("#84994e"), g.randf())
			var hubs: Array = []
			for j in 9:
				var a := TAU * j / 6.0 + g.randf_range(-0.35, 0.35)
				var o := Vector3(cos(a) * 0.23, g.randf_range(0.72, 0.94), sin(a) * 0.23) if j < 6 else Vector3(cos(a * 2.0) * 0.1, g.randf_range(0.95, 1.08), sin(a * 2.0) * 0.1)
				if j < 6:
					k.limb(t, bend.lerp(Vector3(0, 0.8, 0), g.randf() * 0.4), o * Vector3(0.95, 0.97, 0.95), 0.011, 0.004, bark, 5)
				hubs.append([o, Vector3(g.randf_range(0.14, 0.2), g.randf_range(0.09, 0.13), g.randf_range(0.14, 0.2))])
			for j in int(150 * detail):
				var q: Array = hubs[j % hubs.size()]
				var d := Vector3(g.randfn(), g.randfn() + 0.2, g.randfn()).normalized()
				lf.card(q[0] + d * q[1] * g.randf_range(0.45, 1.0), d, g.randf_range(0.085, 0.125) / sqrt(detail), h, r, tint, q[0].y, g)
			_trees.append([k.to_mesh(), lf.to_mesh()])
	var w: Array = _trees[rng.randi() % 6]
	var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(r, h, r)), p)
	add_arrays(w[0], xf)
	low("leaf").add_arrays(w[1], xf)

func card(pp: Vector3, d: Vector3, sz: float, h: float, r: float, tint: Color, mid_y: float, g: RandomNumberGenerator) -> void:
	## Một tấm ảnh chùm lá; pháp tuyến hướng ra ngoài tán để cả tán ăn nắng như một khối tròn.
	var face := (d + Vector3(g.randf_range(-0.8, 0.8), g.randf_range(-0.3, 0.6), g.randf_range(-0.8, 0.8))).normalized()
	var ax := face.cross(Vector3(g.randfn(), g.randfn(), g.randfn())).normalized()
	var ay := face.cross(ax)
	var nn := (d + (pp - Vector3(0, mid_y - 0.12, 0)).normalized() * 0.7).normalized()
	var occ := clampf(0.66 + d.y * 0.32 + (pp.y - mid_y) * 1.2, 0.28, 1.0)
	var lc := Color(tint.lerp(Color("#a3ac58"), g.randf() * 0.4).lightened(g.randf_range(-0.1, 0.08)), occ)
	var sq := Vector3(1.0, r / h, 1.0)      # bù phần kéo giãn theo chiều cao cây
	var u := Vector2(g.randi() % 2, g.randi() % 2) * 0.5
	var q := [pp - (ax + ay) * sz * sq, pp + (ax - ay) * sz * sq, pp + (ax + ay) * sz * sq, pp + (ay - ax) * sz * sq]
	for i in [0, 1, 2, 0, 2, 3]:
		v.append(q[i])
		n.append(nn)
		c.append(lc)
		uv.append(u + [Vector2(0.01, 0.01), Vector2(0.49, 0.01), Vector2(0.49, 0.49), Vector2(0.01, 0.49)][i])

func wire(a: Vector3, b: Vector3, sag: float, col: Color, thick: float = 0.04, seg: int = 5) -> void:
	## Dây điện võng giữa hai cột.
	var prev := a
	for k in range(1, seg + 1):
		var t := float(k) / seg
		var p := a.lerp(b, t) - Vector3.UP * sag * 4.0 * t * (1.0 - t)
		var d := p - prev
		var side := d.cross(Vector3.UP).normalized() * thick
		quad(prev - side, p - side, p + side, prev + side, col)
		quad(prev, p, p + Vector3.UP * thick * 1.5, prev + Vector3.UP * thick * 1.5, col)
		prev = p

func packed() -> Array:
	## Mảng lưới đã gộp các đỉnh trùng nhau. Gọi được từ luồng phụ.
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_TEX_UV] = uv
	var st := SurfaceTool.new()
	st.create_from_arrays(arr)
	st.index()
	return st.commit_to_arrays()

func low(part: String) -> MeshKit:
	## Bộ phận theo khoảng cách, thiếu thì trả về chính nó.
	var k: MeshKit = get(part)
	return k if k else self

func to_mesh(existing: ArrayMesh = null) -> ArrayMesh:
	var m := existing if existing else ArrayMesh.new()
	if v.is_empty():
		return m
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_TEX_UV] = uv
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

func quad_uv(a: Vector3, b: Vector3, cc: Vector3, d: Vector3, uv_rect: Rect2, col: Color = Color.WHITE) -> void:
	## Mặt có ảnh (biển hiệu): a dưới-trái, b dưới-phải, cc trên-phải, d trên-trái.
	var nn := (b - a).cross(d - a).normalized()
	var u0 := uv_rect.position
	var u1 := uv_rect.end
	# hai tam giác (a,d,b) và (b,d,cc): chiều kim đồng hồ nhìn từ mặt trước
	var pts := [a, d, b, b, d, cc]
	var uvs := [Vector2(u0.x, u1.y), Vector2(u0.x, u0.y), Vector2(u1.x, u1.y), Vector2(u1.x, u1.y), Vector2(u0.x, u0.y), Vector2(u1.x, u0.y)]
	for k in 6:
		v.append(pts[k]); n.append(nn); c.append(col); uv.append(uvs[k])

func quad_to(a: Vector3, b: Vector3, cc: Vector3, d: Vector3, want: Vector3, col: Color, glow: float = 0.0) -> void:
	## Như quad() nhưng tự lật để mặt trước hướng về phía `want`.
	if (b - a).cross(d - a).dot(want) >= 0.0:
		quad(a, b, cc, d, col, glow)
	else:
		quad(d, cc, b, a, col, glow)

# ------------------------------------------------------------------ khối tròn, pháp tuyến mượt
func _smooth(p0: Vector3, p1: Vector3, p2: Vector3, n0: Vector3, n1: Vector3, n2: Vector3, col: Color, glow: float) -> void:
	var f := (p1 - p0).cross(p2 - p0)
	if f.length_squared() < 1e-12:
		return
	if f.dot(n0 + n1 + n2) < 0.0:
		var tp := p1
		p1 = p2
		p2 = tp
		var tn := n1
		n1 = n2
		n2 = tn
	var u := Vector2(2.0 + tag, glow) if glow > 0.0 else Vector2(tag, 0.0)
	v.append(p0); v.append(p2); v.append(p1)
	n.append(n0); n.append(n2); n.append(n1)
	for k in 3:
		c.append(col)
		uv.append(u)

func sq(xf: Transform3D, r: Vector3, e: float, col: Color, seg: int = 10, rings: int = 6, glow: float = 0.0) -> void:
	## Khối bầu: e = 1 là hình bầu dục, e càng nhỏ càng giống hộp bo góc.
	seg = maxi(5, roundi(seg * detail))
	rings = maxi(3, roundi(rings * detail))
	var pt: Array[PackedVector3Array] = []
	var nm: Array[PackedVector3Array] = []
	var ni := xf.basis.inverse().transposed()
	for j in rings + 1:
		var a := -PI * 0.5 + PI * j / rings
		var ca := _pw(cos(a), e)
		var sa := _pw(sin(a), e)
		var pr := PackedVector3Array()
		var nr := PackedVector3Array()
		for i in seg + 1:
			var b := TAU * i / seg
			pr.append(xf * Vector3(r.x * ca * _pw(cos(b), e), r.y * sa, r.z * ca * _pw(sin(b), e)))
			var w := Vector3(_pw(cos(a), 2.0 - e) * _pw(cos(b), 2.0 - e) / r.x, _pw(sin(a), 2.0 - e) / r.y, _pw(cos(a), 2.0 - e) * _pw(sin(b), 2.0 - e) / r.z)
			nr.append((ni * w).normalized())
		pt.append(pr)
		nm.append(nr)
	for j in rings:
		for i in seg:
			_smooth(pt[j][i], pt[j][i + 1], pt[j + 1][i + 1], nm[j][i], nm[j][i + 1], nm[j + 1][i + 1], col, glow)
			_smooth(pt[j][i], pt[j + 1][i + 1], pt[j + 1][i], nm[j][i], nm[j + 1][i + 1], nm[j + 1][i], col, glow)

static func _pw(x: float, e: float) -> float:
	return signf(x) * pow(absf(x), e) if absf(x) > 1e-6 else 0.0

func limb(xf: Transform3D, a: Vector3, b: Vector3, ra: float, rb: float, col: Color, seg: int = 7) -> void:
	## Đoạn tay chân thuôn, hai đầu tròn.
	seg = maxi(4, roundi(seg * detail))
	a = xf * a
	b = xf * b
	var d := (b - a).normalized()
	var sx := d.cross(Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT).normalized()
	var sz := d.cross(sx)
	var prof := [[a - d * ra, 0.0, -1.0], [a - d * ra * 0.6, ra * 0.8, -0.6], [a, ra, 0.0], [b, rb, 0.0], [b + d * rb * 0.6, rb * 0.8, 0.6], [b + d * rb, 0.0, 1.0]]
	for j in prof.size() - 1:
		for i in seg:
			var q := []
			for w in [[j, i], [j, i + 1], [j + 1, i + 1], [j + 1, i]]:
				var an: float = TAU * w[1] / seg
				var o: Vector3 = sx * cos(an) + sz * sin(an)
				var pf: Array = prof[w[0]]
				q.append([pf[0] + o * pf[1], (o * sqrt(maxf(0.0, 1.0 - pf[2] * pf[2])) + d * pf[2]).normalized()])
			_smooth(q[0][0], q[1][0], q[2][0], q[0][1], q[1][1], q[2][1], col, 0.0)
			_smooth(q[0][0], q[2][0], q[3][0], q[0][1], q[2][1], q[3][1], col, 0.0)

func tube(xf: Transform3D, pts: Array[Vector3], rad: Array, col: Color, seg: int = 14, sub: int = 4, open_end: bool = false) -> void:
	## Ống cong trơn qua các điểm: ống quần, tay áo. rad: bán kính tại từng điểm; hai đầu bo tròn.
	var line: Array[Vector3] = []
	var rr: Array[float] = []
	var S := (pts.size() - 1) * sub
	for i in S + 1:
		var f := float(i) / sub
		var a := mini(int(f), pts.size() - 2)
		line.append(pts[a].cubic_interpolate(pts[a + 1], pts[maxi(a - 1, 0)], pts[mini(a + 2, pts.size() - 1)], f - a))
		rr.append(cubic_interpolate(rad[a], rad[a + 1], rad[maxi(a - 1, 0)], rad[mini(a + 2, pts.size() - 1)], f - a))
	var d0 := (line[1] - line[0]).normalized()
	var d1 := (line[S] - line[S - 1]).normalized()
	for t: float in [0.45, 0.8, 1.0]:
		line.push_front(line[0] if t < 0.0 else pts[0] - d0 * rad[0] * t)
		rr.push_front(rad[0] * sqrt(maxf(0.0, 1.0 - t * t)))
	if not open_end:
		for t: float in [0.45, 0.8, 1.0]:
			line.append(pts[-1] + d1 * rad[-1] * t)
			rr.append(rad[-1] * sqrt(maxf(0.0, 1.0 - t * t)))
	var side := d0.cross(Vector3.FORWARD if absf(d0.z) < 0.9 else Vector3.RIGHT).normalized()
	var ni := xf.basis.orthonormalized()
	var rows := []
	for i in line.size():
		var d := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		side = (side - d * side.dot(d)).normalized()
		var up := d.cross(side)
		var ds := line[mini(i + 1, line.size() - 1)].distance_to(line[maxi(i - 1, 0)])
		var sl := clampf((rr[maxi(i - 1, 0)] - rr[mini(i + 1, line.size() - 1)]) / maxf(ds, 0.0005), -4.0, 4.0)
		var r := []
		for j in seg + 1:
			var an := TAU * j / seg
			var o := side * cos(an) + up * sin(an)
			r.append([xf * (line[i] + o * rr[i]), (ni * (o + d * sl)).normalized()])
		rows.append(r)
	for i in line.size() - 1:
		for j in seg:
			var a: Array = rows[i][j]
			var b: Array = rows[i][j + 1]
			var c2: Array = rows[i + 1][j + 1]
			var e: Array = rows[i + 1][j]
			_smooth(a[0], b[0], c2[0], a[1], b[1], c2[1], col, 0.0)
			_smooth(a[0], c2[0], e[0], a[1], c2[1], e[1], col, 0.0)

func loft(xf: Transform3D, prof: Array, col: Color, seg: int = 12, gap: float = 0.0, e: float = 0.9, inside: bool = false) -> void:
	## Ống bọc theo thân: mỗi vòng là [y, nửa rộng, nửa dày, lệch z]. gap: nửa góc hở phía trước (áo khoác, tóc xõa).
	seg = maxi(6, roundi(seg * detail))
	var ni := xf.basis.inverse().transposed()
	var pt: Array[PackedVector3Array] = []
	var nm: Array[PackedVector3Array] = []
	var ao: Array[float] = []
	for j in prof.size():
		var r: Array = prof[j]
		var a: Array = prof[maxi(0, j - 1)]
		var b: Array = prof[mini(prof.size() - 1, j + 1)]
		var dy: float = b[0] - a[0]
		var sl: float = -((b[1] + b[2]) - (a[1] + a[2])) * 0.5 / (dy if absf(dy) > 1e-4 else 1e-4)
		var pr := PackedVector3Array()
		var nr := PackedVector3Array()
		for i in seg + 1:
			var an := gap + (TAU - gap * 2.0) * i / seg
			var sx := _pw(sin(an), e)
			var cz := _pw(cos(an), e)
			pr.append(xf * Vector3(r[1] * sx, r[0], r[3] + r[2] * cz))
			var o := Vector3(sx / maxf(r[1], 0.01), 0, cz / maxf(r[2], 0.01)).normalized()
			if khuon:
				var fl := Vector2(dy, -((b[1] + b[2]) - (a[1] + a[2])) * 0.5).normalized()
				o = Vector3(o.x * fl.x, fl.y, o.z * fl.x)
			else: o.y = clampf(sl, -3.0, 3.0)
			nr.append((ni * (-o if inside else o)).normalized())
		ao.append(r[4] if r.size() > 4 else 1.0)
		pt.append(pr)
		nm.append(nr)
	for j in prof.size() - 1:
		for i in seg:
			var c0 := Color(col, ao[j])
			var c1 := Color(col, ao[j + 1])
			_smooth(pt[j][i], pt[j][i + 1], pt[j + 1][i + 1], nm[j][i], nm[j][i + 1], nm[j + 1][i + 1], (c0 if pt[j][i].y > pt[j + 1][i].y else c1) if ao[j] == ao[j + 1] else Color(col, (ao[j] + ao[j + 1]) * 0.5), 0.0)
			_smooth(pt[j][i], pt[j + 1][i + 1], pt[j + 1][i], nm[j][i], nm[j + 1][i + 1], nm[j + 1][i], c0 if ao[j] == ao[j + 1] else Color(col, (ao[j] + ao[j + 1]) * 0.5), 0.0)

func fade(a: Vector3, b: Vector3, cc: Vector3, d: Vector3, near: float, far: float = 0.0) -> void:
	## Mảng bóng chuyển dần: cạnh a-b đậm `near`, cạnh d-cc đậm `far`.
	if dark == null:
		return
	for w in [[a, near], [b, near], [cc, far], [a, near], [cc, far], [d, far]]:
		dark.v.append(w[0]); dark.n.append(Vector3.UP); dark.c.append(Color(0, 0, 0, w[1])); dark.uv.append(Vector2.ZERO)

func pool(p: Vector3, r: float, a: float, sz: float = 1.0, yaw: float = 0.0) -> void:
	## Vũng bóng tròn dưới gốc cây, gầm xe.
	if dark == null:
		return
	var b := Basis(Vector3.UP, yaw)
	for i in 10:
		var q := [p + b * Vector3(cos(TAU * i / 10.0) * r, 0, sin(TAU * i / 10.0) * r * sz), p + b * Vector3(cos(TAU * (i + 1) / 10.0) * r, 0, sin(TAU * (i + 1) / 10.0) * r * sz)]
		for w in [[p, a], [q[0], 0.0], [q[1], 0.0]]:
			dark.v.append(w[0]); dark.n.append(Vector3.UP); dark.c.append(Color(0, 0, 0, w[1])); dark.uv.append(Vector2.ZERO)

func cap(xf: Transform3D, r: Vector3, line: Callable, col: Color, seg: int = 12, rings: int = 5) -> void:
	## Mảng tóc ôm sọ: từ đỉnh đầu xuống tới chân tóc, line(góc, bên) trả về độ dài chân tóc (góc 0 là trước trán, bên -1 hoặc 1).
	seg = maxi(8, roundi(seg * detail))
	rings = maxi(3, roundi(rings * detail))
	var pt: Array[PackedVector3Array] = []
	var nm: Array[PackedVector3Array] = []
	var ni := xf.basis.inverse().transposed()
	for j in rings + 1:
		var pr := PackedVector3Array()
		var nr := PackedVector3Array()
		for i in seg + 1:
			var an := TAU * i / seg - PI
			var f: float = line.call(absf(an), signf(an)) * j / rings
			var d := Vector3(sin(f) * sin(an), cos(f), sin(f) * cos(an))
			var k := 1.0 if j < rings else 0.93       # mép tóc ép sát da
			pr.append(xf * (d * r * k))
			nr.append((ni * (d / r)).normalized())
		pt.append(pr)
		nm.append(nr)
	for j in rings:
		for i in seg:
			_smooth(pt[j][i], pt[j][i + 1], pt[j + 1][i + 1], nm[j][i], nm[j][i + 1], nm[j + 1][i + 1], col, 0.0)
			_smooth(pt[j][i], pt[j + 1][i + 1], pt[j + 1][i], nm[j][i], nm[j + 1][i + 1], nm[j + 1][i], col, 0.0)

func wheel(xf: Transform3D, o: Vector3, r: float, w: float, col: Color, seg: int = 14, hub: Color = Color("#b9bcc0")) -> void:
	## Bánh xe, trục nằm theo X.
	seg = maxi(8, roundi(seg * detail))
	for k in seg:
		var a0 := TAU * k / seg
		var a1 := TAU * (k + 1) / seg
		var d0 := Vector3(0, cos(a0), sin(a0))
		var d1 := Vector3(0, cos(a1), sin(a1))
		var h := Vector3(w * 0.5, 0, 0)
		var n0 := xf.basis * d0
		var n1 := xf.basis * d1
		_smooth(xf * (o + d0 * r - h), xf * (o + d1 * r - h), xf * (o + d1 * r + h), n0, n1, n1, col, 0.0)
		_smooth(xf * (o + d0 * r - h), xf * (o + d1 * r + h), xf * (o + d0 * r + h), n0, n1, n0, col, 0.0)
		for s in [-1.0, 1.0]:
			var nx: Vector3 = xf.basis * Vector3(s, 0, 0)
			var q: Vector3 = o + h * s
			_smooth(xf * (q + d0 * r), xf * (q + d1 * r), xf * (q + d1 * r * 0.62), nx, nx, nx, col, 0.0)
			_smooth(xf * (q + d0 * r), xf * (q + d1 * r * 0.62), xf * (q + d0 * r * 0.62), nx, nx, nx, col, 0.0)
			_smooth(xf * q, xf * (q + d0 * r * 0.62), xf * (q + d1 * r * 0.62), nx, nx, nx, hub, 0.0)

func add_arrays(m: ArrayMesh, xf: Transform3D = Transform3D(), surf: int = 0) -> void:
	var a := m.surface_get_arrays(surf)
	v.append_array(xf * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array))
	n.append_array(Transform3D(xf.basis, Vector3.ZERO) * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array))
	c.append_array(a[Mesh.ARRAY_COLOR])
	uv.append_array(a[Mesh.ARRAY_TEX_UV])
