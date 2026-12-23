class_name StageActor
extends Node3D
## Nhân vật nhìn gần trong các cảnh ngoài cuốc xe. Khối tròn mềm, tay chân có khớp, cử động đơn giản.
## Mặt quay về +Z. Tư thế: stand, stool (ngồi ghế nhựa), floor (xếp bằng), crouch (ngồi xổm), sleep (nằm ngửa).

const HIP := {"stand": 0.84, "stool": 0.40, "floor": 0.13, "crouch": 0.26, "sleep": 0.84}
const LAYER := 2

var anim := "idle"
var body: Node3D
var torso: Node3D
var head: Node3D
var arm := {}
var fore := {}
var blanket: MeshInstance3D
var _eyes: Array[Node3D] = []
var _blink := 2.0
var legs: Array[Node3D] = []
var _t := randf() * 6.0

static var _mats := {}
static var tex := ""            # chất liệu đang dùng khi dựng: vai, gach, vua, go
const TEX_SCALE := {"vai": 4.5, "gach": 0.55, "vua": 0.5, "go": 0.9}

static func mat(c: Color, glow: float = 0.0) -> StandardMaterial3D:
	var k := "%s|%.2f|%s" % [c.to_html(), glow, tex]
	if not _mats.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.85
		if c.a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		if tex != "":
			m.albedo_texture = load("res://assets/textures/nha_%s.jpg" % tex)
			m.normal_enabled = true
			m.normal_texture = load("res://assets/textures/nha_%s_n.jpg" % tex)
			m.normal_scale = 0.3 if tex == "vai" else 0.7
			m.uv1_triplanar = true
			m.uv1_scale = Vector3.ONE * TEX_SCALE[tex]
			m.roughness = {"gach": 0.45, "go": 0.6}.get(tex, 0.95)
		if glow > 0.0:
			m.emission_enabled = true
			m.emission = c
			m.emission_energy_multiplier = glow
		_mats[k] = m
	return _mats[k]

static func mesh(parent: Node3D, m: Mesh, c: Color, p: Vector3, glow: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat(c, glow)
	mi.position = p
	mi.layers = LAYER
	parent.add_child(mi)
	return mi

static func ball(parent: Node3D, r: float, c: Color, p: Vector3, sc: Vector3 = Vector3.ONE, glow: float = 0.0) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 18
	s.rings = 10
	var mi := mesh(parent, s, c, p, glow)
	mi.scale = sc
	return mi

static func limb(parent: Node3D, a: Vector3, b: Vector3, r: float, c: Color) -> MeshInstance3D:
	var cp := CapsuleMesh.new()
	cp.radius = r
	cp.height = maxf(a.distance_to(b) + r * 2.0, r * 2.01)
	cp.radial_segments = 12
	cp.rings = 4
	var mi := mesh(parent, cp, c, (a + b) * 0.5)
	var d := (b - a).normalized()
	if absf(d.y) < 0.999:
		mi.basis = Basis(Vector3.UP.cross(d).normalized(), acos(clampf(d.y, -1.0, 1.0)))
	return mi

func build(o: Dictionary) -> StageActor:
	var pose: String = o.get("pose", "stand")
	var shirt: Color = o.get("shirt", Color("#2c6fbb"))
	var pants: Color = o.get("pants", Color("#39404d"))
	var skin: Color = o.get("skin", Color("#dca47c"))
	var hair: Color = o.get("hair", Color("#1d1917"))
	var hip: float = HIP[pose]
	anim = o.get("anim", "sleep" if pose == "sleep" else "idle")
	body = Node3D.new()
	add_child(body)
	tex = "vai"
	# chân: hông -> gối -> bàn chân
	var joints: Array = {
		"stand": [Vector3(0.10, 0.44, 0.02), Vector3(0.11, 0.07, 0.0)],
		"stool": [Vector3(0.14, 0.44, 0.40), Vector3(0.15, 0.07, 0.42)],
		"floor": [Vector3(0.36, 0.16, 0.24), Vector3(-0.08, 0.09, 0.36)],
		"crouch": [Vector3(0.18, 0.52, 0.30), Vector3(0.16, 0.07, 0.20)],
		"sleep": [Vector3(0.10, 0.44, 0.03), Vector3(0.13, 0.07, 0.0)],
	}[pose]
	for sx in [-1.0, 1.0]:
		var lg := Node3D.new()
		lg.position = Vector3(0, hip, 0)
		body.add_child(lg)
		legs.append(lg)
		var h := Vector3(0.09 * sx, 0.0, 0)
		var k := Vector3(joints[0].x * sx, joints[0].y - hip, joints[0].z)
		var f := Vector3(joints[1].x * sx, joints[1].y - hip, joints[1].z)
		limb(lg, h, k, 0.085, pants)
		if o.get("shorts", false): tex = ""
		limb(lg, k, f, 0.065, skin if o.get("shorts", false) else pants)
		ball(lg, 0.07, o.get("shoes", skin), f + Vector3(0, -0.02, 0.06), Vector3(0.8, 0.6, 1.5))
		tex = "vai"
	torso = Node3D.new()
	torso.position.y = hip
	body.add_child(torso)
	var fo := _figure(o, shirt, pants, skin, hair)
	var tk := MeshKit.new()
	Figure.body(tk, Transform3D(), fo, pose == "stand" and not anim in ["run", "kick", "dive", "walk"])
	_vmesh(torso, tk, "vai")
	tex = ""
	# đầu
	head = Node3D.new()
	head.position = Vector3(0, 0.555, 0.01)
	head.scale = Vector3.ONE * (0.86 if o.get("size", 1.0) > 0.9 else 1.0)
	torso.add_child(head)
	var hk := MeshKit.new()
	Figure.head(hk, Transform3D(Basis().scaled(Vector3.ONE * 1.16), Vector3(0, 0.14, 0)), fo, false)
	_vmesh(head, hk, "")
	for sx in [-1.0, 1.0]:
		if anim == "sleep":
			limb(head, Vector3(0.032 * sx, 0.146, 0.144), Vector3(0.068 * sx, 0.146, 0.132), 0.006, Color("#2a1c17"))
		else:
			var ey := Node3D.new()
			ey.position = Vector3(0.05 * sx, 0.147, 0.132)
			head.add_child(ey)
			_eyes.append(ey)
			ball(ey, 0.023, Color("#f7f3ec"), Vector3.ZERO, Vector3(1.0, 0.72, 0.45))
			ball(ey, 0.0145, Color("#2a1a12"), Vector3(-0.002 * sx, 0, 0.0075), Vector3(1.0, 1.0, 0.45))
			ball(ey, 0.005, Color.WHITE, Vector3(0.005, 0.006, 0.0145))
	if o.get("scarf", false) is bool and o.get("scarf", false):      # khăn vấn đầu
		ball(head, 0.158, Color("#7b2f3d"), Vector3(0, 0.178, -0.022), Vector3(1.0, 0.98, 1.02))
	# tay: vai -> khuỷu -> bàn tay
	for sx in [-1.0, 1.0]:
		var a := Node3D.new()
		a.position = Vector3((0.158 if fo.female else 0.19) * sx, 0.385, 0)
		torso.add_child(a)
		tex = "vai"
		limb(a, Vector3.ZERO, Vector3(0, -0.24, 0), 0.048 if fo.female else 0.06, shirt)
		var fr := Node3D.new()
		fr.position = Vector3(0, -0.24, 0)
		a.add_child(fr)
		if not o.get("long_sleeve", true): tex = ""
		limb(fr, Vector3.ZERO, Vector3(0, -0.2, 0), 0.039 if fo.female else 0.048, shirt if o.get("long_sleeve", true) else skin)
		tex = ""
		ball(fr, 0.045, skin, Vector3(0, -0.245, 0), Vector3(0.75, 1.0, 1.0))
		limb(fr, Vector3(0, -0.27, 0.005), Vector3(-0.008 * sx, -0.31, 0.02), 0.026, skin)
		limb(fr, Vector3(-0.012 * sx, -0.235, 0.03), Vector3(-0.02 * sx, -0.27, 0.052), 0.014, skin)
		arm[sx] = a
		fore[sx] = fr
	if pose == "sleep":
		body.rotation.x = -PI * 0.5
		body.position = Vector3(0, 0.17, 0)
	if o.has("blanket"):
		blanket = ball(self, 0.5, o.blanket, Vector3(0, 0.16, -0.62), Vector3(0.62, 0.3, 1.02))
	position = o.get("at", Vector3.ZERO)
	rotation.y = o.get("yaw", 0.0)
	scale = Vector3.ONE * float(o.get("size", 1.0))
	_rest()
	return self

func _figure(o: Dictionary, shirt: Color, pants: Color, skin: Color, hair: Color) -> Dictionary:
	## Đổi cách tả nhân vật của các cảnh sang bộ dạng chung với người ngoài phố.
	var fe: bool = o.get("female", false)
	var old: bool = o.get("older", hair.v > 0.55)
	var f := {"q": 14, "shirt": shirt, "pants": pants, "skin": skin, "hair": hair, "female": fe, "older": old,
		"non": o.get("non", false), "glasses": o.get("glasses", false), "beard": o.get("beard", false), "mask": o.get("mask", false)}
	var pick := absi(hash(shirt.to_html(false)))
	f.wear = o.get("wear", "aodai" if o.get("ao_dai", false) else ("somi" if fe else ["khoac", "somi", "len", "thun"][pick % 4]) if o.get("long_sleeve", true) else "thun")
	f.cut = o.get("cut", "hoi" if o.get("bald", false) else (("dai" if o.get("long_hair", false) else ("bui" if old or o.get("scarf", false) or pick % 3 == 0 else ["bob", "duoi"][pick % 2])) if fe else ["ngan", "remuc"][pick % 2]))
	if o.get("bald", false): f.hair = Color("#8d8a84")
	return f

static var _vm := {}

func _vmesh(parent: Node3D, k: MeshKit, cloth: String) -> void:
	## Lưới mang màu ở đỉnh. Màu khai kiểu web nên vật liệu tự đổi sang tuyến tính.
	if not _vm.has(cloth):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = 0.85
		if cloth != "":
			m.albedo_texture = load("res://assets/textures/nha_vai.jpg")
			m.uv1_triplanar = true
			m.uv1_scale = Vector3.ONE * TEX_SCALE.vai
			m.normal_enabled = true
			m.normal_texture = load("res://assets/textures/nha_vai_n.jpg")
			m.normal_scale = 0.3
		_vm[cloth] = m
	var mi := MeshInstance3D.new()
	mi.mesh = k.to_mesh()
	mi.material_override = _vm[cloth]
	mi.layers = LAYER
	parent.add_child(mi)

func play(a: String) -> void:
	## Đổi cử động, trả thân và chân về tư thế gốc trước.
	if anim in ["cough", "doze", "laugh", "sing", "dive", "reach", "push", "bow"]:
		torso.rotation = Vector3.ZERO
	if anim in ["run", "walk", "kick", "dive", "show", "laugh", "push"]:
		body.position = Vector3.ZERO
		body.rotation = Vector3.ZERO
		for i in legs.size():
			legs[i].rotation.x = 0.0
	anim = a
	_t = 0.0

func hold(side: float, what: String) -> void:
	## Đồ cầm trên tay: bowl, sticks, phone, cup, cig, paper.
	var h: Node3D = fore[side]
	var p := Vector3(0, -0.29, 0.03)
	match what:
		"bowl":
			var c := CylinderMesh.new()
			c.top_radius = 0.10
			c.bottom_radius = 0.05
			c.height = 0.08
			var b := mesh(h, c, Color("#f3efe6"), p + Vector3(0, -0.02, 0.05))
			b.rotation.x = PI * 0.5
			ball(b, 0.085, Color("#e9c97a"), Vector3(0, 0.03, 0), Vector3(1, 0.25, 1))
		"sticks":
			for k in [-0.012, 0.012]:
				limb(h, p + Vector3(k, 0, -0.03), p + Vector3(k * 0.4, -0.17, 0.09), 0.005, Color("#9a6a3a"))
		"phone":
			var bx := BoxMesh.new()
			bx.size = Vector3(0.085, 0.17, 0.012)
			var ph := mesh(h, bx, Color("#17181c"), p + Vector3(0, -0.03, 0.03))
			var sc := BoxMesh.new()
			sc.size = Vector3(0.074, 0.155, 0.004)
			mesh(ph, sc, Color("#bfe3ff"), Vector3(0, 0, -0.007), 1.4)
		"cup":
			var c := CylinderMesh.new()
			c.top_radius = 0.038
			c.bottom_radius = 0.03
			c.height = 0.11
			mesh(h, c, Color(0.80, 0.62, 0.25, 0.75), p + Vector3(0, 0, 0.04)).rotation.x = PI * 0.5
		"beer":
			var c := CylinderMesh.new()
			c.top_radius = 0.04
			c.bottom_radius = 0.036
			c.height = 0.13
			var g := mesh(h, c, Color(0.95, 0.72, 0.2, 0.85), p + Vector3(0, 0, 0.05))
			g.rotation.x = PI * 0.5
			ball(g, 0.042, Color("#fffaf0"), Vector3(0, 0.065, 0), Vector3(1, 0.4, 1))
		"cig":
			limb(h, p, p + Vector3(0, -0.07, 0.03), 0.006, Color("#f4f1ea"))
			ball(h, 0.009, Color("#ff7a30"), p + Vector3(0, -0.08, 0.034), Vector3.ONE, 3.0)
		"ice":
			var ib := BoxMesh.new()
			ib.size = Vector3(0.5, 0.2, 0.24)
			mesh(h, ib, Color(0.8, 0.92, 0.97, 0.8), p + Vector3(-0.1, -0.04, 0.12)).rotation.x = PI * 0.5
		"paper":
			var bx := BoxMesh.new()
			bx.size = Vector3(0.36, 0.26, 0.008)
			var pp := mesh(h, bx, Color("#fff7dc"), p + Vector3(0, -0.06, 0.05))
			pp.rotation.x = deg_to_rad(98.0)
			pp.position.x = 0.1
			for k in 3:
				var ln := BoxMesh.new()
				ln.size = Vector3(0.24 - k * 0.04, 0.012, 0.002)
				mesh(pp, ln, Color("#c4242c") if k == 0 else Color("#8a8078"), Vector3(0, 0.07 - k * 0.05, 0.006))

func _set_arm(side: float, up: float, out: float, bend: float) -> void:
	## up: đưa tay ra trước, out: dang ngang, bend: gập khuỷu (độ)
	arm[side].rotation = Vector3(deg_to_rad(-up), 0, deg_to_rad(out) * side)
	fore[side].rotation = Vector3(deg_to_rad(-bend), 0, 0)

func _rest() -> void:
	for s in [-1.0, 1.0]:
		_set_arm(s, 22.0, 6.0, 45.0) if anim != "sleep" else _set_arm(s, 4.0, 10.0, 10.0)

func _process(delta: float) -> void:
	_t += delta
	_blink -= delta
	if _blink < 0.0:
		_blink = randf_range(1.8, 5.0)
	for e in _eyes:
		e.scale.y = 0.12 if _blink < 0.13 else 1.0
	var br := sin(_t * (1.4 if anim == "sleep" else 2.0))
	torso.scale = Vector3(1.0 + br * 0.008, 1.0 + br * 0.01, 1.0 + br * 0.022)
	if blanket:
		blanket.scale.y = 0.32 + br * 0.012
	match anim:
		"idle":
			head.rotation = Vector3(0.05 + sin(_t * 0.7) * 0.04, sin(_t * 0.45) * 0.22, 0)
		"eat":
			# đưa đũa từ bát lên miệng rồi nhai
			var c := fmod(_t, 2.6)
			var up := smoothstep(0.2, 0.7, c) * (1.0 - smoothstep(1.1, 1.6, c))
			_set_arm(-1.0, 38.0, 4.0, 82.0)
			_set_arm(1.0, 34.0 + 16.0 * up, -6.0, 72.0 + 52.0 * up)
			head.rotation = Vector3(0.28 - 0.16 * up + (sin(_t * 11.0) * 0.025 if c > 1.3 else 0.0), 0, 0)
		"talk":
			head.rotation = Vector3(sin(_t * 3.1) * 0.06, sin(_t * 0.9) * 0.2, sin(_t * 1.7) * 0.05)
			_set_arm(1.0, 32.0 + sin(_t * 2.3) * 12.0, 10.0, 72.0 + sin(_t * 3.4) * 16.0)
		"phone":
			_set_arm(1.0, 46.0, -8.0, 78.0)
			_set_arm(-1.0, 30.0, 2.0, 60.0)
			head.rotation = Vector3(0.36 + sin(_t * 0.8) * 0.03, -0.06, 0)
		"drink":
			var c := fmod(_t, 4.2)
			var up := smoothstep(0.4, 1.1, c) * (1.0 - smoothstep(1.8, 2.5, c))
			_set_arm(1.0, 34.0 + 30.0 * up, 0.0, 70.0 + 45.0 * up)
			head.rotation = Vector3(0.05 - 0.14 * up, sin(_t * 0.5) * 0.18, 0)
		"cheers":
			var up := 0.5 + 0.5 * sin(_t * 1.9)
			_set_arm(1.0, 78.0 + 14.0 * up, -10.0, 30.0)
			head.rotation = Vector3(-0.06, sin(_t * 1.1) * 0.15, 0)
		"wave":
			_set_arm(1.0, 20.0, 128.0 + sin(_t * 6.0) * 16.0, 18.0)
			head.rotation = Vector3(-0.04, sin(_t * 1.2) * 0.12, 0.05)
		"show":      # giơ tờ giấy ra trước
			_set_arm(1.0, 72.0 + sin(_t * 2.6) * 4.0, -24.0, 26.0)
			_set_arm(-1.0, 72.0 + sin(_t * 2.6) * 4.0, -24.0, 26.0)
			head.rotation = Vector3(0.0, sin(_t * 1.6) * 0.12, 0.08)
			body.position.y = absf(sin(_t * 3.0)) * 0.03
		"cough":
			var c := fmod(_t, 3.6)
			var k := absf(sin(c * 9.0)) if c < 1.1 else 0.0
			torso.rotation.x = 0.12 + k * 0.12
			head.rotation.x = 0.1 + k * 0.2
			_set_arm(1.0, 58.0, -20.0, 118.0)
		"cook":
			_set_arm(1.0, 48.0 + sin(_t * 2.4) * 6.0, sin(_t * 2.4) * 10.0, 40.0)
			head.rotation = Vector3(0.24, sin(_t * 0.6) * 0.15, 0)
		"smoke":
			var c := fmod(_t, 5.0)
			var up := smoothstep(0.5, 1.2, c) * (1.0 - smoothstep(2.0, 2.8, c))
			_set_arm(1.0, 25.0 + 30.0 * up, -8.0 * up, 60.0 + 70.0 * up)
			head.rotation = Vector3(0.12 - 0.1 * up, sin(_t * 0.4) * 0.15, 0)
		"walk":
			for i in 2:
				legs[i].rotation.x = sin(_t * 8.0 + PI * i) * 0.45
			_set_arm(1.0, sin(_t * 8.0) * 24.0, 6.0, 22.0)
			_set_arm(-1.0, -sin(_t * 8.0) * 24.0, 6.0, 22.0)
			head.rotation = Vector3.ZERO
			body.position.y = absf(cos(_t * 8.0)) * 0.025
		"stand":
			for i in 2:
				legs[i].rotation.x = 0.0
			body.position.y = 0.0
			_set_arm(1.0, 6.0 + sin(_t) * 2.0, 5.0, 14.0)
			_set_arm(-1.0, 6.0 - sin(_t) * 2.0, 5.0, 14.0)
			head.rotation = Vector3(0.04, sin(_t * 0.5) * 0.2, 0)
		"shake":     # lay người khác dậy
			_set_arm(1.0, 62.0 + sin(_t * 10.0) * 9.0, -6.0, 24.0)
			_set_arm(-1.0, 62.0 + sin(_t * 10.0) * 9.0, -6.0, 24.0)
			head.rotation = Vector3(0.35, 0, 0)
		"stretch":   # vươn vai ngáp
			var up := 0.5 - 0.5 * cos(minf(_t, 4.0) * PI * 0.5)
			_set_arm(1.0, 20.0, 20.0 + 135.0 * up, 20.0)
			_set_arm(-1.0, 20.0, 20.0 + 135.0 * up, 20.0)
			head.rotation = Vector3(0.1 - 0.35 * up, 0, 0)
		"run":
			for i in 2:
				legs[i].rotation.x = sin(_t * 9.0 + PI * i) * 0.6
			_set_arm(1.0, sin(_t * 9.0) * 40.0, 8.0, 70.0)
			_set_arm(-1.0, -sin(_t * 9.0) * 40.0, 8.0, 70.0)
			body.position.y = absf(sin(_t * 9.0)) * 0.06
		"laugh":     # cười rung vai
			torso.rotation.x = -0.05 + sin(_t * 13.0) * 0.03
			head.rotation = Vector3(-0.22 + sin(_t * 13.0) * 0.05, sin(_t * 1.3) * 0.2, 0.06)
			_set_arm(1.0, 26.0 + sin(_t * 9.0) * 5.0, 4.0, 78.0)
			_set_arm(-1.0, 26.0, 4.0, 78.0)
		"sing":      # cầm mic lắc lư
			torso.rotation.z = sin(_t * 2.6) * 0.1
			head.rotation = Vector3(-0.16 + sin(_t * 5.2) * 0.05, sin(_t * 1.3) * 0.15, sin(_t * 2.6) * 0.1)
			_set_arm(1.0, 52.0, -22.0, 112.0)
			_set_arm(-1.0, 30.0 + sin(_t * 2.6) * 24.0, 34.0, 40.0)
		"reach":     # với tay gắp, rót
			var up := sin(clampf(_t / 1.3, 0.0, 1.0) * PI)
			torso.rotation.x = 0.26 * up
			_set_arm(1.0, 34.0 + 42.0 * up, -8.0, 62.0 - 48.0 * up)
			head.rotation = Vector3(0.18 * up, 0, 0)
		"push":      # đẩy xe, đẩy hàng
			torso.rotation.x = 0.42 + sin(_t * 5.0) * 0.03
			_set_arm(1.0, 96.0, -4.0, 8.0)
			_set_arm(-1.0, 96.0, -4.0, 8.0)
			head.rotation = Vector3(-0.15, 0, 0)
			for i in 2:
				legs[i].rotation.x = 0.25 + sin(_t * 5.0 + PI * i) * 0.35
		"bow":       # cúi đầu xin lỗi
			torso.rotation.x = 0.34 * smoothstep(0.0, 0.5, _t) * (1.0 - smoothstep(1.3, 1.9, _t))
			head.rotation = Vector3(0.22, 0, 0)
			_set_arm(1.0, 48.0, -24.0, 92.0)
			_set_arm(-1.0, 48.0, -24.0, 92.0)
		"up":        # với hai tay lên cao
			_set_arm(1.0, 160.0 + sin(_t * 2.0) * 5.0, 6.0, 8.0)
			_set_arm(-1.0, 160.0 - sin(_t * 2.0) * 5.0, 6.0, 8.0)
			head.rotation = Vector3(-0.45, 0, 0)
		"look_up":
			head.rotation = Vector3(-0.42 + sin(_t * 0.6) * 0.03, sin(_t * 0.5) * 0.08, 0)
			_set_arm(1.0, 8.0, 5.0, 16.0)
			_set_arm(-1.0, 8.0, 5.0, 16.0)
		"write":     # cầm bút viết
			torso.rotation.x = 0.22
			_set_arm(1.0, 58.0 + sin(_t * 3.0) * 5.0, sin(_t * 2.1) * 9.0, 40.0)
			_set_arm(-1.0, 44.0, 10.0, 50.0)
			head.rotation = Vector3(0.34, sin(_t * 0.7) * 0.06, 0)
		"clap":
			var u := absf(sin(_t * 7.0))
			_set_arm(1.0, 62.0, -10.0 - 12.0 * u, 62.0)
			_set_arm(-1.0, 62.0, -10.0 - 12.0 * u, 62.0)
			head.rotation = Vector3(-0.05, sin(_t * 1.1) * 0.12, 0)
		"kick":
			var k := clampf(_t / 0.45, 0.0, 1.0)
			legs[1].rotation.x = 0.7 * (1.0 - k) - 1.0 * sin(k * PI)
			_set_arm(1.0, -20.0 * sin(k * PI), 38.0, 24.0)
			_set_arm(-1.0, 40.0 * sin(k * PI), 38.0, 24.0)
		"dive":      # thủ môn đổ người, hướng để ở meta "side"
			var k := smoothstep(0.0, 0.45, _t)
			var sd: float = get_meta("side", 0.0)
			body.rotation.z = -sd * 1.25 * k
			body.position = Vector3(sd * 0.75 * k, 0.15 * k if sd != 0.0 else 0.25 * sin(minf(_t, 0.5) * TAU), 0)
			_set_arm(1.0, 0.0, 165.0 * maxf(k, 0.3), 5.0)
			_set_arm(-1.0, 0.0, 165.0 * maxf(k, 0.3), 5.0)
		"doze":
			torso.rotation.x = 0.16
			head.rotation = Vector3(0.42 + sin(_t * 0.9) * 0.05, 0.1, 0.14)
