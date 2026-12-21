class_name MeshKit
extends RefCounted
## Gom hình khối vào một mảng đỉnh để vẽ bằng một lệnh vẽ.
## Màu đỉnh mang màu vật liệu; UV.x > 1.5 đánh dấu bề mặt tự phát sáng ban đêm,
## UV.y lưu độ sáng (0..1) của phần phát sáng.

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var uv := PackedVector2Array()

func clear() -> void:
	v.clear(); n.clear(); c.clear(); uv.clear()

func is_empty() -> bool:
	return v.is_empty()

func tri(a: Vector3, b: Vector3, d: Vector3, col: Color, glow: float = 0.0) -> void:
	# Godot coi mặt trước là chiều kim đồng hồ: phát (a, d, b) với pháp tuyến (b-a)x(d-a).
	var nn := (b - a).cross(d - a).normalized()
	var u := Vector2(2.0, glow) if glow > 0.0 else Vector2.ZERO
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
	## Khối bát diện bo tròn thô: tán cây, chùm hoa, đèn lồng.
	var t := center + Vector3.UP * r
	var bt := center - Vector3.UP * r
	var ring := []
	for k in 6:
		var a := TAU * k / 6.0
		ring.append(center + Vector3(cos(a) * r, 0, sin(a) * r))
	for k in 6:
		var p0: Vector3 = ring[k]
		var p1: Vector3 = ring[(k + 1) % 6]
		tri(p1, p0, t, col, glow)
		tri(p0, p1, bt, col.darkened(0.15), glow)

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
