class_name ShadeMap
extends Node
## Bóng nhà của cả khu phố, tính sẵn trên card rồi mỗi điểm ảnh chỉ tra một lần.
## Bước 1 vẽ độ cao mái nhìn từ trên xuống; bước 2 dò về phía mặt trời. Chỉ tính lại khi mặt trời
## đổi góc, có ô phố mới, hay xe đi xa khỏi giữa bản đồ. Nhờ vậy nhà không phải vẽ thêm lượt bóng nào.

const SPAN := 512.0
const STEP := 32.0           # tâm nhảy từng nấc cho bóng khỏi rung

var _high: SubViewport
var _march: SubViewport
var _root: Node2D
var _mat: ShaderMaterial
var _hmat: ShaderMaterial
var _foot := {}              # ô phố -> MeshInstance2D
var _at := Vector2.INF
var _sun := Vector3.ZERO
var _dirty := true
var updates := 0
var _last := -10000

func _ready() -> void:
	_march = _vp()
	add_child(_march)
	_high = _vp()
	_march.add_child(_high)       # nằm trong bước 2 nên được vẽ trước
	_root = Node2D.new()
	_high.add_child(_root)
	_hmat = ShaderMaterial.new()
	_hmat.shader = load("res://shaders/shade_height.gdshader")
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/shade_march.gdshader")
	_mat.set_shader_parameter("hmap", _high.get_texture())
	_mat.set_shader_parameter("span", SPAN)
	var r := ColorRect.new()
	r.material = _mat
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	_march.add_child(r)
	resize()
	RenderingServer.global_shader_parameter_set("g_shade_map", _march.get_texture())

func _vp() -> SubViewport:
	var v := SubViewport.new()
	v.disable_3d = true
	v.transparent_bg = true
	v.render_target_update_mode = SubViewport.UPDATE_DISABLED
	return v

func resize() -> void:
	var n := 1024 if Gfx.level >= 2 else 512
	_high.size = Vector2i(n, n)
	_march.size = Vector2i(n, n)
	_dirty = true

func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set("g_shade", Vector4.ZERO)

func add(key: Vector2i, foot: Array) -> void:
	## foot: mỗi nhà [bốn góc theo trục x z, độ cao mái].
	drop(key)
	if foot.is_empty():
		return
	var v := PackedVector2Array()
	var uv := PackedVector2Array()
	for f in foot:
		var p: PackedVector2Array = f[0]
		for i in [0, 1, 2, 0, 2, 3]:
			v.append(p[i])
			uv.append(Vector2(f[1], 0))
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var mi := MeshInstance2D.new()
	mi.mesh = m
	mi.material = _hmat
	_root.add_child(mi)
	_foot[key] = mi
	_dirty = true

func drop(key: Vector2i) -> void:
	if _foot.has(key):
		_foot[key].queue_free()
		_foot.erase(key)

func tick(focus: Vector3, sun: Vector3) -> void:
	var c := Vector2(focus.x, focus.z).snapped(Vector2(STEP, STEP))
	var moved := _at.x == INF or (Vector2(focus.x, focus.z) - _at).length() > STEP * 1.6
	if not (_dirty or moved or sun.angle_to(_sun) > 0.009):
		return
	# ô phố mới tới dồn dập thì gom lại, nửa giây mới tính một lần
	if not moved and Time.get_ticks_msec() - _last < 500:
		return
	_last = Time.get_ticks_msec()
	if moved:
		_at = c
	_dirty = false
	_sun = sun
	updates += 1
	var o := _at - Vector2(SPAN, SPAN) * 0.5
	var k := _high.size.x / SPAN
	_root.transform = Transform2D(Vector2(k, 0), Vector2(0, k), -o * k)
	var flat := Vector2(sun.x, sun.z)
	_mat.set_shader_parameter("to_sun", flat.normalized())
	_mat.set_shader_parameter("slope", sun.y / maxf(flat.length(), 0.05))
	_high.render_target_update_mode = SubViewport.UPDATE_ONCE
	_march.render_target_update_mode = SubViewport.UPDATE_ONCE
	RenderingServer.global_shader_parameter_set("g_shade", Vector4(o.x, o.y, 1.0 / SPAN, 1.0))
