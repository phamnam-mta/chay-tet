class_name RoomView
extends Node3D
## Phòng 204 với ánh sáng tính sẵn (tools/bake/lam.sh). Nắng, bóng mềm và màu hắt nằm trong ảnh, lúc chơi chỉ việc tra.
## Người và đồ rời lấy sáng từ một lưới cảm sáng, bóng của họ xuống sàn tính bằng các hình cầu.

const R := preload("res://scripts/world/room_data.gd")
const SPEC := {"son": 0.35, "go": 0.4, "gach": 0.85, "vai": 0.0, "chieu": 0.08, "hoa": 0.0, "voi": 0.0, "men": 1.0, "tranh": 0.12}
const MAX_S := 32

var time := "sang"
var _mats: Array[ShaderMaterial] = []
var _glow: Array[MeshInstance3D] = []
var _t := 0.0

static var _probes := {}

static func probe(t: String, g: Vector3i = R.GN) -> ImageTexture3D:
	if not _probes.has(t):
		var im: Image = load("res://assets/room/luoi_%s.res" % t)
		var sl: Array[Image] = []
		for z in g.z * 4: sl.append(im.get_region(Rect2i(0, z * g.y, g.x, g.y)))
		var tx := ImageTexture3D.new()
		tx.create(im.get_format(), g.x, g.y, g.z * 4, false, sl)
		_probes[t] = tx
	return _probes[t]

func setup(t: String, layer: int) -> RoomView:
	time = t
	var T: Dictionary = R.TIMES[t]
	var mi := MeshInstance3D.new()
	mi.mesh = load("res://assets/room/phong.res")
	mi.layers = layer
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var lm: Texture2D = load("res://assets/room/phong_%s.png" % t)
	for i in mi.mesh.get_surface_count():
		var k: String = mi.mesh.surface_get_name(i)
		var m := ShaderMaterial.new()
		m.shader = Gfx.shader("res://shaders/room.gdshader")
		m.set_shader_parameter("light_map", lm)
		m.set_shader_parameter("light_max", T.max * T.gain)
		if k != "son":
			m.set_shader_parameter("tex", load("res://assets/room/%s.jpg" % k))
		m.set_shader_parameter("gloss", SPEC[k])
		m.set_shader_parameter("rough", 0.10 if k in ["men", "son"] else 0.16)
		m.set_shader_parameter("key_pos", T.key)
		m.set_shader_parameter("win", T.win)
		m.set_shader_parameter("lamp", T.lamp)
		m.set_shader_parameter("lamp_pos", R.LAMP)
		mi.set_surface_override_material(i, m)
		_mats.append(m)
	_outside(T, layer)
	var on: float = {"sang": 0.0, "toi": 1.0, "dem": 0.45}[t]
	var k := MeshKit.new()
	var tint := [Color("#ffc56e"), Color("#ff9a5a"), Color("#ffd98f"), Color("#ff7f62")]
	var j := 0
	for p in R.fairy_bulbs():
		k.sq(Transform3D(Basis(), p + Vector3(0, -0.012, 0.004)), Vector3(0.012, 0.018, 0.012), 1.0, tint[j % 4] if on > 0.0 else Color("#e9d8b4"), 8, 5)
		j += 1
	_flat(k, 2.6 * on if on > 0.0 else 0.55, layer)
	k = MeshKit.new()
	k.sq(Transform3D(Basis(), R.LAMP), Vector3(0.042, 0.052, 0.042), 1.0, Color("#ffe3b0") if t == "toi" else Color("#e8e2d2"), 18, 10)
	_flat(k, 5.0 if t == "toi" else (0.7 if t == "sang" else 0.1), layer)
	if t == "sang":
		_beams(layer)
	return self

func _flat(k: MeshKit, e: float, layer: int) -> void:
	var m := ShaderMaterial.new()
	m.shader = Gfx.shader("res://shaders/room_glow.gdshader")
	m.set_shader_parameter("power", e)
	var mi := MeshInstance3D.new()
	mi.mesh = k.to_mesh()
	mi.material_override = m
	mi.layers = layer
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_glow.append(mi)

func _outside(T: Dictionary, layer: int) -> void:
	## Ngoài cửa sổ: trời, dãy mái nhà ống, bồn nước, dây điện, ngọn cây.
	var lo: Color = T.sky[0]
	var hi: Color = T.sky[1]
	var k := MeshKit.new()
	for i in 8:
		var a := i / 8.0
		var b := (i + 1) / 8.0
		k.quad(Vector3(-14, -3 + 13 * a, -13), Vector3(-14, -3 + 13 * b, -13), Vector3(14, -3 + 13 * b, -13), Vector3(14, -3 + 13 * a, -13), lo.lerp(hi, a))
	var r := RandomNumberGenerator.new()
	r.seed = 12
	var night: float = {"sang": 0.0, "toi": 0.72, "dem": 0.86}[time]
	var wall := [Color("#e8c58a"), Color("#d99a7a"), Color("#c9d2b8"), Color("#e6dcc6"), Color("#a9c0c4")]
	var sh := func(c: Color, z: float) -> Color: return c.lerp(lo, clampf((-z - 4.0) * 0.07, 0.0, 0.6)).lerp(lo.darkened(0.62), night)
	for row in 3:
		var z := -4.6 - row * 2.6
		var x := -7.0 - row
		while x < 7.0 + row:
			var w := r.randf_range(0.9, 1.7)
			var h := r.randf_range(1.0, 2.0) + row * 0.75
			var c: Color = wall[r.randi() % 5]
			k.boxp(Vector3(x + w * 0.5, h * 0.5 - 1.0, z), Vector3(w, h + 1.0, 1.6), sh.call(c, z))
			k.boxp(Vector3(x + w * 0.5, h - 0.47, z + 0.05), Vector3(w + 0.12, 0.09, 1.7), sh.call(Color("#a8523c") if r.randf() < 0.5 else Color("#f2ead8"), z))
			for q in 2:
				var lit := night > 0.0 and r.randf() < 0.45
				k.boxp(Vector3(x + w * (0.3 + q * 0.4), h - 1.0, z + 0.81), Vector3(w * 0.22, 0.42, 0.02), Color("#ffcf7e") if lit else sh.call(Color("#5f7a86"), z))
			if r.randf() < 0.45:      # bồn nước
				k.cylinder(Vector3(x + w * 0.5, h - 0.42, z), 0.2, 0.42, sh.call(Color("#cfd6d8"), z), 12)
			x += w + 0.04
	for i in 60:      # ngọn bàng trước cửa
		var a := r.randf() * TAU
		var p := Vector3(-0.9 + cos(a) * r.randf() * 0.75, 1.15 + r.randf_range(-0.5, 0.45), -3.4 + sin(a) * 0.4)
		k.sq(Transform3D(Basis.from_euler(Vector3(r.randf() * 0.7, a, r.randf() * 0.7)), p), Vector3(0.12, 0.012, 0.075), 0.9, sh.call(Color("#6f9a48").lerp(Color("#c9703c"), r.randf() * 0.55), -4.0), 7, 3)
	for i in 3: k.wire(Vector3(-5, 2.2 + i * 0.12, -3.9), Vector3(5, 2.35 + i * 0.1, -3.7), 0.3, sh.call(Color("#3a3c42"), -4.0), 0.014)
	_flat(k, 1.55 if time == "sang" else 0.75, layer)

func _beams(layer: int) -> void:
	## Vạt nắng xiên qua cửa sổ và bụi bay trong nắng.
	var d := R.SUN.normalized()
	var k := MeshKit.new()
	for i in 9:
		var x := -0.28 + i * 0.1275
		var a := Vector3(x, 1.12, -1.86)
		var b := Vector3(x, 2.14, -1.86)
		var la := (a.y - 0.05) / -d.y
		var lb := (b.y - 0.05) / -d.y
		var c0 := Color(1, 0.86, 0.6, 0.03)
		var c1 := Color(1, 0.86, 0.6, 0.0)
		var q := [a, b, b + d * lb, a + d * la]
		var cc := [c0, c0, c1, c1]
		for z in [0, 1, 2, 0, 2, 3]:
			k.v.append(q[z]); k.n.append(Vector3.RIGHT); k.c.append(cc[z]); k.uv.append(Vector2.ZERO)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	var mi := MeshInstance3D.new()
	mi.mesh = k.to_mesh()
	mi.material_override = m
	mi.layers = layer
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var p := CPUParticles3D.new()
	p.amount = 46
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.position = Vector3(0.0, 0.95, -0.6)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.7, 0.7, 0.8)
	p.gravity = Vector3(0, -0.002, 0)
	p.direction = Vector3(0.3, 1, 0.2)
	p.spread = 180.0
	p.initial_velocity_min = 0.01
	p.initial_velocity_max = 0.03
	var qm := QuadMesh.new()
	qm.size = Vector2.ONE * 0.0045
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	dm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	dm.albedo_color = Color(1, 0.88, 0.62, 0.3)
	qm.material = dm
	p.mesh = qm
	p.layers = layer
	add_child(p)

func _process(_delta: float) -> void:
	## Bóng mềm của người: gửi vị trí đầu, thân, gối, chân cho sàn và tường.
	var s := PackedVector4Array()
	var back := global_transform.affine_inverse()
	for a in get_parent().get_children():
		if a is StageActor and a.visible and not a.is_queued_for_deletion() and s.size() <= MAX_S - 9:
			a.balls(back, s)
	var n := s.size()
	s.resize(MAX_S)
	for m in _mats:
		m.set_shader_parameter("balls", s)
		m.set_shader_parameter("ball_n", n)
		m.set_shader_parameter("origin", global_position)
